extends RefCounted

const Crop=preload("res://bud_crop.gd")
const HOP:=80.0
const LIMIT:=220.0
# Cost, cooldown, hit, radius (or half-width for a root line), maximum relays.
const FORMS={
	2:[14,2.8,36,26,1,"借落点最近的一株，从它脚下 26 内破土。落点本身不攻击。"],
	3:[16,3.2,44,9,1,"牵出落点到最近一株之间的一根藤，只打沿线两侧 9 内的目标。"],
	4:[19,3.8,60,35,2,"先接最近一株，再从它接最近的另一株。只在第二株脚下 35 内破土；缺一株不成招。"],
	5:[22,4.4,68,12,2,"选落点 80 内最近的两株，只打两株连线两侧 12 内。落点不在藤上就不会受击。"],
	6:[24,5.5,76,10,4,"从落点沿瞄准方向穿林。每段只接前方左右 45 度内最近的一株，再顺该段方向续接，最多四株。只打根线两侧 10 内。"],
	7:[25,6.0,90,14,8,"全林接根，每段只有中间三分之一从土中抽起，打该段两侧 14 内。树脚不是攻击中心。"],
	8:[29,7.5,108,48,8,"沿根向外传，不在中途发作。只在没有再接出下一株的末梢 48 内破土。"],
	9:[32,10.0,96,40,8,"借活树和成熟芽果接根，最多八株。落点和每株脚下 40 内同时破土，重叠只打一次。"],
}

static func fruit_live(lamp:Dictionary) -> bool:
	if not lamp.has("crop") or lamp.ttl<=0 or Crop.ripe(lamp)<=int(lamp.picked) or Crop.yield_now(lamp)<=0:return false
	var r:=Crop.rule(lamp.crop)
	return not r.has("peak") or Crop.age(lamp)>=r.peak

static func anchors_in(g,center:Vector2,radius:float) -> Dictionary:
	var anchors:={}
	for prop in g.props:
		if prop.kind==0 and prop.get("hp",0)>0 and center.distance_squared_to(prop.p)<=radius*radius:anchors[prop.p]=true
	for f in g.floods:
		if center.distance_squared_to(f.p)<=radius*radius and fruit_live(f):anchors[f.p]=true
	return anchors

static func plan(g,center:Vector2,dir:Vector2,rank:int) -> Dictionary:
	var anchors:=anchors_in(g,center,LIMIT)
	if rank not in [2,4,5]:anchors.erase(center)
	# Each pair records the true parent and child. The first pair is the cast origin.
	var edges:=PackedVector2Array([center,center])
	var cap:int=FORMS[rank][4]
	var cursor:=0
	while cursor<edges.size() and edges.size()<2*(cap+1):
		var source:=edges[cursor+1]
		var candidates:Array[Vector2]=[]
		for p:Vector2 in anchors:
			if source.distance_squared_to(p)>HOP*HOP:continue
			if rank==6 and source.direction_to(p).dot(dir)<0.7071067:continue
			candidates.append(p)
		candidates.sort_custom(func(a:Vector2,b:Vector2)->bool:
			var da:=source.distance_squared_to(a)
			var db:=source.distance_squared_to(b)
			return a<b if da==db else da<db)
		for p in candidates:
			edges.append(source)
			edges.append(p)
			anchors.erase(p)
			if rank==6:dir=source.direction_to(p)
			if rank in [4,6] or edges.size()==2*(cap+1):break
		if rank==5:break
		cursor+=2
	return footprint(edges,rank)

static func footprint(edges:PackedVector2Array,rank:int) -> Dictionary:
	var disks:=PackedVector2Array()
	var lines:=PackedVector2Array()
	match rank:
		2,4:
			if edges.size()==(4 if rank==2 else 6):disks.append(edges[-1])
		3,6,7:
			for i in range(2,edges.size(),2):
				var a:=edges[i]
				var b:=edges[i+1]
				lines.append(a.lerp(b,1./3) if rank==7 else a)
				lines.append(a.lerp(b,2./3) if rank==7 else b)
		5:
			if edges.size()==6:lines=PackedVector2Array([edges[3],edges[5]])
		8,9:
			var parents:={}
			for i in range(2,edges.size(),2):parents[edges[i]]=true
			for i in range(1 if rank==9 else 3,edges.size(),2):
				if rank==9 or not parents.has(edges[i]):disks.append(edges[i])
	var error:=""
	if disks.is_empty() and lines.is_empty():
		error={4:"根脉接不到第二株",5:"落点周围需要两株活木",6:"前方没有可接的活木"}.get(rank,"落点附近没有可接的活木")
	return {"edges":edges,"disks":disks,"lines":lines,"r":float(FORMS[rank][3]),"error":error}

static func hits(f:Dictionary,p:Vector2) -> bool:
	for disk:Vector2 in f.disks:
		if disk.distance_squared_to(p)<=f.r*f.r:return true
	for i in range(0,f.lines.size(),2):
		var q:=Geometry2D.get_closest_point_to_segment(p,f.lines[i],f.lines[i+1])
		if q.distance_squared_to(p)<=f.r*f.r:return true
	return false
