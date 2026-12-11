extends RefCounted

static var forms:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/springs.json"))
const BEAT:=0.5

static func make(rank:int,p:Vector2)->Dictionary:
	var r:Dictionary=forms[str(rank)]
	return {"spring_rank":rank,"p":p,"r":r.r,"ttl":r.life,"water":float(r.start),"clock":0.0,"slow":1.0,"color":Color("#79d3dc")}

static func within(g,well:Dictionary,foot:Vector2)->bool:
	var r:Dictionary=forms[str(well.spring_rank)]
	var gap:float=well.p.distance_squared_to(foot)
	return gap>=pow(r.get("inner",0),2) and gap<=r.r*r.r and g.unobstructed(well.p,foot,r.r)

static func pulse(g,w:Dictionary,r:Dictionary)->void:
	var missing:float=maxf(0,g.max_health()-g.health)
	var drinks:bool=g.health>0 and missing>0 and within(g,w,g.player)
	if not r.get("quiet",false) or not drinks:w.water=minf(r.cap,w.water+r.flow)
	if not drinks or (r.get("crest",false) and w.water<r.cap):return
	if r.has("critical") and g.health>g.max_health()*r.critical:return
	var offer:=minf(w.water,r.get("pour",w.water))
	if r.has("portion"):
		if missing<r.portion or w.water<r.portion:return
		offer=r.portion
	w.water-=g.drink_spring(minf(missing,offer),w.p)

static func advance(g,w:Dictionary,dt:float)->bool:
	var r:Dictionary=forms[str(w.spring_rank)]
	w.clock+=minf(w.ttl,dt)
	w.ttl=maxf(0,w.ttl-dt)
	while w.clock+.000001>=BEAT:
		w.clock=maxf(0,w.clock-BEAT)
		pulse(g,w,r)
	return w.ttl<=.000001 or (r.flow==0 and w.water<.000001)
