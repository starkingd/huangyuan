extends RefCounted

const Catalog = preload("res://seal_catalog.gd")
const BASE_HIT := {0:24.0, 2:11.0, 3:16.0, 5:19.0, 6:19.0, 12:15.0, 22:38.0}
const CHAIN_PICK := 36.0
const CHAIN_HOP := 64.0
const CHAIN_BASE := [25.0,20.0,15.0]
const MINE_TRIGGER := 24.0
const MINE_LIFE := 6.0
const VEIL_SIGHT := 28
const BEACON := {"radius":68.0,"life":6.0,"period":1.0,"charges":3,"damage":7.0,"flash":0.30}
const EMBER_MINE_RADIUS := 44.0
const COIL_HOP := 48.0
const COIL_BASE := [22.0,16.0,10.0]

static func strength_factor(strength: int) -> float:
	return 1.0 + strength * 0.025

const BASE_TEXT := [
	"直线火矢；命中首个目标或障碍时消失。",
	"在瞄准处横放 5 格岩墙，每格各有 24 生命。本局不会自然消失；重叠只替换被覆盖的旧墙格。",
	"在瞄准点留下半径 48 的水域，持续 5.4 秒。出现时伤害一次；留在水中的目标移速降至 47%。",
	"一次发出三枚火星，分别判定命中。",
	"横放两段岩墙，中间留通道。每段 3 格，每格独立拥有 18 生命；本局不计时，打碎或覆盖才会消失。",
	"浪宽 42，推进 0.92 秒；遇墙局部碎开。每敌只伤一次，移速降至 47%，持续 0.45 秒。",
	"直线飞刃可穿过首个目标，最多命中两个目标。",
	"在落点缠根 2 秒，域内移速降至 13%；截停冲锋、阻止开隙，仍可攻击。",
	"朝瞄准点沿地面奔行 1.15 秒，移速变为 2.2 倍。可右键改道，不能穿墙。",
	"落点附近锁定最近目标，再逐次传给最近的未命中目标。可隔地形传导。",
	"立即恢复 20 生命，不超过生命上限。",
	"脚下半径 40 的暗幕持续 3 秒。幕内仅距你不足 %d 的敌人可发现你；不能躲过已出手的攻击。"%VEIL_SIGHT,
	"半径 44；实际扣除生命的 55% 转为自身治疗。",
	"瞬移最远 124；障碍或目标占据落点则失败。",
	"缓时域持续 3 秒；移动与冲锋降至 46%，蓄力和攻击冷却以 38% 速度推进。",
	"朝瞄准点飞行 1.55 秒，速度为地面基础移速的 1.65 倍。途中忽略地形；结束时若脚下受阻，退回最近记录的安全位置。",
	"跃迁最远 315，允许跨墙，必须有安全落点。",
	"每枚增加 12% 地面移速。",
	"每枚减少 15% 受击伤害，总减伤最多 55%。",
	"未受击满 5 秒后，每枚每秒恢复 2.2 生命。",
	"每枚提高 15% 技能冷却恢复速率。",
	"每装备一枚，你每秒额外恢复 0.6 法力；不会提高法力上限。",
	"陷阱保留 6 秒。敌人进入 24 范围，或自己的火矢从雷心 9 距离内经过时，引爆一次，爆炸半径 44。",
	"半径 50 内的敌人从落点向外退最多 36，受地形阻挡。",
	"假影保留 3 秒。半径 68 内的普通目标中断出招、转向假影；领主与已离手的攻击不受影响。多个假影重叠时先响应最早一个。",
	"击杀目标时，每枚恢复 6 能量。","设置容量 34、持续 4 秒的定点石盾。不能在已有石盾内放置；离开范围不受保护。","治疗泉持续 4 秒，域内每秒恢复 4 生命。",
	"半径 56 内的敌人向落点移动最多 30，受地形阻挡。","连续五格墙；每格 24 生命，持续 11 秒。","芽灯保留 7 秒，第 1 秒和第 2.5 秒各结一果。负伤时靠近至 18 范围自动采收，每果回复至多 8 生命。满血留果，不能隔墙采收；联机时队员共享同一株的两颗果。",
	"电雷保留 6 秒。敌人进入 24 范围时放电，每跳在 48 范围内寻找最近的未命中目标。","奔行 1.15 秒，速度为地面基础速度的 2.2 倍。","烛台保留 6 秒，首击就绪。每击选择半径 68 内最近的存活目标，无视地形；最多 3 击，每击固定 7，间隔 1 秒。无目标不耗灯芯。",
	"沿无人目击的地面直走，不能穿过障碍。","生命须高于 10。支付 10 生命获得至多 14 血盾，上限 24。满盾仍可支付续时；2 秒后每秒衰减 4。","每击杀一个目标，每枚恢复 5 生命。",
	"将范围内的敌人向外迁移 32，落点被占则失败。","落点半径 48 内封锁攻击 2 秒，不禁止移动。",
	"栽下一棵可砍伐的灵木。树在本局永久存在，不跟随角色。",
]
const SIGNATURE := {
	"sparks":"环射四枚，每枚基础伤害 8，受力量加成。",
	"blades":"双刃各造成 8 基础伤害，受力量加成。",
	"backwash":"逆浪宽 38，遇墙局部碎开。每敌受一次 10 基础伤害（受力量加成），移速降至 47%，持续 0.45 秒。",
	"arc":"额外雷链按原雷链伤害的 40% 结算。",
	"siphon":"近身每敌固定扣 6 血，实际失血的 80% 转血盾，最多存 24。",
	"wake":"留下 2 秒风径，敌人移速降至 45%。",
	"ward":"石盾容量 34，半径 38，持续 4 秒；离开范围失效。",
	"spring":"脚下展开 3 秒光域，身处其中每秒回复 4 生命。",
	"roots":"脚下展开 3 秒根域：移速降至 22%，截停冲锋并阻止开隙。",
	"smoke":"原地暗幕持续 3 秒，离开暗幕不再隐蔽。",
	"tempo":"脚下缓时域持续 3 秒，降低敌人攻击冷却恢复速率。",
	"anchor":"四秒内再按同一键免费返回；返程也要有安全落点。",
}
static var PATTERN := {
	"echo":"在落点立即触发一次，0.65 秒后在同一位置再触发一次。",
	"trail":"从起点到落点等距取 4 个位置，同时触发一次；不是沿路依次命中。",
	"vortex":"把落点周围 90 内的目标向中心拉近最多 46，不能穿墙；然后在中心触发一次。",
	"seek":"在落点周围 100 内选最近的至多 3 个目标，在各自当时的位置立即触发一次。",
	"domain":"固定在落点，共触发 %d 次，间隔 %.2f 秒。你走开也不会改变中心。"%[Catalog.Program.DOMAIN_COUNT,Catalog.Program.PULSE_PERIOD],
	"orbit":"共触发 %d 次，间隔 %.2f 秒。每次以你当时所在的位置为中心；已生成的区域留在原地。"%[Catalog.Program.ORBIT_COUNT,Catalog.Program.PULSE_PERIOD],
	"cascade":"锁定落点周围 180 内最近的至多 9 个目标。按距离每隔 0.12 秒启动一处，各在原位置触发两次，间隔 0.55 秒，不追踪移动。",
	"sanctuary":"在你触发时的脚下立即释放一次，再在原处每 0.55 秒释放一次，共 4 次；不会跟着你走。",
	"relay":"起点与落点各设一处阵点，依次相隔 0.12 秒启动。各触发 2 次，间隔 0.55 秒。",
	"network":"从起点到落点等距布置 5 处阵点，相隔 0.12 秒启动。每处触发 5 次，间隔 0.55 秒。"
}
const PAYLOAD := {
	"displace":"将目标向远离你的方向迁移 32；目标落点受阻时不移动。",
	"mend_wall":"每格仍存活的墙恢复 8 生命，不超过该格上限；破碎的墙不会重建。",
	"resource":"你在范围内才回复 5 法力，不超过法力上限。",
	"recover_cd":"你在范围内才将四个主动施法键的剩余冷却各缩短 0.30 秒。",
	"delay":"目标距离下次普通攻击至少还需 1.4 秒；更长的剩余冷却不会缩短。",
	"borrow":"目标距离下次普通攻击至少还需 0.9 秒；命中一个或多个目标，你的四个施法键本次均只减 0.3 秒冷却。",
	"rewind":"记录目标此刻的位置。1.2 秒后将仍存活的目标送回记录点；记录点被地形或角色挡住则不传送。"
}
const SPECIAL := {"wildfire":"点燃落点 50 内最近目标，每 0.5 秒造成基础伤害 6。可传给 48 内未烧过的最近目标，最多涉及 4 个目标、合计 5 击。",
	"tether":"连接落点 50 内最近目标，最多 3 秒，每 0.5 秒造成基础伤害 4。实际扣血的 80% 转为你的血盾（上限 24）；你与目标相距超过 130 即断，已有血盾仍跟着你移动。",
	"interrupt":"半径 48，封锁敌人攻击 2 秒，可打断领主蓄力；不禁止移动。",
	"bastion":"落点生成半径 38 的护阵，持续 4 秒，最多吸收 34 伤害。你走出阵外便不受保护，回到阵内可用剩余护盾；重叠放置不增加容量。"}

