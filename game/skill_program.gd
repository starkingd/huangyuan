extends RefCounted

const Light=preload("res://afterlight.gd")
const Night=preload("res://night_walk.gd")
const Hunt=preload("res://blood_hunt.gd")
const Meter=preload("res://time_share.gd")
const Hours=preload("res://borrowed_hours.gd")
const Forge=preload("res://iron_forge.gd")
const Vigil=preload("res://life_vigil.gd")
const Roots=preload("res://living_roots.gd")
const Sap=preload("res://wood_sap.gd")
const Passage=preload("res://far_passage.gd")
const Curtain=preload("res://dark_curtain.gd")
const Seats=preload("res://space_seats.gd")
const VoidSpirit=preload("res://void_spirit.gd")
const Tide=preload("res://tide.gd")
const Mountain=preload("res://mountain_stance.gd")
const Needle=preload("res://time_needle.gd")
const Bolt=preload("res://storm_step.gd")
const Spring=preload("res://spring_water.gd")
const Feather=preload("res://feather_wind.gd")
const Lamp=preload("res://sun_lamp.gd")
const Channel=preload("res://water_channel.gd")
const Contract=preload("res://blood_contract.gd")
const Cinder=preload("res://fire_cinders.gd")

# A route composes an existing base action, an elemental payload and a delivery pattern.
const ELEMENTS := {
	"金": ["blades", "pierce", "贯锋"], "木": ["roots", "root", "缠根"],
	"水": ["backwash", "slow", "潮汐"], "火": ["sparks", "burn", "焰击"],
	"土": ["ward", "guard", "护阵"], "风": ["wake", "haste", "顺风"],
	"雷": ["arc", "chain", "跳电"], "明": ["spring", "heal", "愈光"],
	"暗": ["smoke", "veil", "隐幕"], "血": ["siphon", "drain", "汲血"],
	"空间": ["anchor", "displace", "错位"], "时间": ["tempo", "freeze", "停滞"],
}
const BASE := {
	"plant_tree":["point","living_tree","aura"],
	"nightwalk":["point","ground_path","movement"],
	"fire": ["direction", "projectile", "health"], "wall": ["point", "tiles", "terrain"],
	"water": ["point", "field", "speed/health"], "pierce": ["direction", "projectile", "health"],
	"root": ["point", "field", "speed"], "dash": ["destination", "ground_path", "speed"],
	"chain": ["enemy", "chain", "health"], "heal": ["self", "instant", "health"],
	"veil": ["self", "field", "detection"], "drain": ["enemies", "area", "health/own_health"],
	"blink": ["destination", "safe_endpoint", "position"], "stasis": ["point", "field", "speed/attack_clock"],
	"flight": ["destination", "air_path", "traversal/speed"],
	"passive": ["self", "equipped", "attribute"],
	"mine": ["point", "trap", "health"], "surge": ["point", "area", "position"], "lure": ["point", "decoy", "detection"],
	"bulwark":["point","field","shield"], "springwell":["point","field","health"], "pull":["point","area","position"],
	"budlamp":["point","ripening_plant","health"],
	"beacon":["point","field","health"], "sacrifice":["self","instant","health/shield"], "phasepush":["point","safe_endpoint","position"],
	"stopattack":["point","field","attack_clock"],
}
const OFFENSE := ["echo", "trail", "vortex", "seek", "domain", "orbit", "cascade"]
const SUPPORT := ["echo", "trail", "sanctuary", "relay", "domain", "orbit", "network"]
const PULSE_PERIOD := 0.55
const ORBIT_COUNT := 7
const DOMAIN_COUNT := 5
const ORBIT_RADIUS := 62.0
const PULSE_RADIUS := 42.0
const SHAPES := {"echo":"在同一落点两次释放", "trail":"沿路径四处同时释放", "vortex":"先拉近目标再释放", "seek":"在最近三个目标的位置释放", "domain":"在固定落点连续五次释放", "orbit":"以你每次所在的位置连续七次释放", "cascade":"在多个目标原处各释放两次", "sanctuary":"在起始位置连续四次释放", "relay":"沿路径设两处阵点释放", "network":"沿路径设五处阵点释放"}
const SPECIAL := {"burn":"wildfire", "drain":"tether", "freeze":"interrupt", "guard":"bastion", "mend_wall":"bastion"}
const SPECIAL_HINTS := {"wildfire":"点燃最近目标，火焰可传给邻近目标", "tether":"连接目标，把造成的生命损失转为你的血盾", "interrupt":"打断目标出招，但不限制移动", "bastion":"在落点立盾，只有站在阵内才吸收伤害"}
# The absorption channel is shared, but its funding, owner, and expiration are not.
const BLOOD_SHIELD := {"capacity":24.0, "yield":0.8, "grace":2.0, "decay":4.0}
const SACRIFICE_HP := 10.0
# Across the aim line, then depth toward the caster; the last two forms resolve against the map.
const BANKS := {
	"double_bank":[22,4.0,"两层并排短墙，各三格。守面较窄，打通正面需连拆两层。",[[-1,0],[0,0],[1,0],[-1,1],[0,1],[1,1]]],
	"spine_bank":[18,3.5,"沿瞄准方向立五格纵墙，把通路分为左右两道，不封死正前方。",[[0,-2],[0,-1],[0,0],[0,1],[0,2]]],
	"tooth_bank":[16,3.2,"三枚错开的矮垛，垛间留出步行间隔；可轮流借掩体，而非堵住整面。",[[-3,0],[0,1],[3,0]]],
	"angle_bank":[24,4.6,"五格横墙的一端朝施法者折回两格，形成单侧可绕的墙角。",[[-2,0],[-1,0],[0,0],[1,0],[2,0],[2,1],[2,2]]],
	"pocket_bank":[28,6.0,"五格背墙，两翼朝施法者各伸出三格。远端封闭，近端留口。",[[-2,0],[-1,0],[0,0],[1,0],[2,0],[-2,1],[-2,2],[-2,3],[2,1],[2,2],[2,3]]],
	"lane_bank":[27,5.5,"两道五格长的平行侧墙，中间可走，前后都开口。用来护送穿过横向火力。",[[-2,-2],[-2,-1],[-2,0],[-2,1],[-2,2],[2,-2],[2,-1],[2,0],[2,1],[2,2]]],
	"join_bank":[16,3.0,"横向五格内找最近的实墙或地形障碍。只补瞄准格到依托之间的空格，两侧同距优先格坐标较小的一侧；空地不起墙。",[]],
	"door_bank":[32,13.0,"十格横面只立八格，中间留两格宽的门。再瞄一侧成对墙板重按，两块原板搬去旧门洞，原处成为新门。",[[-4,0],[-3,0],[-2,0],[-1,0],[2,0],[3,0],[4,0],[5,0]]]
}
const FOCUS_TIME:=0.9
# Base hit, blast radius, trigger radius, life, extra damage per buried second (max three).
static var CINDERS:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/cinders.json"))
const FUEL_BONUS:=[0,0,0.75,1.0,0.85,1.25,1.5,1.65,1.75,2.0]
const FUEL_HINTS:=["","","击杀后，下一次火术伤害提高 75%。","至少 4 秒不用火，下一次火术伤害翻倍。","与上一次不同种的火术伤害提高 85%。","每次施放第三道火术时，该次伤害提高 125%。","施法前法力不超过上限的 40% 时，火术伤害提高 150%。","先施放另一种火术，再于 4 秒内换招，本次伤害提高 165%。","停火至少 3 秒蓄炉，下一次火术伤害提高 175%。","每三道火术的第三道造成三倍伤害。可先用廉价火矢攒两次，再交大招。"]
# Damage per contact, mana, cooldown, reachable path length, hint.
const SPARKS := {
	"twin_fan":[24,16,1.0,196,"两火各偏 24 度，正中留空。对付分站两边的敌人，不适合瞄单人的正胸。"],
	"parallel_fan":[21,18,1.4,208,"三火先散开，前行 36 后改为并排直射。打宽巷时，远处的边火不会继续向外散。"],
	"wick_fan":[27,20,1.6,248,"三火同发；中火能走 248，侧火只走 84。远取一人，贴近才吃满扇面。"],
	"shear_fan":[49,22,2.4,216,"两火先往两侧分开，走 32 后向同一个瞄准点交剪。交点距你 64 至 148，过点后继续直行。"],
	"lotus_fan":[46,24,2.4,216,"三火共线先走 60，再向两侧各张开 40 度。近处能接住三火，远处可以从花瓣间穿过。"],
	"wall_fan":[54,25,2.8,216,"三火扇射；哪一侧前 48 距离被地形封住，那一火便改沿中线射出。中线有墙仍会撞墙。"],
	"cross_fan":[65,26,3.0,228,"三火先沿中线到达选定深度（40 至 148），一火继续直行，两火分别转 90 度扫向左右。"],
	"focus_fan":[28,32,4.5,232,"五火同发，按住至多 0.9 秒可将扇面收成一线。同一轮每多一火击中同一目标，多造成一份火伤；换目标从第一份算起。"]
}
# Reach, mana, cooldown, second-press window (-1: until departure), description.
const FOLDS := {
	"shadow_fold":[124,28,4.9,4,"跃至瞄准点，原地留影。4 秒内再按一次可免费回到出发点。"],
	"cross_fold":[186,24,3.8,0,"只能跨过挡路的地形，落点必须能站。空旷地上无法施放。"],
	"fixed_fold":[108,18,2.8,0,"沿瞄准方向恰好迁跃 108 距离。不能缩短，落点被占也不会提前停下。"],
	"book_fold":[132,22,5.5,6,"先在瞄准处订下渡口，人不动。6 秒内再按赴约；离渡口超过 196 则暂时无法过去。"],
	"flank_fold":[132,26,4.8,0,"选瞄准点 26 内最近目标，跃到它背向你的那侧 22 距离。没有目标或彼侧被堵便落空。"],
	"stride_fold":[116,31,7.5,3,"先迈一步，3 秒内可再向新方向迈一步。第二步最远只及第一步实际跃过的距离。"],
	"mirror_fold":[80,30,7.0,7,"在瞄准点定镜心，人不动。7 秒内再按，抵达自己相对镜心的对称点；离镜心超过 100 不能照渡。"],
	"home_fold":[0,38,20.0,-1,"把当前脚下立为归门，不立即移动。本局内再按可从任意距离回门一次。门被堵可等，换下刻印则失门。"]
}
const BLOOD_TERMS := {
	"patch_hide":[9,2.0,"缺多少补多少：每 1 生命换 2 血盾，单次最多付 6，不为已满的盾付费。"],
	"red_stitch":[12,3.2,"受击后 3 秒内，可再押与上一击实际失血相同的生命（最多 12），换取双倍血盾，上限 32。全挡下的一击无效。"],
	"hold_thread":[10,3.0,"没有血盾时付 5 生命起 8 盾；已有盾时只付 3，不加盾量。从现在起至少 7 秒不自然衰减。"],
	"red_line":[16,4.0,"只押高于半血线的生命，最多付 20，每点换 2 盾，上限 40。低于或等于半血时不能施放。"],
	"last_life":[18,6.5,"仅当生命在 1 以上且不超过 25：押到只剩 1 生命，每点换 2.5 盾，上限 60。"],
	"unsew":[14,2.5,"无盾时付 8 生命起 12 盾；有盾时拆去全部血盾，每 4 点回 1 生命（向下取整）。满血或不足 4 盾不能拆。"],
	"double_hide":[20,2.8,"无盾时付 8 生命起 12 盾；有盾时把当前盾量翻倍，上限 60。每新增 2 盾付 1 生命，费用向上取整；3.5 秒后开始衰减。"],
	"blood_stake":[24,5.5,"按瞄准距离选押 4 至 30 点生命，每点换 2 血盾，上限 60。近瞄少押，远瞄重押；容不下整笔盾则不成交。"]
}
const STONE_SHIELD := {"capacity":34.0, "radius":38.0, "ttl":4.0}
const Coil=preload("res://storm_coil.gd")
const Face=preload("res://borrowed_face.gd")
const Crop=preload("res://bud_crop.gd")

