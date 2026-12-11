class_name PauseOverlay
extends Control
## Mid-match pause card.

signal resume
signal restart
signal quit

var _built := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_build()


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.color = Color(0.01, 0.03, 0.04, 0.72)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIKit.panel_style(UIKit.PANEL, 26, Color(1, 1, 1, 0.09)))
	panel.custom_minimum_size = Vector2(420, 0)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var title := UIKit.make_label("PAUSA", 36, UIKit.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub := UIKit.make_label("Respire. O jogo espera.", 13, UIKit.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	vb.add_child(UIKit.spacer(10))

	var resume_btn := UIKit.make_button("CONTINUAR", "primary", 60)
	resume_btn.pressed.connect(func() -> void: resume.emit())
	vb.add_child(resume_btn)
	var restart_btn := UIKit.make_button("REINICIAR PARTIDA", "ghost", 52)
	restart_btn.pressed.connect(func() -> void: restart.emit())
	vb.add_child(restart_btn)
	var quit_btn := UIKit.make_button("SAIR PARA O MENU", "ghost", 52)
	quit_btn.pressed.connect(func() -> void: quit.emit())
	vb.add_child(quit_btn)
