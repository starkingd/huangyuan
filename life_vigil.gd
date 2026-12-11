extends RefCounted

static var forms:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/vigils.json"))
const REACH:=148.0
const PICK:=22.0

static func plan(g,target:Vector2)->Dictionary:
	var me:String=g.coop.account if g.coop.active else ""
	var who:=me
	var foot:Vector2=g.player
	var best:=target.distance_squared_to(foot)
	if g.coop.active:
		for name:String in g.coop.teammates:
			var other:Vector2=g.coop.teammates[name]
			var d:=target.distance_squared_to(other)
			if d<=PICK*PICK and (d<best or (d==best and who!=me and name<who)):
				best=d
				foot=other
				who=name
	var error:=""
	if who!=me and not g.unobstructed(g.player,foot,REACH):error="队友太远，或光路被树石、实墙挡住"
	for key in g.vigils:
		var mark:Dictionary=g.vigils[key]
		if g.clock<mark.until and (key==who or mark.owner==me):
			error="此人已有命光" if key==who else "你留下的命光尚未熄灭"
			break
	return {"who":who,"foot":foot,"error":error}

static func mark(g,rank:int,owner:String,who:String,foot:Vector2,serial:int)->void:
	g.vigils[who]={"rank":rank,"owner":owner,"origin":foot,"id":serial,"until":g.clock+forms[str(rank)].life,"first":-1}

# Damage has already passed both armor and shields; turning it is not a real HP loss.
static func turn(g,wound:float,blocked:float,caster:int,proof:Dictionary,ticket:int)->bool:
	if wound<=0 or caster<0:return false
	var who:String=g.coop.account if g.coop.active else ""
	var v:Dictionary=g.vigils.get(who,{})
	if v.is_empty():return false
	var remaining:float=v.until-g.clock
	if g.coop.active:
		if proof.get("id",-1)!=v.id or ticket<0:return false
		remaining=proof.left
	if remaining<=0:return false
	match int(v.rank):
		2:
			if wound>12:return false
		3:
			if blocked<=0:return false
		4:
			if not (proof.get("still",false) if g.coop.active else g.player.distance_to(v.origin)<=12):return false
		5:
			var far:bool=proof.get("far",false) if g.coop.active else g.enemies.any(func(e):return e.id==caster and g.player.distance_squared_to(e.p)>=72*72)
			if not far:return false
		6:
			var hp:float=g.health-wound
			if g.health<g.max_health()/2 or hp<=0 or hp>=g.max_health()/2:return false
		7:
			if v.first<0:v.first=caster
			if v.first==caster:return false
		8:
			if remaining>.400001:return false
		9:
			if wound<g.health:return false
	g.vigils.erase(who)
	if g.coop.active:g.coop.send({"t":"vigil_spent","id":v.id,"ticket":ticket})
	g.arcs.append({"turn_light":true,"points":PackedVector2Array([g.player]),"ttl":.65})
	return true
