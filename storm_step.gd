extends RefCounted

const Needle=preload("res://time_needle.gd")
const Contact=preload("res://foe_contact.gd")
const SPEED:=430.0
const RELAY_SPEED:=880.0
const PICK:=22.0
const PREVIEW_HOPS:=4
# Mana, cooldown, single hop, maximum outbound hops, contact damage.
const FORMS:={
	2:[14,2.4,96,1,22,"借一名活敌引雷，停在来向一侧，距它 12。"],
	3:[17,3.2,92,1,26,"穿过所选活敌，停在它身后 16。背后被堵不能出发。"],
	4:[17,3.0,106,1,24,"沿斜线切到活敌侧面 16。准星偏在哪侧就落在哪侧，瞄正取顺时针侧。"],
	5:[22,4.0,80,2,26,"必须借另一名活敌走满两段，孤身目标不能起式。两人各吃一次接触雷伤。"],
	6:[23,4.6,94,2,30,"可直取一人或一把落地飞剑；若需中转，只能踏剑接第二段，不损耗剑。"],
	7:[26,5.2,90,3,34,"借正在准备攻击的活敌接力，最多三段；终点无须准备攻击。中转者收招即断。"],
	8:[29,7.0,84,2,40,"借活敌去而复返，去程最多两段。抵达终点才沿各落脚点折回出发处，回程不再伤敌。"],
	9:[32,8.5,76,0,38,"每站先穿向 76 内最远的可达活敌，没有才借最远的可达落剑。雷路碰到敌人即造成伤害，每敌每次施法一次；踏到的剑立即碎裂。"],
}

static func windup(g,e:Dictionary)->bool:
	return not Needle.observed(g,e).is_empty()

static func poles_in(g,rank:int,reach:float)->Array[Dictionary]:
	var poles:Array[Dictionary]=[]
	for e in g.enemies:
		if e.hp>0 and e.p.distance_squared_to(g.player)<=reach*reach:poles.append(e)
	if rank in [6,9]:
		for s in g.swords.planted:
			if s.age>=0 and s.age<g.swords.LIFE and s.p.distance_squared_to(g.player)<=reach*reach:poles.append(s)
	return poles

static func tap_target(g,rank:int,reach:float)->Vector2:
	var dir:=Vector2(float(g.facing),0)
	var goal:Vector2=g.player+dir*reach
	var nearest:=INF
	for pole in poles_in(g,rank,reach):
		var delta:Vector2=pole.p-g.player
		if delta.length_squared()<1 or delta.normalized().dot(dir)<0.5:continue
		if delta.length_squared()<nearest:
			nearest=delta.length_squared()
			goal=pole.p
	return goal

static func landing(a:Vector2,b:Vector2,rank:int,side:int,final:bool,steel:bool)->Vector2:
	if rank==9 or not final or steel:return b
	var d:=a.direction_to(b)
	if rank==3:return b+d*16
	if rank==4:return b+Vector2(-d.y,d.x)*side*16
	return b-d*minf(12,a.distance_to(b)*0.5)

static func nearer(a:Dictionary,b:Dictionary,aim:Vector2)->bool:
	var da:float=a.p.distance_squared_to(aim)
	var db:float=b.p.distance_squared_to(aim)
	if da!=db:return da<db
	if a.p!=b.p:return Vector2(a.p)<Vector2(b.p)
	return a.get("id",2147483647)<b.get("id",2147483647)

static func carrier_id(pole:Dictionary)->int:
	return int(pole.id) if pole.has("hp") else ~int(pole.blade_id)

static func farther(a:Array,b:Array)->bool:
	if a[1].has("hp")!=b[1].has("hp"):return a[1].has("hp")
	if a[0]!=b[0]:return a[0]>b[0]
	return carrier_id(a[1])<carrier_id(b[1])

static func next_carrier(g,origin:Vector2,seen:Dictionary)->Dictionary:
	var reach_sq:float=FORMS[9][2]*FORMS[9][2]
	var candidates:Array=[]
	var best:Array=[]
	for pool in [g.enemies,g.swords.planted]:
		for pole in pool:
			var d:float=origin.distance_squared_to(pole.p)
			if d>reach_sq or seen.has(carrier_id(pole)):continue
			if (pole.hp<=0 if pole.has("hp") else (pole.age<0 or pole.age>=g.swords.LIFE)):continue
			var row:=[d,pole]
			if best.is_empty() or farther(row,best):best=row
			candidates.append(row)
	if best.is_empty():return {}
	if not g.trace_ray(origin,origin.direction_to(best[1].p),sqrt(best[0]),0,7).blocked:return best[1]
	candidates.sort_custom(farther)
	for row in candidates:
		if is_same(row,best):continue
		var p:Vector2=row[1].p
		if not g.trace_ray(origin,origin.direction_to(p),sqrt(row[0]),0,7).blocked:return row[1]
	return {}

