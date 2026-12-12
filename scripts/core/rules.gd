class_name MatchRules
extends RefCounted
## Central rulebook. Every referee decision in the match asks this object,
## so a disabled rule can never stop the game by accident.

const EASY := 0
const NORMAL := 1
const HARD := 2

# Difficulty table: Fácil sem juiz, Médio faltas + escanteios, Difícil tudo.
const TABLE := [
	{"referee": false, "fouls": false, "penalties": false, "corners": false, "throw_ins": false},
	{"referee": true, "fouls": true, "penalties": false, "corners": true, "throw_ins": false},
	{"referee": true, "fouls": true, "penalties": true, "corners": true, "throw_ins": true},
]

var difficulty: int = NORMAL
var referee := true
var fouls := true
var penalties := false
var corners := true
var throw_ins := false
# Contact speed (m/s) that the referee treats as a foul. Harder difficulties
# whistle earlier so reckless charges are punished more often.
var contact_threshold := 10.6
var slide_is_foul := true


func apply_difficulty(value: int) -> void:
	difficulty = clampi(value, EASY, HARD)
	var row: Dictionary = TABLE[difficulty]
	referee = row.referee
	fouls = row.fouls
	penalties = row.penalties
	corners = row.corners
	throw_ins = row.throw_ins
	contact_threshold = [99.0, 10.6, 9.2][difficulty]
	slide_is_foul = fouls


static func for_difficulty(value: int) -> MatchRules:
	var r := MatchRules.new()
	r.apply_difficulty(value)
	return r


func enabled(event: String) -> bool:
	match event:
		"fouls":
			return fouls
		"penalties":
			return penalties
		"corners":
			return corners
		"throw_ins":
			return throw_ins
		"referee":
			return referee
	return false


func label() -> String:
	return ["FÁCIL — SEM ARBITRAGEM", "MÉDIO — FALTAS E ESCANTEIOS", "DIFÍCIL — ARBITRAGEM COMPLETA"][difficulty]
