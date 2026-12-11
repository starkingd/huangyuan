extends RefCounted

static var rules:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/needles.json"))

static func rule(rank:int) -> Dictionary:
	return rules[str(rank)]

static func observed(g,e:Dictionary)->Dictionary:
	return g.coop.needle_beat(e.id) if g.coop.active else beat(e)

# Return only the clock before the next commitment, never travel, recovery or a fired projectile.
static func beat(e:Dictionary) -> Dictionary:
	var key:=""
	var field:="left"
	var sign_value:=1
	if e.get("charge",0.0)>0:
		key="charge"
		field="charge"
	else:
		for k in ["swing","lance","siphon","prism","weave","pattern","rift","lob","mend","sow","throw_disc","breach","glean"]:
			if e.has(k):
				key=k
				break
		if key=="":return {}
		if key=="swing" and e.swing.struck:return {}
		if key in ["lance","siphon"]:field="wind"
		if key in ["prism","weave"]:
			field="t"
			sign_value=-1
	var state:Dictionary=e if key=="charge" else e[key]
	var left:float=state[field]*sign_value
	if left<=0:return {}
	var stage:int=state.get("stage",0)
	var speed:float=e.get("field_clock",1.0)
	if speed<=0:return {}
	return {"key":key,"field":field,"sign":sign_value,"stage":stage,"left":left/speed,"delayed":state.get("delayed_stage",-1)==stage}

static func select(g,center:Vector2,rank:int) -> Array:
	var rulebook:=rule(rank)
	var eligible:=[]
	for e in g.enemies:
		if e.hp<=0 or center.distance_squared_to(e.p)>rulebook.r*rulebook.r:continue
		var b:=observed(g,e)
		if b.is_empty() or b.left<rulebook.get("min",0.0) or b.left>rulebook.get("max",INF):continue
		if rank==4 and g.player.distance_to(e.p)<rulebook.far:continue
		if rank==6 and b.delayed:continue
		if rank==7 and g.enemies.any(func(o):return o.id!=e.id and o.hp>0 and e.p.distance_to(o.p)<=rulebook.alone):continue
		b.foe=e
		b.gap=center.distance_squared_to(e.p)
		eligible.append(b)
	eligible.sort_custom(func(a,b):
		if rank==5 and a.left!=b.left:return a.left<b.left
		return a.gap<b.gap if a.gap!=b.gap else a.foe.id<b.foe.id)
	if rank==8:
		for i in eligible.size():
			for j in range(i+1,eligible.size()):
				if absf(eligible[i].left-eligible[j].left)<=rulebook.pair+0.000001:return [eligible[i],eligible[j]]
		return []
	return eligible.slice(0,1)

static func resolve(g,pick:Dictionary,rank:int) -> void:
	var e:Dictionary=pick.foe
	var state:Dictionary=e if pick.key=="charge" else e[pick.key]
	if rank==6:
		state[pick.field]+=pick.sign*float(rule(rank).delay)
		state.delayed_stage=pick.stage
		return
	if pick.key=="charge":e.charge=0.0
	elif pick.key=="pattern" and state.stage+1<state.stages.size():
		var skipped_time:float=state.left
		state.erase("draft")
		state.stage+=1
		state.span=skipped_time+(0.65 if e.species=="ferryman" else 0.48)
		state.left=state.span
	else:e.erase(pick.key)
	e.interrupt_until=g.clock+g.INTERRUPT_FLASH
