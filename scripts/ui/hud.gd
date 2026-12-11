class_name HUD
extends Control
## In-match scoreboard, clock, stamina, possession and event toasts.

signal pause_pressed

var match_ref: Match
var club_a := 0
var club_b := 1
var _score_label: Label
var _clock_label: Label
var _short_a: Label
var _short_b: Label
var _half_label: Label
var _toast: Label
var _toast_t := 0.0
var _toast_total := 1.0
var _poss := [0.5, 0.5]
var _stamina := 100.0
var _font: Font
var _panel_style: StyleBoxFlat


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = UIKit.font()
	_panel_style = UIKit.panel_style(Color(0.02, 0.05, 0.06, 0.78), 18)
	_build()


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	center.offset_top = 10
	center.offset_bottom = 108
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	panel.add_child(vb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)

	_short_a = UIKit.make_label("---", 24)
	hb.add_child(_short_a)
	_score_label = UIKit.make_label("0 - 0", 36)
	_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score_label.custom_minimum_size = Vector2(110, 0)
	hb.add_child(_score_label)
	_short_b = UIKit.make_label("---", 24)
	hb.add_child(_short_b)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 10)
	vb.add_child(bottom)
	_half_label = UIKit.make_label("1º TEMPO", 14, UIKit.MUTED)
	bottom.add_child(_half_label)
	_clock_label = UIKit.make_label("00:00", 18, UIKit.TEXT)
	bottom.add_child(_clock_label)

	var pause := Button.new()
	pause.text = "II"
	pause.focus_mode = Control.FOCUS_NONE
	pause.custom_minimum_size = Vector2(56, 56)
	pause.position = Vector2(18, 16)
	var sb := UIKit.button_style(Color(0.02, 0.05, 0.06, 0.7), Color(1, 1, 1, 0.18))
	sb.corner_radius_top_left = 28
	sb.corner_radius_top_right = 28
	sb.corner_radius_bottom_left = 28
	sb.corner_radius_bottom_right = 28
	pause.add_theme_stylebox_override("normal", sb)
	pause.add_theme_stylebox_override("hover", sb)
	pause.add_theme_stylebox_override("pressed", sb)
	pause.add_theme_font_override("font", _font)
	pause.add_theme_font_size_override("font_size", 22)
	pause.pressed.connect(func() -> void:
		Sfx.play("ui", -12.0, 0.9)
		pause_pressed.emit())
	add_child(pause)

	_toast = UIKit.make_label("", 60)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.offset_top = 150
	_toast.offset_bottom = 260
	_toast.offset_left = -400
	_toast.offset_right = 400
	_toast.modulate.a = 0.0
	add_child(_toast)


func bind(m: Match, p_club_a: int, p_club_b: int) -> void:
	match_ref = m
	club_a = p_club_a
	club_b = p_club_b
	var ta: Dictionary = Teams.team(club_a)
	var tb: Dictionary = Teams.team(club_b)
	_short_a.text = ta.short
	_short_a.add_theme_color_override("font_color", ta.primary.lightened(0.25))
	_short_b.text = tb.short
	_short_b.add_theme_color_override("font_color", tb.primary.lightened(0.25))
	m.toast.connect(show_toast)


func show_toast(text: String, big: bool) -> void:
	_toast.text = text
	_toast.add_theme_font_size_override("font_size", 84 if big else 54)
	_toast.add_theme_color_override("font_color", UIKit.ACCENT_2 if big else UIKit.TEXT)
	_toast_total = 2.2 if big else 1.5
	_toast_t = _toast_total
	_toast.modulate.a = 1.0
	_toast.scale = Vector2(1.35, 1.35)
	_toast.pivot_offset = Vector2(400, 40)
	var tw := create_tween()
	tw.tween_property(_toast, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if match_ref == null:
		return
	_score_label.text = "%d - %d" % [match_ref.score[0], match_ref.score[1]]
	_clock_label.text = match_ref.clock_text()
	_half_label.text = "1º TEMPO" if match_ref.half == 1 else "2º TEMPO"
	if match_ref.finished:
		_half_label.text = "FIM"
	if match_ref.controlled != null:
		_stamina = lerpf(_stamina, match_ref.controlled.stamina, delta * 8.0)
	var total: float = match_ref.stats.possession[0] + match_ref.stats.possession[1]
	if total > 0.1:
		_poss[0] = match_ref.stats.possession[0] / total
		_poss[1] = 1.0 - _poss[0]
	if _toast_t > 0.0:
		_toast_t -= delta
		var k: float = clampf(_toast_t / 0.35, 0.0, 1.0)
		_toast.modulate.a = k
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var bar_w := 210.0
	var bar_x := 26.0
	var bar_y := h - 34.0
	draw_rect(Rect2(bar_x, bar_y, bar_w, 10), Color(0, 0, 0, 0.45), true)
	draw_rect(Rect2(bar_x, bar_y, bar_w * clampf(_stamina / 100.0, 0.0, 1.0), 10), Color(0.09, 0.88, 0.66, 0.9), true)
	draw_string(_font, Vector2(bar_x, bar_y - 6), "ENERGIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 1, 1, 0.55))

	var pw := 190.0
	var px := w * 0.5 - pw * 0.5
	var py := 106.0
	draw_rect(Rect2(px, py, pw, 5), Color(0, 0, 0, 0.4), true)
	var ca: Color = Teams.team(club_a).primary
	var cb: Color = Teams.team(club_b).primary
	draw_rect(Rect2(px, py, pw * _poss[0], 5), ca, true)
	draw_rect(Rect2(px + pw * _poss[0], py, pw * _poss[1], 5), cb, true)
