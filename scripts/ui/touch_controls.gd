class_name TouchControls
extends Control
## Multitouch virtual stick and action buttons with remappable layout.
## Every finger is tracked by index, so holding sprint while charging a shot
## never swaps or drops the other input.

signal pass_pressed
signal shoot_started
signal shoot_released(charge)
signal tackle_pressed
signal switch_pressed
signal sprint_changed(pressed: bool)
signal layout_changed

const DEFS := {
	"pass": {"label": "PASSE", "color": Color(0.09, 0.878, 0.658), "r": 0.062},
	"shoot": {"label": "CHUTE", "color": Color(1.0, 0.541, 0.239), "r": 0.078},
	"sprint": {"label": "CORRIDA", "color": Color(0.36, 0.62, 1.0), "r": 0.056},
	"tackle": {"label": "CARRINHO", "color": Color(0.95, 0.33, 0.28), "r": 0.056},
	"switch": {"label": "TROCAR", "color": Color(0.74, 0.82, 0.84), "r": 0.048},
}

var stick_vec := Vector2.ZERO
var stick_target := Vector2.ZERO
var _last_stick_pos := Vector2.ZERO
var edit_mode := false:
	set(value):
		edit_mode = value
		_drag_item = ""
		queue_redraw()

var _touch_map := {}
var _holds := {}
var _stick_index := -1
var _stick_origin := Vector2.ZERO
var _stick_basis := Vector2.ZERO
var _charging_touch := -1
var _charge := 0.0
var _charging := false
var _press := {}
var _drag_item := ""
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = UIKit.font()
	Settings.changed.connect(queue_redraw)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_VISIBILITY_CHANGED:
		if not visible and _stick_index >= 0:
			release_all()


func _process(delta: float) -> void:
	_update_stick(delta)
	if _charging:
		_charge = minf(1.0, _charge + delta * 1.05)
	for key in _press.keys():
		_press[key] = maxf(0.0, _press[key] - delta * 5.0)
	queue_redraw()


func release_all() -> void:
	for name in _holds.keys():
		_release_button(name)
	_holds.clear()
	_touch_map.clear()
	_stick_index = -1
	_stick_origin = Vector2.ZERO
	stick_vec = Vector2.ZERO
	_charging = false
	_charging_touch = -1
	_charge = 0.0
	queue_redraw()


func min_side() -> float:
	return minf(size.x, size.y)


func stick_radius() -> float:
	return min_side() * 0.118 * Settings.stick_size


func _button_radius(name: String) -> float:
	return min_side() * float(DEFS[name].r) * Settings.button_scale


func _rel(name: String) -> Vector2:
	var rel: Vector2 = Settings.layout.get(name, Settings.DEFAULT_LAYOUT[name])
	if Settings.left_handed:
		return Vector2(1.0 - rel.x, rel.y)
	return rel


func _button_pos(name: String) -> Vector2:
	var rel := _rel(name)
	return Vector2(rel.x * size.x, rel.y * size.y)


func _stick_rest_pos() -> Vector2:
	return _button_pos("stick")


func _stick_zone_radius() -> float:
	return stick_radius() * 2.2


func _on_stick_side(pos: Vector2) -> bool:
	return (pos.x > size.x * 0.5) if Settings.left_handed else (pos.x < size.x * 0.5)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_handle_touch_down(event.index, event.position)
		else:
			_handle_touch_up(event.index)
	elif event is InputEventScreenDrag:
		_handle_drag(event.index, event.position)


func _handle_touch_down(index: int, pos: Vector2) -> void:
	if edit_mode:
		_begin_drag(pos)
		return
	if _touch_map.has(index):
		return

	# Buttons win over the stick so a thumb resting on the pad area can still
	# reach CORRIDA or TROCAR without moving the character.
	for name in DEFS.keys():
		if pos.distance_to(_button_pos(name)) <= _button_radius(name) * 1.25:
			_touch_map[index] = name
			_hold_button(name, index)
			return

	if _stick_index == -1 and (_on_stick_side(pos) or pos.distance_to(_stick_rest_pos()) < _stick_zone_radius()):
		_stick_index = index
		_touch_map[index] = "stick"
		_stick_origin = pos
		_stick_basis = Vector2.ZERO
		stick_vec = Vector2.ZERO


