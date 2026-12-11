extends RefCounted

const ORIGINALS := {
	"forge":{"name":"离火真经","tags":["火"],"base":17,"perk":"","note":"纯修 · 专精火系"},
	"sword":{"name":"白锋剑录","tags":["金"],"base":17,"perk":"","note":"纯修 · 专精金系"},
	"gale":{"name":"行雷篇","tags":["风","雷"],"base":11,"perk":"","note":"兼修 · 两系共享亲和"},
	"well":{"name":"青泉吐纳诀","tags":["木","水"],"base":6,"perk":"regen","note":"吐纳 · 每秒额外回 0.4 法力"},
	"mountain":{"name":"山海藏元录","tags":["土","空间"],"base":6,"perk":"reserve","note":"藏元 · 法力上限 +12"},
	"dusk":{"name":"昼夜观想经","tags":["明","暗","时间"],"base":9,"perk":"","note":"兼修 · 三系共享亲和"},
	"pulse":{"name":"赤脉心经","tags":["血","火"],"base":6,"perk":"vital","note":"养血 · 每次击败目标回复 2 生命"}
}
const STEP := 100
const MAX_XP := 1111111100
const GATES := [3,6,9]
const POINTS_PER_RANK := 5
const EMPTY_STATS := [0,0,0,0,0]
const COSTS := [8,36,90]
const TRAIT_CHOICES := [
	["breath","vessel","frame"],["stride","tempo","leech"],["focus","wellspring","hunter"]
]
const POWER_BOOKS := ["metal.edge","metal.mirror","water.stream","fire.blade","fire.smelt","thunder.bolt","blood.heart","wood.thorn"]
const INNATE_MODS := {"fire.ember":"repeat","water.tide":"repeat","thunder.fuel":"repeat","metal.quill":"homing","wind.whistle":"homing","fire.meteor":"homing"}
const ATTACK_OPS := ["fire","pierce","water","chain","drain","mine","sword_dragon","sword_seed","sword_rain"]
const REPEAT_DELAY := 0.25
const SEEK_RADIUS := 96.0
const TURN_RATE := PI
const ADVANCED := {
	"breath":["长息","每秒额外恢复 0.8 法力。"],"vessel":["纳海","最大法力 +18。"],"frame":["淬体","最大生命 +18。"],
	"stride":["轻身","地面移速额外提高 6%。"],"tempo":["拨弦","技能冷却恢复速度额外提高 10%。"],"leech":["回生","每击败一个目标回复 4 生命。"],
	"focus":["精研","亲和加成额外增加 8 个百分点。"],"wellspring":["灵涌","站在地图回能泉内，每秒再恢复 5 法力。"],"hunter":["讨伐","对首领造成的伤害额外提高 15%。"],
	"intensity":["增幅","对目标造成的伤害提高 12%，包括追加伤害。"],
	"homing":["寻星","火矢和飞刃追踪 96 内可见目标，每秒最多转 180 度，仍会撞墙。"],
	"repeat":["复诵","攻击消耗 150% 法力，0.25 秒后朝原瞄准点再施放一次，只计一次冷却。"]
}
const TRAITS := {
	"":"专修 · 无额外被动","reserve":"藏元 · 法力上限 +12","regen":"吐纳 · 每秒回能 +0.4",
	"vital":"养血 · 击败回复 2 生命","endure":"固本 · 生命上限 +12","pace":"轻行 · 地面移速 +5%",
	"rhythm":"调息 · 冷却恢复速度 +8%","well":"汲泉 · 回能泉额外 +2 法力/秒",
	"gather":"牵引 · 法力球与碎片吸取距离 +14","forage":"采生 · 搜索物资点回复 5 生命",
	"scout":"巡游 · 搜索物资点回复 7 法力","laststand":"逆境 · 生命低于 40% 时伤害 +12%",
	"execute":"截脉 · 对生命不高于 30% 的目标伤害 +12%","siege":"破阵 · 对首领伤害 +9%",
	"lowmana":"守息 · 法力低于 30% 时回能 +1.2/秒"
}
const REGIONS := [["木","风","明","时间"],["金","火","土","血"],["水","雷","暗","空间"]]
static var BOOKS: Dictionary = build_catalog()
static var ALL_IDS := BOOKS.keys()
static var regional_ids: Array = regional_pools()

