extends RefCounted

static var forms:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/borrowed_faces.json"))
const SIGHT:=145.0

static func allowed(rank:int,aspect:String,source:Dictionary)->bool:
	match rank:
		2,3:return aspect=="prop" and source.get("kind",-1)==rank-2 and source.get("hp",1)>0
		4:return aspect=="chest" and not source.open
		5,6,7:return aspect=="foe" and not source.get("boss",false)
		8:return aspect=="wall" or (aspect=="prop" and source.kind in [0,1] and source.get("hp",1)>0)
		9:return true
	return false

static func witnesses(g,rank:int)->Array:
	var seen:=[]
	if rank<8:return seen
	var screens:Array=g.Catalog.Program.Curtain.screens(g)
	var veiled:bool=g.veil_left()>0
	for e in g.enemies:
		if e.hp<=0 or (rank==9 and not e.get("boss",false)):continue
		var gap:float=e.p.distance_squared_to(g.player)
		if gap>SIGHT*SIGHT or (veiled and gap>=g.Details.VEIL_SIGHT**2):continue
		if g.Catalog.Program.Night.clear_sight(g,e.p,g.player,g.props,g.walls,screens):
			seen.append(e.id)
	return seen

static func fools(g,form:Dictionary,e:Dictionary)->bool:
	if form.is_empty() or form.until<=g.clock:return false
	var rank:int=form.rank
	if e.get("boss",false) and rank<8:return false
	match rank:
		2:return g.player.distance_squared_to(form.foot)<=144
		3:return g.player.distance_squared_to(e.p)>=1600
		4:return form.ref>=0 and form.ref<g.chests.size() and not g.chests[form.ref].open
		5,6:return (form.get("species",form.kind)==e.get("species",e.kind))==(rank==5)
		7:
			for original in g.enemies:
				if original.id==form.ref:return original.hp>0 and g.player.distance_squared_to(original.p)<=48*48
			return false
		8,9:return (rank==9 and not e.get("boss",false)) or not e.get("id",-1) in form.seen
	return false