func _handle_drag(index: int, pos: Vector2) -> void:
	if edit_mode:
		_do_drag(pos)
		return
	if index == _stick_index:
		var delta := pos - _stick_origin
		var radius := stick_radius() * 1.05
		if delta.length() > radius:
			delta = delta.normalized() * radius
			# Origin trails the finger so the stick keeps full range after a
			# long swipe instead of sticking at the rim.
			_stick_origin = pos - delta
		_last_stick_pos = pos
		stick_target = _response(delta / radius)
		return

	var what: String = _touch_map.get(index, "")
	if what == "" or what == "stick":
		return
	if what != "shoot":
		var center := _button_pos(what)
		if pos.distance_to(center) > _button_radius(what) * 1.55:
			_handle_touch_up(index)
			return
	# Sliding a finger from one button onto another hands the press over.
	for name in DEFS.keys():
		if name == what:
			continue
		if pos.distance_to(_button_pos(name)) <= _button_radius(name) * 0.9:
			_handle_touch_up(index)
			_touch_map[index] = name
			_hold_button(name, index)
			return


## Progressive, 360-degree response: a radial dead zone, then a curve so small
## tilts walk and full tilts sprint, without ever snapping to eight directions.
func _response(raw: Vector2) -> Vector2:
	var length := raw.length()
	if length < 0.0001:
		return Vector2.ZERO
	var dead: float = clampf(Settings.stick_dead_zone, 0.0, 0.6)
	var norm: float = clampf((length - dead) / maxf(0.0001, 1.0 - dead), 0.0, 1.0)
	if norm <= 0.0:
		return Vector2.ZERO
	var shaped: float = pow(norm, clampf(Settings.stick_curve, 0.4, 3.0))
	return (raw / length) * shaped * clampf(Settings.stick_sensitivity, 0.4, 2.0)


## Instant while the finger moves, eased back to centre on release, so the player
## does not stop dead the instant the thumb lifts.
func _update_stick(delta: float) -> void:
	if _stick_index >= 0:
		stick_vec = stick_target
	else:
		stick_vec = stick_vec.move_toward(Vector2.ZERO, delta * 9.0)


func _handle_touch_up(index: int) -> void:
	if edit_mode:
		_end_drag()
		return
	var what: String = _touch_map.get(index, "")
	_touch_map.erase(index)
	if what == "":
		return
	if what == "stick":
		if index == _stick_index:
			_stick_index = -1
			_stick_origin = Vector2.ZERO
			stick_target = Vector2.ZERO
		return
	if what == "shoot" and index == _charging_touch:
		_charging = false
		_charging_touch = -1
		var c := _charge
		_charge = 0.0
		shoot_released.emit(c)
	var arr: Array = _holds.get(what, [])
	arr.erase(index)
	_holds[what] = arr
	if arr.is_empty():
		_release_button(what)


func _hold_button(name: String, index: int) -> void:
	var arr: Array = _holds.get(name, [])
	if arr.is_empty():
		_press_button(name, index)
	arr.append(index)
	_holds[name] = arr


func _press_button(name: String, index: int) -> void:
	_press[name] = 1.0
	Sfx.buzz(9)
	match name:
		"pass":
			pass_pressed.emit()
		"shoot":
			_charging = true
			_charge = 0.0
			_charging_touch = index
			shoot_started.emit()
		"sprint":
			sprint_changed.emit(true)
		"tackle":
			tackle_pressed.emit()
		"switch":
			switch_pressed.emit()


func _release_button(name: String) -> void:
	if name == "sprint":
		sprint_changed.emit(false)


func _begin_drag(pos: Vector2) -> void:
	var best := ""
	var best_d := 9999.0
	for name in DEFS.keys():
		var d := pos.distance_to(_button_pos(name))
		if d < _button_radius(name) * 1.5 and d < best_d:
			best_d = d
			best = name
	var sd := pos.distance_to(_stick_rest_pos())
	if sd < stick_radius() * 1.8 and sd < best_d:
		best = "stick"
	_drag_item = best


