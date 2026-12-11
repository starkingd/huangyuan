extends RefCounted

const Program = preload("res://skill_program.gd")
const LEGEND_RANK := 6
const SPACE_BRIEFS:={
	13:["闪到目标背后。","连续闪两次，第二次不能比第一步远。","先定一个中心，再按一次，闪到中心的另一侧。","在脚下留门。这一局再按一次，从地图任意地方回来。"],
	16:["先选好落点，接下来挨一次伤害就传过去。","朝搜过的物资点施法，站定片刻就能回去。","站定片刻，回到本局出生点。","先在小地图标记物资点或撤离点，站定 4 秒直接传过去。"],
	37:["把一个敌人移到准星的另一侧。","把离开出生地的敌人送回老地方。","圈里正好有两个敌人时，把它们推向两边。","把瞄准的敌人和身边另一名敌人交换位置，首领也能换。"]}
const APEX_BRIEFS:={6:"召出剑龙追着指针打。先收地上的剑，蓄力越久，能聚的剑越多。",28:"选一片地落下剑雨。砸中最疼，留下的剑还能收进剑龙。",32:"自动穿过敌群，碰到谁就电谁。附近没新敌人时，可以踩落剑继续追。",39:"按住技能扩大范围，松手让圈里的树站起来帮你打。",15:"自由飞越障碍。飞着一直耗蓝，没蓝就落地。"}
# Destination family -> secondary-element catalyst. A root itself stays single-element.
const FUSION_CATALYST := {22:9, 26:6, 23:8, 28:9, 30:10, 17:20, 32:8, 33:3, 24:7, 36:11, 16:11, 14:13}
static var form_cache := {}

# Search roles describe operations, not the element or the entire evolution tree.
const ROLES := {
	"void_spirit":"空间 虚空 吸引 聚敌 持续伤害 吞噬",
	"nightwalk":"移动 疾行 视野 掩体 暗幕",
	"guise":"伪装 变形 隐蔽 野怪",
	"fire":"直射 弹体 伤害","pierce":"贯穿 弹体 伤害","wall":"造墙 地形 阻挡","water":"控制 减速 伤害",
	"root":"控制 缠根 减速","dash":"移动 加速","chain":"连锁 伤害","heal":"治疗 回血","veil":"隐蔽",
	"drain":"治疗 吸血 伤害","blink":"移动 瞬移 传送","stasis":"控制 减速 缓时","flight":"移动 飞行 越障",
	"mine":"陷阱 伤害","surge":"控制 击退","lure":"控制 诱敌 打断","bulwark":"护盾 石盾",
	"springwell":"治疗 回血","pull":"控制 牵引 聚敌","budlamp":"治疗 回血","beacon":"自动攻击 伤害",
	"sacrifice":"护盾 血盾","phasepush":"控制 空间迁移","stopattack":"控制 封招 打断",
	"freeze":"控制 冻结","interrupt":"控制 封招 打断","bastion":"护盾 石盾","guard":"护盾 石盾",
	"siphon":"吸血 护盾 血盾","tether":"吸血 护盾 血盾","ward":"护盾 石盾","spring":"治疗 回血",
	"roots":"控制 缠根 减速","anchor":"移动 返回 归影","slow":"控制 减速","wake":"控制 减速",
	"tempo":"控制 缓时","displace":"控制 空间迁移","rewind":"控制 回溯","delay":"控制 延迟",
	"borrow":"控制 冷却","vortex":"控制 聚敌","resource":"回能","haste":"移动 加速",
}

