extends RefCounted

static var rules:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/passages.json"))

static func blocker(g,p:Vector2) -> String:
	var error:String=g.blink_blocker(p)
	if error!="":return error
	for ally:Vector2 in g.coop.teammates.values():
		if ally.distance_squared_to(p)<144:return "队友占位"
	return ""

static func plan(g,rank:int,target:Vector2) -> Dictionary:
	var r:Dictionary=rules[str(rank)]
	var point:Vector2=g.cast_point(target,r.reach)
	var kind:="ground"
	var idx:=-1
	var name:="指定落点"
	var error:=""
	var hold:float=r.hold
	match rank:
		3:
			if g.clear_walk(g.player,point):error="两岸间没有障碍"
		4:hold+=g.player.distance_to(point)/200
		7:
			var dir:Vector2=g.player.direction_to(target)
			var best:=-2.0
			var gap:=INF
			for i in g.chests.size():
				var s:Dictionary=g.chests[i]
				if not s.open:continue
				var d:float=g.player.distance_to(s.p)
				var dot:=dir.dot(g.player.direction_to(s.p))
				if d>=12 and d<=r.reach and dot>=cos(deg_to_rad(25)) and (dot>best or (dot==best and d<gap)):
					idx=i
					best=dot
					gap=d
			if idx<0:error="该方向没有已搜驿站"
			else:
				kind="site"
				point=g.chests[idx].p
				name=g.site_title(g.chests[idx])
		8:
			kind="spawn"
			point=g.SPAWN
			name="本局出生点"
		9:
			if not g.pinned_site.is_empty() and not g.pinned_site.open:
				idx=g.chests.find(g.pinned_site)
				kind="site"
				point=g.pinned_site.p
				name=g.site_title(g.pinned_site)
			elif g.pinned_site.is_empty() and g.pinned_gate>=0 and g.pinned_gate<g.GATES.size():
				idx=g.pinned_gate
				kind="gate"
				point=g.GATES[idx]
				name=g.GATE_NAMES[idx]
			if idx<0:error="先在小地图标记未搜物资或撤离点"
	if error=="" and g.player.distance_to(point)<12:error="已经在渡口"
	if error=="" and not Rect2(Vector2(10,10),g.MAP-Vector2(20,20)).has_point(point):error="渡口在地图之外"
	var block:=blocker(g,point) if error=="" else ""
	if error=="" and rank!=5:error=block
	if g.fly_left>0:error="落地后才能起渡"
	return {"point":point,"kind":kind,"id":idx,"title":name,"hold":hold,"rank":rank,"error":error,"block":block}

static func changed(g,v:Dictionary) -> bool:
	return v.kind=="site" and (v.id<0 or v.id>=g.chests.size() or g.chests[v.id].p!=v.point or g.chests[v.id].open!=(v.rank==7))
