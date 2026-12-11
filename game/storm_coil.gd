extends RefCounted

const TRIP:=24.0
const PICK:=18.0
static var FORMS:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/storm_coils.json"))

static func triangle(center:Vector2,poles:Array)->PackedVector2Array:
	var best:=0.01
	var tri:=PackedVector2Array()
	for i in poles.size():
		for j in range(i+1,poles.size()):
			var twice:=absf(Vector2(poles[i].p-center).cross(poles[j].p-center))
			if twice>best:
				best=twice
				tri=PackedVector2Array([center,poles[i].p,poles[j].p])
	return tri

static func inside(p:Vector2,tri:PackedVector2Array)->bool:
	var low:=INF
	var high:=-INF
	for i in 3:
		var side:=(tri[(i+1)%3]-tri[i]).cross(p-tri[i])
		low=minf(low,side)
		high=maxf(high,side)
	return low>=-0.001 or high<=0.001

static func near_line(p:Vector2,a:Vector2,b:Vector2)->bool:
	return p.distance_squared_to(a if a==b else Geometry2D.get_closest_point_to_segment(p,a,b))<=25.0001

static func plan(enemies:Array,center:Vector2,rank:int,manual:=false)->Dictionary:
	var f:Array=FORMS[rank]
	var hits:Array[Dictionary]=[]
	var path:=PackedVector2Array()
	var out:={"hits":hits,"path":path,"base":f[4]}
	if (manual and rank<8) or (not manual and rank==8):return out
	var feet:Array[Dictionary]=[]
	var poles:Array[Dictionary]=[]
	for e in enemies:
		if e.hp<=0:continue
		var d:float=center.distance_squared_to(e.p)
		if d<=TRIP*TRIP:feet.append(e)
		if d<=float(f[3])*f[3]:poles.append(e)
	if not manual and feet.is_empty():return out
	feet.sort_custom(func(a,b):return center.distance_squared_to(a.p)<center.distance_squared_to(b.p))
	if rank<=3:
		if feet.size()<rank-1:return out
		hits.assign(feet.slice(0,rank-1))
		path.append(center)
		for e in hits:path.append(e.p)
	elif rank in [4,5]:
		var first:Dictionary=feet[0]
		var pole:Dictionary={}
		var far:=-1.0
		for e in poles:
			var d:float=center.distance_squared_to(e.p)
			if rank==5 and (e==first or center.direction_to(first.p).dot(center.direction_to(e.p))>-.499999):continue
			if d>far:
				far=d
				pole=e
		if pole.is_empty():return out
		if rank==4:
			path=PackedVector2Array([center,pole.p])
			for e in enemies:
				if e.hp>0 and near_line(e.p,center,pole.p):hits.append(e)
		else:
			path=PackedVector2Array([first.p,center,pole.p])
			hits.assign([first,pole])
	else:
		path=triangle(center,poles)
		if path.is_empty():
			if rank!=9 or manual:return out
			out.base=32
			hits.append(feet[0])
			path=PackedVector2Array([center,feet[0].p])
		else:
			for e in enemies:
				if e.hp<=0:continue
				var within:=inside(e.p,path)
				if rank<=7:
					var rim:=near_line(e.p,path[0],path[1]) or near_line(e.p,path[1],path[2]) or near_line(e.p,path[2],path[0])
					if (rim if rank==6 else within and not rim):hits.append(e)
				elif within:hits.append(e)
	out.path=path
	return out
