extends Node

var main


func _ready() -> void:
	main = load("res://main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	var menu = main.menu
	print("menu anchors L,T,R,B=", menu.anchor_left, ",", menu.anchor_top, ",", menu.anchor_right, ",", menu.anchor_bottom,
		" offsets=", menu.offset_left, ",", menu.offset_top, ",", menu.offset_right, ",", menu.offset_bottom,
		" size=", menu.size, " minsize=", menu.custom_minimum_size)
	print("ui_root size=", main.ui_root.size, " anchors=", main.ui_root.anchor_right, " offs=", main.ui_root.offset_right)
	var title_btn = menu._content.get_child(5)
	print("btn text=", title_btn.text, " rect=", title_btn.get_global_rect(), " visible=", title_btn.is_visible_in_tree())
	menu.size = Vector2(1280, 720)
	await get_tree().process_frame
	print("menu after size set=", menu.size)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("res://shots/debug2.png"))
	print("pixel(20,20)=", img.get_pixel(20, 20), " (300,300)=", img.get_pixel(300, 300), " (300,100)=", img.get_pixel(300, 100))
	get_tree().quit()
