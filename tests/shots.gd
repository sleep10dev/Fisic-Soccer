extends Node

const OUT := "res://shots"

var main


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_window().size = Vector2i(1280, 720)
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await _wait(1.5)
	main.menu._show("menu")
	await _wait(0.4)
	await _shot("01_menu")
	main.menu._show("setup")
	await _wait(0.5)
	await _shot("02_setup")
	main.menu._show("settings")
	await _wait(0.5)
	await _shot("03_settings")
	main.menu._show("tutorial")
	await _wait(0.5)
	await _shot("04_tutorial")
	main._start_match({"team": 0, "opponent": 1, "minutes": 3, "difficulty": 1})
	await _wait(2.2)
	await _shot("05_match_kickoff")
	main.match_ref.autoplay = true
	await _wait(7.0)
	await _shot("06_action")
	var victim = main.match_ref.teams[1][4]
	victim.receive_push(Vector3(0.2, 0, 1.0), 8.0)
	await _wait(0.5)
	await _shot("07_ragdoll")
	main._pause()
	await _wait(0.6)
	await _shot("08_pause")
	main._resume()
	await _wait(5.0)
	await _shot("09_action2")
	main._on_finished({"score": [2, 1], "possession": [0.58, 0.42], "shots": [12, 9], "passes": [34, 27], "club_a": 0, "club_b": 1})
	await _wait(0.8)
	await _shot("10_results")
	print("SHOTS DONE")
	get_tree().quit()


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path(OUT + "/" + name + ".png"))
	print("shot ", name, " ", img.get_size())
