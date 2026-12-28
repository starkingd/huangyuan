extends SceneTree

# --headless --script res://tests/cover_checks.gd checks every map. With a
# graphics context the same script also captures the actual paper stage.
const LOW := ["fern","rose","poppy","sprig","bracken","sumac","yucca","grain","aloe","iceleaf","snowchip","juniper"]
const TREES := ["pine","maple","elm","gold","frost"]
const ROCKS := ["rock","mesa","berg"]
# Godot 4.5.1 RNG states immediately after the original bake, before raid RNG restoration.
const BAKED_STATE := [-432288875638786071,-466899167405339521,-6830048459434915207]
var g
var paper
var heights := {}
var failures := 0
var label := "cover"

# Record the actual scenery() submissions even on a headless rendering driver.
# Exclude the separate spring and spawn landmark passes from the ground census.
class Census:
	var ground := {}
	var seals := 0
	func on_stage(_p:Vector2,_r:float) -> bool:
		return false
	func to_world(p:Vector2,h:=0.) -> Vector3:
		return Vector3(p.x,h,p.y)
	func instance(kind:String,_color:Color,pos:Vector3,axes:Basis) -> void:
		if kind=="talisman":seals+=1
		elif pos.y==0 or kind not in ["snowchip","petal"]:
			var p:=Vector2(pos.x,pos.z)
			ground.get_or_add(p,[]).append([kind,axes.y.length()])

