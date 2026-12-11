extends RefCounted

# Mana, cooldown, duration, highest pace relative to an ordinary stride.
const FORMS:=[
	[],[],
	[12,3.0,2.5,2.7,"抢出最初 36 距离的快步。可以分段走，停步不浪费剩余步数；走完或超时即止。"],
	[15,4.0,2.2,2.5,"记住起手方向。之后朝它左右 15 度内跑才有顺风，偏离即恢复步速，重新对准还能借风。"],
	[16,4.5,3.5,2.8,"记住起步点。离开时是平步，朝起点左右 30 度内折返才有快步；起点周围 6 范围内不加速。时限内可再次折返。"],
	[18,5.0,3.0,2.55,"贴檐跑。沿前进方向的正左或正右 22 内有真墙、树或岩石就加速。正面迎墙不算。"],
	[21,6.0,3.0,3.4,"穿双壁之间的风廊。左右两侧各 32 内都须有真掩体，缺一面便回到步速；地图边界不算墙。"],
	[22,7.5,4.0,2.6,"走满 96 距离蓄满。跑动中转直角会散尽风势；主动停一步可把风势留下，再朝新方向起跑。停步不延长时限。"],
	[24,8.0,4.0,2.8,"在弯内 28 内有真实支点时，急转 60 至 135 度，接下来 54 距离得快步。可再次借弯，余量不叠加。"],
	[26,10.0,4.0,3.0,"直走 96 距离蓄满风势。空地转直角会失速；借弯内 28 内的墙格或树石拐弯，可带着全速出弯。不穿墙，停步散势。"]
]
const FULL:=96.0
const PEG:=28.0
var rank:=0
var stock:=0.0
var heading:=Vector2.ZERO
var axis:=Vector2.RIGHT
var origin:=Vector2.ZERO
var foot:=Vector2.ZERO

func begin(r:int,p:Vector2,dir:Vector2)->void:
	rank=r;origin=p;foot=p;axis=dir;heading=Vector2.ZERO
	stock=36.0 if r==2 else 0.0

static func support(g,p:Vector2,d:Vector2,reach:float)->Vector2:
	var line:Dictionary=g.trace_ray(p,d,reach,0,0.0)
	return line.end if not line.prop.is_empty() or not line.tile.is_empty() else Vector2.INF

static func inside_corner(g,p:Vector2,incoming:Vector2,outgoing:Vector2,min_turn:float)->Vector2:
	if incoming.is_zero_approx() or outgoing.is_zero_approx():return Vector2.INF
	var angle:=absf(incoming.angle_to(outgoing))
	if angle<min_turn-.000001 or angle>deg_to_rad(135)+.000001:return Vector2.INF
	return support(g,p,(outgoing-incoming).normalized(),PEG)

func read(g,p:Vector2,d:Vector2)->Dictionary:
	if d.is_zero_approx():d=heading if not heading.is_zero_approx() else axis
	var bank:=stock
	var fast:=false
	var cap:=INF
	var peg:=Vector2.INF
	match rank:
		2:fast=bank>.0001
		3:fast=d.dot(axis)>=cos(deg_to_rad(15))-.000001
		4:
			var gap:=p.distance_to(origin)
			fast=gap>6.0001 and d.dot(p.direction_to(origin))>=cos(deg_to_rad(30))-.000001
			if fast:cap=gap-6
		5,6:
			var side:=d.orthogonal()
			var span:=22.0 if rank==5 else 32.0
			var one:=support(g,p,side,span).is_finite()
			fast=(one or support(g,p,-side,span).is_finite()) if rank==5 else (one and support(g,p,-side,span).is_finite())
		7,8,9:
			var angle:=absf(heading.angle_to(d)) if not heading.is_zero_approx() else 0.0
			if rank>=8 and angle>.0001:
				peg=inside_corner(g,p,heading,d,deg_to_rad(60) if rank==8 else .0001)
			if rank==8:
				if peg.is_finite():bank=54.0
				fast=bank>.0001
			elif not peg.is_finite():bank=maxf(0,stock-FULL*angle/(PI/2))
	if rank in [2,8] and fast:cap=bank
	var top:float=FORMS[rank][3]
	var factor:=lerpf(1.0,top,bank/FULL) if rank in [7,9] else (top if fast else 1.0)
	return {"bank":bank,"factor":factor,"cap":cap,"peg":peg}

func walk(g,p:Vector2,next:Vector2,planned:Vector2,sample:Dictionary)->void:
	var d:=p.direction_to(next)
	if not d.is_equal_approx(planned):sample=read(g,p,d)
	if sample.peg.is_finite() and absf(heading.angle_to(d))>=PI/4-.000001 and (rank==8 or stock>=FULL*.5):
		var points:=PackedVector2Array([p-heading*18,p,p+d*18,sample.peg])
		g.arcs.append({"wind_bend":true,"points":points,"ttl":.45})
		if g.coop.active:g.coop.apex_effect("wind_bend",points,rank)
	var length:=p.distance_to(next)
	match rank:
		2,8:stock=maxf(0,sample.bank-length)
		7,9:stock=minf(FULL,sample.bank+length)
	heading=d;foot=next

func stop()->void:
	if rank in [8,9]:stock=0
	heading=Vector2.ZERO
