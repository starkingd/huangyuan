extends RefCounted

const Dragon=preload("res://sword_dragon.gd")
const FoeContact=preload("res://foe_contact.gd")
const LIFE:=15.0
const RAIN_IMPACT:=30.0
const RAIN_CONTACT:=3.0
const RADIUS:=96.0
const CHARGE_TIME:=2.0
var planted:Array[Dictionary]=[]
var dragons:Dictionary={}
var target:=Vector2.ZERO
var finger:=-1
var blade_serial:=0

static func scatter(center:Vector2,n:int,angle:float) -> Array:
	var points:=[]
	for i in n:
		var r:=(RADIUS if n>4 else 25.0)*sqrt(float(i)/n)
		var p:=(center+Vector2.from_angle(angle+i*2.39996)*r).clamp(Vector2(12,12),Vector2(2004,1428))
		points.append([roundi(p.x),roundi(p.y)])
	return points

func sow(points:Array,owner:String,power:float,already_landed:=false,first_blade:=0,rain:=false) -> void:
	for i in points.size():
		var p=points[i]
		blade_serial+=1
		planted.append({"blade_id":blade_serial,"room_id":first_blade+i if first_blade>0 else 0,"p":Vector2(p[0],p[1]),"age":0.0 if already_landed else -0.42-i*0.045,"owner":owner,"power":power,"rain":rain,"hits":{}})

func remove_room_blade(id:int)->void:
	if id<=0:return
	for i in planted.size():
		if planted[i].get("room_id",0)==id:
			planted.remove_at(i)
			return

static func summon_plan(mana:float,stock:int,focus:float) -> Dictionary:
	var raw:=maxf(0,mana)
	var available:=floori(raw)
	var tap:=Dragon.COUNT*3-2*mini(stock,Dragon.COUNT)
	var f:=clampf(focus,0,1)
	var budget:=floori(lerpf(tap,available,f)+0.00001) if available>=tap else available
	var take:=mini(stock,budget)
	var fresh:=floori((budget-take)/3.0)
	var cost:=raw if f>=1 else float(take+fresh*3)
	var mark:float=0.0 if stock<=tap else (float(stock-tap)/(available-tap) if available>tap else INF)
	return {"can":available>=tap,"min":tap,"take":take,"fresh":fresh,"cost":cost,"mark":mark,"stock":stock,"count":take+fresh}

func recall_selection(origin:Vector2,n:int) -> Array:
	var out:=points()
	out.sort_custom(func(a,b):return origin.distance_squared_to(Vector2(a[0],a[1]))<origin.distance_squared_to(Vector2(b[0],b[1])))
	return out.slice(0,n)

func recall(owner:String,origin:Vector2,aim:Vector2,power:float,points:Array,fresh:=Dragon.COUNT,ids:Array=[]) -> void:
	var extra:=[]
	var used:={}
	for i in points.size():
		var p=points[i]
		var at:=Vector2(p[0],p[1])
		extra.append(at)
		var key=at if ids.is_empty() else int(ids[i])
		used[key]=used.get(key,0)+1
	for i in range(planted.size()-1,-1,-1):
		var at=planted[i].p if ids.is_empty() else int(planted[i].get("room_id",0))
		if used.get(at,0)>0:
			used[at]-=1
			planted.remove_at(i)
	dragons[owner]=Dragon.new(origin,aim,power,extra,fresh)

func points() -> Array:
	var out:=[]
	for s in planted:out.append([s.p.x,s.p.y])
	return out

func tick(g,dt:float) -> void:
	var me:String=g.coop.account if g.coop.active else ""
	for i in range(planted.size()-1,-1,-1):
		var s:=planted[i]
		var falling:bool=s.age<0
		s.age+=dt
		if s.age>=LIFE:
			planted.remove_at(i)
			continue
		if s.age<0 or s.owner!=me:continue
		var damage:=9.0
		if s.get("rain",false):damage=RAIN_IMPACT if falling else RAIN_CONTACT
		var reach:=12.0 if falling and s.get("rain",false) else 3.0
		for e in g.enemies:
			if e.hp<=0 or s.age<s.hits.get(e.id,0):continue
			var r:=reach+FoeContact.body(e)
			if e.p.distance_squared_to(s.p)>r*r:continue
			s.hits[e.id]=s.age+1.5
			g.damage_enemy(e,damage*s.power,true)
	for who in dragons.keys():
		var dragon:Dragon=dragons[who]
		var origin:Vector2=g.player if who==me else g.coop.teammates.get(who,dragon.goal)
		if who==me:
			if not g.touch_controls and not g.inventory_open and g.world_pointer_at(g.get_global_mouse_position()):
				target=g.mouse_world()
			dragon.goal=target
		var move_speed:float=g.movement_speed() if who==me else dragon.remote_move_speed
		dragon.advance(dt,origin,g.enemies if who==me else [],func(e,amount,id):return g.damage_enemy(e,amount,true,id),move_speed)
		if dragon.count==0 or dragon.age>=Dragon.LIFE-0.00001:dragons.erase(who)

func draw(art) -> void:
	for s in planted:
		var p:Vector2=art.at(s.p)
		if not PhoneFrame.bounds.grow(90).has_point(p):continue
		var drop:=clampf(-s.age/0.42,0,1)
		var fade:=clampf(LIFE-s.age,0,1)
		if s.age<0:
			art.draw_arc(p,5,0,TAU,8,Color(1,0.73,0.35,0.7),1)
		if art.stage!=null or s.age < -0.42:continue
		var tip:=(p-Vector2(-11,62)*drop).round()
		draw_blade(art,tip,fade)
		if s.age>=0 and s.age<0.27:art.draw_arc(p,2+s.age*28,0,TAU,9,Color(1,0.82,0.37,1-s.age/0.27),1)
	if art.stage==null:
		for d in dragons.values():d.draw_flock(art)

func draw_blade(art,tip:Vector2,fade:float) -> void:
	Dragon.draw_longsword(art,tip,Vector2(-0.25,1).normalized(),15,fade)