func check(ok:bool,reason:String) -> void:
	if ok:return
	failures+=1
	if failures<=15:push_error(label+": "+reason)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var path:="user://cover-%d-%d.cfg"%[OS.get_process_id(),Time.get_ticks_usec()]
	var cfg:=ConfigFile.new()
	cfg.set_value("controls","fullscreen",false)
	cfg.set_value("controls","lock_mouse",false)
	cfg.set_value("mix","music_enabled",false)
	cfg.set_value("display","high_detail",true)
	if cfg.save(path+".audio")!=OK:
		quit(2)
		return
	g=load("res://game.gd").new()
	g.profile_path=path
	root.add_child(g)
	g.set_process(false)
	g.set_process_input(false)
	g.logistics.hide()
	g.hud.hide()
	g.rng.seed=5031
	for method in ["sprite","strider_pose","draw_mantle","draw_site_hand","draw_cast_hand","draw_defeat","foe_palette"]:
		check(not g.art.has_method(method),"Legacy sprite path: "+method)
	var constants:Dictionary=g.art.get_script().get_script_constant_map()
	for key in ["HERO","FOE_BODIES","LURE_SHADE"]:
		check(not constants.has(key),"Legacy sprite table: "+key)
	paper=load("res://paper/theatre.gd").new()
	paper.game=g
	paper.stage=Census.new()
	paper.age=3.
	check_meshes()
	var atlas=JSON.parse_string(FileAccess.get_file_as_string("res://packaging/coop/maps.json"))
	check(atlas is Array and atlas.size()==g.Maps.NAMES.size(),"Missing co-op collision baseline")
	var kit:Array[Dictionary]=[g.seal(0),g.seal(1),g.seal(2)]
	for region in g.Maps.NAMES.size():
		g.chosen_map=region
		g.start_round(kit,{}, {})
		label=g.Maps.NAMES[region]
		paper.region=region
		check_bake(region)
		if atlas is Array and region<atlas.size():check_baseline(atlas[region])
		var solids:=audit()
		if DisplayServer.get_name()!="headless":
			await capture(solids)
		check_interactions(solids)
	paper.lamp.free()
	paper.shadows.free()
	g.queue_free()
	await process_frame
	for suffix in ["",".audio"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Cover checks: %d failures"%failures)
	quit(1 if failures else 0)

func check_meshes() -> void:
	var pieces:Node=paper.CUTS.instantiate()
	for node in pieces.find_children("*","MeshInstance3D",true,false):
		heights[String(node.name)]=node.mesh.get_aabb().size.y
	pieces.free()
	for kind in LOW+TREES+ROCKS+["talisman"]:
		var height:float=heights.get(kind,0.)
		check(height>0.,"Missing imported mesh "+kind)
		if kind in LOW:check(height<=18.,"Overgrown cover %s: %.2f"%[kind,height])
		if kind in TREES+ROCKS:check(height>24.,"Short obstacle "+kind)

func check_bake(region:int) -> void:
	# A normal load restores raid randomness. Check the generator itself before
	# measuring collisions on the original round's objects and navigation grid.
	var original:Array[Dictionary]=g.props
	var raid_rng:RandomNumberGenerator=g.rng
	var fresh:Array[Dictionary]=[]
	g.props=fresh
	g.rng=RandomNumberGenerator.new()
	g.bake_map()
	check(g.rng.state==BAKED_STATE[region],"Map RNG sequence changed: "+str(g.rng.state))
	check(fresh==original,"Rebaked prop coordinates or attributes differ")
	g.props=original
	g.rng=raid_rng

# Same rounding as packaging/make_coop_maps.gd; never regenerate the fixture.
func check_baseline(variants:Array) -> void:
	var scenery:=[]
	var obstacles:=[]
	for prop in g.props:
		# JSON.parse_string represents all numbers as floats, including IDs.
		var x:=roundf(prop.p.x)
		var y:=roundf(prop.p.y)
		scenery.append([float(prop.prop_id),x,y,float(prop.kind),float(prop.v)])
		if prop.r>0:obstacles.append([x,y,prop.r])
	check(variants.size()==g.Maps.DIFFICULTIES.size(),"Missing co-op difficulty")
	for i in variants.size():
		check(variants[i].scenery==scenery,"Scenery IDs / variants moved for difficulty "+str(i))
		check(variants[i].obstacles==obstacles,"Collision centers / radii changed for difficulty "+str(i))

func audit() -> Array:
	var region:int=paper.region
	var low:Array=paper.GROUNDCOVER[region]
	for kind in low:check(kind in LOW,"Unapproved groundcover "+kind)
	var state:int=g.rng.state
	var before:Array=g.props.duplicate(true)
	paper.compose()
	var expected:={}
	var cuts:=0
	for cluster in paper.clusters.values():
		for spec in cluster:
			check(spec[1] in LOW and spec[1] in low,"Invalid cluster: "+str(spec))
			expected[spec[0]]=spec[1]
			cuts+=1
	check(cuts>0,"Empty cluster pass")
	var solids:=[]
	var trees:=0
	for prop in g.props:
		if prop.kind>=2:
			check(prop.r==0 and not prop.has("hp"),"Solid decoration "+str(prop))
			expected[prop.p]=low[prop.v]
			continue
		var tree:bool=prop.kind==0
		var kind:String=paper.TREES[region][prop.v] if tree else paper.STONES[region]
		check(kind in (TREES if tree else ROCKS),"Obstacle mapped to "+kind)
		check(prop.r==(10 if tree else 9) and prop.hp==(60 if tree else 90) and prop.max_hp==prop.hp,"Changed obstacle "+str(prop))
		check(g.collision(prop.p,1) and g.nav.is_point_solid(Vector2i(prop.p/g.NAV_SIZE)),"Missing collision "+str(prop.p))
		check(not expected.has(prop.p),"Duplicate obstacle "+str(prop.p))
		expected[prop.p]=kind
		solids.append(prop)
		if tree:trees+=1
	check(trees>0 and trees<solids.size(),"Need both trees and rocks")
	check_collision_map(solids,expected)
	var seen:={}
	var span:Vector2=g.SIZE/g.FLAT
	for y in ceili(g.MAP.y/span.y):
		for x in ceili(g.MAP.x/span.x):
			paper.center=(Vector2(x,y)+Vector2(.5,.5))*span
			var stage:Census=paper.stage
			stage.ground.clear()
			stage.seals=0
			paper.scenery()
			var marked:=0
			for p in stage.ground:
				for item in stage.ground[p]:
					var kind:String=item[0]
					check(expected.get(p)==kind,"Unexpected %s at %s"%[kind,p])
					if kind in LOW:
						check(heights.get(kind,0.)*item[1]<=21.,"Tall decoration "+kind)
					else:
						check(stage.ground[p].size()==1,"Overlapping obstacle "+str(p))
						marked+=1
					seen[p]=kind
			check(stage.seals==marked,"Missing or extra obstacle talisman")
	check(seen==expected,"Scenery locations or models differ: %d seen, %d expected"%[seen.size(),expected.size()])
	check(g.rng.state==state and g.props==before,"Scenery modified game state")
	print("%s: %d cuts, %d decorative props, %d trees, %d rocks, %d locations"%[label,cuts,g.props.size()-solids.size(),trees,solids.size()-trees,seen.size()])
	return solids

# Cover can overlap the map edge or a real obstacle. Only those should block.
func check_collision_map(solids:Array,locations:Dictionary) -> void:
	var bounds:=Rect2(Vector2(10,10),g.MAP-Vector2(20,20))
	var blocked:=func(p:Vector2,r:float) -> bool:
		if not bounds.has_point(p):return true
		for prop in solids:
			if p.distance_squared_to(prop.p)<(prop.r+r)**2:return true
		return false
	for p in locations:
		if locations[p] in LOW:
			check(g.collision(p,7)==blocked.call(p,7),"Unexpected cover collision at "+str(p))
	for y in g.nav.region.size.y:
		for x in g.nav.region.size.x:
			var cell:=Vector2i(x,y)
			check(g.nav.is_point_solid(cell)==blocked.call(g.cell_center(cell),9),"Wrong navigation at "+str(cell))

func check_interactions(solids:Array) -> void:
	var trees:Array=solids.filter(func(o):return o.kind==0)
	check(g.forest.eligible(g,g.MAP.length())==trees,"Wake targets differ from natural trees")
	for prop in solids:
		var dir:=Vector2.RIGHT if prop.p.x>g.MAP.x*.5 else Vector2.LEFT
		var ray:Dictionary=g.trace_ray(prop.p-dir*12,dir,24,0)
		check(ray.blocked and is_same(ray.get("prop"),prop) and ray.end.distance_to(prop.p-dir*prop.r)<.01,"Ray missed "+str(prop.p))
		g.player=prop.p-dir*20
		check(is_same(g.guise_target(prop.p,2+prop.kind).get("source"),prop),"Disguise missed "+str(prop.p))
		check(not g.blink_clear(prop.p),"Blink entered obstacle")
	for kind in [0,1]:
		var tested:=false
		for prop in solids:
			if prop.kind!=kind or not Rect2(Vector2.ZERO,g.MAP).grow(-50).has_point(prop.p):continue
			if solids.any(func(o):return o.p!=prop.p and o.p.distance_to(prop.p)<54):continue
			g.player=prop.p-Vector2(21,0)
			g.clock+=.6
			g.update_interact()
			check(g.interact.get("kind")=="obstacle" and is_same(g.interact.get("target"),prop),"Cannot dismantle "+str(prop.p))
			g.do_interact()
			check(prop.hp==prop.max_hp-15 and g.collision(prop.p,1),"Wrong first hit")
			g.damage_prop(prop,prop.hp)
			check(not g.props.has(prop) and not g.collision(prop.p,7),"Destroyed object still solid")
			check(not g.nav.is_point_solid(Vector2i(prop.p/g.NAV_SIZE)) and g.unobstructed(g.player,prop.p,24),"Path still blocked after removal")
			if kind==0:
				check(g.forest.site(g,prop.p)=="","Cannot replant on cleared ground")
				var seedling:Dictionary=g.forest.plant(g,1,prop.p,"")
				check(g.collision(prop.p,1) and g.forest.eligible(g,30).has(seedling),"Planted tree is not active")
				g.forest.wake(g,seedling,"")
				check(g.forest.walkers.has(seedling) and not g.collision(prop.p,1),"Awakening left a solid stump")
			tested=true
			break
		check(tested,"No isolated obstacle to dismantle for kind "+str(kind))

func capture(solids:Array) -> void:
	var best:=INF
	var center:Vector2=g.SPAWN
	for tree in solids:
		if tree.kind!=0:continue
		for rock in solids:
			if rock.kind!=1:continue
			var mid:Vector2=tree.p.lerp(rock.p,.5)
			var delta:Vector2=(tree.p-rock.p).abs()
			var cost:=delta.distance_to(Vector2(150,48))+mid.distance_to(g.MAP*.5)*.1
			if cost<best:
				best=cost
				center=mid
	g.camera=g.clamp_camera(center)
	g.player=g.cell_center(g.nearest_clear(center))
	g.notice_time=0.
	g.inventory_open=true
	g.art.round_started=g.clock-3.
	for i in 3:
		g.art.refresh_stage()
		if g.art.stage==null or g.art.stage.paper==null:
			check(false,"Paper stage missing")
			return
		g.art.queue_redraw()
		await RenderingServer.frame_post_draw
	var stage=g.art.stage
	var displayed:={}
	for kind in TREES+ROCKS:
		for batch in stage.groups.values():
			if batch.mesh!=stage.cache[kind]:continue
			for i in batch.visible_instance_count:
				var pos:Vector3=batch.get_instance_transform(i).origin
				var p:=Vector2(pos.x,pos.z)
				check(not displayed.has(p),"Duplicate obstacle mesh")
				displayed[p]=kind
				check(solids.any(func(o):return o.p==p and (o.kind==0)==(kind in TREES)),"Rendered false "+kind)
	var visible:={}
	for prop in solids:
		if Rect2(Vector2.ZERO,g.SIZE).has_point(g.screen_point(prop.p)):
			check(displayed.has(prop.p),"Invisible solid "+str(prop.p))
			visible[prop.kind]=true
	check(visible.size()==2,"Capture needs a tree and rock")
	var image:=root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build"))
	var file:="res://build/cover-%d.png"%g.active_map
	check(not image.is_empty() and image.save_png(file)==OK,"Capture failed: "+file)