const ELEMENTS := ["金", "木", "水", "火", "土", "风", "雷", "明", "暗", "血", "空间", "时间"]
const ATTRIBUTES := ["敏捷", "体力", "力量", "智慧", "幸运"]
const AFFINITY := {
	"金": [2, 1], "木": [1, 3], "水": [3, 1], "火": [2, 0], "土": [1, 2], "风": [0, 4],
	"雷": [0, 2], "明": [3, 4], "暗": [4, 3], "血": [1, 2], "空间": [3, 0], "时间": [3, 4],
}
const ITEMS := [
	{"name": "火矢", "tag": "火", "type": "fire", "hint": "单发直射", "color": Color("#ff9864"), "cost": 15, "cd": 0.65},
	{"name": "岩墙", "tag": "土", "type": "wall", "hint": "连续横墙", "color": Color("#e4b780"), "cost": 24, "cd": 3.0},
	{"name": "潮纹", "tag": "水", "type": "water", "hint": "固定减速水域", "color": Color("#7cdedb"), "cost": 20, "cd": 2.5},
	{"name": "星火", "tag": "火", "type": "fire", "hint": "扇形三发", "fan": true, "color": Color("#ffbb71"), "cost": 19, "cd": 0.85},
	{"name": "断崖", "tag": "土", "type": "wall", "hint": "两段墙，中间留缺口", "split": true, "color": Color("#ffd095"), "cost": 27, "cd": 3.4},
	{"name": "深潮", "tag": "水", "type": "water", "hint": "沿瞄准方向推出水浪", "wave": true, "color": Color("#8ee5ff"), "cost": 24, "cd": 2.8},
	{"name": "金锋", "tag": "金", "type": "pierce", "hint": "直线贯穿两个目标", "color": Color("#f5d975"), "cost": 22, "cd": 1.2},
	{"name": "根缚", "tag": "木", "type": "root", "hint": "缠住落点附近的目标", "color": Color("#9bda7b"), "cost": 22, "cd": 3.8},
	{"name": "疾风", "tag": "风", "type": "dash", "hint": "加速奔行，可转向不穿墙", "color": Color("#c2e1b3"), "cost": 19, "cd": 3.4},
	{"name": "雷链", "tag": "雷", "type": "chain", "hint": "电击并跳向附近目标", "color": Color("#f6ed8b"), "cost": 23, "cd": 2.8},
	{"name": "明辉", "tag": "明", "type": "heal", "hint": "回复自身生命", "color": Color("#fff0c0"), "cost": 26, "cd": 6.0},
	{"name": "暗幕", "tag": "暗", "type": "veil", "hint": "暗幕内避开远处目标", "color": Color("#be9edf"), "cost": 20, "cd": 4.6},
	{"name": "血契", "tag": "血", "type": "drain", "hint": "伤害目标并回复生命", "color": Color("#f98590"), "cost": 25, "cd": 4.3},
	{"name": "瞬移", "tag": "空间", "type": "blink", "hint": "穿过障碍，跃到落点", "color": Color("#a2afff"), "cost": 28, "cd": 4.9},
	{"name": "缓时", "tag": "时间", "type": "stasis", "hint": "减慢目标移动和攻击", "color": Color("#b7ddd6"), "cost": 24, "cd": 5.0},
	{"name": "凌空", "tag": "风", "type": "flight", "hint": "短时间飞越地形", "color": Color("#d2efb5"), "cost": 32, "cd": 7.2},
	{"name": "远渡", "tag": "空间", "type": "blink", "range": 315.0, "hint": "远距离传送至安全落点", "color": Color("#bbc2ff"), "cost": 43, "cd": 8.4},
	{"name": "轻羽", "tag": "风", "type": "passive", "passive": "move", "hint": "提高地面移动速度", "color": Color("#c2e1b3"), "cost": 0, "cd": 0.0},
	{"name": "厚壳", "tag": "土", "type": "passive", "passive": "guard", "hint": "减少受到的伤害", "color": Color("#e4c389"), "cost": 0, "cd": 0.0},
	{"name": "回光", "tag": "明", "type": "passive", "passive": "renew", "hint": "一段时间未受击时回血", "color": Color("#fff0c0"), "cost": 0, "cd": 0.0},
	{"name": "余刻", "tag": "时间", "type": "passive", "passive": "cooldown", "hint": "提高技能冷却恢复速度", "color": Color("#b7ddd6"), "cost": 0, "cd": 0.0},
	{"name": "泉脉", "tag": "木", "type": "passive", "passive": "regen", "hint": "提高元素能量回复速度", "color": Color("#9bda7b"), "cost": 0, "cd": 0.0},
	{"name": "伏烬", "tag": "火", "type": "mine", "hint": "埋下接敌炸裂的烬种", "color": Color("#ff9864"), "cost": 22, "cd": 4.2},
	{"name": "排浪", "tag": "水", "type": "surge", "hint": "自落点向外推开敌人", "color": Color("#8ee5ff"), "cost": 20, "cd": 3.2},
	{"name": "诱影", "tag": "暗", "type": "lure", "hint": "布下假影引走非领主目标", "color": Color("#be9edf"), "cost": 26, "cd": 6.5},
	{"name":"薪火","tag":"火","type":"passive","passive":"ember","hint":"击杀目标时回能","color":Color("#ffab72"),"cost":0,"cd":0.0},
	{"name":"垒石","tag":"土","type":"bulwark","hint":"预置定点石盾","color":Color("#deb077"),"cost":24,"cd":5.0},
	{"name":"清泉","tag":"水","type":"springwell","hint":"在落点设置治疗泉","color":Color("#8ee5ff"),"cost":25,"cd":5.0},
	{"name":"磁引","tag":"金","type":"pull","hint":"吸引附近目标","color":Color("#f5d975"),"cost":22,"cd":3.7},
	{"name":"铁幕","tag":"金","type":"wall","hint":"架设连续金属屏障","color":Color("#e7cf79"),"cost":24,"cd":3.0},
	{"name":"芽灯","tag":"木","type":"budlamp","hint":"预种芽果，负伤靠近采收","color":Color("#9bda7b"),"cost":21,"cd":4.8},
	{"name":"伏雷","tag":"雷","type":"mine","hint":"触敌后逐跳放电","color":Color("#f6ed8b"),"cost":20,"cd":3.8},
	{"name":"奔雷","tag":"雷","type":"dash","hint":"沿路径迅速奔袭","color":Color("#f6ed8b"),"cost":18,"cd":3.0},
	{"name":"烛台","tag":"明","type":"beacon","hint":"光标追击附近敌人","color":Color("#fff0c0"),"cost":24,"cd":4.0},
	{"name":"夜步","tag":"暗","type":"nightwalk","range":48.0,"hint":"在盲区沿地面疾行，不能穿墙","color":Color("#be9edf"),"cost":12,"cd":2.6},
	{"name":"献血","tag":"血","type":"sacrifice","hint":"以自身生命凝成血盾","color":Color("#f98590"),"cost":12,"cd":3.0},
	{"name":"血猎","tag":"血","type":"passive","passive":"harvest","hint":"击杀目标后回复生命","color":Color("#f98590"),"cost":0,"cd":0.0},
	{"name":"斥界","tag":"空间","type":"phasepush","hint":"将邻近敌人迁出落点","color":Color("#bbc2ff"),"cost":26,"cd":4.0},
	{"name":"停针","tag":"时间","type":"stopattack","hint":"封住敌人出手动作","color":Color("#b7ddd6"),"cost":25,"cd":4.6},
	{"name":"栽灵","tag":"木","type":"plant_tree","hint":"栽一棵不凋的灵木，树下回能","color":Color("#a8de89"),"cost":16,"cd":4.0},
]