const Routes = preload("res://seal_routes.gd")
const Stride=preload("res://wind_stride.gd")
const Earth=preload("res://earth_ward.gd")
const Forest=preload("res://spirit_forest.gd")
# Mana, cooldown, flight budget, speed relative to ground, rule.
const WINGS := {
	"alight":[14,3.0,1.55,1.65,"便宜的短渡。飞到移动终点，若脚下能站便立即落地；未到安全终点最多飞 1.55 秒。"],
	"vault":[18,4.5,2.0,1.9,"瞄准一处能站的落点，起点与落点之间必须确有障碍。借崖起飞后可自由改道；不能在平地无故起飞。"],
	"arrow_wing":[21,4.2,0.65,3.0,"起飞朝向锁定，直飞 0.65 秒，途中不能转向。选方向，不选停点；过早瞄近不会缩短飞程。"],
	"hover":[24,6.2,1.6,1.65,"共有 1.6 秒飞行余量。移动时正常消耗；停在空中只以三分之一速度消耗，不能无限悬停。"],
	"stoop":[28,9.0,2.0,1.8,"空中再按原技能键，从当前位置主动落地，打击脚下半径 36。飞得越远越重；脚下有墙不能俯冲，自然落地没有伤害。"],
	"tether_wing":[26,9.0,5.0,2.0,"以起飞点为中心，五秒内可任意越障盘飞，但不能飞出半径 100 的圆。适合绕一处物资点，不适合长途逃跑。"],
	"ridge":[30,8.0,1.5,1.85,"第一次确实飞过障碍并从另一侧飞回空地，飞行余量增加 1.5 秒。擦边或原路退出不续，每次施放只借一次。"],
	"upkeep":[12,14.0,0.0,2.0,"起飞后每秒耗 12 法力，不自然回蓝，不限飞行时间；可自由越障、转向和施法。收势或耗尽法力即落地。飞行不免伤。"]
}
const AIR_DRAIN:=12.0
const SKY_LEASH:=100.0
const WIRES := {
	"bridge":{"hop":112,"hits":[22,36],"cost":23,"cd":3.3,"hint":"只传一次，但能跨过更宽的空隙；第二人吃重击"},
	"far":{"hop":72,"hits":[21,22,24],"cost":24,"cd":3.4,"hint":"每次跳向范围内最远的未命中目标，越过近身前排"},
	"line":{"hop":84,"hits":[18,26,36],"cost":24,"cd":3.5,"hint":"沿施法者到首人的方向贯阵，只传向前方 30 度内的目标"},
	"wound":{"hop":70,"hits":[18,36,28],"cost":25,"cd":4.0,"hint":"从首人向伤势最重者传导；优先生命百分比最低的目标"},
	"climb":{"hop":80,"hits":[14,32,62],"cost":28,"cd":5.0,"hint":"只传给最大生命更高的目标；从小怪起手，把最重的一跳送上首领"},
	"return_arc":{"hop":76,"hits":[16,22,54],"cost":30,"cd":5.8,"hint":"首击借邻敌折回，第三击重打第一人；没有邻敌就没有回击"},
	"terminal":{"hop":72,"hits":[0,0,84],"cost":31,"cd":6.0,"hint":"借前排传雷，只伤路径尽头的目标；中间人不受伤"},
	"isolated":{"hop":64,"hits":[32,32,32],"cost":34,"cd":6.5,"hint":"共三份雷劲，找不到下一人时，余下各份全落在当前目标"}
}
const ACTION_NAMES := {"pierce":"穿刃","root":"缠根","slow":"减速","burn":"焰击","guard":"石盾","haste":"加速","chain":"跳电","heal":"治疗","veil":"隐蔽","drain":"汲血","displace":"迁移","freeze":"冻结","mend_wall":"修墙","resource":"回能","recover_cd":"拨快冷却","delay":"推迟出手","borrow":"窃取攻时","rewind":"位置回溯"}
const INSTANT_NAMES := {"sparks":"四向迸出火星","blades":"双刃夹击","backwash":"沿原路逆浪","ward":"脚下立石盾","wake":"留下风径","arc":"追加连锁闪电","spring":"脚下持续治疗","smoke":"留下藏身暗幕","siphon":"汲血凝盾","anchor":"留下可返回的影身","roots":"脚下生根","tempo":"脚下缓时"}

