extends Node
## Menu and settings preview with the weather controls.

func _ready() -> void:
	var menu := MainMenu.new()
	add_child(menu)
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png("res://shots/47_menu_weather.png")
	menu.open_settings()
	await get_tree().create_timer(0.5).timeout
	var panel: Control = menu._panels["settings"]
	var scrolls := panel.find_children("*", "ScrollContainer", true, false)
	if not scrolls.is_empty():
		scrolls[0].scroll_vertical = 100000
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("res://shots/48_settings_weather.png")
	print("MENU WEATHER VIEW DONE")
	get_tree().quit()
