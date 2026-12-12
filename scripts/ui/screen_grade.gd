class_name ScreenGrade
extends ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color = Color.WHITE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scripts/ui/screen_grade.gdshader")
	material = mat
	Settings.changed.connect(_refresh)
	_refresh()


func _refresh() -> void:
	visible = Settings.quality >= 1
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("vignette", 0.22 if Settings.quality == 1 else (0.32 if Settings.quality == 2 else 0.4))
		(material as ShaderMaterial).set_shader_parameter("grain", 0.0 if Settings.quality < 2 else 0.01)
