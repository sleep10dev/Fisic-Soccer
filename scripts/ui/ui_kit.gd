class_name UIKit
extends RefCounted
## Shared visual language: dark glass panels, mint accent, chunky mobile buttons.

const BG := Color(0.027, 0.063, 0.078)
const PANEL := Color(0.043, 0.102, 0.113)
const PANEL_SOFT := Color(0.06, 0.13, 0.145)
const ACCENT := Color(0.094, 0.878, 0.658)
const ACCENT_2 := Color(1.0, 0.541, 0.239)
const TEXT := Color(0.93, 0.97, 0.96)
const MUTED := Color(0.56, 0.66, 0.65)
const DANGER := Color(0.95, 0.33, 0.28)

static var _font: FontVariation


static func font() -> Font:
	if _font == null:
		var base := SystemFont.new()
		base.font_names = PackedStringArray(["Roboto", "Noto Sans", "Segoe UI", "Arial", "DejaVu Sans"])
		base.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		base.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
		var v := FontVariation.new()
		v.base_font = base
		v.variation_embolden = 0.55
		_font = v
	return _font


static func theme() -> Theme:
	var th := Theme.new()
	var f := font()
	th.default_font = f
	th.default_font_size = 21
	th.set_font("font", "Label", f)
	th.set_font("font", "Button", f)
	th.set_font("font", "CheckButton", f)
	th.set_color("font_color", "Label", TEXT)
	th.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.45))
	th.set_constant("shadow_offset_x", "Label", 1)
	th.set_constant("shadow_offset_y", "Label", 2)
	th.set_stylebox("panel", "PanelContainer", panel_style(PANEL, 20))
	th.set_stylebox("panel", "Panel", panel_style(PANEL, 20))
	return th


static func panel_style(color: Color = PANEL, radius: int = 20, border: Color = Color(1, 1, 1, 0.06)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.border_color = border
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb


static func make_label(text: String, size: int = 20, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func make_button(text: String, kind: String = "normal", height: float = 58.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font())
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", TEXT)
	b.add_theme_color_override("font_pressed_color", TEXT)

	var base: Color = PANEL_SOFT
	var font_col := TEXT
	var border := Color(1, 1, 1, 0.10)
	if kind == "primary":
		base = ACCENT
		font_col = BG
		border = ACCENT.lightened(0.2)
	elif kind == "orange":
		base = ACCENT_2
		font_col = BG
		border = ACCENT_2.lightened(0.2)
	elif kind == "ghost":
		base = Color(1, 1, 1, 0.04)
		border = Color(1, 1, 1, 0.12)
	elif kind == "danger":
		base = Color(0.45, 0.12, 0.12)
		border = DANGER

	b.add_theme_color_override("font_color", font_col)
	b.add_theme_color_override("font_hover_color", font_col)
	b.add_theme_color_override("font_pressed_color", font_col)
	b.add_theme_stylebox_override("normal", button_style(base, border))
	b.add_theme_stylebox_override("hover", button_style(base.lightened(0.08), border))
	b.add_theme_stylebox_override("pressed", button_style(base.darkened(0.12), border))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", button_style(Color(0.1, 0.12, 0.13), Color(1, 1, 1, 0.05)))
	b.pressed.connect(func() -> void: Sfx.play("ui", -18.0, 1.0))
	return b


static func button_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 16
	sb.corner_radius_top_right = 16
	sb.corner_radius_bottom_left = 16
	sb.corner_radius_bottom_right = 16
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_size = 6
	return sb


static func make_slider(value: float, min_v: float, max_v: float, step: float = 0.01) -> HSlider:
	var s := HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.value = value
	s.custom_minimum_size = Vector2(0, 44)
	s.focus_mode = Control.FOCUS_NONE

	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.10)
	track.corner_radius_top_left = 6
	track.corner_radius_top_right = 6
	track.corner_radius_bottom_left = 6
	track.corner_radius_bottom_right = 6
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	var fill := StyleBoxFlat.new()
	fill.bg_color = ACCENT
	fill.corner_radius_top_left = 6
	fill.corner_radius_top_right = 6
	fill.corner_radius_bottom_left = 6
	fill.corner_radius_bottom_right = 6
	fill.content_margin_top = 6
	fill.content_margin_bottom = 6
	s.add_theme_stylebox_override("slider", track)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	return s


static func make_chip(text: String, selected: bool) -> Button:
	var b := make_button(text, "primary" if selected else "ghost", 48.0)
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(96, 48)
	if selected:
		b.add_theme_stylebox_override("normal", button_style(ACCENT, ACCENT))
	return b


static func header(text: String, size: int = 40) -> Label:
	var l := make_label(text, size)
	l.add_theme_color_override("font_color", TEXT)
	return l


static func spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
