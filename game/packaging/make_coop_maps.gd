extends SceneTree

func _initialize() -> void:
	call_deferred("generate")

func xy(p: Vector2) -> Array:
	return [roundi(p.x),roundi(p.y)]

func generate() -> void:
	var g = load("res://main.tscn").instantiate()
	g.profile_path = "user://coop-map-export.cfg"
	root.add_child(g)
	var atlas := []
	for m in g.Maps.NAMES.size():
		g.chosen_map = m
		var variants := []
		for d in g.Maps.DIFFICULTIES.size():
			g.chosen_difficulty = d
			var basic: Array[Dictionary] = [g.seal(0),g.seal(1),g.seal(2)]
			g.start_round(basic,{},{})
			g.rng.seed = 7351 + m*10 + d
			var data := {"spawn":xy(g.SPAWN),"sites":[],"foes":[],"gates":[],"pools":[],"scenery":[],"boss":[],"obstacles":[],"map":m}
			for prop in g.props:
				data.scenery.append([prop.prop_id,roundi(prop.p.x),roundi(prop.p.y),prop.kind,prop.v])
				if prop.r>0:data.obstacles.append([roundi(prop.p.x),roundi(prop.p.y),prop.r])
			for p in g.POOLS:data.pools.append(xy(p))
			var pages: Array = g.unknown_page_pools([])
			for p in g.GATES:
				data.gates.append(xy(p))
			for i in g.CAMPS.size():
				var site := {"p":xy(g.CAMPS[i]),"kind":g.chests[i].kind,"tag":g.chests[i].tag,"options":[]}
				for n in 24:
					var loot: Dictionary = g.make_site(i,pages)
					loot.erase("p")
					loot.item.erase("uid")
					site.options.append(loot)
				data.sites.append(site)
			for e in g.enemies:
				data.foes.append({"id":e.id,"kind":e.kind,"p":xy(e.home),"hp":e.max_hp,"boss":e.get("boss",false),"speed":g.FOE_SPEED[e.kind]})
				if e.has("species"):data.foes.back().species=e.species
			for i in 64:
				var prize:Dictionary=g.roll_field_loot(true)
				prize.erase("uid")
				data.boss.append(prize)
			variants.append(data)
		atlas.append(variants)
	var file := FileAccess.open("res://packaging/coop/maps.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(atlas))
	file.close()
	g.free()
	quit()