static func form_lines(form: Dictionary, strength: int, general := 1.0) -> PackedStringArray:
	var shape: String = form.shape
	if SPECIAL.has(shape):
		return PackedStringArray([SPECIAL[shape]])
	var op: String = form.payload
	var outcome: String = PAYLOAD.get(op,"")
	var radius: float = {"trail":30,"vortex":50,"orbit":Catalog.Program.ORBIT_RADIUS}.get(shape,Catalog.Program.PULSE_RADIUS)
	var reach := "半径 %d"%int(radius)
	if shape=="sanctuary":
		reach = "首次半径 64，后续 42"
	if op in ["burn","drain"]:
		outcome = "%s 内每个目标受到 %.2f 伤害（8 × 力量系数%s，减伤前）。"%[reach,8*strength_factor(strength)*general," × 增幅%.2f"%general if general!=1.0 else ""]
		if op=="drain":
			outcome += "实际扣除生命的 45% 回复给你。"
	elif op=="pierce":
		outcome = "射出一枚飞刃，沿你朝向触发位置的方向前进。每个目标受 %.2f 伤害，最多穿击 3 个目标，遇墙停止。"%(8*strength_factor(strength)*general)
	elif op in ["haste","heal","veil","freeze","root","slow"]:
		outcome = "在触发处留下固定区域（%s），持续 1.25 秒。"%reach + {
			"haste":"你在其中时移速至少为地面基础移速的 1.55 倍。",
			"heal":"你站在其中每秒回复 4 生命，走出即停。",
			"veil":"你站在其中时，只有距离不足 28 的目标能发现你；已发出的攻击仍有效。",
			"freeze":"区域内的目标暂停移动和出招。",
			"root":"目标移速降至 14%，不能冲锋或开隙，但仍可攻击。",
			"slow":"区域内目标移速降至 50%。"}[op]
	elif op=="guard":
		outcome = SPECIAL.bastion
	elif op=="chain":
		outcome = "锁定触发点 36 内最近目标，再在 64 内逐跳寻找未命中目标。三跳基础伤害为 25/20/15 × 42%，受力量加成。"
	else:
		outcome = reach+" 内："+outcome
	return PackedStringArray([PATTERN[shape],"每次效果："+outcome])