static func compile(base: Dictionary, rank: int, id: int, lineage := 0) -> Dictionary:
	var core: Array = BASE[base.type]
	var result := {"op":base.type, "trigger":"cast", "target":core[0], "delivery":"wave" if base.get("wave",false) else core[1],
		"writes":base.get("passive",core[2]), "signature":"", "shape":"", "payload":"", "energy":base.cost, "cooldown":base.cd,
		"name":base.name, "summary":base.hint, "weave":{}}
	if base.type=="plant_tree":
		var f:Array=Forest.forms[rank]
		result.merge({"plant_rank":rank,"energy":f[0],"cooldown":f[1],"summary":f[6]},true)
		if rank>1:result.name=Routes.ROWS[id-3].get_slice(" ",rank-2).get_slice("=",0)
		if rank==9:result.merge({"target":"self","delivery":"chant_radius","writes":"tree_companions"},true)
		return result
	if base.type == "mine":
		result.trigger = "detonate"
	if base.get("wave",false):
		var tide:Array=Tide.FORMS[rank]
		result.merge({"tide":rank,"target":"direction","energy":tide[3],"cooldown":tide[4],"summary":tide[5]},true)
		if rank>1:result.name=Routes.ROWS[id-3].get_slice(" ",rank-2).get_slice("=",0)
		if rank==9:result.apex="undertow"
		return result
	if base.type=="nightwalk":
		var walk:Array=Night.RULES[rank]
		result.merge({"night":rank,"energy":walk[0],"cooldown":walk[1],"reach":walk[2],"speed":walk[3],"summary":walk[4]},true)
		if rank>1:result.name=Routes.ROWS[id-3].get_slice(" ",rank-2).get_slice("=",0)
		return result
	if base.type == "passive":
		result.trigger = "kill" if base.get("passive") in ["ember","harvest"] else "equipped_cast"
	if id < 3 or rank < 2:
		return result
	if id==37 and lineage==2 and rank>=6:
		result.merge({"name":VoidSpirit.NAMES[rank-6],"summary":VoidSpirit.HINTS[rank-6],"op":"void_spirit","target":"self","delivery":"steered_field","writes":"damage","energy":12,"cooldown":3.0},true)
		return result
	var node: String = Routes.ROWS[id-3].get_slice(" ",rank-2)
	result.name = node.get_slice("=",0)
	var steps := node.get_slice("=",1)
	var labels := PackedStringArray()
	for step in steps.split(","):
		if step=="vigil":
			var f:Dictionary=Vigil.forms[str(rank)]
			result.merge({"vigil":rank,"op":"vigil","energy":f.cost,"cooldown":f.cd,"target":"ally","delivery":"named_light","writes":"turn_incoming_damage"},true)
			labels.append(f.hint)
		elif step=="hours":
			var f:Array=Hours.FORMS[rank]
			result.merge({"op":"hours","hours":rank,"energy":f[0],"cooldown":f[1],"target":"cooldown","delivery":"clock_dial","writes":"borrowed_time"},true)
			if rank==9:result.apex="borrow_dawn"
			labels.append(f[2])
		elif step=="contract":
			var f:Dictionary=Contract.forms[str(rank)]
			result.merge({"contract":rank,"target":"foe","energy":f.cost,"cooldown":f.cd,"delivery":"blood_claim","writes":"health"},true)
			labels.append(f.hint)
		elif step=="channel":
			var f:Dictionary=Channel.forms[str(rank)]
			result.merge({"channel":rank,"target":"direction","energy":f.cost,"cooldown":f.cd,"delivery":"ground_current","writes":"position"},true)
			labels.append(f.hint)
		elif step=="lamp":
			var f:Array=Lamp.FORMS[rank]
			result.merge({"lamp_rank":rank,"energy":f[0],"cooldown":f[1],"delivery":"sight_beam"},true)
			if rank==9:result.apex="sun_lock"
			labels.append(f[6])
		elif step=="draft":
			result.merge({"draft":rank,"trigger":"ground_attack_missed","delivery":"ground_stride","writes":"travel_credit"},true)
			labels.append(Feather.FORMS[rank][2])
		elif step=="spring_water":
			var r:Dictionary=Spring.forms[str(rank)]
			result.merge({"spring_rank":rank,"energy":r.cost,"cooldown":r.cd,"delivery":"shared_reservoir","writes":"health"},true)
			labels.append(r.hint)
		elif step=="bolt":
			var b:Array=Bolt.FORMS[rank]
			result.merge({"bolt":rank,"energy":b[0],"cooldown":b[1],"reach":b[2] if rank==9 else b[2]*b[3],"target":"self" if rank==9 else "conductor","delivery":"ground_relay","writes":"position/contact_damage"},true)
			labels.append(b[5])
		elif step=="seat":
			var seat:Dictionary=Seats.rules[str(rank)]
			result.merge({"seat":rank,"energy":seat.cost,"cooldown":seat.cd,"delivery":"safe_endpoint","writes":"position"},true)
			labels.append(seat.hint)
		elif step=="curtain":
			var v:Dictionary=Curtain.forms[str(rank)]
			result.merge({"curtain":rank,"energy":v.cost,"cooldown":v.cd,"span":v.life,"target":"point","delivery":"sight_screen","writes":"perception"},true)
			labels.append(v.hint)
		elif step=="passage":
			var v:Dictionary=Passage.rules[str(rank)]
			result.merge({"passage":rank,"energy":v.cost,"cooldown":v.cd,"reach":v.reach if rank<8 else 148,"delivery":"channel","writes":"position"},true)
			labels.append(v.hint)
		elif step=="sap":
			result.merge({"sap":rank,"trigger":"mote","delivery":"root_uptake","writes":"personal_mana"},true)
			labels.append(Sap.FORMS[rank][2])
		elif step=="wood_root":
			var f:Array=Roots.FORMS[rank]
			result.merge({"grove":rank,"energy":f[0],"cooldown":f[1],"delivery":"living_roots","writes":"damage"},true)
			if rank==9:result.apex="grove"
			labels.append(f[5])
		elif step=="meter":
			result.merge({"meter":rank,"trigger":"cooling","writes":"cooldown_allocation"},true)
			labels.append(Meter.HINT[rank])
		elif step=="hunt":
			result.merge({"hunt":rank,"trigger":"pursue","writes":"ground_speed"},true)
			labels.append(Hunt.FORMS[rank][2])
		elif step=="mountain":
			result.merge({"mountain":rank,"trigger":"incoming_hit","writes":"reduce_front_hit"},true)
			labels.append(Mountain.RULES[rank].hint)
		elif step=="needle":
			var n:=Needle.rule(rank)
			result.merge({"needle":rank,"energy":n.cost,"cooldown":n.cd,"delivery":"instant","writes":"windup_clock"},true)
			labels.append(n.hint)
		elif step=="afterlight":
			result.merge({"light":rank,"trigger":"wounded","writes":"recover_wound"},true)
			labels.append(Light.RAYS[rank].hint)
		elif step=="crop":
			var fruit:=Crop.rule(rank)
			result.merge({"crop":rank,"energy":fruit.cost,"cooldown":fruit.cd},true)
			labels.append(fruit.hint)
		elif WINGS.has(step):
			var wing:Array=WINGS[step]
			result.merge({"wing":step,"energy":wing[0],"cooldown":wing[1],"span":wing[2],"speed":wing[3]},true)
			labels.append(wing[4])
		elif step=="coil":
			var f:Array=Coil.FORMS[rank]
			result.merge({"coil":rank,"energy":f[0],"cooldown":f[1],"life":f[2],"delivery":"ground_circuit"},true)
			if rank==9:result.apex="circuit"
			labels.append(f[5])
		elif step=="cinder":
			var c:Array=CINDERS[rank-1]
			result.merge({"cinder":rank,"hit":c[0],"blast":c[1],"trip":c[2],"life":c[3],"heat_rate":c[4],"cooldown":4.2 if rank<6 else 5.0},true)
			labels.append(Cinder.HINTS[rank])
		elif step=="fuel":
			result.merge({"fuel":rank,"trigger":"fire_cast"},true)
			labels.append(FUEL_HINTS[rank])
		elif BANKS.has(step):
			var bank:Array=BANKS[step]
			result.merge({"bank":step,"energy":bank[0],"cooldown":bank[1]},true)
			labels.append(bank[2])
		elif SPARKS.has(step):
			var spark:Array=SPARKS[step]
			result.merge({"spark":step,"hit":spark[0],"energy":spark[1],"cooldown":spark[2],"length":spark[3]},true)
			labels.append(spark[4])
		elif FOLDS.has(step):
			var fold:Array=FOLDS[step]
			result.merge({"fold":step,"reach":fold[0],"energy":fold[1],"cooldown":fold[2],"window":fold[3]},true)
			labels.append(fold[4])
		elif BLOOD_TERMS.has(step):
			var terms:Array=BLOOD_TERMS[step]
			result.merge({"trade":step,"energy":terms[0],"cooldown":terms[1]},true)
			labels.append(terms[2])
		elif WIRES.has(step):
			var wire:Dictionary=WIRES[step]
			result.merge({"wire":step,"energy":wire.cost,"cooldown":wire.cd},true)
			labels.append(wire.hint)
		elif step=="face":
			var f:Array=Face.forms[rank]
			result.merge({"op":"guise","face":rank,"target":"model","delivery":"self","writes":"disguise","energy":f[0],"cooldown":f[1],"span":f[2]},true)
			labels.append(f[4])
		elif step=="earth":
			var f:Dictionary=Earth.forms[str(rank)]
			result.merge({"earth_rank":rank,"energy":f.mana,"cooldown":f.cd,"delivery":"placed_ward","writes":"incoming_damage"},true)
			labels.append(f.hint)
		elif step=="stride":
			var f:Array=Stride.FORMS[rank]
			result.merge({"stride_rank":rank,"energy":f[0],"cooldown":f[1],"span":f[2],"delivery":"ground_stride","writes":"movement"},true)
			labels.append(f[4])
		elif step=="unforge":
			var f:Array=Forge.FORMS[rank]
			result.merge({"unforge":rank,"energy":f[0],"cooldown":f[1],"delivery":"forge_wall","writes":"wall_to_sword"},true)
			labels.append("立五格铁墙；再按，"+f[2])
		elif step=="sword_dragon":
			result.merge({"op":step,"name":"万剑归宗","target":"cursor","delivery":"summon","energy":27,"cooldown":17.0},true)
			labels.append("轻点聚九剑，蓄力可耗尽法力。先收回场上的剑，每把 1 点；新铸每把 3 点。剑龙以你当前移速的 %.1f 倍飞行，剑数不影响速度。每把剑伤敌即碎。"%preload("res://sword_dragon.gd").SPEED_RATIO)
		elif step in ["sword_seed","sword_rain"]:
			result.merge({"op":step,"target":"point","delivery":"field"},true)
			if step=="sword_rain":result.merge({"name":"天女散花","energy":38,"cooldown":12.0},true)
			labels.append("二十四剑依次落下，落地重伤，留场触碰仅造成一成伤害；十五秒内可供归宗收剑" if step=="sword_rain" else "四剑依次落下，各自伤敌，留场十五秒，可供归宗收剑")
		elif "/" in step:
			result.shape = step.get_slice("/",0)
			result.payload = step.get_slice("/",1)
			labels.append(str(SHAPES[result.shape]) + ACTION_NAMES[result.payload])
		elif step in SPECIAL_HINTS:
			result.shape = step
			labels.append(SPECIAL_HINTS[step])
		else:
			result.signature = step
			labels.append(INSTANT_NAMES[step])
	result.summary = "、".join(labels)
	return result