static func cross_enemies(g,a:Vector2,b:Vector2,seen:Dictionary,damage:float)->void:
	var dir:=a.direction_to(b)
	var length:=a.distance_to(b)
	var contacts:Array=[]
	for e in g.enemies:
		if e.hp<=0 or seen.has(e.id):continue
		var d:=Contact.ray_entry(a,dir,e.p,Contact.body(e))
		if d>length:continue
		var at:=a+dir*d
		if at.distance_squared_to(e.p)>.0001 and g.trace_ray(at,at.direction_to(e.p),at.distance_to(e.p),0,0).blocked:continue
		seen[e.id]=true
		if damage>=0:contacts.append([d,e])
	contacts.sort_custom(func(x,y):return x[0]<y[0] if x[0]!=y[0] else x[1].id<y[1].id)
	for hit in contacts:g.damage_enemy(hit[1],damage)

static func auto_line(g,steps:int)->Dictionary:
	var origin:Vector2=g.player
	var nodes:Array[Dictionary]=[]
	var pts:=PackedVector2Array([origin])
	var seen:={}
	if g.fly_left<=0:
		for i in steps:
			var pole:=next_carrier(g,pts[-1],seen)
			if pole.is_empty():break
			nodes.append(pole)
			cross_enemies(g,pts[-1],pole.p,seen,-1)
			pts.append(pole.p)
			seen[carrier_id(pole)]=true
	return {"rank":9,"nodes":nodes,"side":1,"points":pts,"aim":pts[-1],"error":"奔雷须先落地" if g.fly_left>0 else ("附近没有可通行的雷点" if nodes.is_empty() else "")}

static func plan(g,rank:int,aim:Vector2)->Dictionary:
	if rank==9:return auto_line(g,PREVIEW_HOPS)
	var f:Array=FORMS[rank]
	var hop:float=f[2]
	var cap:int=f[3]
	var origin:Vector2=g.player
	var fail:={"error":"准星附近没有可借的雷点","points":PackedVector2Array(),"aim":aim}
	if g.fly_left>0:
		fail.error="奔雷须先落地"
		return fail
	var reach:=cap*hop
	var poles:=poles_in(g,rank,reach)
	var last:Dictionary={}
	for pole in poles:
		if pole.p.distance_squared_to(aim)<=PICK*PICK and (last.is_empty() or nearer(pole,last,aim)):last=pole
	if last.is_empty():return fail
	var end:Vector2=last.p
	fail.aim=end
	fail.error="缺少可通行的中转点" if cap>1 else "雷路或落脚点被挡住"
	if origin.distance_squared_to(end)>hop*hop or rank==5:
		var departure:=false
		var arrival:=false
		for pole in poles:
			if is_same(pole,last):continue
			departure=departure or origin.distance_squared_to(pole.p)<=hop*hop
			arrival=arrival or end.distance_squared_to(pole.p)<=hop*hop
			if departure and arrival:break
		if not departure or not arrival:return fail
	# Consider the selected terminal first; breadth first gives the fewest clear hops.
	poles.sort_custom(func(a,b):return nearer(a,b,aim))
	var side:=1 if (end-origin).cross(aim-end)>=0 else -1
	var queue:Array[int]=[-1]
	var depth:={-1:0}
	var parent:={}
	var head:=0
	while head<queue.size():
		var prev:=queue[head]
		head+=1
		var a:Vector2=origin if prev<0 else poles[prev].p
		var n:int=depth[prev]+1
		for i in poles.size():
			if depth.has(i) or (i==0 and rank==5 and n!=2) or (i!=0 and n==cap):continue
			var pole:=poles[i]
			var b:Vector2=pole.p
			if a.distance_squared_to(b)>hop*hop or a.distance_squared_to(b)<1:continue
			var steel:=not pole.has("hp")
			if i!=0:
				if b.distance_to(end)>(cap-n)*hop:continue
				if (rank==6 and not steel) or (rank==7 and not windup(g,pole)):continue
			var stop:=landing(a,b,rank,side,i==0,steel)
			if g.trace_ray(a,a.direction_to(stop),a.distance_to(stop),0,7).blocked:continue
			parent[i]=prev
			depth[i]=n
			if i!=0:
				queue.append(i)
				continue
			var sequence:Array[Dictionary]=[]
			var pts:=PackedVector2Array([stop])
			var back:=i
			while back>=0:
				sequence.push_front(poles[back])
				back=parent[back]
				if back>=0:pts.insert(0,poles[back].p)
			pts.insert(0,origin)
			return {"rank":rank,"nodes":sequence,"side":side,"points":pts,"aim":end,"error":""}
	return fail

