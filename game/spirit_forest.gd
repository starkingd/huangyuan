extends RefCounted

static var forms:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/spirit_trees.json"))
const CHANT:=3.0
const CAP:=8
const BODY:=8.0
var planted:Array[Dictionary]=[]
var walkers:Array[Dictionary]=[]
var serial:=10000
var destination:=Vector2.INF
var focus:Dictionary={}

func clear_order()->void:
	destination=Vector2.INF
	focus={}
	for w in walkers:
		w.repath=0.
		w.path=PackedVector2Array()

func command(g,mouse:Vector2,attack:bool)->void:
	var point:Vector2=g.unproject(mouse+g.camera.round())
	if attack:
		var foe:Dictionary=g.hud.foe_at(mouse)
		if foe.is_empty():foe=g.nearest_living(point,17.,[])
		if foe.is_empty():
			g.say("未选中目标")
			return
		clear_order()
		focus=foe
	else:
		clear_order()
		if point.distance_to(g.player)>14 and mouse.distance_to(g.screen_point(g.player)-Vector2(0,12))>13:
			destination=point.clamp(Vector2(12,12),g.MAP-Vector2(12,12))
		else:g.say("树精跟随")

func draw_order(art)->void:
	if walkers.is_empty() or (destination==Vector2.INF and focus.is_empty()):return
	var p:Vector2=art.at(destination if focus.is_empty() else focus.p)
	var ink:=Color("#95f8b1") if focus.is_empty() else Color("#ff9776")
	art.draw_arc(p,11,0,TAU,28,ink,1,true)
	for i in 3:
		var axis:=Vector2.from_angle(i*TAU/3+art.game.clock*2.)
		art.draw_line(p+axis*9,p+axis*15,ink,2)

static func radius(focus:float)->float:return lerpf(70,540,clampf(focus,0,1))
static func live(tree:Dictionary)->bool:return tree.kind==0 and tree.get("hp",0)>0
func reset()->void:
	clear_order()
	planted.clear();walkers.clear();serial=10000
func eligible(g,r:float)->Array:
	return g.props.filter(func(t):return live(t) and g.player.distance_squared_to(t.p)<=r*r)
func site(g,p:Vector2)->String:
	if planted.filter(func(t):return t.owner==g.coop.account).size()>=CAP:return "最多同时栽八棵；已有的树不会自动消失"
	if g.collision(p,BODY+2) or g.player.distance_to(p)<18:return "树心需要离人和障碍至少一步的空地"
	if g.coop.teammates.values().any(func(v):return p.distance_to(v)<18) or g.enemies.any(func(v):return v.hp>0 and p.distance_to(v.p)<16):return "不能把树种在单位脚下"
	if g.GATES.any(func(v):return p.distance_to(v)<20) or g.chests.any(func(v):return p.distance_to(v.p)<16):return "给撤离门和物资点留出通路"
	return ""
func plant(g,r:int,p:Vector2,owner:String,id:int=-1)->Dictionary:
	if id<0:
		id=serial;serial+=1
	var hp:float=forms[r][2]
	var tree:={"kind":0,"v":r%3,"p":p,"r":BODY,"hp":hp,"max_hp":hp,"prop_id":id,"plant_rank":r,"owner":owner,"planted_at":g.clock}
	g.props.append(tree);planted.append(tree);g.update_prop_cells(tree)
	return tree
func wake(g,tree:Dictionary,owner:String)->void:
	g.detach_prop(tree)
	tree.merge({"owner":owner,"beat":.25,"stride":0.0,"repath":0.0,"path":PackedVector2Array(),"face":1,"rooted_at":tree.p,"awoke":g.clock},true)
	walkers.append(tree)
