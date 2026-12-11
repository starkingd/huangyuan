extends RefCounted

const LINK:=96.0
const SPEED:=160.0
const HOLD:=0.75
const HINTS:=["","",
	"只听火矢，不因敌人接近起火。",
	"活目标踩到内圈即起火。",
	"活目标先踩入内圈，再退出到爆风范围内才起火。",
	"同一活目标在内圈连续停留 0.75 秒才起火；离开重新计时。",
	"内圈同时有两名活目标，且从炉心看相隔至少 120 度才起火。",
	"只感应内圈正在起手、尚未打出招式的目标。",
	"敌人近身也不起火；能接住 96 距离内自己任意伏烬传来的火，可接力下一枚借烬。",
	"活目标踏入内圈即起火。爆开时向 96 距离内自己的每枚伏烬传火，可逐炉接力。"]

static func feeds(from_rank:int,to_rank:int)->bool:
	return from_rank==9 or to_rank==8

static func clear_line(g,a:Vector2,b:Vector2)->bool:
	return g.unobstructed(a,b,LINK)

# Return the first instant in this step that the pressure condition is met.
static func trigger(g,m:Dictionary,dt:float)->float:
	if m.get("lit",false):return 0.0
	var rank:int=m.ember
	if rank in [2,8]:return INF
	var inner:float=m.r*m.r
	if rank in [1,3,9]:
		return INF if g.nearest_living(m.p,m.r,[]).is_empty() else 0.0
	var occupants:Dictionary={}
	var prev:Dictionary=m.get("inside",{})
	var rays:Array[Vector2]=[]
	var due:=INF
	for e in g.enemies:
		if e.hp<=0:continue
		var delta:Vector2=e.p-m.p
		var d:=delta.length_squared()
		if d>inner:
			if rank==4 and prev.has(e.id) and d<=float(m.seal_spec.program.blast)**2:due=0
			continue
		match rank:
			4:occupants[e.id]=true
			5:
				var age:float=prev.get(e.id,0.0)
				occupants[e.id]=age+dt
				if age+dt>=HOLD:due=minf(due,maxf(0,HOLD-age))
			6:
				if d<.01:continue
				var dir:=delta.normalized()
				for other in rays:
					if other.dot(dir)<=-.5+.00001:return 0.0
				rays.append(dir)
			7:
				if not g.Catalog.Program.Needle.observed(g,e).is_empty():return 0.0
	if rank in [4,5]:m.inside=occupants
	return due

# A pending wick belongs to its destination. Consuming the destination consumes every competing wick.
static func advance(g,mines:Array,dt:float)->void:
	var queue:Array=[]
	for m in mines:
		var when:=trigger(g,m,dt)
		if when<=dt:queue.append({"m":m,"at":when})
		var keep:Array=[]
		for wick in m.get("wicks",[]):
			if not clear_line(g,wick.from,m.p):continue
			if wick.left<=dt+.000001:queue.append({"m":m,"at":minf(dt,wick.left)})
			else:
				wick.left-=dt
				keep.append(wick)
		if m.has("wicks"):m.wicks=keep
	while not queue.is_empty():
		var first:=0
		for k in range(1,queue.size()):
			if queue[k].at<queue[first].at:first=k
		var job:Dictionary=queue.pop_at(first)
		var m:Dictionary=job.m
		var when:float=job.at
		if m.get("spent",false) or when>=m.ttl:continue
		m.spent=true
		var endpoints:=[]
		for dest in mines:
			if dest.get("spent",false) or not feeds(m.ember,dest.ember) or not clear_line(g,m.p,dest.p):continue
			var span:float=m.p.distance_to(dest.p)/SPEED
			var arrival:=when+span
			if arrival>=dest.ttl:continue
			if dest.has("coal"):endpoints.append(dest.coal)
			if arrival<=dt+.000001:queue.append({"m":dest,"at":minf(dt,arrival)})
			else:
				if not dest.has("wicks"):dest.wicks=[]
				dest.wicks.append({"from":m.p,"span":span,"left":arrival-dt})
		g.burst_cinder(m,m.ttl-when,endpoints)
	for m in mines:
		m.ttl-=dt
		if m.get("spent",false) or m.ttl<=0:g.floods.erase(m)