static func start(g,route:Dictionary,slot:int,item:Dictionary,power:float)->Dictionary:
	var run:={"rank":route.rank,"nodes":route.nodes,"side":route.side,"leg":0,"from":g.player,"stops":[g.player],"back":false,"slot":slot,"uid":item.uid,"power":power}
	if route.rank==9:run.seen={}
	return run

static func advance(g,dt:float)->void:
	var run:Dictionary=g.bolt
	var rank:int=run.rank
	var f:Array=FORMS[rank]
	var worn:Dictionary=g.sealed if run.slot==3 else g.slots[run.slot]
	if worn.get("uid","")!=run.uid or g.inventory_open or g.extraction>0 or g.fly_left>0:
		g.bolt.clear()
		return
	var left:=dt*(RELAY_SPEED if rank==9 else SPEED)
	while left>.00001 and not run.is_empty():
		var target:Vector2
		var steel:=false
		var pole:Dictionary={}
		if run.back:target=run.stops.back()
		elif rank==9 and run.has("contact_end"):
			pole=run.nodes[run.leg]
			target=run.contact_end
		else:
			pole=run.nodes[run.leg]
			steel=not pole.has("hp")
			var lost:bool=(pole.age<0 or pole.age>=g.swords.LIFE or not g.swords.planted.any(func(s):return is_same(s,pole))) if steel else pole.hp<=0 or not g.enemies.any(func(e):return is_same(e,pole))
			if lost or run.from.distance_squared_to(pole.p)>float(f[2])*f[2] or (rank==7 and run.leg<run.nodes.size()-1 and not windup(g,pole)):
				g.say("踏点飞剑已不在场，奔雷中止" if steel and lost else "雷点已断",0.75)
				run.clear()
				break
			target=landing(run.from,pole.p,rank,run.side,run.leg==run.nodes.size()-1,steel)
		var a:Vector2=g.player
		var dir:=a.direction_to(target)
		var distance:=minf(left,a.distance_to(target))
		var trace:Dictionary=g.trace_ray(a,dir,distance,0,7) if distance>0 else {"end":a,"blocked":false}
		g.player=a+dir*maxf(0,a.distance_to(trace.end)-.1) if trace.blocked else trace.end
		if rank==9 and (g.player!=a or not trace.blocked):
			cross_enemies(g,a,g.player,run.seen,float(f[4])*run.power)
			# Finish this leg even if the contact killed its carrier before we reached its center.
			if not steel and not run.has("contact_end") and run.seen.has(pole.id):run.contact_end=target
		if distance>0:
			g.walk_heading=(g.project(a+dir)-g.project(a)).normalized()
			if absf(g.walk_heading.x)>.01:g.facing=1 if g.walk_heading.x>0 else -1
			g.mountain.face(dir)
			g.walking=true
		left-=distance
		if trace.blocked:
			g.bolt_trail(run.from,g.player)
			g.say("雷路被截断",.75)
			run.clear()
			break
		if g.player.distance_squared_to(target)>.0001:break
		var blade:=0
		if rank==9 and steel:
			blade=int(pole.get("room_id",0))
			if not g.coop.active:g.swords.planted.erase(pole)
		g.bolt_trail(run.from,g.player,blade)
		run.from=g.player
		if run.back:
			run.stops.pop_back()
			if run.stops.is_empty():run.clear()
		else:
			if rank!=9 and not steel:g.damage_enemy(pole,float(f[4])*run.power)
			run.leg+=1
			if rank==9:
				run.erase("contact_end")
				run.seen[carrier_id(pole)]=true
				var next:=next_carrier(g,g.player,run.seen)
				if next.is_empty():run.clear()
				else:run.nodes.append(next)
			elif run.leg<run.nodes.size():run.stops.append(g.player)
			elif rank==8:run.back=true
			else:run.clear()
