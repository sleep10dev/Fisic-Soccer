class_name MainMenu
extends Control
## Main menu, match setup, settings and tutorial screens.

signal start_game(config: Dictionary)
signal quit_game
signal edit_layout(enabled: bool)

var club_a: int = 0
var club_b: int = 2
var _panels := {}
var _content: VBoxContainer
var _menu_margin: MarginContainer
var _diff_chips: Array[Button] = []
var _dur_chips: Array[Button] = []
var _card_a_swatch: Panel
var _card_b_swatch: Panel
var _card_a_name: Label
var _card_b_name: Label
var _card_a_chars: Label
var _card_b_chars: Label
var _card_a_short: Label
var _card_b_short: Label
var _layout_note: Label
var _rules_note: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	club_a = clampi(Settings.team_id, 0, Teams.TEAMS.size() - 1)
	club_b = (club_a + 2) % Teams.TEAMS.size()
	_build_background()
	_build_menu()
	_build_setup()
	_build_settings()
	_build_tutorial()
	_show("menu")


func _build_background() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([
		Color(0.02, 0.05, 0.06, 0.9),
		Color(0.02, 0.05, 0.06, 0.5),
		Color(0.02, 0.05, 0.06, 0.02),
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 4
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(1, 0)
	var tr := TextureRect.new()
	tr.texture = tex
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)

	var bottom := ColorRect.new()
	bottom.color = Color(0.01, 0.03, 0.04, 0.55)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -64
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom)


func _build_menu() -> void:
	_menu_margin = MarginContainer.new()
	_menu_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_margin.add_theme_constant_override("margin_left", 64)
	_menu_margin.add_theme_constant_override("margin_top", 44)
	_menu_margin.add_theme_constant_override("margin_bottom", 36)
	_menu_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_menu_margin)

	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_margin.add_child(row)

	_content = VBoxContainer.new()
	_content.custom_minimum_size = Vector2(430, 0)
	_content.add_theme_constant_override("separation", 10)
	row.add_child(_content)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	_content.add_child(UIKit.make_label("FUTEBOL DE RUA · 3D · FÍSICA LIVRE", 15, UIKit.ACCENT))

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 12)
	_content.add_child(title_row)
	title_row.add_child(UIKit.make_label("FISIC", 92))
	var title_accent := UIKit.make_label("SOCCER", 54, UIKit.ACCENT_2)
	title_accent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(title_accent)

	var bar := ColorRect.new()
	bar.color = UIKit.ACCENT
	bar.custom_minimum_size = Vector2(96, 5)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_content.add_child(bar)

	var sub := UIKit.make_label("Partidas completas, controles touch e inteligência artificial offline.", 16, UIKit.MUTED)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.custom_minimum_size = Vector2(390, 0)
	_content.add_child(sub)

	_content.add_child(UIKit.spacer(24))

	var play := UIKit.make_button("JOGAR", "primary", 66)
	play.pressed.connect(_show.bind("setup"))
	_content.add_child(play)
	var tutorial := UIKit.make_button("COMO JOGAR", "ghost", 56)
	tutorial.pressed.connect(_show.bind("tutorial"))
	_content.add_child(tutorial)
	var settings := UIKit.make_button("AJUSTES", "ghost", 56)
	settings.pressed.connect(_show.bind("settings"))
	_content.add_child(settings)
	var quit := UIKit.make_button("SAIR", "ghost", 56)
	quit.pressed.connect(func() -> void: quit_game.emit())
	_content.add_child(quit)

	_content.add_child(UIKit.spacer(12))
	_content.add_child(UIKit.make_label("v1.0 · 100% OFFLINE · ANDROID", 12, Color(1, 1, 1, 0.32)))


func _panel_scrim(title: String) -> VBoxContainer:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.visible = false
	add_child(root)

	var scrim := ColorRect.new()
	scrim.color = Color(0.012, 0.035, 0.045, 0.88)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(scrim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	root.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 16)
	vb.add_child(head)
	var back := UIKit.make_button("<  VOLTAR", "ghost", 46)
	back.custom_minimum_size = Vector2(150, 46)
	back.add_theme_font_size_override("font_size", 16)
	back.pressed.connect(_show.bind("menu"))
	head.add_child(back)
	head.add_child(UIKit.make_label(title, 34))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	body.set_meta("panel_root", root)
	return body


