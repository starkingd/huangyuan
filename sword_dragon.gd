extends RefCounted

const FoeContact=preload("res://foe_contact.gd")

const LIFE := 10.0
const REACH := 196.0
const DAMAGE := 7.0
const LINKS := 5
const COUNT := 1 + (LINKS-1)*2
const HEAVY_COUNT:=81
var age := 0.0
var goal := Vector2.ZERO
var heading := Vector2.RIGHT
var spine := PackedVector2Array()
var blades := PackedVector2Array()
var ids:=PackedInt32Array()
var pending:={}
var power := 1.0
var count := COUNT
var arriving := {}

func _init(origin:Vector2,target:Vector2,strike:float,extra:Array=[],fresh:=COUNT) -> void:
	goal=target
	if target!=origin:heading=origin.direction_to(target)
	power=strike
	count=fresh+extra.size()
	for i in 1+ceili((count-1)/2.0):spine.append(origin-heading*i*0.1)
	blades=formation(spine,count)
	for i in count:ids.append(i)
	for i in extra.size():
		blades[fresh+i]=extra[i]
		arriving[fresh+i]=true

static func formation(chain:PackedVector2Array,total:int) -> PackedVector2Array:
	var points:=PackedVector2Array([chain[0]])
	for i in range(1,chain.size()):
		var side:=chain[i].direction_to(chain[i-1]).orthogonal()
		var width:=sin(PI*float(i)/(chain.size()+1))*5.5+1.1
		points.append(chain[i]+side*width)
		if points.size()<total:points.append(chain[i]-side*width)
	return points

static func speed_ratio(n:int) -> float:
	return lerpf(2.0,0.8,clampf(float(n-1)/(HEAVY_COUNT-1),0,1))

func shatter(lost:Array) -> void:
	for i in range(count-1,-1,-1):
		if ids[i] not in lost:continue
		arriving.erase(ids[i])
		pending.erase(ids[i])
		ids.remove_at(i)
		blades.remove_at(i)
	count=ids.size()
	spine.resize(1+ceili((count-1)/2.0) if count else 0)

func advance(dt:float,owner:Vector2,foes:Array,hit:Callable,base_speed:float) -> void:
	dt=minf(dt,maxf(0,LIFE-age))
	if dt<=0 or count==0:return
	age+=dt
	var center:=owner+(goal-owner).limit_length(REACH)
	var wish:=center+Vector2(cos(age*4.1)*13,sin(age*4.1)*9)
	var direction:=spine[0].direction_to(wish)
	if direction!=Vector2.ZERO:
		heading=heading.rotated(clampf(heading.angle_to(direction),-7.8*dt,7.8*dt))
	spine[0]+=heading*base_speed*speed_ratio(count)*dt
	for i in range(1,spine.size()):
		var back:=spine[i-1].direction_to(spine[i])
		if back==Vector2.ZERO:back=-heading
		spine[i]=spine[i-1]+back*minf(minf(9,155.0/spine.size()),spine[i].distance_to(spine[i-1]))
	var next:=formation(spine,count)
	var lost:=[]
	for i in count:
		var id:=ids[i]
		if arriving.has(id):
			next[i]=blades[i].move_toward(next[i],dt*540)
			if next[i].distance_squared_to(spine[ceili(i/2.0)])<60:arriving.erase(id)
			continue
		if pending.has(id) or age<minf(id*0.015,0.25):continue
		var a:=blades[i]
		var b:=next[i]
		var length:=a.distance_to(b)
		var dir:=a.direction_to(b)
		var first:Dictionary={}
		var earliest:=length
		for e in foes:
			if e.hp<=0:continue
			var d:=FoeContact.ray_entry(a,dir,e.p,FoeContact.body(e)+2.0)
			if d<earliest or (d==earliest and (first.is_empty() or e.get("id",0)<first.get("id",0))):
				first=e
				earliest=d
		if not first.is_empty():
			var dealt:float=hit.call(first,DAMAGE*power,id)
			if dealt>0:lost.append(id)
			elif dealt<0:pending[id]=true
	blades=next
	if not lost.is_empty():shatter(lost)

func draw_flock(art) -> void:
	if count==0:return
	var chain:=spine
	var pts:=blades
	var t:=age
	var mapped:=PackedVector2Array()
	var fade:=clampf((LIFE-t)*4,0,1)
	for i in chain.size():
		mapped.append(art.at(chain[i])-Vector2(0,7+sin(t*8-i*0.6)*2))
	if mapped.size()>1:
		art.draw_polyline(mapped,Color(0.27,0.36,0.39,0.55*fade),3)
		art.draw_polyline(mapped,Color(0.78,0.89,0.90,0.72*fade),1)
	for i in range(count-1,-1,-1):
		if t<minf(i*0.015,0.25):continue
		var k:=ceili(i/2.0)
		var forward:Vector2=mapped[maxi(0,k-1)]-mapped[maxi(1,k)] if mapped.size()>1 else art.at(chain[0]+heading)-art.at(chain[0])
		var axis:=forward.normalized()
		if axis==Vector2.ZERO:axis=Vector2.RIGHT
		if i:axis=axis.rotated((0.58+sin(t*8-k*0.6)*0.12)*(1 if i%2 else -1))
		var p:Vector2=art.at(pts[i])+mapped[k]-art.at(chain[k])
		var length:=17.0 if i==0 else 13.0
		art.draw_line((p-axis*13).round(),p.round(),Color(0.84,0.94,1,0.22*fade),1)
		draw_longsword(art,p+axis*length*0.65,axis,length,fade)

static func draw_longsword(art,tip:Vector2,axis:Vector2,length:float,alpha:float) -> void:
	var side:=axis.orthogonal()
	var guard:=tip-axis*length
	var point:=tip-axis*3.4
	var ink:=Color(0.12,0.18,0.21,alpha)
	var blade:=PackedVector2Array([tip.round(),(point+side*1.6).round(),(guard+side*1.8).round(),(guard-side*1.8).round(),(point-side*1.6).round()])
	art.draw_colored_polygon(blade,Color(0.69,0.78,0.81,alpha))
	art.draw_line((guard+side*0.8).round(),tip.round(),Color(0.99,1,1,alpha),2)
	art.draw_line((guard-side*1.7).round(),(point-side*1.4).round(),Color(0.34,0.43,0.48,alpha),1)
	art.draw_line((guard+side*3.5).round(),(guard-side*3.5).round(),ink,3)
	art.draw_line((guard+side*3.4+axis).round(),(guard-side*3.4+axis).round(),Color(0.84,0.89,0.88,alpha),1)
	art.draw_line(guard.round(),(guard-axis*4).round(),ink,2)
	art.draw_line((guard-axis*4.5-side).round(),(guard-axis*4.5+side).round(),Color(0.83,0.87,0.88,alpha),2)
