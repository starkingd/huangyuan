extends RefCounted

static var forms:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/earth_wards.json"))
const COLOR:=Color("#d9af78")
const PICK:=26.0

static func make(rank:int,p:Vector2,d:Vector2,uid:String,owner:String)->Dictionary:
	var f:Dictionary=forms[str(rank)]
	return {"earth_rank":rank,"p":p,"axis":d,"uid":uid,"owner":owner,"ttl":float(f.life),"r":float(f.r),
		"reserve":float(f.hp),"foe":-1,"color":COLOR,"slow":1.0}

static func own(g,uid:String)->Dictionary:
	for w in g.floods:
		if w.get("earth_rank",0)==9 and w.uid==uid and w.owner==g.coop.account and w.reserve>0 and w.ttl>0:return w
	return {}

static func set_ward(g,owner:String,w:Dictionary)->void:
	for i in range(g.floods.size()-1,-1,-1):
		if g.floods[i].has("earth_rank") and g.floods[i].owner==owner:g.floods.remove_at(i)
	if not w.is_empty():g.floods.append(w)

static func destination(g,aim:Vector2)->Dictionary:
	var who:={"who":g.coop.account,"p":g.player} if aim.distance_to(g.player)<=PICK else {}
	if g.coop.active:
		for name in g.coop.teammates:
			var p:Vector2=g.coop.teammates[name]
			if p.distance_to(g.player)>148 or aim.distance_to(p)>PICK:continue
			if who.is_empty() or aim.distance_squared_to(p)<aim.distance_squared_to(who.p):who={"who":name,"p":p}
	return who

static func covers(w:Dictionary,foot:Vector2)->bool:
	var d:float=w.p.distance_to(foot)
	return w.reserve>0 and w.ttl>0 and d<=w.r and (w.earth_rank!=5 or d>=22)

static func accepts(w:Dictionary,foot:Vector2,src:Vector2,hit:float,foe:int)->bool:
	if not covers(w,foot):return false
	match int(w.earth_rank):
		2:return src.is_finite() and not src.is_equal_approx(foot) and foot.direction_to(src).dot(w.axis)>=.5-.000001
		3:return src.is_finite() and src.distance_to(w.p)>w.r
		6:return hit>=24
		7:
			if not src.is_finite() or src.is_equal_approx(foot):return false
			var ray:=foot-src
			var t:float=(Vector2(w.p)-src).dot(ray)/ray.length_squared()
			return t>0 and t<1 and (src+ray*t).distance_to(w.p)<=10
		8:return foe>=0 and (w.foe<0 or w.foe==foe)
	return true

static func absorb(g,foot:Vector2,src:Vector2,hit:float,foe:int)->float:
	var best:Dictionary={}
	for w in g.floods:
		if w.has("earth_rank") and accepts(w,foot,src,hit,foe) and (best.is_empty() or w.reserve>best.reserve):best=w
	if best.is_empty():return 0
	var cut:=minf(hit,best.reserve)
	if best.earth_rank==8:best.foe=foe
	best.reserve-=cut
	if best.reserve<=0:g.floods.erase(best)
	return cut