func _build_setup() -> void:
	var body := _panel_scrim("MONTE O CLÁSSICO")
	_panels["setup"] = body.get_meta("panel_root")

	var teams_row := HBoxContainer.new()
	teams_row.add_theme_constant_override("separation", 18)
	teams_row.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(teams_row)
	teams_row.add_child(_team_card(true))
	teams_row.add_child(UIKit.make_label("VS", 30, UIKit.ACCENT_2))
	teams_row.add_child(_team_card(false))

	body.add_child(UIKit.spacer(4))
	body.add_child(UIKit.make_label("DIFICULDADE E ARBITRAGEM", 14, UIKit.MUTED))
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 10)
	body.add_child(diff_row)
	for i in 3:
		var chip := UIKit.make_chip(Teams.DIFFICULTY_NAMES[i], Settings.difficulty == i)
		chip.custom_minimum_size = Vector2(120, 46)
		chip.pressed.connect(_set_difficulty.bind(i))
		diff_row.add_child(chip)
		_diff_chips.append(chip)

	body.add_child(UIKit.spacer(2))
	_rules_note = UIKit.make_label(MatchRules.for_difficulty(Settings.difficulty).label(), 13, UIKit.ACCENT)
	body.add_child(_rules_note)

	body.add_child(UIKit.spacer(4))
	body.add_child(UIKit.make_label("DURAÇÃO DE CADA TEMPO", 14, UIKit.MUTED))
	var dur_row := HBoxContainer.new()
	dur_row.add_theme_constant_override("separation", 10)
	body.add_child(dur_row)
	for m in [2, 3, 5]:
		var chip := UIKit.make_chip("%d MIN" % m, Settings.match_minutes == m)
		chip.custom_minimum_size = Vector2(110, 46)
		chip.pressed.connect(_set_minutes.bind(m))
		dur_row.add_child(chip)
		_dur_chips.append(chip)

	body.add_child(UIKit.spacer(10))
	var start := UIKit.make_button("ENTRAR EM CAMPO", "primary", 68)
	start.custom_minimum_size = Vector2(430, 68)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(_start)
	body.add_child(start)


func _team_card(is_a: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(320, 230)
	card.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.PANEL_SOFT, 22, Color(1, 1, 1, 0.09)))
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventScreenTouch and event.pressed:
			_cycle_team(is_a))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)
	vb.add_child(UIKit.make_label("SEU TIME" if is_a else "ADVERSÁRIO", 12, UIKit.MUTED))

	var swatch := Panel.new()
	swatch.custom_minimum_size = Vector2(120, 54)
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(swatch)

	var short_lbl := UIKit.make_label("---", 44)
	vb.add_child(short_lbl)
	var name_lbl := UIKit.make_label("---", 21)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(name_lbl)
	var chars_lbl := UIKit.make_label("", 11, UIKit.MUTED)
	chars_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(chars_lbl)
	var hint := UIKit.make_label("TOQUE PARA TROCAR", 11, Color(1, 1, 1, 0.35))
	vb.add_child(hint)

	if is_a:
		_card_a_swatch = swatch
		_card_a_name = name_lbl
		_card_a_short = short_lbl
		_card_a_chars = chars_lbl
	else:
		_card_b_swatch = swatch
		_card_b_name = name_lbl
		_card_b_short = short_lbl
		_card_b_chars = chars_lbl
	return card


