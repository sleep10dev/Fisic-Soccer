class_name ResultsOverlay
extends Control
## Post-match scoreboard with possession, shots and pass stats.

signal rematch
signal to_menu

var _built := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


func show_result(result: Dictionary) -> void:
	visible = true
	for c in get_children():
		c.queue_free()
	_built = true

	var scrim := ColorRect.new()
	scrim.color = Color(0.01, 0.03, 0.04, 0.86)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.PANEL, 28, Color(1, 1, 1, 0.09)))
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var ca: Dictionary = Teams.team(result.club_a)
	var cb: Dictionary = Teams.team(result.club_b)
	var sa: int = result.score[0]
	var sb: int = result.score[1]

	var outcome := "EMPATE"
	var color := UIKit.TEXT
	if sa > sb:
		outcome = "VITÓRIA"
		color = UIKit.ACCENT
	elif sb > sa:
		outcome = "DERROTA"
		color = UIKit.DANGER
	var title := UIKit.make_label(outcome, 30, color)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var score_row := HBoxContainer.new()
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.add_theme_constant_override("separation", 26)
	vb.add_child(score_row)
	var a_lbl := UIKit.make_label(ca.short, 30, ca.primary.lightened(0.3))
	score_row.add_child(a_lbl)
	var score := UIKit.make_label("%d  -  %d" % [sa, sb], 64)
	score_row.add_child(score)
	var b_lbl := UIKit.make_label(cb.short, 30, cb.primary.lightened(0.3))
	score_row.add_child(b_lbl)

	var names := UIKit.make_label("%s  ×  %s" % [ca.name, cb.name], 15, UIKit.MUTED)
	names.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(names)

	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.09)
	sep.custom_minimum_size = Vector2(0, 1)
	vb.add_child(sep)

	vb.add_child(_stat_row("POSSE DE BOLA", "%d%%" % roundi(result.possession[0] * 100.0), "%d%%" % roundi(result.possession[1] * 100.0), result.possession[0], ca.primary, cb.primary))
	vb.add_child(_stat_row("FINALIZAÇÕES", str(result.shots[0]), str(result.shots[1]), float(result.shots[0]) / maxf(1.0, float(result.shots[0] + result.shots[1])), ca.primary, cb.primary))
	vb.add_child(_stat_row("PASSES", str(result.passes[0]), str(result.passes[1]), float(result.passes[0]) / maxf(1.0, float(result.passes[0] + result.passes[1])), ca.primary, cb.primary))

	vb.add_child(UIKit.spacer(8))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 12)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(buttons)
	var again := UIKit.make_button("REVANCHE", "primary", 58)
	again.custom_minimum_size = Vector2(220, 58)
	again.pressed.connect(func() -> void: rematch.emit())
	buttons.add_child(again)
	var menu := UIKit.make_button("MENU", "ghost", 58)
	menu.custom_minimum_size = Vector2(180, 58)
	menu.pressed.connect(func() -> void: to_menu.emit())
	buttons.add_child(menu)

	modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.3)


func _stat_row(title: String, va: String, vb_text: String, ratio: float, ca: Color, cb: Color) -> Control:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var head := HBoxContainer.new()
	row.add_child(head)
	var left := UIKit.make_label(va, 18, UIKit.TEXT)
	left.custom_minimum_size = Vector2(70, 0)
	head.add_child(left)
	var mid := UIKit.make_label(title, 13, UIKit.MUTED)
	mid.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(mid)
	var right := UIKit.make_label(vb_text, 18, UIKit.TEXT)
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.custom_minimum_size = Vector2(70, 0)
	head.add_child(right)

	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 8)
	bar.draw.connect(func() -> void:
		var w: float = bar.size.x
		bar.draw_rect(Rect2(0, 0, w, 8), Color(1, 1, 1, 0.08), true)
		var split: float = clampf(ratio, 0.0, 1.0) * w
		bar.draw_rect(Rect2(0, 0, maxf(split, 2.0), 8), ca, true)
		bar.draw_rect(Rect2(split, 0, maxf(w - split, 2.0), 8), cb, true))
	row.add_child(bar)
	return row
