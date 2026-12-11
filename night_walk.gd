extends RefCounted

const WATCH:=128.0
const STEP:=3.0
# Reach is per movement order, not per tick.
const RULES:=[
	[],[12,2.6,48,2.0,"趁无人目击直走一小段。一旦进入视野或碰到障碍，立即停步。"],
	[10,2.4,96,2.8,"贴着挡弹的实物借影疾走。身旁 20 距离内必须一直有树、石或墙；露面或脱离掩体就停。"],
	[17,3.8,84,2.6,"已被看见时，瞄准一处无人看见的落点，直跑进掩护。允许穿过视线，不允许穿墙；起点未暴露或终点仍被看守时不发动。"],
	[15,3.4,112,3.0,"趁附近敌人起手时抢路：正在读条者暂不计作目击，其他敌人照常看守。读条结束后立即重新判定。"],
	[20,4.5,138,2.8,"从盲区起步，途中一共可穿过 16 距离的暴露地带。重新入影不补回已用额度。"],
	[23,5.0,142,3.0,"只在恰有一名目击者时发动。本次移动忽略这一人的视线；换一人看见你也会截停。并不阻止原目击者出招。"],
	[22,5.2,144,3.0,"在盲区探路。途中第一次被看见，会沿刚走过的直线跑回出发处。回程仍会被地形挡住，受击也会中断；不是传送。"],
	[26,6.0,170,3.0,"移走脚下剩余时间最长的一处暗幕，让它随你沿地面前进。幕的大小和寿命不刷新，停在哪里就留在哪里。近身敌人仍能看破。"],
	[25,7.0,180,3.4,"借活敌的盲区持续疾走。128 距离内至少要有一名活敌，且无人能看见你。途中可右键或推摇杆续指方向，不限总路程、不再耗蓝；被看见或离开看守范围立即停下。"]
]

static func context(g,a:Vector2,b:Vector2) -> Dictionary:
	var box:=Rect2(a,Vector2.ZERO).expand(b).grow(WATCH+2)
	var c:={"foes":[],"props":[],"walls":[],"veils":[],"screens":g.Catalog.Program.Curtain.screens(g)}
	for e in g.enemies:
		if e.hp>0 and box.has_point(e.p):c.foes.append(e)
	for prop in g.props:
		if prop.r>0 and box.grow(prop.r).has_point(prop.p):c.props.append(prop)
	for tile in g.walls:
		if tile.get("hp",1)>0 and box.intersects(tile.box):c.walls.append(tile)
	for f in g.floods:
		if f.get("veil",false) and f.ttl>0:c.veils.append(f)
	if g.coop.active:c.veils.append_array(g.coop.foreign_veils)
	return c

static func veil_at(p:Vector2,c:Dictionary,own_only:=false) -> Dictionary:
	var best:Dictionary={}
	for v in c.veils:
		if (v.has("end") and v.end<=Time.get_ticks_msec()) or (own_only and v.has("owner")):continue
		if p.distance_squared_to(v.p)<v.r*v.r and v.ttl>best.get("ttl",0):best=v
	return best

static func clear_sight(g,eye:Vector2,foot:Vector2,props:Array,walls:Array,screens:Array,step:=Vector2.ZERO)->bool:
	if g.Catalog.Program.Curtain.blocked(eye,foot,screens,step):return false
	var gap:=eye.distance_to(foot)
	return gap<=.1 or not g.trace_candidates(eye,eye.direction_to(foot),gap,0,0,{},props,walls).blocked

static func observers(g,p:Vector2,c:Dictionary,s:Dictionary) -> Dictionary:
	var count:=0
	var seen:=0
	var id:=-1
	var nearest:=INF
	var witness:=Vector2.INF
	var busy:=false
	var lamp:Dictionary=s.get("field",{})
	var veiled:=not lamp.is_empty() or not veil_at(p,c).is_empty()
	for e in c.foes:
		var gap:=p.distance_squared_to(e.p)
		if gap>WATCH*WATCH:continue
		count+=1
		if s.rank==4:
			var beat:Dictionary=g.coop.needle_beat(e.id) if g.coop.active else g.Catalog.Program.Needle.beat(e)
			if not beat.is_empty():
				busy=true
				continue
		if e.id==s.get("ignore",-1) or (veiled and gap>=g.Details.VEIL_SIGHT*g.Details.VEIL_SIGHT):continue
		if not clear_sight(g,e.p,p,c.props,c.walls,c.get("screens",[]),p-g.player):continue
		if gap<nearest:
			id=e.id
			nearest=gap
			witness=e.p
		seen+=1
	return {"count":count,"seen":seen,"id":id,"busy":busy,"witness":witness}