static func lines(item: Dictionary, strength: int, affinity := 1.0, general := 1.0) -> PackedStringArray:
	var spec := Catalog.describe(item)
	var result := PackedStringArray([BASE_TEXT[item.id]])
	var factors := ""
	if affinity!=1.0:
		factors += " × 亲和%.2f"%affinity
	if general!=1.0:
		factors += " × 增幅%.2f"%general
	var rate := strength_factor(strength)*affinity*general
	if item.get("rank",1)>=2:
		result.append("%s谱 · %s支"%[Catalog.ITEMS[item.get("root",item.id)].name,Catalog.ITEMS[item.id].name])
	if spec.type=="void_spirit":
		var r:int=item.rank
		result[0]=spec.hint
		result.append("每半秒吸一次：范围内每个敌人受 %.1f 伤害。首领也会受伤，但拉动距离较短。"%[(26 if r==9 else 12+(r-6)*3)*rate])
		result.append("球不会被打碎，也没有倒计时。每秒起耗 5 法力，吞得越多耗得越快。再按技能或法力不足时消失，下次从小球养起。")
		result.append("吞一具尸体长 4 点。"+("吞掉一棵树、一块石头或一格墙长 6 点。" if r>=7 else "")+("每颗 5 点法力球，你得 4 点，它长 1 点。" if r>=8 else ""))
		result.append("球不跟人。手机推本技能摇杆移动球，松手原地停住；电脑用 Alt + 右键指定球的落点。角色走远不会收回球。")
	elif spec.program.has("spring_rank"):
		var r:Dictionary=Catalog.Program.Spring.forms[str(spec.program.spring_rank)]
		result[0]=spec.program.summary
		result.append("瞄准空地放泉，半径 %d，存在 %.1f 秒。每半秒结算一次，1 点水只补 1 生命。本人和队友共用存水，满血、阵亡、隔着树石或实墙不能取水。"%[r.r,r.life])
		if spec.program.spring_rank==9:result.append("例：两名队友分别剩 20/100 和 100/200 生命。一次用满 72 水，先花 30 将前者补到五成，余下 42 按生命上限分 14、28；两人最终都是六成四。独自缺 72 血则可一人全取。")
		result.append("每人最多留一口进阶清泉。另放新泉会舍弃旧泉余水；治疗不吃力量，不回法力，也不继承一转泉的持续回血。")
	elif spec.program.has("bolt"):
		var rank:int=spec.program.bolt
		var f:Array=Catalog.Program.Bolt.FORMS[rank]
		result[0]=spec.program.summary
		if rank==9:
			result.append("每站从脚下 %d 范围内选最远的可达活敌；没有才选最远的可达落剑。跳过已经过的目标，不限段数；没有下一站就停。"%f[2])
			result.append("穿梭速度每秒 %d。雷路首次碰到敌人身体即造成 %.1f 雷伤（基础 %d × 当前伤害系数，减伤前），不限于所选目标。每次施法对同一敌人只伤一次，到站不追加伤害。受击、前路被挡或未碰到的雷点消失会中断；再按可停步。"%[int(Catalog.Program.Bolt.RELAY_SPEED),f[4]*rate,f[4]])
			result.append("常规释放：按住预览接下来的 %d 段，松手出发，不必对准敌人。快捷释放：点按即出发。起步时没有可达雷点，不耗法力，不进冷却。"%Catalog.Program.Bolt.PREVIEW_HOPS)
		else:
			result.append("准星 %d 内选最近雷点。每段最远 %d，去程最多 %d 段，以每秒 %d 距离沿地面移动。只在实际抵达时对所借活敌造成 %.1f 伤害（基础 %d × 当前伤害系数，减伤前）。擦过的旁人不受伤。"%[int(Catalog.Program.Bolt.PICK),f[2],f[3],int(Catalog.Program.Bolt.SPEED),f[4]*rate,f[4]])
			result.append("先找段数最少的无阻路线，起步时定下要借的目标，途中跟它的实际脚下。超出单段距离、目标消失、受击或新墙拦路都会停下，不退已付法力。再次按原键或主动指地可停步；不是瞬移，不免伤。")
		if rank in [6,9]:
			result.append("可借自己或队友已落地的飞剑；下落中或已被归宗收走的剑不能借。")
			result.append("九转踏到哪把就碎哪把；预览路径或途中被打断不会提前碎剑。" if rank==9 else "六转踏刃不消耗飞剑，也不刷新其留场时间。")
		if rank==9:result.append("铁幕尚是墙时不能接雷，化成留剑后才能踏过去。下一处踏点被队友归宗收走，奔雷就会在路上停下。")
		result.append("手机轻点取面朝方向左右 60 度内最近的雷点；拖动按钮则以准星指定终点。")
	elif spec.program.has("sap"):
		result[0]=spec.program.summary
		result.append("落地时每 0.5 秒取一次自己的球，先取距你最近的合格球；每球 5 法力。远取须能收下整笔，不浪费余量。走近拾球照常，碎片不受影响。")
		if spec.program.sap in [2,3,8,9]:result.append("活木指未被摧毁的树，或已经结果、果实尚未采尽且可供借根的芽灯。借根不消耗果实。石头和装饰植物不算。")
		if spec.program.sap==9:result.append("小地图青芽标出有球的活木。例：林下留有 6 颗球，你在首领附近种一株芽灯。它结果后，靠近便可用 3 秒取回 30 法力；有人摘尽芽果就会断供。")
		result.append("普通槽、封存槽和被动槽均可。多枚进阶泉脉只取最高转，不叠加一转的持续回蓝，不产生新球或治疗区。")
	elif spec.program.has("curtain"):
		var rank:int=spec.program.curtain
		result[0]=spec.program.summary
		result.append("持续 %.1f 秒。敌人与角色相隔至少 28、视线实际穿帘时才遮住；首领和小怪同判。人、飞剑和弹体均可穿帘。已经锁好的攻击仍会落下，不要站在预警里。"%spec.program.span)
		result.append("只改变敌人能否发现自己或队友，不减速、不致盲屏幕，也不造成伤害。每人最多维持一幅进阶暗幕，成功重施才替换旧幕。")
		if rank>=7:result.append("支点须是仍在原位的活树、岩石或有生命的墙格，装饰不算。摧毁或替换支点不能让旧帘重新接上。缺少所需支点不扣费、不进冷却。")
		if rank in [7,9]:result.append("以准星为中心，八个方向各取范围内最远的一处作为候选。"+("挑包住准星且面积最大的三角形，面积至少 256；一排直墙围不成阵。" if rank==9 else "从候选中挑相距最远的两处。"))
	elif spec.program.has("passage"):
		var rank:int=spec.program.passage
		result[0]=spec.program.summary
		result.append("起渡前不满足条件不扣费。起渡即扣法力并开始冷却；移动、换下本印或阵亡都使本次作废，不退款。渡法不附送伤害、隐身、免伤或返回机会。")
		if rank!=6:result.append("敌袭扣掉真血会打断；护盾全挡不打断。抵达前重查敌人、队友、地形，不能挤占被封的落脚点。")
		else:result.append("先结算来袭伤害，活着才可能迁跃。献血不是敌袭；若此时落点被封也不能逃生。")
		if rank==9:result.append("起式后改标记不会改航线。可抵达尚未搜过的站点，但须另外交互，撤离仍须守满撤离读条。")
	elif spec.program.has("seat"):
		var rank:int=spec.program.seat
		var r:Dictionary=Catalog.Program.Seats.rules[str(rank)]
		result[0]=spec.program.summary
		result.append("准星最远 148，取准星 %d 内最近的活敌。落点必须能站，且距未迁移的敌人、你和队友至少 12。失败不扣法力、不进冷却。"%r.r)
		result.append("只改位置；不附送伤害、击退、眩晕或打断，也不搬走地上的危险区。抵达后会照常触发新位置的陷阱。")
		if rank==9:result.append("先选准星最近者，再从身边选另一人。交换用两人此刻的脚下，不取出生点；两人至少相隔 12。近端只有首领自己时，不能独自换位。")
	elif spec.program.has("draft"):
		result[0]=spec.program.summary
		result.append("只认敌人实际落下的圆形、环形地面攻击，如领主践踏、换潮或焰弹；挥砍和直线弹道不算。须亲自从危险区跑出，站在外面、顶盾吃招或打断敌人都不借风。")
		result.append("借来的是额外路程，不是传送。2 秒内普通地面行走可提到双倍步速，每多走 1 距离消耗 1 风程；停步不花但照常到期。沿途撞墙不能穿过，不吸收伤害。")
		result.append("多道预警分别判定，所得风程只留较大值。冲刺、飞行、迁跃不计步；已借来的额外步程不再生风。只用所装备的最高转轻羽进阶，不叠加一转轻羽的固定移速。")
	elif spec.program.has("vigil"):
		var f:Dictionary=Catalog.Program.Vigil.forms[str(spec.program.vigil)]
		result[0]=spec.program.summary
		result.append("留光 %.1f 秒，只触发一次。瞄准队友脚下 22 内为他留光，瞄空地或手机轻点照自己。队友须在 148 内且光路无阻；落光后不要求继续瞄准。"%f.life)
		result.append("先算减伤、石盾和血盾，再看余伤是否符合条件。转光不算失血，最多回到满血；不叠加力量、智慧或一转明辉的 20 点治疗。献血、全挡、未命中不触发，不能复活。每人只能施出一盏，也只能受一盏。落空不退法力。")
		if spec.program.vigil==9:result.append("例：剩 9 生命、8 血盾，挨 30 点伤害。血盾先耗尽，余下 22 本会致死，于是不扣血，9 加 22 变为 31。第二击没有命光保护。")
	elif spec.program.has("hours"):
		var rank:int=spec.program.hours
		result[0]=spec.program.summary
		result.append("每枚刻印下次成功施放时，把本次借到的基础秒数加回它自己的冷却；施法仍要付法力。换槽不免债，施放失败不还债，不直接减慢敌人。")
		if rank>=5:result.append("表盘按屏幕方位选槽：上为第一槽，右为第二槽，下为第三槽，左为封存槽。瞄脚下或手机轻点，取可借招式中剩余冷却最长者；相同时取靠前的槽。")
		if rank==9:result.append("例：另三招余 8、5、2 秒。拨向 5 秒的那招后，三招余 3、0、0 秒，下次分别多等 5、5、2 秒。瞄脚下则只让 8 秒的那招就绪。")
		result.append("不能借给借时术、归门、就绪、已借未还、正在等第二段或房间确认的招式。条件不足不付法力、不进冷却。")
	elif spec.program.has("meter"):
		var rank:int=spec.program.meter
		result[0]=spec.program.summary
		result.append("只分配正在冷却的主动招式本来会走的时间。空槽、就绪、被动和待房间确认的刻印不参与。各招总速度不变；只有一招冷却时照常恢复。")
		if rank==7:result.append("救援术指能执行明辉治疗、清泉、芽果、石盾、献血凝盾或血契汲血的招式；它们改成其他能力后不计。")
		if rank in [8,9]:result.append("默认选 Q。按 Shift 加 Q/W/E/R，或在战局面板点技能再指定。切换立即生效，不施法、不重置进度。")
		if rank==9:result.append("例：Q 余 8 秒、W 余 4 秒、E 余 2 秒，指定 Q。无其他加速时 Q 用 2.67 秒就绪；此刻 W 仍余 4 秒，E 仍余 2 秒。四招同时冷却最高四倍。")
		result.append("放入装备槽才生效。二转以上只取最高转，不继承一转的全局加速。")
	elif spec.program.has("hunt"):
		var rank:int=spec.program.hunt
		var hunt:Array=Catalog.Program.Hunt.FORMS[rank]
		result[0]=spec.program.summary
		result.append("前方左右各 30 度、距离 %d 内选最贴近行进方向的伤员，同方向取最近者。地面追速最高为平地步速的 %.2f 倍；不与疾风乘算，荆棘照常减速。"%[hunt[0],hunt[1]])
		result.append("距目标纵向不足 12、转身或停步即不再加速。满血敌人站入追线可遮断气味。不会吸血、伤敌、穿墙或自动靠近。")
		if rank==9:result.append("剩余追程 = 当前缺血量减去你已从这道伤借走的距离，最低为零。换人、换槽不退款；完全康复后再受伤算新伤。队友的真实伤害也能开路，每个追者单独计数。")
		result.append("普通技能槽、封存槽和被动槽均可生效，背包不生效。二转以上多枚只取最高转，不继承一转的击杀回血。")
	elif spec.program.has("tide"):
		var rank:int=spec.program.tide
		var tide:Array=Catalog.Program.Tide.FORMS[rank]
		result[0]=spec.program.summary
		result.append("浪宽 %d，速度 196/秒。正中命中判定按目标脚下，不按贴图大小。当前去程 %.1f，回程每击 %.1f（减伤前）。"%[2*tide[0],tide[1]*rate,tide[2]*rate])
		if rank==6:result.append("每击伤害：用 %.1f 除以命中处仍能通过的水股数。水路一旦截断，即使拆墙也不会恢复。"%[126*rate])
		if rank==8:result.append("七股全部回到同一点，全中 %.1f。回程也会被新墙挡住；横移即可避开汇流点。"%[126*rate])
	elif spec.program.has("night"):
		result[0]=spec.program.summary
		result.append("地面移速 × %.1f，每次指向最远 %d。所有转数都逐步移动，不能穿墙，不清仇恨、不免伤；受击就停。再按本键可提前收步。"%[spec.program.speed,spec.range])
		result.append("目击按距离 128 内活敌与脚下之间的视线判定，不看贴图朝向。实墙和挡弹树石能遮挡；站在暗幕内，只有距离不足 %d 的敌人能看见。伪装并不遮挡视线。"%VEIL_SIGHT)
	elif spec.program.has("mountain"):
		var rock:Dictionary=Catalog.Program.Mountain.RULES[spec.program.mountain]
		result[0]=spec.program.summary
		result.append("正面范围：朝向左右各 %d 度。朝向取实际行走或出手方向，鼠标单独移动不算。原地转向累计超过 8 度卸势。只有脚踏地面才生效。"%rock.half)
		result.append("先算一转厚壳减伤，再算本印，最后扣石盾、血盾和生命。爆炸以爆心为来向，脚下正中或没有来向时不能卸力。不免疫击退。")
		result.append("封存槽、被动槽均生效。二转以上只按最高转结算；放在背包里没有效果。")
	elif spec.program.has("needle"):
		var n:=Catalog.Program.Needle.rule(spec.program.needle)
		result[0]=spec.program.summary
		result.append(("以自己为中心" if n.has("self") else "选落点（最远 148）")+"，判定半径 %d。只看出招者的位置，不看地上的伤害圈。"%n.r)
		result.append("不造成伤害，不封下一招，不追回已飞出的弹体。多段预警只管当前这一段。没有有效起手也耗法力并进入冷却。")
	elif spec.program.has("light"):
		result[0]=spec.program.summary
		result.append("只记敌人实际打掉的生命，不记盾挡的伤或献血。其他治疗先扣余光；不能复活。不返还法力、护盾或技能冷却。")
		result.append("封存槽和被动槽都能生效。装备多枚二转以上的回光，只按最高转结算；换下使生效转数改变时，未收回的余光消失。")
	elif spec.program.has("grove"):
		var rank:int=spec.program.grove
		var r:Array=Catalog.Program.Roots.FORMS[rank]
		result[0]=spec.program.summary
		result.append("每跳最远 80，离落点最多 220。活树和已结果的芽灯可接根；九转芽灯须长满 8 秒。采空、枯萎或砍倒即断。借根不耗果，不必满足采摘条件。")
		result.append("基础 %d × 力量系数%s = %.1f 木伤（减伤前）。每敌只判一次，不附带禁足或减速；根在地下行进，不怕墙。"%[r[2],factors,r[2]*rate])
		if rank<9:result.append("缺少本招所需的活木不会扣法力或进入冷却。")
		else:result.append("没有树也能打落点，但不能向外接力。与队友的芽灯也能接通。")
	elif spec.program.has("crop"):
		var crop:=Catalog.Program.Crop.rule(spec.program.crop)
		result[0]=spec.program.summary
		result.append("存活 %d 秒。负伤后按 F 或点触屏交互键采收；路过和满血都不消耗。队伍共享同一株，采收不占背包，不能带出战局。"%int(crop.life))
		if spec.program.crop==9:result.append("单果治疗 = 8 + 向下取整(96 × 成熟比例的平方)。用已生长秒数除以 8 得到成熟比例，最多为 1。治疗不超过采摘者缺失的生命，溢出不留给下一人。")
	elif spec.program.has("wing"):
		var wing:String=spec.program.wing
		result[0]=spec.program.summary
		result.append("空速为基础地面移速的 %.2f 倍。飞行是连续移动；不能免疫来袭伤害。成功迁跃或换下这枚刻印会结束飞行。到时若脚下有障碍，退至最近记录的安全位置。"%spec.program.speed)
		if wing=="stoop":result.append("基础俯冲伤害 = 24 + 实际飞行距离 × 0.8，最多计 150 距离。当前伤害 %.1f 至 %.1f；每敌只打一次，再按不耗法力。"%[24*rate,144*rate])
		if wing=="upkeep":result.append("快捷：按住键或触屏按钮起飞，松开落地。常规：瞄准确认后起飞，再按原键或按钮落地。法力球仍可补充续航，撤离前须落地。")
	elif spec.program.has("contract"):
		var rank:int=spec.program.contract
		var f:Dictionary=Catalog.Program.Contract.forms[str(rank)]
		result[0]=spec.program.summary
		result.append("准星最远 148，选敌半径 %d。每实际抽掉 2 点生命，自己恢复 1 点；护甲抵掉的和超出目标剩余生命的部分不回血。"%f.r)
		if rank>=6:
			result.append("每人一次最多用 40 点欠血，按最早的伤先扣。%d 点本金 × %d × 力量系数%s，当前最多 %.1f 伤害/人（减伤前）。"%( [40,int(f.rate),factors,40*f.rate*rate] ))
			result.append("每笔从受伤起单独计时 6 秒。只记自己被该目标实际打掉的生命，自行献血、盾挡和队友失血均不算。用过的本金不能再讨，超过本次上限的仍可在到期前讨还。")
			if rank==9:result.append("只需点中一个欠血者，其余欠血者无需在视野或准星内。死者不还债；尚未打过你的敌人即使就在眼前也不受伤。")
		else:result.append("基础%s %d，按当前属性折算 %.1f（减伤前）。无合格目标不消耗法力或冷却。"%["上限" if rank==4 else "总量" if rank==5 else "伤害",f.hit,f.hit*rate])
	elif spec.program.has("channel"):
		var r:Dictionary=Catalog.Program.Channel.forms[str(spec.program.channel)]
		result[0]=spec.program.summary
		result.append("从脚下朝准星开水路，方向固定。浪头每秒前进 200，最长 %d；中线左右各 %d，持续 %.1f 秒。射程看水路，不看鼠标离你多远。"%[r.reach,r.width,r.life])
		result.append("只推已被浪头追上的活敌，每秒最多移动 %d。树石和实墙会截断中线，侧面的障碍也挡水；拆开后浪头才继续推进。"%r.speed)
		result.append("不造成伤害、减速或眩晕，不推队友、掉落物或箱子，不取消已经落定位置的敌方预警。每人只留一条水道，再开即替换。")
	elif spec.program.has("lamp_rank"):
		var rank:int=spec.program.lamp_rank
		var f:Array=Catalog.Program.Lamp.FORMS[rank]
		result[0]=spec.program.summary
		result.append("落点最远 148，存在 6 秒，首拍就绪。每 %.2f 秒可照一次，共 %d 次。空拍不消耗次数，也不积攒连发。树、石、实墙挡光。" % [f[4],f[3]])
		if rank in [4,5,8,9]:result.append("光路长 %d，两侧各宽 8，按每拍落下时的位置判定。%s"%[f[2],"先锁人再转向，主目标一旦离开 94 或失去视线，灯温归零。后排不必在锁定圈内。" if rank==9 else "朝向由你放灯时的角色到准星决定，此后不转。"])
		else:result.append("选敌半径 %d。"%f[2])
		if rank==9:result.append("每人本拍伤害 %.1f / %.1f / %.1f / %.1f（含当前属性，减伤前）。后排刚走进热光，也按同一档结算，不分摊。"%[12*rate,24*rate,48*rate,96*rate])
		elif rank==6:result.append("连续照射同一人：%.1f / %.1f / %.1f，第三拍后保持（减伤前）。"%[17*rate,34*rate,68*rate])
		else:result.append("每名命中者：基础 %d × 力量系数%s = %.1f（减伤前）。"%[f[5],factors,f[5]*rate])
	elif spec.program.has("coil"):
		var rank:int=spec.program.coil
		var f:Array=Catalog.Program.Coil.FORMS[rank]
		result[0]=spec.program.summary
		result.append("埋设 %d 秒。每个命中目标只结算一次：%d × 伤害系数 = %.1f（减伤前）。"%[f[2],f[4],f[4]*rate])
		if rank>=6:result.append("引爆时，雷心与 %d 范围内两名活敌确定面积最大的三角。不是预先锁定目标；队友与召唤物不作电极。"%f[3])
		if rank>=8:result.append("瞄准本印所埋雷心 18 范围再施放：不耗法力，不刷新冷却；围不成阵则雷保留。")
		if rank==9:result.append("有敌进入雷心 24 内会自动引爆。未能合围时只击踩雷者：32 × 伤害系数 = %.1f。"%[32*rate])
	elif spec.program.has("fuel"):
		result[0]=spec.program.summary
		result.append("适用：火矢、星火及其进阶、伏烬及其进阶。只计亲手成功施法，回响不积薪；伏烬在埋下时锁定增伤。多枚薪火只取最高转的增伤条件，原有击杀回能保留。")
	elif spec.program.has("cinder"):
		result[0]=spec.program.summary
		var f:Dictionary=spec.program
		result.append("存在 %d 秒，爆风半径 %d。%s自己的火矢擦过炉芯可直接点火；没有目标也会消耗这枚伏烬。"%[f.life,f.blast,"感应内圈半径 %d。"%f.trip if f.cinder not in [2,8] else ""])
		result.append("基础伤害 %d%s；当前减伤前 %.1f%s。每个目标每炉只受一次。火线和余火本身不造成伤害。"%[f.hit,"，每埋一秒增加 %d，上限三秒"%f.heat_rate if f.heat_rate else "",f.hit*rate," 至 %.1f"%((f.hit+3*f.heat_rate)*rate) if f.heat_rate else ""])
		if f.cinder>=8:result.append("地火每秒前行 160，传满 96 距离需要 0.6 秒。火到之前树、石或实墙截断连线，此路熄灭；另一条通路仍可点燃同一炉。")
	elif spec.program.has("bank"):
		result[0]=spec.program.summary
		result.append("每格独立 18 生命，无自然时限。每格分别阻挡移动和弹道；新的墙格只会替换重叠的旧格。")
		if spec.program.bank=="door_bank":result.append("再按免费移门，不重置冷却。移走的是原板，保留剩余生命；不能挪用队友的板或补回被打碎的格。旧洞内有人或有墙时不能合门。")
		if spec.program.bank=="door_bank":result.append("冷却结束后，瞄准远离旧墙的空地可按正常消耗另立一关。旧墙仍在，但只有最新一关能移门。")
	elif spec.program.op=="guise":
		result[0]=spec.program.summary
		result.append("取形距离 148，持续 %d 秒。只改变外形和敌人是否主动锁定你，不复制能力。造成伤害或受到攻击即现形；已经出手的攻击仍会落下。"%spec.program.span)
		if spec.program.face>=8:result.append("只在变身那一刻检查目击：敌人距你不超过 145，视线未被树石、墙格或暗帘挡住。普通暗幕内须近于 28 才能目击。事后拆墙不改结果；认出你的敌人血条旁会出现眼睛。")
		else:result.append("首领不会受骗。即使骗过一只怪物，也不会抹掉地上已有的预警。")
		if spec.program.face==9:result.append("小怪、首领、队友、地图景物、墙格、掉落物和地上术具都可取形。借箱不会产物资，借墙也不挡路。")
	elif spec.program.has("spark"):
		result[0]=spec.program.summary
		if spec.program.spark=="focus_fan":
			var unit:float=spec.program.hit*rate
			result.append("同轮命中同一目标的五击依次为 %.1f / %.1f / %.1f / %.1f / %.1f，共 %.1f（计入当前属性，减伤前）。另一轮、另一名目标都重新计数。"%[unit,2*unit,3*unit,4*unit,5*unit,15*unit])
		else:result.append("火星各自碰撞，每颗只击中一个目标。每击基础 %d × (1 + 力量 %d × 2.5%%)%s = %.2f（减伤前）。"%[spec.program.hit,strength,factors,spec.program.hit*rate])
		result.append("每颗总路程最多 %d。沿途遇墙即止，不会跳过掩体在折点重新生成。"%spec.program.length)
		if spec.program.spark in ["shear_fan","parallel_fan","lotus_fan","cross_fan"]:result.append("有寻敌功法时，规定的转折先完成，再开始追踪。")
		if spec.program.spark=="focus_fan":result.append("快捷：按住技能键、松键射出；常规：进入瞄准后左键射出；触屏：按住按钮、拖动选方向，松手射出。")
	elif spec.program.has("fold"):
		result[0]=spec.program.summary
		var reach:float=spec.range
		if reach>0:result.append("首次瞄准距离 %d；只改变位置，不对途中或落点造成伤害。"%roundi(reach))
		if spec.program.window!=0:result.append("第二次施放不耗法力。落点被占或地形封死时不移动、不消耗门；换下刻印会关闭它。")
		if spec.program.fold=="home_fold":result.append("小地图标出自己的门址。回门后重新冷却 20 秒；不能在引导撤离时回门，也不能靠回门完成撤离。")
	elif spec.program.has("trade"):
		result[0]=spec.program.summary
		if spec.program.trade=="blood_stake":result.append("瞄自己押 4，瞄到 148 距离押 30。手机常规施法拖得越远押得越多；快捷轻点押 4。")
		result.append("血盾跟随角色，先石盾、后血盾、最后扣生命。盾量不吃力量或伤害亲和；已押的生命不会因盾自然消失而返还。")
		if spec.program.trade in ["red_stitch","red_line","last_life","double_hide","blood_stake"]:result.append("当前血盾超过 24 时，普通汲血不再给它加盾或续时。")
		if spec.program.trade not in ["hold_thread","double_hide"]:result.append("购盾后至少 2 秒不衰减，之后每秒失去 4 盾。")
		else:result.append("停留期结束后每秒失去 4 盾。")
		if spec.program.trade=="patch_hide":result.append("血盾上限 24，所需生命向上取整。")
	elif spec.program.has("wire"):
		var wire:Dictionary=Catalog.Program.WIRES[spec.program.wire]
		result[0]=wire.hint+"。"
		result.append("首击选瞄准点 %d 内最近目标；续跳半径 %d。放空不耗法力，也不进入冷却。"%[int(CHAIN_PICK),wire.hop])
		var amounts:=PackedStringArray()
		var bases:=PackedStringArray()
		for hit in wire.hits:
			bases.append(str(hit))
			amounts.append("%.2f"%(hit*rate))
		result.append("各击基础 %s × (1 + 力量 %d × 2.5%%)%s。"%[" / ".join(bases),strength,factors])
		result.append("完整路径各击：%s（减伤前）。"%" / ".join(amounts))
		if spec.program.wire=="isolated":
			result.append("只有一人：%.2f；两人：%.2f / %.2f。总雷劲不随人数增加。"%[96*rate,32*rate,64*rate])
		elif spec.program.wire=="terminal":
			result.append("不足三人也会在最后一人结算 %.2f，其余人不触发受击。"%(84*rate))
		elif spec.program.wire=="return_arc":
			result.append("没有第二人时只有首击。首人若已阵亡，折返不改打旁人。")
	elif spec.program.has("plant_rank"):
		var rank:int=spec.program.plant_rank
		var t:Array=Catalog.Program.Forest.forms[rank]
		result[0]=t[6]
		if rank==9:
			result.append("轻点半径 70，每吟唱 1 秒增加约 157，3 秒满圈 540。以自己为圆心，小地图同步显示。重复释放不会复制已醒的树，圈内无树不耗法力。")
			result.append("树兵继承该树剩余生命，失去原树阵。步速 76，近身每 1.25 秒造成 16 基础伤害；若目标仍存活，反击使树失去 8 生命（首领 18）。没有敌人时随你移动。")
		else:
			result.append("真树 %d 生命，树荫半径 %d，留在本局直到被摧毁或唤醒。每位施术者最多同时栽 8 棵，满额不覆盖；同种增益取最高，不叠加。"%[t[2],t[3]])
	elif spec.program.has("earth_rank"):
		var rank:int=spec.program.earth_rank
		var f:Dictionary=Catalog.Program.Earth.forms[str(rank)]
		result[0]=f.hint
		result.append("落点最远 148；半径 %d，石力 %d，最长 %d 秒。每拦 1 点伤害耗 1 石力，耗尽后余伤继续结算个人减伤、普通石盾和血盾。"%[f.r,f.hp,f.life])
		result.append("自己和队友共用这份石力。同一人新立进阶石阵会撤掉旧阵；多人的阵重叠时，一击只用符合条件且剩余石力最多的一座。")
		if rank==9:result.append("再按免费：瞄自己或 148 内队友，选中其脚下 26 范围。不能移到任意空地；移阵不会打断敌人的出招。")
	elif spec.program.has("stride_rank"):
		var rank:int=spec.program.stride_rank
		result[0]=spec.program.summary
		result.append("最长 %.1f 秒，符合条件时最高为正常步速的 %.2f 倍。只计实际跑过的路，荆棘仍减速。起飞或被移到别处会断风；没有伤害、减速场或无敌。"%[spec.program.span,Catalog.Program.Stride.FORMS[rank][3]])
		if rank==9:result.append("没有支点时每转 45 度损失半条风势；折返超过 135 度即使贴墙也保不住。支点在来路与去路内夹角的平分线上。")
	elif spec.program.get("unforge",false):
		result[0]=spec.program.summary
		result.append("每块铁板 24 生命，最多挡 11 秒。再按免费，不重置冷却；只拆亮起的格子。每块原地留一柄白剑，持续 15 秒，没有额外爆炸。被摧毁或覆盖的旧板不再算数。")
		if spec.program.unforge>=8:result.append("从本印的铁板起势，可以接到自己用其他刻印筑的铁墙。中间缺一格、只碰斜角、土墙或队友的铁墙都不能传过去。")
		if spec.program.unforge in [2,3,5,8,9]:result.append("点选铁板的范围为 157。手机拖动按钮指定铁板；轻点时，九转只卸本印，其余需要点板的招式选离你最近的本印铁板。")
		result.append("目标身体碰到剑尖 3 范围时，每剑独立造成 %.2f 伤害（9 × 力量系数%s，减伤前），同一目标每 1.5 秒最多一次；可用万剑归宗收回。"%[9*rate,factors])
	elif spec.type=="sword_dragon":
		var rules:=preload("res://sword_dragon.gd")
		result[0]="剑龙追随鼠标；触屏可在战场上拖动引导。"
		result.append("轻点固定聚 %d 剑。全图留剑按距自己由近到远收取，每把 1 法力；不足才新铸，每把 3 法力。凑不齐九剑不施放。指挥距离 %d，最长 %d 秒。"%[rules.COUNT,int(rules.REACH),int(rules.LIFE)])
		result.append("蓄力 2 秒可用尽当前法力。条上刻线是全图留剑收齐的时刻；过线后加的是新剑。松手前取消不扣费，蓄满会烧尽不足再铸一把的余量。")
		result.append("每剑 %.0f × (1 + 力量 × 2.5%%)%s = %.2f 伤害（减伤前）。"%[rules.DAMAGE,factors,rules.DAMAGE*rate])
		result.append("每剑一旦造成伤害立即破碎，未造成伤害不消耗。全部破碎即收招。地上的留剑不受此规则影响。")
		result.append("剑龙飞行速度始终是你当前移速的 %.1f 倍。敏捷、功法和技能加成都算在内。你加速或减速，剑龙也会跟着变；停步时它照常飞行。"%rules.SPEED_RATIO)
	elif spec.type=="sword_rain":
		var rules:=preload("res://sword_field.gd")
		result[0]="24 把剑依次落在半径 96 的区域，留场 15 秒。落地时剑尖 12 范围碰到敌人身体即命中；之后只在身体贴近剑尖 3 范围时造成触碰伤害。"
		result.append("落地瞬间：每剑 %.2f 伤害（%d × 力量系数%s，减伤前）。"%[rules.RAIN_IMPACT*rate,int(rules.RAIN_IMPACT),factors])
		result.append("落地后触碰：每剑 %.2f 伤害（%d × 同一系数）。同一把剑对同一目标至少间隔 1.5 秒；后来走入的目标只受触碰伤害。"%[rules.RAIN_CONTACT*rate,int(rules.RAIN_CONTACT)])
	elif spec.type=="sword_seed":
		result[0]="每剑落地时伤敌，留场 15 秒；靠近同一把剑每 1.5 秒最多再伤一次。"
		result.append("4 剑，散布半径 25，每剑伤害 9 × 力量系数%s = %.2f（减伤前）。"%[factors,9*rate])
	elif item.id in [9,31]:
		var bases := CHAIN_BASE if item.id==9 else COIL_BASE
		var hits := PackedStringArray()
		for base in bases:
			hits.append("%.2f"%(float(base)*rate))
		if item.id==9:
			result.append("首击半径 %d，续跳半径 %d。"%[int(CHAIN_PICK),int(CHAIN_HOP)])
		result.append("基础 %d / %d / %d × (1 + 力量 × 2.5%%)"%bases+factors)
		result.append("三跳伤害：%s（减伤前）"%" / ".join(hits))
	elif BASE_HIT.has(item.id):
		var base: float = BASE_HIT[item.id]
		result.append("单击伤害：%d × (1 + %d × 2.5%%)%s = %.2f（减伤前）" % [base, strength, factors, base * rate])
	elif item.id==33 and general!=1.0:
		result.append("每击伤害：%d × 增幅%.2f = %.2f（减伤前，不受力量影响）。"%[BEACON.damage,general,BEACON.damage*general])
	if spec.program.signature != "":
		result.append(SIGNATURE[spec.program.signature])
	if spec.program.shape != "":
		result.append_array(form_lines(spec.program,strength,general))
	if not spec.program.weave.is_empty():
		result.append_array(form_lines(spec.program.weave,strength,general))
	if spec.type == "passive" and spec.program.trigger in ["kill","equipped_cast"]:
		result.append("装入技能槽、封存槽或被动槽后，属性和被动都自动生效。放在背包里不生效。" + (("击败目标时触发追加效果。" if spec.program.trigger == "kill" else "成功施法时触发追加效果，同类触发共用 4 秒间隔。") if item.get("rank",1) > 1 else ""))
	elif spec.program.trigger == "detonate" and item.get("rank",1) > 1 and not spec.program.has("cinder") and not spec.program.has("apex"):
		result.append("附加效果在陷阱引爆时触发。")
	return result
