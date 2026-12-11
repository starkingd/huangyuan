extends RefCounted

static var forms:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/curtains.json"))
const TOUCH:=28.0

static func pin(g,center:Vector2,rank:int) -> Array:
	var r:Dictionary=forms[str(rank)]
	var sectors:={}
	var nearest:={}
	for wall in [false,true]:
		for obj in (g.walls if wall else g.props):
			if obj.get("hp",0)<=0 or (not wall and obj.kind not in [0,1]):continue
			var p:Vector2=obj.box.get_center() if wall else obj.p
			if g.coop.active:p=p.round()
			var delta:=p-center
			var d:=delta.length_squared()
			if d>r.reach*r.reach:continue
			var octant:=posmod(floori(delta.angle()*4/PI+0.5),8)
			var old:Dictionary=nearest if rank==8 else sectors.get(octant,{})
			if not old.is_empty() and (d==old.d and p>=old.p or (d>old.d if rank==8 else d<old.d)):continue
			var pt:={"p":p,"d":d,"obj":obj,"wall":wall}
			if rank==8:nearest=pt
			else:sectors[octant]=pt
	if rank==8:return [] if nearest.is_empty() else [nearest]
	var pins:=sectors.values()
	pins.sort_custom(func(a,b):return a.p<b.p)
	var best:=[]
	var score:=0.0
	for i in pins.size():
		var a:Vector2=pins[i].p
		for j in range(i+1,pins.size()):
			var b:Vector2=pins[j].p
			if rank==7:
				var gap:=a.distance_squared_to(b)
				if gap>=36*36 and gap>score:
					best=[pins[i],pins[j]]
					score=gap
				continue
			for k in range(j+1,pins.size()):
				var c:Vector2=pins[k].p
				var area:=absf((b-a).cross(c-a))
				if area<512 or area<=score:continue
				var x:=(b-a).cross(center-a)
				var y:=(c-b).cross(center-b)
				var z:=(a-c).cross(center-c)
				if minf(minf(x,y),z)>0.01 or maxf(maxf(x,y),z)<-0.01:
					best=[pins[i],pins[j],pins[k]]
					score=area
	return best

static func plan(g,rank:int,target:Vector2) -> Dictionary:
	var r:Dictionary=forms[str(rank)]
	var center:Vector2=g.cast_point(target)
	var pins:=pin(g,center,rank) if rank>=7 else []
	var error:=""
	if rank>=7 and pins.is_empty():error={7:"附近缺少两处相隔 36 的支点",8:"准星附近没有可借的实物",9:"要让三个支点围住准星"}[rank]
	return {"curtain":rank,"p":center,"dir":g.aim_direction(target),"pins":pins,"ttl":float(r.life),"r":0.0,"slow":1.0,"error":error}

static func span(g,f:Dictionary) -> PackedVector2Array:
	var rank:int=f.curtain
	var r:Dictionary=forms[str(rank)]
	var d:Vector2=f.dir
	var t:=Vector2(-d.y,d.x)
	var c:Vector2=f.p
	if f.ttl<=0:return []
	match rank:
		2,4,6:
			if rank==6:c=g.player+d*r.offset
			return [c-t*r.half,c+t*r.half]
		3:return [c-t*r.offset-d*r.half,c-t*r.offset+d*r.half,c+t*r.offset-d*r.half,c+t*r.offset+d*r.half]
		5:return [c-t*r.half,c-t*r.gap,c+t*r.gap,c+t*r.half]
	var edges:=PackedVector2Array()
	var live:=[]
	for peg in f.pins:
		var obj:Dictionary=peg.obj
		var at:Vector2=obj.box.get_center() if peg.wall else obj.p
		if g.coop.active:at=at.round()
		# An identical replacement at the same address is not the original support.
		live.append(not peg.get("broken",false) and at==peg.p and obj.get("hp",0)>0 and (g.walls if peg.wall else g.props).any(func(v):return is_same(v,obj)))
		if not live[-1]:peg.broken=true
	if rank==8:
		if not live.is_empty() and live[0]:
			var p:Vector2=f.pins[0].p
			edges=PackedVector2Array([p,p+d.rotated(TAU*(r.life-f.ttl)/r.period)*r.arm])
	else:
		for i in (3 if rank==9 else 1):
			var j:=(i+1)%maxi(1,live.size())
			if i<live.size() and live[i] and live[j]:
				edges.append(f.pins[i].p)
				edges.append(f.pins[j].p)
	return edges

static func screens(g) -> Array:
	var views:Array=g.coop.room_curtains.filter(func(v):return v.end>Time.get_ticks_msec()) if g.coop.active else []
	for f in g.floods:
		if f.has("curtain") and f.ttl>0:views.append({"rank":f.curtain,"edges":span(g,f),"own":true,"ttl":f.ttl})
	return views

# A sight ray must actually cross the finite cloth. Looking along it is not a crossing.
static func blocked(eye:Vector2,foot:Vector2,views:Array,predicted_step:=Vector2.ZERO) -> bool:
	if eye.distance_squared_to(foot)<TOUCH*TOUCH:return false
	for v in views:
		var move:=predicted_step if v.rank==6 and v.get("own",false) else Vector2.ZERO
		var edges:PackedVector2Array=v.edges
		for i in range(0,edges.size(),2):
			var a:=edges[i]+move
			var ab:=edges[i+1]-edges[i]
			var e:=ab.cross(eye-a)
			var f:=ab.cross(foot-a)
			if absf(e)<0.001 or absf(f)<0.001 or e*f>=0 or (v.rank==4 and e>0):continue
			var u:=(eye.lerp(foot,e/(e-f))-a).dot(ab)
			if u>=-0.001 and u<=ab.length_squared()+0.001:return true
	return false
