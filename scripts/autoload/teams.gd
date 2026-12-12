extends Node
## Club identities, kits and formation data. Purely original fictional clubs.

const TEAMS := [
	{
		"name": "Chape",
		"short": "CHA",
		"primary": Color(0.09, 0.85, 0.66),
		"secondary": Color(0.04, 0.12, 0.14),
		"trim": Color(0.98, 0.98, 0.92),
		"shorts": Color(0.05, 0.16, 0.18),
		"socks": Color(0.09, 0.85, 0.66),
		"skin": Color(0.55, 0.36, 0.24),
		"pattern": "sash",
	},
	{
		"name": "Pouso Alegre",
		"short": "POU",
		"primary": Color(0.96, 0.36, 0.22),
		"secondary": Color(0.99, 0.94, 0.86),
		"trim": Color(0.14, 0.07, 0.05),
		"shorts": Color(0.98, 0.96, 0.92),
		"socks": Color(0.96, 0.36, 0.22),
		"skin": Color(0.36, 0.22, 0.14),
		"pattern": "stripes",
	},
	{
		"name": "Novo Horizonte",
		"short": "NHO",
		"primary": Color(0.96, 0.82, 0.32),
		"secondary": Color(0.16, 0.18, 0.22),
		"trim": Color(0.1, 0.1, 0.12),
		"shorts": Color(0.16, 0.18, 0.22),
		"socks": Color(0.96, 0.82, 0.32),
		"skin": Color(0.68, 0.48, 0.33),
		"pattern": "stripes",
	},
	{
		"name": "Náutico Azul",
		"short": "NAU",
		"primary": Color(0.16, 0.44, 0.96),
		"secondary": Color(0.92, 0.98, 1.0),
		"trim": Color(0.98, 0.98, 1.0),
		"shorts": Color(0.94, 0.97, 1.0),
		"socks": Color(0.16, 0.44, 0.96),
		"skin": Color(0.28, 0.16, 0.1),
		"pattern": "sash",
	},
	{
		"name": "Mogiana FC",
		"short": "MOG",
		"primary": Color(0.55, 0.28, 0.92),
		"secondary": Color(0.08, 0.06, 0.14),
		"trim": Color(0.98, 0.86, 0.35),
		"shorts": Color(0.09, 0.07, 0.16),
		"socks": Color(0.55, 0.28, 0.92),
		"skin": Color(0.8, 0.62, 0.5),
		"pattern": "halves",
	},
	{
		"name": "Brazuca FC",
		"short": "BRA",
		"primary": Color(0.12, 0.55, 0.32),
		"secondary": Color(0.96, 0.97, 0.94),
		"trim": Color(0.98, 0.9, 0.4),
		"shorts": Color(0.96, 0.97, 0.94),
		"socks": Color(0.12, 0.55, 0.32),
		"skin": Color(0.45, 0.28, 0.18),
		"pattern": "stripes",
	},
]

## 1-2-1-1 base shape in metres: z is own half depth, x is width.
const FORMATION := [
	{"role": "GK", "pos": Vector2(0.0, -44.0)},
	{"role": "DEF", "pos": Vector2(-11.0, -28.0)},
	{"role": "DEF", "pos": Vector2(11.0, -28.0)},
	{"role": "MID", "pos": Vector2(0.0, -12.0)},
	{"role": "ATT", "pos": Vector2(0.0, 4.0)},
]


## Eight playable character rigs made from the mannequin pack. Every model is
## visual-only over the shared skeleton; clothing is retinted to the club kit
## at runtime so team identity is preserved. Stats are multipliers on top of
## the base player tuning, giving each character a distinct feel.
const CHARACTERS := [
	{"id": "01_esmeralda", "name": "Esmeralda", "trait": "Equilibrada", "scene": "res://assets/characters/01_esmeralda/character.glb", "speed": 1.00, "accel": 1.00, "power": 1.00, "stamina": 1.00, "strength": 1.00},
	{"id": "02_coral", "name": "Coral", "trait": "Finalizadora", "scene": "res://assets/characters/02_coral/character.glb", "speed": 0.99, "accel": 1.02, "power": 1.12, "stamina": 0.96, "strength": 1.00},
	{"id": "03_azul", "name": "Azul", "trait": "Velocista", "scene": "res://assets/characters/03_azul/character.glb", "speed": 1.07, "accel": 1.12, "power": 0.94, "stamina": 0.95, "strength": 0.92},
	{"id": "04_areia", "name": "Areia", "trait": "Forte", "scene": "res://assets/characters/04_areia/character.glb", "speed": 0.95, "accel": 0.94, "power": 1.06, "stamina": 1.04, "strength": 1.18},
	{"id": "05_violeta", "name": "Violeta", "trait": "Ágil", "scene": "res://assets/characters/05_violeta/character.glb", "speed": 1.04, "accel": 1.10, "power": 0.99, "stamina": 0.98, "strength": 0.95},
	{"id": "06_serra", "name": "Serra", "trait": "Resistente", "scene": "res://assets/characters/06_serra/character.glb", "speed": 0.99, "accel": 1.00, "power": 0.98, "stamina": 1.15, "strength": 1.06},
	{"id": "07_laranja", "name": "Laranja", "trait": "Goleira", "scene": "res://assets/characters/07_laranja/character.glb", "speed": 1.03, "accel": 1.06, "power": 1.00, "stamina": 1.02, "strength": 1.02},
	{"id": "08_neon", "name": "Neon", "trait": "Goleira ágil", "scene": "res://assets/characters/08_neon/character.glb", "speed": 1.05, "accel": 1.15, "power": 0.96, "stamina": 1.08, "strength": 0.95},
]


func character_for(club: int, player_index: int, role: String) -> Dictionary:
	if role == "GK":
		return CHARACTERS[6 + (clampi(club, 0, 5) % 2)]
	return CHARACTERS[(clampi(club, 0, 5) * 2 + player_index) % 6]


const DIFFICULTY_NAMES := ["Fácil", "Normal", "Difícil"]


func team(index: int) -> Dictionary:
	return TEAMS[clampi(index, 0, TEAMS.size() - 1)]


func opponent_of(index: int) -> int:
	return (index + 3) % TEAMS.size()


func kit_for(team_index: int, player_index: int) -> Dictionary:
	var base: Dictionary = team(team_index)
	var skin: Color = base.skin
	if player_index % 3 == 1:
		skin = skin.lightened(0.12)
	elif player_index % 3 == 2:
		skin = skin.darkened(0.12)
	return {
		"primary": base.primary,
		"secondary": base.secondary,
		"trim": base.trim,
		"shorts": base.shorts,
		"socks": base.socks,
		"skin": skin,
		"pattern": base.pattern,
		"number": player_index + 1,
	}