func _do_drag(pos: Vector2) -> void:
	if _drag_item == "":
		return
	var rel := Vector2(clampf(pos.x / size.x, 0.06, 0.94), clampf(pos.y / size.y, 0.12, 0.94))
	if Settings.left_handed:
		rel.x = 1.0 - rel.x
	Settings.layout[_drag_item] = rel
	Settings.save_settings()
	queue_redraw()


func _end_drag() -> void:
	if _drag_item != "":
		_drag_item = ""
		Sfx.play("ui", -16.0, 1.1)
		layout_changed.emit()


func _draw() -> void:
	var m := min_side()
	var base_font := maxi(12, int(m * 0.0185))
	var stick_r := stick_radius()

	var stick_center := _stick_origin if _stick_index >= 0 else _stick_rest_pos()
	var stick_alpha: float = Settings.button_opacity * (0.55 if _stick_index < 0 else 0.85)
	draw_circle(stick_center, stick_r, Color(0.02, 0.06, 0.07, stick_alpha * 0.75))
	draw_arc(stick_center, stick_r, 0, TAU, 48, Color(0.55, 0.95, 0.85, stick_alpha * 0.5), 2.0, true)
	for i in 4:
		var a := TAU * i / 4.0
		var p1 := stick_center + Vector2(cos(a), sin(a)) * (stick_r * 0.72)
		var p2 := stick_center + Vector2(cos(a), sin(a)) * (stick_r * 0.9)
		draw_line(p1, p2, Color(1, 1, 1, stick_alpha * 0.35), 1.5, true)

	var knob := stick_center + stick_vec * stick_r * 0.62
	draw_circle(knob, stick_r * 0.42, Color(0.10, 0.92, 0.72, stick_alpha * 0.9))
	draw_circle(knob, stick_r * 0.42, Color(1, 1, 1, stick_alpha * 0.15))
	draw_arc(knob, stick_r * 0.42, 0, TAU, 32, Color(1, 1, 1, stick_alpha * 0.5), 1.5, true)

	for name in DEFS.keys():
		var def: Dictionary = DEFS[name]
		var r := _button_radius(name)
		var center := _button_pos(name)
		var pressed: float = _press.get(name, 0.0)
		var held: bool = _holds.has(name) and not (_holds[name] as Array).is_empty()
		var col: Color = def.color
		var alpha: float = Settings.button_opacity
		var scale_f: float = 1.0 - pressed * 0.09
		var rr := r * scale_f

		draw_circle(center + Vector2(0, 3), rr, Color(0, 0, 0, 0.35 * alpha))
		draw_circle(center, rr, Color(col.r * 0.15, col.g * 0.2, col.b * 0.2, 0.72 * alpha))
		draw_circle(center, rr * (0.86 + pressed * 0.1), Color(col.r, col.g, col.b, 0.18 + pressed * 0.35) * Color(1, 1, 1, alpha))
		draw_arc(center, rr, 0, TAU, 40, Color(col.r, col.g, col.b, 0.85 * alpha), 2.5 + pressed * 2.0, true)
		if held:
			draw_arc(center, rr - 1.5, 0, TAU, 40, Color(1, 1, 1, 0.55 * alpha), 2.0, true)

		if name == "shoot" and _charging:
			var arc_from := -PI * 0.5
			draw_arc(center, rr + 5.0, arc_from, arc_from + TAU * _charge, 48, Color(1.0, 0.75, 0.3, 0.95), 5.0, true)

		var fs := base_font if name != "shoot" else base_font + 1
		var text: String = def.label
		var text_w := rr * 2.3
		var text_pos := Vector2(center.x - text_w * 0.5, center.y + fs * 0.36)
		if edit_mode:
			draw_arc(center, rr + 6.0, 0, TAU, 32, Color(1, 1, 1, 0.5), 1.5, true)
		draw_string(_font, text_pos, text, HORIZONTAL_ALIGNMENT_CENTER, text_w, fs, Color(1, 1, 1, 0.95))
