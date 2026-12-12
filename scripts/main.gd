extends Node
## Application shell: menu backdrop, match lifecycle, pause, results.

var ui_layer: CanvasLayer
var ui_root: Control
var menu: MainMenu
var match_ref: Match
var hud: HUD
var touch: TouchControls
var pause_overlay: PauseOverlay
var results: ResultsOverlay
var edit_bar: Control

var menu_world: Node3D
var menu_cam: Camera3D
var menu_time := 0.0
var current_config: Dictionary = {}
var state := "menu"
var _edit_touch: TouchControls


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_graphics()
	Settings.changed.connect(_apply_graphics)
	_build_ui()
	_build_menu_world()
	_show_menu()
	if not Settings.seen_tutorial:
		Settings.seen_tutorial = true
		Settings.save_settings()
		menu._show("tutorial")


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.theme = UIKit.theme()
	ui_layer.add_child(ui_root)

	var grade := ScreenGrade.new()
	ui_root.add_child(grade)

	results = ResultsOverlay.new()
	results.rematch.connect(_rematch)
	results.to_menu.connect(_back_to_menu)
	ui_root.add_child(results)

	pause_overlay = PauseOverlay.new()
	pause_overlay.resume.connect(_resume)
	pause_overlay.restart.connect(_rematch)
	pause_overlay.quit.connect(_back_to_menu)
	ui_root.add_child(pause_overlay)


func _apply_graphics() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	match clampi(Settings.quality, 0, 3):
		0:
			# GL Compatibility has no FXAA/TAA, so even the low preset keeps
			# 2x MSAA to avoid hard stair-stepped edges on phones.
			vp.msaa_3d = Viewport.MSAA_2X
			vp.use_debanding = false
		1:
			vp.msaa_3d = Viewport.MSAA_2X
			vp.use_debanding = false
		2:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.use_debanding = true
		_:
			vp.msaa_3d = Viewport.MSAA_4X
			vp.use_debanding = true


func _build_menu_world() -> void:
	menu_world = Node3D.new()
	add_child(menu_world)
	var stadium := Stadium.new()
	menu_world.add_child(stadium)
	stadium.build(clampi(Settings.quality, 0, 3))
	menu_cam = Camera3D.new()
	menu_cam.fov = 66.0
	menu_cam.near = 0.2
	menu_cam.far = 260.0
	menu_world.add_child(menu_cam)
	menu_cam.current = true
	menu_cam.global_position = Vector3(0, 10.5, -36)
	menu_cam.look_at(Vector3(0, 1.2, 6))
	menu_time = 0.0


func _show_menu() -> void:
	state = "menu"
	get_tree().paused = false
	_clear_match_ui()
	if menu != null and is_instance_valid(menu):
		menu.queue_free()
	menu = MainMenu.new()
	menu.start_game.connect(_start_match)
	menu.quit_game.connect(func() -> void: get_tree().quit())
	menu.edit_layout.connect(_open_layout_editor)
	ui_root.add_child(menu)
	if menu_world == null:
		_build_menu_world()


func _clear_menu() -> void:
	if menu != null and is_instance_valid(menu):
		menu.queue_free()
	menu = null
	if menu_world != null and is_instance_valid(menu_world):
		menu_world.queue_free()
	menu_world = null
	menu_cam = null


func _start_match(config: Dictionary) -> void:
	current_config = config
	state = "match"
	_clear_menu()
	_clear_match_ui()
	get_tree().paused = false

	match_ref = Match.new()
	add_child(match_ref)
	hud = HUD.new()
	ui_root.add_child(hud)
	hud.bind(match_ref, config.team, config.opponent)
	hud.pause_pressed.connect(_pause)

	touch = TouchControls.new()
	ui_root.add_child(touch)
	touch.pass_pressed.connect(_on_pass)
	touch.shoot_started.connect(_on_shoot_start)
	touch.shoot_released.connect(_on_shoot_release)
	touch.tackle_pressed.connect(_on_tackle)
	touch.switch_pressed.connect(_on_switch)
	touch.sprint_changed.connect(_on_sprint)

	match_ref.match_finished.connect(_on_finished)
	match_ref.pause_requested.connect(_pause)
	match_ref.setup(config)


