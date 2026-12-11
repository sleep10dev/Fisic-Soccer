extends Node
## Club identities, kits and formation data. Purely original fictional clubs.

const TEAMS := [
	{
		"name": "Vila Rebola",
		"short": "VIL",
		"primary": Color(0.09, 0.85, 0.66),
		"secondary": Color(0.04, 0.12, 0.14),
		"trim": Color(0.98, 0.98, 0.92),
		"shorts": Color(0.05, 0.16, 0.18),
		"socks": Color(0.09, 0.85, 0.66),
		"skin": Color(0.55, 0.36, 0.24),
		"pattern": "sash",
	},
	{
		"name": "Fúria Coral",
		"short": "COR",
		"primary": Color(0.96, 0.36, 0.22),
		"secondary": Color(0.99, 0.94, 0.86),
		"trim": Color(0.14, 0.07, 0.05),
		"shorts": Color(0.98, 0.96, 0.92),
		"socks": Color(0.96, 0.36, 0.22),
		"skin": Color(0.36, 0.22, 0.14),
		"pattern": "stripes",
	},
	{
		"name": "Atlético Areia",
		"short": "ARE",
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
		"name": "União Roxa",
		"short": "ROX",
		"primary": Color(0.55, 0.28, 0.92),
		"secondary": Color(0.08, 0.06, 0.14),
		"trim": Color(0.98, 0.86, 0.35),
		"shorts": Color(0.09, 0.07, 0.16),
		"socks": Color(0.55, 0.28, 0.92),
		"skin": Color(0.8, 0.62, 0.5),
		"pattern": "halves",
	},
	{
		"name": "Grêmio Serra",
		"short": "SER",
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
