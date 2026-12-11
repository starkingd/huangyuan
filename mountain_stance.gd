extends RefCounted

const RULES:=[
	{}, {},
	{"half":60,"hint":"迎面每一击减去 4 点伤害；小于 4 点的也可全数卸掉。"},
	{"half":60,"hint":"背后 28 距离内有挡弹的树、岩石或墙格时，正面来袭减伤 50%。背后空旷不生效。"},
	{"half":50,"wait":0.65,"hint":"停步蓄势 0.65 秒，下一记正面来袭减去最多 14 点伤害。接住后须在原地重新蓄势。"},
	{"half":55,"hint":"左右两肩沿横向各 32 距离内都要有挡弹的树、岩石或墙格，正面来袭才减伤 70%。缺一侧就失效。"},
	{"half":70,"hint":"用第一击记住来向，不减伤。站在原地，下一击若仍从上一击方向左右 18 度内到达，减伤 65%。只记正面来袭。"},
	{"half":45,"wait":1.0,"hint":"站定 1 秒后，遇到至少 20 点的正面重击，将它压到 8 点并重新蓄势。轻击不减伤，也不消耗这次机会。"},
	{"half":75,"hint":"先用一记斜前方来袭定下左肩或右肩。下一击改从另一肩来，减伤 80%；同侧连打不减。正中左右 10 度内不参与换肩。"},
	{"half":45,"wait":1.5,"hint":"站稳 1.5 秒后，正前方 90 度内的每一击最多剩 6 点伤害，小于 6 点的不减。挨打不耗架势；迈步、转身、起飞或被推离原地都要重新站稳。"}
]
const TURN_SLOP:=8.0
var rank:=0
var axis:=Vector2.RIGHT
var heading:=Vector2.RIGHT
var held:=0.0
var last_ray:=Vector2.ZERO
var shoulder:=0

func uproot() -> void:
	held=0
	last_ray=Vector2.ZERO
	shoulder=0
	axis=heading

func configure(next:int) -> void:
	if next!=rank:
		rank=next
		uproot()

func face(dir:Vector2) -> void:
	if dir.is_zero_approx():return
	heading=dir.normalized()
	if rank==0 or axis.dot(heading)<cos(deg_to_rad(TURN_SLOP)):
		uproot()

func settle(still:float,airborne:bool) -> void:
	if rank==0:return
	if airborne:uproot()
	else:held=minf(2,held+still)

func supported(g) -> bool:
	if rank==3:return has_rest(g,-axis,28)
	if rank==5:
		var side:=axis.orthogonal()
		return has_rest(g,side,32) and has_rest(g,-side,32)
	return true

func has_rest(g,dir:Vector2,length:float) -> bool:
	var ray:Dictionary=g.trace_ray(g.player,dir,length,0)
	return not ray.tile.is_empty() or not ray.get("prop",{}).is_empty()

func status(g) -> String:
	if g.fly_left>0:return "离地"
	if held+0.000001<RULES[rank].get("wait",0.0):return "立足中"
	match rank:
		3:return "倚崖" if supported(g) else "背后空"
		5:return "守隘" if supported(g) else "缺侧靠"
		6:return "待接招" if last_ray==Vector2.ZERO else "认来向"
		8:return "待接招" if shoulder==0 else ("护左肩" if shoulder>0 else "护右肩")
		9:return "已坐山"
	return "已架稳"

func cut(g,damage:float,origin:Vector2) -> float:
	if rank==0 or g.fly_left>0 or not origin.is_finite() or origin.distance_squared_to(g.player)<0.0001:return 0
	var ray:Vector2=g.player.direction_to(origin)
	var r:Dictionary=RULES[rank]
	if axis.dot(ray)+0.000001<cos(deg_to_rad(r.half)) or held+0.000001<r.get("wait",0.0):return 0
	match rank:
		2:return minf(4,damage)
		3,5:return damage*(0.5 if rank==3 else 0.70) if supported(g) else 0.0
		4:
			held=0
			return minf(14,damage)
		6:
			var same:=last_ray.dot(ray)+0.000001>=cos(deg_to_rad(18))
			last_ray=ray
			return damage*0.65 if same else 0.0
		7:
			if damage<20:return 0
			held=0
			return damage-8
		8:
			var cross_value:=axis.cross(ray)
			if absf(cross_value)<=sin(deg_to_rad(10))+0.000001:return 0
			var side:=1 if cross_value>0 else -1
			var switched:=shoulder==-side
			shoulder=side
			return damage*0.8 if switched else 0.0
		9:return maxf(0,damage-6)
	return 0