func _clear_match_ui() -> void:
	if touch != null and is_instance_valid(touch):
		touch.queue_free()
	touch = null
	if hud != null and is_instance_valid(hud):
		hud.queue_free()
	hud = null
	if match_ref != null and is_instance_valid(match_ref):
		match_ref.queue_free()
	match_ref = null


func _teardown_match() -> void:
	results.visible = false
	pause_overlay.visible = false
	get_tree().paused = false
	_clear_match_ui()


func _process(delta: float) -> void:
	if state == "menu" and menu_cam != null and is_instance_valid(menu_cam):
		menu_time += delta
		var t := menu_time
		menu_cam.global_position = Vector3(sin(t * 0.11) * 20.0, 10.5 + sin(t * 0.23) * 1.8, -33.0 + cos(t * 0.11) * 5.0)
		menu_cam.look_at(Vector3(sin(t * 0.07) * 6.0, 1.0, 8.0))
	if state == "match" and match_ref != null and touch != null and is_instance_valid(touch):
		match_ref.set_stick(touch.stick_vec)


func _on_pass() -> void:
	if match_ref != null:
		match_ref.user_pass()


func _on_shoot_start() -> void:
	if match_ref != null:
		match_ref.start_charge()


func _on_shoot_release(_charge: float) -> void:
	if match_ref != null:
		match_ref.release_shoot()


func _on_tackle() -> void:
	if match_ref != null:
		match_ref.user_tackle()


func _on_switch() -> void:
	if match_ref != null:
		match_ref.user_switch()


func _on_sprint(pressed: bool) -> void:
	if match_ref != null:
		match_ref.user_sprint = pressed


func _pause() -> void:
	if state != "match" or match_ref == null or match_ref.finished:
		return
	pause_overlay.visible = true
	if touch != null:
		touch.visible = false
	get_tree().paused = true


func _resume() -> void:
	pause_overlay.visible = false
	get_tree().paused = false
	if touch != null:
		touch.visible = true


func _rematch() -> void:
	_teardown_match()
	_start_match(current_config)


func _back_to_menu() -> void:
	_teardown_match()
	state = "menu"
	if menu_world == null:
		_build_menu_world()
	_show_menu()
	touch = null


func _on_finished(result: Dictionary) -> void:
	state = "results"
	if touch != null:
		touch.visible = false
	results.show_result(result)


func _open_layout_editor(enabled: bool) -> void:
	if not enabled or state != "menu":
		return
	if _edit_touch == null:
		_edit_touch = TouchControls.new()
		ui_root.add_child(_edit_touch)
	_edit_touch.edit_mode = true
	_edit_touch.visible = true
	_build_edit_bar()


func _build_edit_bar() -> void:
	if edit_bar != null and is_instance_valid(edit_bar):
		edit_bar.queue_free()
	edit_bar = Control.new()
	edit_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edit_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(edit_bar)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	center.offset_top = -110
	center.offset_bottom = -24
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edit_bar.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_style(Color(0.02, 0.06, 0.07, 0.92), 20, UIKit.ACCENT))
	center.add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	row.add_child(UIKit.make_label("ARRASTE OS CONTROLES PARA ONDE PREFERIR", 15, UIKit.TEXT))
	var done := UIKit.make_button("CONCLUIR", "primary", 46)
	done.custom_minimum_size = Vector2(150, 46)
	done.pressed.connect(_close_layout_editor)
	row.add_child(done)


func _close_layout_editor() -> void:
	if _edit_touch != null:
		_edit_touch.queue_free()
		_edit_touch = null
	if edit_bar != null:
		edit_bar.queue_free()
		edit_bar = null
	Settings.save_settings()
	Sfx.play("ui", -12.0, 1.1)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		if state == "match" and not get_tree().paused:
			_pause()
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if state == "match":
			if get_tree().paused:
				_resume()
			else:
				_pause()
		elif state == "menu":
			get_tree().quit()
