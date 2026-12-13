class_name AnimPack
extends RefCounted
## Loads the retargeted animation clips (baked from the external mocap packs)
## into a character's AnimationPlayer as an extra library named "pack".

const DIR := "res://assets/animations/"
const LIB := "pack"
const CLIPS := [
	"idle_loose", "walk2", "run2", "sprint", "backpedal", "dribble",
	"jump_off", "jump_air", "jump_land", "stumble", "getup", "fall_back",
	"keeper_ready", "kick", "header", "dive",
]


static func attach(ap: AnimationPlayer) -> bool:
	if ap == null:
		return false
	if ap.has_animation_library(LIB):
		return true
	var lib := AnimationLibrary.new()
	for clip in CLIPS:
		var path := DIR + str(clip) + ".res"
		if not ResourceLoader.exists(path):
			continue
		var anim := load(path) as Animation
		if anim != null:
			lib.add_animation(clip, anim)
	if lib.get_animation_list().is_empty():
		return false
	ap.add_animation_library(LIB, lib)
	return true


static func clip(ap: AnimationPlayer, name: String, fallback: String) -> String:
	if ap != null:
		var full := LIB + "/" + name
		if ap.has_animation(full):
			return full
	return fallback