static func build_catalog() -> Dictionary:
	var books := ORIGINALS.duplicate(true)
	for row in preload("res://manual_catalog.gd").ENTRIES:
		books[row[0]] = {"name":row[1],"tags":row[2],"base":row[3],"growth":row[4],"perk":row[5],"note":TRAITS[row[5]]}
	for id in INNATE_MODS:
		if books[id].perk=="":
			books[id].note = "先天 · "+str(ADVANCED[INNATE_MODS[id]][0])
	return books

static func offered(key: String, stage: int) -> Array:
	var options: Array = TRAIT_CHOICES[stage].duplicate()
	var mod: String = ["intensity","homing","repeat"][stage]
	if INNATE_MODS.get(key,"")!=mod:
		options[[2,0,1][stage]] = mod
	return options

static func has_mod(key: String, choices: Array, mod: String) -> bool:
	return choices.has(mod) or INNATE_MODS.get(key,"")==mod

static func affinity(key: String, tags: Array) -> bool:
	return BOOKS.has(key) and tags.any(func(tag): return tag in BOOKS[key].tags)

static func affinity_label(key: String, xp: int, picks: Array) -> String:
	return ("直伤 +%d%%" if key in POWER_BOOKS else "耗法 -%d%%")%percent(key,xp,picks)

static func regional_pools() -> Array:
	var pools := []
	for tags in REGIONS:
		var ids := []
		for id in BOOKS:
			if BOOKS[id].tags[0] in tags:
				ids.append(id)
		pools.append(ids)
	return pools

static func draw(rng: RandomNumberGenerator, region: int) -> String:
	var ids: Array = regional_ids[region] if rng.randf()<0.75 else ALL_IDS
	return ids[rng.randi_range(0,ids.size()-1)]

static func threshold(rank: int) -> int:
	var sum := 0
	var step := STEP
	for i in range(1,rank):
		sum += step
		step *= 10
	return sum

static func level(xp: int, picks: Array = []) -> int:
	for rank in range(2,10):
		if xp<threshold(rank) or (rank in GATES and picks.size()<=GATES.find(rank)):
			return rank-1
	return 9

static func percent(key: String, xp: int, picks: Array = []) -> int:
	return BOOKS[key].base + (level(xp,picks)-1)*BOOKS[key].get("growth",2)+(8 if picks.has("focus") else 0)

static func cost(spec: Dictionary, key: String, xp: int, picks: Array = []) -> int:
	var base: int = spec.program.energy
	if base>0 and key not in POWER_BOOKS and affinity(key,spec.elements):
		base = maxi(1,roundi(base*(1.0-percent(key,xp,picks)/100.0)))
	return ceili(base*1.5) if spec.type in ATTACK_OPS and spec.type!="sword_dragon" and has_mod(key,picks,"repeat") else base

static func valid_allocation(values: Variant, budget: int) -> bool:
	if not values is Array or values.size()!=EMPTY_STATS.size():
		return false
	for v in values:
		if not v is int or v<0 or v>budget:
			return false
		budget -= v
	return true

static func valid_state(books: Variant, key: Variant, paths: Variant = {}, stats: Variant = {}) -> bool:
	if not books is Dictionary or not key is String or not paths is Dictionary or not stats is Dictionary:
		return false
	for id in books:
		if not BOOKS.has(id) or not books[id] is int or books[id]<0 or books[id]>MAX_XP:
			return false
	for id in paths:
		if not books.has(id) or not paths[id] is Array or paths[id].size()>3:
			return false
		for i in paths[id].size():
			if (paths[id][i]!="" and paths[id][i] not in TRAIT_CHOICES[i] and paths[id][i] not in offered(id,i)) or books[id]<threshold(GATES[i]):
				return false
	for id in stats:
		if not books.has(id) or not valid_allocation(stats[id],level(books[id],paths.get(id,[]))*POINTS_PER_RANK):
			return false
	return key=="" or books.has(key)

static func credit(stock: Dictionary, key: String, amount: int) -> int:
	var before: int = stock.get(key,0)
	stock[key] = mini(MAX_XP,before+amount)
	return stock[key]-before

static func study(owned: Dictionary, equipped: String, scrolls: Array, kills: int) -> Dictionary:
	var books := owned.duplicate()
	var drops := {}
	for id in scrolls:
		if not drops.has(id):
			drops[id] = {"new":not owned.has(id),"copies":0,"xp":0}
		drops[id].copies += 1
		drops[id].xp += credit(books,id,20 if books.has(id) else 0)
	var training := credit(books,equipped,10+5*kills) if equipped!="" else 0
	return {"books":books,"drops":drops,"training":training}