func _build_settings() -> void:
	var body := _panel_scrim("AJUSTES")
	_panels["settings"] = body.get_meta("panel_root")

	body.add_child(UIKit.make_label("CONTROLES", 15, UIKit.ACCENT))
	_slider_row(body, "Sensibilidade do analógico", 0.5, 1.8, 0.05, Settings.stick_sensitivity, _pct, func(v: float) -> void:
		Settings.stick_sensitivity = v
		Settings.save_settings())
	_slider_row(body, "Tamanho do analógico", 0.75, 1.5, 0.05, Settings.stick_size, _pct, func(v: float) -> void:
		Settings.stick_size = v
		Settings.changed.emit()
		Settings.save_settings())
	_slider_row(body, "Tamanho dos botões", 0.8, 1.35, 0.05, Settings.button_scale, _pct, func(v: float) -> void:
		Settings.button_scale = v
		Settings.changed.emit()
		Settings.save_settings())
	_slider_row(body, "Opacidade dos botões", 0.35, 1.0, 0.05, Settings.button_opacity, _pct, func(v: float) -> void:
		Settings.button_opacity = v
		Settings.changed.emit()
		Settings.save_settings())

	_toggle_row(body, "Vibração", Settings.vibration, func(on: bool) -> void:
		Settings.vibration = on
		Settings.save_settings())
	_toggle_row(body, "Controles canhotos", Settings.left_handed, func(on: bool) -> void:
		Settings.left_handed = on
		Settings.changed.emit()
		Settings.save_settings())

	var layout_btn := UIKit.make_button("EDITAR POSIÇÃO DOS CONTROLES", "ghost", 54)
	layout_btn.pressed.connect(func() -> void: edit_layout.emit(true))
	body.add_child(layout_btn)
	_layout_note = UIKit.make_label("Arraste os botões e o analógico direto na tela.", 13, UIKit.MUTED)
	body.add_child(_layout_note)

	var reset := UIKit.make_button("RESTAURAR LAYOUT PADRÃO", "ghost", 46)
	reset.add_theme_font_size_override("font_size", 14)
	reset.pressed.connect(func() -> void:
		Settings.reset_layout()
		Sfx.play("ui", -12.0, 0.9))
	body.add_child(reset)

	body.add_child(UIKit.spacer(8))
	body.add_child(UIKit.make_label("CÂMERA", 15, UIKit.ACCENT))
	_slider_row(body, "Distância da câmera", 0.8, 1.45, 0.05, Settings.cam_distance, _pct, func(v: float) -> void:
		Settings.cam_distance = v
		Settings.save_settings())
	_slider_row(body, "Altura da câmera", 0.8, 1.35, 0.05, Settings.cam_height, _pct, func(v: float) -> void:
		Settings.cam_height = v
		Settings.save_settings())

	body.add_child(UIKit.spacer(8))
	body.add_child(UIKit.make_label("ÁUDIO", 15, UIKit.ACCENT))
	_slider_row(body, "Volume dos efeitos", 0.0, 1.0, 0.05, Settings.sfx_volume, _pct, func(v: float) -> void:
		Settings.sfx_volume = v
		Settings.save_settings())
	_slider_row(body, "Torcida", 0.0, 1.0, 0.05, Settings.crowd_volume, _pct, func(v: float) -> void:
		Settings.crowd_volume = v
		Sfx.set_bus_levels()
		Settings.save_settings())

	body.add_child(UIKit.make_label("QUALIDADE GRÁFICA", 14, UIKit.MUTED))
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 10)
	body.add_child(qrow)
	var quality_chips: Array[Button] = []
	for i in 4:
		var chip := UIKit.make_chip(["BAIXO", "MÉDIO", "ALTO", "ULTRA"][i], Settings.quality == i)
		chip.custom_minimum_size = Vector2(96, 46)
		chip.pressed.connect(func() -> void:
			Settings.quality = i
			Settings.save_settings()
			Settings.changed.emit()
			for j in quality_chips.size():
				_style_chip(quality_chips[j], j == i))
		qrow.add_child(chip)
		quality_chips.append(chip)

	body.add_child(UIKit.spacer(8))
	body.add_child(UIKit.make_label("CLIMA", 15, UIKit.ACCENT))
	var note := UIKit.make_label("Probabilidades relativas: o sorteio normaliza os pesos e evita repetir o clima da partida anterior.", 13, UIKit.MUTED)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(note)
	var weather_names := ["Tempo firme", "Nublado", "Chuva", "Noite"]
	for i in 4:
		var idx := i
		var weight: int = int(Settings.weather_weights[idx]) if Settings.weather_weights.size() == 4 else 25
		_slider_row(body, weather_names[idx], 0.0, 100.0, 5.0, float(weight), func(v: float) -> String:
			return "%d" % int(v), func(v: float) -> void:
				if Settings.weather_weights.size() != 4:
					Settings.weather_weights = [35, 25, 20, 20]
				Settings.weather_weights[idx] = int(v)
				Settings.save_settings())
	_toggle_row(body, "Mudanças de clima na partida", Settings.weather_changes, func(v: bool) -> void:
		Settings.weather_changes = v
		Settings.save_settings())


