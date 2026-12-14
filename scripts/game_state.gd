extends Node

const HEROES := [
	["2B PENCIL", 100, 8.2, "Sketch Dash", 4.0, "Dash, dodge for 0.35s and load 6 rounds."],
	["ERASER", 135, 7.2, "Erase Guard", 7.0, "Block shots for 2.5s and reflect 50%."],
]
const GUNS := [
	["pencil", 22.0, 2.0, 6.5, 24, 120, 180, 1.05],
	["stapler", 11.0, 1.5, 1.3, 6, 36, 60, 1.35]
]
enum { LEAD, DOUBLE, FAST, MEDIC, MAGNET, QUICK }
const STICKERS := [
	["BOLD LEAD", "+25% damage\nwith every weapon"],
	["TWIN ROW", "Stapler gains 3 slots\nand 2 extra pellets"],
	["FAST FEET", "+18% speed\n−25% skill cooldown"],
	["FIRST AID", "+30 max HP\nand full health"],
	["MAGNET", "Double pickup range\n+5 HP per kill"],
	["QUICK HANDS", "+35% reload speed\n+15% fire rate"]
]
const WAVES := [[[5,0,0,0],[5,2,1,0],[6,3,2,0]],[[6,2,2,0],[6,4,2,0],[0,0,0,1]]]
var hero := 0
var sticker := -1
var level := 0
var wave := 0
var hp := 100.0
var ammo: Array[int] = [24,6]
var stock: Array[int] = [120,36]
var elapsed := 0.0
var score := 0
var kills := 0
var crits := 0
var chain := 0
var streak_time := 0.0
var sensitivity := 0.0025
var volume := 0.65
var checkpoint: Dictionary

func max_hp() -> float:
	return HEROES[hero][1] + (30 if sticker == MEDIC else 0)

func capacity(slot: int) -> int:
	return GUNS[slot][4] + (3 if slot == 1 and sticker == DOUBLE else 0)

func begin(choice: int) -> void:
	hero = choice
	sticker = -1
	level = 0
	hp = max_hp()
	ammo.assign([24,6])
	stock.assign([120,36])
	elapsed = 0
	score = 0
	kills = 0
	crits = 0
	save_start()

func save_start() -> void:
	checkpoint = { "hp":hp, "ammo":ammo.duplicate(), "stock":stock.duplicate(),
		"elapsed":elapsed, "score":score, "kills":kills, "crits":crits }

func restore() -> void:
	wave = 0
	chain = 0
	streak_time = 0
	for key: String in checkpoint:
		var value: Variant = checkpoint[key]
		set(key, value.duplicate() if value is Array else value)

func promote(choice: int) -> void:
	sticker = choice
	level = 1
	if choice == MEDIC:
		hp = max_hp()
	save_start()

func record_kill() -> void:
	kills += 1
	chain = chain + 1 if streak_time > 0 else 1
	streak_time = 2.3
	score += 100 * mini(5, chain)
	if sticker == MAGNET:
		hp = minf(max_hp(), hp + 5)