static func width_at(rank: int) -> int:
	return 3 if rank>=2 else 1

static func node_item(root: int, rank: int, node: int) -> Dictionary:
	var id := root
	var first := int(node / maxi(1,int(width_at(rank)/3)))
	if first > 0:
		for other in range(3,ITEMS.size()):
			if other != root and ITEMS[other].tag == ITEMS[root].tag:
				first -= 1
				if first == 0:
					id = other
					break
	return {"root":root,"node":node,"id":id,"rank":rank}

static func describe(item: Dictionary) -> Dictionary:
	var base: Dictionary = ITEMS[item.id]
	var rank: int = item.get("rank", 1)
	var node: int = item.get("node",0)
	var key := Vector3i(item.id, rank, node)
	if not form_cache.has(key):
		var spec := base.duplicate()
		spec.elements = [base.tag]
		if rank >= 2 and FUSION_CATALYST.has(item.id):
			spec.elements.append(ITEMS[FUSION_CATALYST[item.id]].tag)
		spec.element_name = "·".join(spec.elements)
		var program := Program.compile(base, rank, item.id, node)
		spec.program = program
		spec.name = program.name
		spec.type = program.op
		spec.cost = program.energy
		spec.cd = program.cooldown
		if program.has("reach"):spec.range=program.reach
		if spec.type=="sword_dragon":spec.range=preload("res://sword_dragon.gd").REACH
		if rank > 1 and item.id >= 3:
			spec.form = program.summary
			var prefix: String = {"kill":"击杀时：","equipped_cast":"施法时：","detonate":"引爆时："}.get(program.trigger,"")
			if program.has("cinder"):prefix=""
			if program.has("coil"):prefix=""
			spec.hint = prefix + program.summary
			if rank>=6 and SPACE_BRIEFS.has(item.id) and spec.type!="void_spirit":
				spec.hint=SPACE_BRIEFS[item.id][rank-6]
				spec.form=spec.hint
			elif rank==9 and APEX_BRIEFS.has(item.id):
				spec.hint=APEX_BRIEFS[item.id]
				spec.form=spec.hint
		var terms := PackedStringArray([spec.name,base.name,base.hint,spec.hint])
		if program.has("meter"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"时间 分配 冷却"])
			if program.has("coil"):
				terms=PackedStringArray([spec.name,base.name,spec.hint,"雷 陷阱 伏雷 雷阵"])
			if program.has("face"):
				terms=PackedStringArray([spec.name,base.name,spec.hint,"木 暗 伪装 变化 视线 识破"])
		if program.has("hunt"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"地面移动 受伤 追踪 追击"])
		if program.has("draft"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"风 时间 被动 移速 借风 走位 圆环 预警"])
		if program.writes=="reduce_front_hit":terms.append("防御 架势 正面 减伤 卸力")
		for op in [program.op,program.signature,program.shape,program.payload,program.weave.get("shape",""),program.weave.get("payload","")]:
			if ROLES.has(op):
				terms.append(ROLES[op])
		if program.has("hours"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"时间 主动 冷却 预支 借时 还时"])
		if program.has("unforge"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"金 铁墙 掩体 开门 拆墙 锻剑 留剑"])
		if program.has("vigil"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"明 主动 友方 治疗 预判 留光 救援"])
		if program.has("grove"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"木伤 活树 根脉 芽果 借根"])
		if program.has("plant_rank"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"木 种树 召唤 树阵 灵树 树人 随从 吟唱"])
		if program.has("sap"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"木 被动 回能 回蓝 法力球 取球 补给"])
		if program.has("spring_rank"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"水 友方 治疗 回血 蓄水 分流 共用 水量"])
		if program.has("channel"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"水 风 水道 推移 开路 分岸 地面 控制"])
		if program.has("contract"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"血 抽血 回血 伤害"]+(["欠血 讨债 反打"] if rank>=6 else []))
		if program.has("passage"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"空间 准备 迁跃 渡口 位移"])
		if program.has("curtain"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"暗帘 视线 遮蔽 掩护 支点"])
		if program.has("bolt"):
			terms=PackedStringArray([spec.name,base.name,spec.hint,"雷 地面 移动 接力 位移 接触伤害"])
		spec.search_text = " ".join(terms)
		form_cache[key] = spec
	return form_cache[key]

static func field_drop(rng: RandomNumberGenerator, boss: bool) -> Dictionary:
	var weights := PackedFloat32Array([46, 25, 15, 8, 6]) if not boss else PackedFloat32Array([5, 10, 20, 25, 40])
	var rank := rng.rand_weighted(weights) + 1
	return node_item(rng.randi_range(3, ITEMS.size() - 1),rank,rng.randi_range(0,width_at(rank)-1))