func _build_tutorial() -> void:
	var body := _panel_scrim("COMO JOGAR")
	_panels["tutorial"] = body.get_meta("panel_root")

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 30)
	grid.add_theme_constant_override("v_separation", 14)
	body.add_child(grid)

	var items := [
		["ANALÓGICO", "Arraste no seu lado da tela para correr e girar. O analógico nasce onde o dedo encostar."],
		["PASSE", "Passa para o companheiro mais bem posicionado na direção do analógico."],
		["CHUTE", "Segure para carregar força. Solte para finalizar com mais potência e elevação."],
		["CORRIDA", "Segure para acelerar. A energia cai e a velocidade também: administre o pique."],
		["CARRINHO", "Deslize para roubar a bola. Se acertar o adversário, ele perde o equilíbrio."],
		["TROCAR", "Alterna o jogador controlado. A troca automática acontece quando a bola muda de lado."],
	]
	for item in items:
		var card := VBoxContainer.new()
		card.custom_minimum_size = Vector2(380, 0)
		card.add_child(UIKit.make_label(item[0], 17, UIKit.ACCENT))
		var d := UIKit.make_label(item[1], 14, UIKit.TEXT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(380, 0)
		card.add_child(d)
		grid.add_child(card)

	body.add_child(UIKit.spacer(8))
	body.add_child(UIKit.make_label("DICAS", 15, UIKit.ACCENT_2))
	var tips := [
		"A bola é física: ela não gruda no pé. Aproxime-se com o corpo para conduzir.",
		"Chutes fortes dão rebote nas traves — vale seguir o lance.",
		"Use o carrinho com timing: no chão você fica fora do lance por um instante.",
		"Tudo roda offline: IA, física, estádio e sons são gerados no próprio aparelho.",
	]
	for tip in tips:
		var l := UIKit.make_label("· " + tip, 14, UIKit.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(820, 0)
		body.add_child(l)


func _pct(v: float) -> String:
	return "%d%%" % int(round(v * 100.0))


func _slider_row(parent: VBoxContainer, title: String, min_v: float, max_v: float, step: float, value: float, fmt: Callable, cb: Callable) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	parent.add_child(row)
	var head := HBoxContainer.new()
	row.add_child(head)
	var label := UIKit.make_label(title, 15)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	var value_label := UIKit.make_label(fmt.call(value), 15, UIKit.ACCENT)
	head.add_child(value_label)
	var slider := UIKit.make_slider(value, min_v, max_v, step)
	row.add_child(slider)
	slider.value_changed.connect(func(v: float) -> void:
		value_label.text = fmt.call(v)
		cb.call(v))


func _toggle_row(parent: VBoxContainer, title: String, value: bool, cb: Callable) -> void:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var label := UIKit.make_label(title, 16)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var btn := UIKit.make_button("ATIVADO" if value else "DESATIVADO", "primary" if value else "ghost", 44)
	btn.custom_minimum_size = Vector2(150, 44)
	btn.add_theme_font_size_override("font_size", 14)
	row.add_child(btn)
	_style_toggle(btn, value)
	btn.pressed.connect(func() -> void:
		var new_state: bool = btn.text != "ATIVADO"
		_style_toggle(btn, new_state)
		cb.call(new_state))


func _style_toggle(btn: Button, on: bool) -> void:
	btn.text = "ATIVADO" if on else "DESATIVADO"
	var bg: Color = UIKit.ACCENT if on else Color(1, 1, 1, 0.04)
	var border: Color = UIKit.ACCENT if on else Color(1, 1, 1, 0.12)
	btn.add_theme_stylebox_override("normal", UIKit.button_style(bg, border))
	btn.add_theme_stylebox_override("hover", UIKit.button_style(bg.lightened(0.06), border))
	btn.add_theme_stylebox_override("pressed", UIKit.button_style(bg.darkened(0.1), border))
	btn.add_theme_color_override("font_color", UIKit.BG if on else UIKit.TEXT)
	btn.add_theme_color_override("font_pressed_color", UIKit.BG if on else UIKit.TEXT)


func _cycle_team(is_a: bool) -> void:
	if is_a:
		club_a = (club_a + 1) % Teams.TEAMS.size()
		if club_a == club_b:
			club_a = (club_a + 1) % Teams.TEAMS.size()
	else:
		club_b = (club_b + 1) % Teams.TEAMS.size()
		if club_b == club_a:
			club_b = (club_b + 1) % Teams.TEAMS.size()
	Sfx.play("ui", -14.0, 1.15)
	_refresh_cards()
	Settings.team_id = club_a
	Settings.save_settings()


func _refresh_cards() -> void:
	_apply_card(_card_a_swatch, _card_a_name, _card_a_short, _card_a_chars, club_a)
	_apply_card(_card_b_swatch, _card_b_name, _card_b_short, _card_b_chars, club_b)


func _apply_card(swatch: Panel, name_label: Label, short_label: Label, chars_label: Label, club: int) -> void:
	if swatch == null:
		return
	for child in swatch.get_children():
		child.queue_free()
	var t: Dictionary = Teams.team(club)
	swatch.add_theme_stylebox_override("panel", UIKit.panel_style(t.primary, 14, t.secondary))
	var stripe := Panel.new()
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stripe.add_theme_stylebox_override("panel", UIKit.panel_style(t.secondary, 8, t.trim))
	stripe.position = Vector2(74, 0)
	stripe.size = Vector2(46, 54)
	swatch.add_child(stripe)
	name_label.text = t.name
	short_label.text = t.short
	if chars_label != null:
		var roster: Array[String] = []
		for i in Teams.FORMATION.size():
			var role: String = Teams.FORMATION[i].role
			roster.append(str(Teams.character_for(club, i, role).name))
		chars_label.text = "ELENCO: " + " · ".join(roster)
	short_label.add_theme_color_override("font_color", t.primary.lightened(0.35))


func _set_difficulty(value: int) -> void:
	Settings.difficulty = value
	Settings.save_settings()
	for i in _diff_chips.size():
		_style_chip(_diff_chips[i], i == value)
	if _rules_note != null and is_instance_valid(_rules_note):
		_rules_note.text = MatchRules.for_difficulty(value).label()


func _set_minutes(value: int) -> void:
	Settings.match_minutes = value
	Settings.save_settings()
	var vals := [2, 3, 5]
	for i in _dur_chips.size():
		_style_chip(_dur_chips[i], vals[i] == value)


func _style_chip(chip: Button, selected: bool) -> void:
	var bg: Color = UIKit.ACCENT if selected else Color(1, 1, 1, 0.04)
	var border: Color = UIKit.ACCENT if selected else Color(1, 1, 1, 0.12)
	chip.add_theme_stylebox_override("normal", UIKit.button_style(bg, border))
	chip.add_theme_stylebox_override("hover", UIKit.button_style(bg.lightened(0.06), border))
	chip.add_theme_stylebox_override("pressed", UIKit.button_style(bg.darkened(0.1), border))
	chip.add_theme_color_override("font_color", UIKit.BG if selected else UIKit.TEXT)
	chip.add_theme_color_override("font_pressed_color", UIKit.BG if selected else UIKit.TEXT)


func _start() -> void:
	Settings.team_id = club_a
	Settings.save_settings()
	start_game.emit({
		"team": club_a,
		"opponent": club_b,
		"difficulty": Settings.difficulty,
		"minutes": Settings.match_minutes,
	})


func _show(panel: String) -> void:
	for key in _panels.keys():
		var root: Control = _panels[key]
		if root != null and is_instance_valid(root):
			root.visible = key == panel
	_menu_margin.visible = panel == "menu"
	if panel == "setup":
		_refresh_cards()
		for i in _diff_chips.size():
			_style_chip(_diff_chips[i], i == Settings.difficulty)
		var vals := [2, 3, 5]
		for i in _dur_chips.size():
			_style_chip(_dur_chips[i], vals[i] == Settings.match_minutes)


func open_settings() -> void:
	_show("settings")