func aura(g,kind:String,src:=Vector2.INF)->float:
	var best:=0.0
	for t in planted:
		var rank:int=t.plant_rank;var f:Array=forms[rank]
		if f[4]!=kind or g.player.distance_squared_to(t.p)>float(f[3])*f[3]:continue
		match rank:
			2:if g.energy>=g.max_energy()*.5:continue
			4,7:
				var linked:=false
				for q in g.props:
					if is_same(q,t) or not live(q):continue
					var a:Vector2=t.p;var b:Vector2=q.p
					if a.distance_squared_to(b)>(76 if rank==4 else 88)**2:continue
					if rank==7:
						var u:float=(g.player-a).dot(b-a)/maxf(.01,a.distance_squared_to(b))
						if u<0 or u>1 or a.lerp(b,u).distance_to(g.player)>14:continue
					linked=true;break
				if not linked:continue
			5:if g.heal_wait>2:continue
			6:
				if not src.is_finite() or src.distance_squared_to(g.player)<1:continue
				var leg:Vector2=g.player-src
				var k:float=(t.p-src).dot(leg)/leg.length_squared()
				if k<=0 or k>=1 or (src+leg*k).distance_to(t.p)>12:continue
			8:if t.hp>=t.max_hp:continue
		best=maxf(best,float(f[5]))
	return best
func advance(g,dt:float)->void:
	if g.coop.active:return
	if walkers.is_empty():
		if not focus.is_empty() or destination.is_finite():clear_order()
		return
	if not focus.is_empty() and focus.hp<=0:
		clear_order()
	for i in range(walkers.size()-1,-1,-1):
		var w:Dictionary=walkers[i];var p:Vector2=w.p
		w.beat=maxf(0,w.beat-dt);w.repath-=dt
		w.moving=false
		var flank:=Vector2.from_angle(float(w.prop_id)*2.4)
		var goal:Vector2=g.player+flank*(23+int(w.prop_id)%4*5)
		var foe:=focus
		if destination!=Vector2.INF:
			var radius:=0. if walkers.size()==1 else minf(45.,12.+2.*walkers.size())
			goal=destination+Vector2.from_angle(i*TAU/walkers.size())*radius
			if g.collision(goal,6):goal=destination
			if p.distance_to(goal)<16:foe=g.nearest_living(p,22,[])
		elif foe.is_empty() and p.distance_to(g.player)<185:
			foe=g.nearest_living(p,105,[])
		if not foe.is_empty():
			goal=Vector2(foe.p)+Vector2(foe.p).direction_to(p)*15
			if g.collision(goal,6):goal=foe.p
		if not foe.is_empty() and foe.hp>0 and p.distance_to(foe.p)<=23 and g.clear_walk(p,foe.p):
			w.dir=p.direction_to(foe.p)
			w.repath=0.
			if w.beat<=0:
				g.damage_enemy(foe,16);w.beat=1.25;w.face=1 if foe.p.x>=p.x else -1
				w.swing_end=g.clock+.32
				g.arcs.append({"wood_strike":true,"points":PackedVector2Array([p,foe.p]),"ttl":.3})
				if foe.hp>0:w.hp-=18 if foe.get("boss",false) else 8
				if w.hp<=0:
					g.burst(p,Color("#8bba78"),9,55);walkers.remove_at(i)
			continue
		if p.distance_squared_to(goal)<3*3:
			w.repath=0.
			continue
		if w.repath<=0:
			w.path=g.route_points_from(p,goal,false)
			w.repath=(.16 if not foe.is_empty() else .32)+int(w.prop_id)%7*.014
		var path:PackedVector2Array=w.path
		while not path.is_empty() and p.distance_squared_to(path[0])<4:path.remove_at(0)
		if path.is_empty():w.path=path;continue
		var next:Vector2=g.move(p,p.direction_to(path[0])*minf(76*dt,p.distance_to(path[0])),6)
		w.stride+=p.distance_to(next);w.p=next;w.path=path
		w.moving=not p.is_equal_approx(next)
		if w.moving:w.dir=p.direction_to(next)
		if absf(next.x-p.x)>.06:w.face=1 if next.x>p.x else -1

func shade_readout(g)->PackedStringArray:
	var lines:=PackedStringArray()
	if planted.is_empty():return lines
	var speed:=aura(g,"speed");var damage:=aura(g,"damage")
	var mana:=aura(g,"mana");var heal:=aura(g,"heal")
	if damage>0:lines.append("林冠 · 施法攻击 +%d%%"%roundi(damage*100))
	if speed>0 and g.fly_left<=0:lines.append("树道 · 地面步速 ×%.2f"%speed)
	if mana>0:lines.append("树荫 · 法力 +%s / 秒"%String.num(mana,1).trim_suffix(".0"))
	if heal>0 and g.health<g.max_health():lines.append("甘棠 · 生命 +2 / 秒")
	return lines
