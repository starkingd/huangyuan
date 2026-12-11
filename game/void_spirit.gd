extends RefCounted

const SPEED:=220.0
const PERIOD:=0.5
const NAMES:=["虚种","蚀界","吞星","湮灭虚空"]
const HINTS:=["召出一颗不跟人的虚空球，吸住敌人持续打。吞掉尸体会变大，没蓝就消失。","虚空球吸怪伤敌，还能拆掉附近的树石和墙，让自己变大。","虚空球吸怪拆墙。你捡到的法力球会分它两成，让它越长越大。","召出虚空球，把一群敌人吸在一起持续打。吞得越多，范围越大，也越费蓝。"]
var rank:=0
var uid:=""
var slot:=-1
var mass:=0.0
var pos:=Vector2.ZERO
var goal:=Vector2.INF
var wait:=0.0
var power:=1.0
var finger:=-1
var dragged:=false
var close_tap:=false
var seq:=0
var origin:=Vector2.ZERO
var axis:=Vector2.ZERO
var remains:Array[Vector2]=[]
var allies:Dictionary={}

func reach()->float:return (48.0 if rank==9 else 36.0)+92.0*mass/(24.0+mass)
func upkeep()->float:return 5.0+mass*.24
func hit()->float:return (26.0 if rank==9 else 12.0+(rank-6)*3.0)*power
func command(g,p:Vector2)->void:
	goal=p.clamp(Vector2(10,10),g.MAP-Vector2(10,10))

func open(g,i:int,item:Dictionary,strike:float)->void:
	slot=i
	seq+=1
	uid=item.uid
	rank=item.rank
	mass=0
	wait=0
	power=strike
	pos=(g.player+Vector2(26,0)).clamp(Vector2(10,10),g.MAP-Vector2(10,10))
	goal=Vector2.INF

func stop()->void:
	rank=0
	slot=-1
	finger=-1
	axis=Vector2.ZERO

func feed_mana(amount:float)->float:
	if rank<8:return amount
	mass+=amount*.2
	return amount*.8

func tick(g,dt:float)->void:
	if rank==0:return
	var worn:Dictionary=g.sealed if slot==3 else g.slots[slot]
	if worn.get("uid","")!=uid or g.health<=0:
		stop()
		return
	var cost:=dt*upkeep()
	if g.energy<cost:
		stop()
		g.say("法力不足，虚空球消散")
		return
	g.energy-=cost
	if finger>=0:
		if axis.length()>.13:
			var dir:Vector2=g.unproject(axis)-g.unproject(Vector2.ZERO)
			pos=(pos+dir.normalized()*axis.length()*SPEED*dt).clamp(Vector2(10,10),g.MAP-Vector2(10,10))
	elif goal!=Vector2.INF:
		pos=pos.move_toward(goal,SPEED*dt)
	wait-=dt
	if wait>0:return
	wait+=PERIOD
	if g.coop.active:
		g.coop.send({"t":"void_pulse","uid":uid,"seq":seq,"rank":rank,"p":[pos.x,pos.y],"r":reach(),"damage":hit()})
		return
	var r:=reach()
	for i in range(remains.size()-1,-1,-1):
		if pos.distance_to(remains[i])<=r:
			remains.remove_at(i)
			mass+=4
	for e in g.enemies:
		if e.hp<=0 or pos.distance_to(e.p)>r:continue
		var dist:=9.0 if e.get("boss",false) else 24.0
		var next:Vector2=e.p.move_toward(pos,dist)
		var ray:Dictionary=g.trace_ray(e.p,e.p.direction_to(next),e.p.distance_to(next),0,5)
		if not ray.blocked:e.p=next
		g.damage_enemy(e,hit())
	if rank<7:return
	for i in range(g.props.size()-1,-1,-1):
		var obj:Dictionary=g.props[i]
		if not obj.has("hp") or obj.hp<=0 or pos.distance_to(obj.p)>r:continue
		g.damage_prop(obj,hit())
		if obj.hp<=0:mass+=6
	for wall in g.walls:
		if wall.hp<=0 or pos.distance_to(wall.box.get_center())>r:continue
		wall.hp-=hit()
		if wall.hp<=0:mass+=6

func paint(art,p:Vector2,r:float,t:float)->void:
	var c:Vector2=art.at(p)
	var ring:=PackedVector2Array()
	for i in 49:ring.append(art.at(p+Vector2.from_angle(TAU*i/48)*r))
	art.draw_polyline(ring,Color(.48,.81,.95,.38),1)
	var core:=4.0+r*.095
	c.y-=7
	# Streaks accelerate inward and disappear at the horizon, not at the range boundary.
	for i in 16:
		var f:=1.0-fposmod(t*(.44+.03*(i%4))+i*.38197,1)
		var a:=i*2.39996+2.9*(1-f)*(1-f)
		var d:=lerpf(core,r*.83,f)
		var head:=c+Vector2.from_angle(a)*d*Vector2(1,.60)
		var tail:=c+Vector2.from_angle(a-.14)*(d+2.5)*Vector2(1,.60)
		art.draw_line(tail.round(),head.round(),Color(.50,.86,1,.25+.6*(1-f)),1)
	var disk:=PackedVector2Array()
	for i in 41:
		var angle:=TAU*i/40
		disk.append(c+(Vector2(cos(angle)*core*2.45,sin(angle)*core*.54)).rotated(-.29))
	art.draw_polyline(disk,Color(.41,.40,.99,.48),4)
	art.draw_polyline(disk,Color("#99cfff"),1)
	art.draw_circle(c,core,Color("#131325"))
	art.draw_arc(c,core+1,PI+.18,TAU-.25,24,Color("#b799ff"),2)
	art.draw_polyline(disk.slice(0,21),Color("#e1faff"),1.6)
	for i in 3:
		var k:=int(fposmod(t*12+i*13,40))
		art.draw_line(disk[k],disk[k+1],Color("#fff0b9"),2)
