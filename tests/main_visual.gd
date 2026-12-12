extends Node

func _ready() -> void:
	Settings.quality = 3
	var main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.5).timeout
	get_viewport().get_texture().get_image().save_png("res://shots/63_main_menu.png")
	main._start_match({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await get_tree().create_timer(2.5).timeout
	get_viewport().get_texture().get_image().save_png("res://shots/64_main_match.png")
	print("MAIN VISUAL DONE")
	get_tree().quit()
