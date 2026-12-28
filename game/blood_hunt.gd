extends RefCounted

# Detection radius, grounded speed multiplier, and the one condition for each form.
const FORMS:=[
	[],[],[96,1.35,"只要前方有负伤目标，就能循血赶路。"],
	[136,1.8,"附近恰有一名看得见的伤员时才能追。第二名可见伤员即使在身后，也会混淆气味。"],
	[144,1.75,"能隔着一名满血敌人追它身后的伤员。两名挡路者仍能盖住血线；实墙照常挡住。"],
	[148,2.0,"以伤追伤：只有自己的生命百分比严格低于对方时，才能追这名伤员。"],
	[164,2.4,"以自己的缺血量为界：负伤目标的剩余生命不超过你缺失的生命时，才可追上去。"],
	[174,2.7,"亲手击杀后有 3 秒可追下一名伤员。队友补刀不开窗，连续亲手击杀只刷新时间。"],
	[168,2.2,"能隔着挡弹树石或实墙闻到伤员。脚下仍要走能通的路，背离目标绕障时没有加速。"],
	[224,3.0,"把目标缺失的真血换成你能多追的距离：每少 1 点生命，最多多走 1 距离。只在向它赶路时支取；其他人受的伤不能付这段路。"]]
const CONTACT:=12.0
const CONE:=0.8660254 # cos(30 degrees)
var rank:=0
var last_kill:=-INF
var quarry:Dictionary={}
var chase_factor:=1.0

func configure(next:int) -> void:
	if rank!=next:
		rank=next
		last_kill=-INF
		quarry={}

static func reserve(e:Dictionary) -> float:
	return maxf(0,e.max_hp-e.hp-e.get("hunt_spent",0.0))

static func sight(g,e:Dictionary) -> bool:
	var delta:Vector2=e.p-g.player
	return delta.is_zero_approx() or not g.trace_ray(g.player,delta.normalized(),delta.length(),0).blocked

static func screened(g,e:Dictionary,allow:int) -> bool:
	var d:Vector2=e.p-g.player
	var n:=d.length()
	var forward:=d/n
	for body in g.enemies:
		if body.hp<=0 or body.hp<body.max_hp:continue
		var gap:Vector2=body.p-g.player
		var along:=gap.dot(forward)
		if along>0 and along<n and absf(gap.cross(forward))<=10:
			allow-=1
			if allow<0:return true
	return false

func pick(g,dir:Vector2) -> Dictionary:
	if rank<2 or g.fly_left>0 or (rank==7 and g.clock-last_kill>=3):return {}
	var best:Dictionary={}
	var best_dot:=-1.0
	var best_gap:=INF
	var count:=0
	var radius:float=FORMS[rank][0]
	for e in g.enemies:
		if e.hp<=0 or e.hp>=e.max_hp:continue
		var delta:Vector2=e.p-g.player
		var gap:=delta.length_squared()
		if gap>radius*radius:continue
		if rank==3:
			if not sight(g,e):continue
			count+=1
			if count>1:return {}
		if gap<=CONTACT*CONTACT or delta.dot(dir)<=CONTACT:continue
		var dot:=delta.normalized().dot(dir)
		if dot<CONE or dot<best_dot or (dot==best_dot and (gap>best_gap or (gap==best_gap and not best.is_empty() and e.id>=best.id))):continue
		if rank==5 and g.health*e.max_hp>=e.hp*g.max_health():continue
		if rank==6 and e.hp>g.max_health()-g.health:continue
		if rank==9 and reserve(e)<=.0001:continue
		if rank not in [3,8] and not sight(g,e):continue
		if screened(g,e,1 if rank==4 else 0):continue
		best=e
		best_dot=dot
		best_gap=gap
	return best
