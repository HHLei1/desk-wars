extends Node

const HEROES := [
	["2B 铅笔", 100, 8.2, "草稿急冲", 4.0, "高速冲刺，无敌 0.35 秒，立即装填 6 发"],
	["软胶橡皮", 135, 7.2, "擦除护盾", 7.0, "格挡 2.5 秒，反弹 50% 伤害，结束时震退敌人"],
]
const GUNS := [
	["pencil", 22.0, 2.0, 6.5, 24, 120, 180, 1.05],
	["stapler", 11.0, 1.5, 1.3, 6, 36, 60, 1.35]
]
enum { LEAD, DOUBLE, FAST, MEDIC, MAGNET, QUICK }
const STICKERS := [
	["2B 加粗铅芯", "所有武器\n伤害提升 25%"],
	["双排订书钉", "订书机容量增加 3 发\n每次多打出 2 枚钉子"],
	["草稿飞毛腿", "移速提升 18%\n技能冷却缩短 25%"],
	["课间满分急救", "生命上限增加 30 点\n立即回满生命"],
	["强力磁铁贴纸", "拾取范围翻倍\n每次击杀回复 5 点生命"],
	["神速换弹手法", "换弹速度提升 35%\n射速提升 15%"]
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
	if sticker == MAGNET and hp>0:
		hp = minf(max_hp(), hp + 5)