static func near_cover(p:Vector2,c:Dictionary) -> bool:
	for prop in c.props:
		if p.distance_to(prop.p)<=20+prop.r:return true
	for tile in c.walls:
		var nearest:=p.clamp(tile.box.position,tile.box.end)
		if p.distance_squared_to(nearest)<=400:return true
	return false

static func plan(g,target:Vector2,rank:int,c:Dictionary={}) -> Dictionary:
	var goal:Vector2=g.cast_point(target,RULES[rank][2])
	var p:Vector2=g.player
	var s:={"rank":rank,"origin":p,"goal":goal,"exposed":0.0,"back":false,"error":""}
	if c.is_empty():c=context(g,p,goal)
	var eye:=observers(g,p,c,s)
	if g.fly_left>0:s.error="夜步须先落地"
	elif p.distance_to(goal)<3:s.error="请指出要走的方向"
	elif rank==3:
		if eye.seen==0 or observers(g,goal,c,s).seen>0:s.error="须从敌人视野内跑向盲区"
		elif g.trace_candidates(p,p.direction_to(goal),p.distance_to(goal),0,7,{},c.props,c.walls).blocked:s.error="入影的直路被挡住了"
	elif rank==6:
		if eye.seen!=1:s.error="起步时须恰有一名目击者"
		else:s.ignore=eye.id
	elif rank==8:
		s.field=veil_at(p,c,true)
		if s.field.is_empty():s.error="脚下没有可以移走的暗幕"
		elif eye.seen>0:s.error="近身敌人已看破暗幕"
	elif eye.seen>0:s.error="起点已被看见"
	elif rank==9 and eye.count==0:s.error="附近没有可借盲区的活敌"
	elif rank==4 and not eye.busy:s.error="附近没有正在起手的敌人"
	elif rank==2 and not near_cover(p,c):s.error="需要贴近树、岩石或墙"
	return s

# Both the reticle and locomotion walk the same segment. Only the caller commits position/veil.
static func trace(g,p:Vector2,s:Dictionary,budget:float,c:Dictionary) -> Dictionary:
	var dir:=p.direction_to(s.goal)
	var distance:=minf(budget,p.distance_to(s.goal))
	var stop:=""
	var witness:=Vector2.INF
	var exposed_at:=p
	if s.rank==8 and not c.veils.any(func(v):return is_same(v,s.field)):stop="暗幕已散"
	if not s.back and stop=="":
		var current:=observers(g,p,c,s)
		if s.rank==9 and current.count==0:stop="已离开看守范围"
		elif current.seen>0 and s.rank not in [3,5]:
			stop="被敌人看见"
			witness=current.witness
	while distance>0.00001 and stop=="":
		var step:=minf(STEP,distance)
		var next:=p+dir*step
		if g.trace_candidates(p,dir,step,0,7,{},c.props,c.walls).blocked:stop="前方有阻挡"
		elif not s.back:
			var eye:=observers(g,next,c,s)
			if s.rank==9 and eye.count==0:stop="已离开看守范围"
			elif s.rank==2 and not near_cover(next,c):stop="已离开掩体"
			elif eye.seen>0 and s.rank!=3:
				if s.rank==5:
					var allowed:=minf(step,16.0-s.exposed)
					s.exposed+=allowed
					if allowed<step:
						p+=dir*allowed
						stop="穿光距离已用尽"
				else:stop="被敌人看见"
				if stop!="":
					witness=eye.witness
					exposed_at=next
		if stop!="":break
		p=next
		distance-=step
	return {"p":p,"stop":stop,"witness":witness,"exposed_at":exposed_at}
