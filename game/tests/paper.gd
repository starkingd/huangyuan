extends Node

const Theatre = preload("res://paper/theatre.gd")
var g
var movie := false
var frame := 0
var out := "res://build/paper-frames"
var failures := 0
var kit:Array[Dictionary]

func verify(ok:bool,reason:String) -> void:
	if not ok:
		push_error(reason)
		failures+=1

func advance(count:int,still:="",record:=true) -> void:
	for i in count:
		g._process(1./60.)
		await RenderingServer.frame_post_draw
		var grab:=movie and record
		var snap:=i==count-1 and not still.is_empty()
		if grab or snap:
			var picture:=get_viewport().get_texture().get_image()
			if snap:
				verify(picture.save_png("res://build/paper-"+still+".png")==OK,"Could not write "+still)
			if grab:
				verify(picture.save_jpg(out+"/%04d.jpg"%frame,.97)==OK,"Capture failed")
				frame+=1

func start(index:int,point:Vector2=Vector2.ZERO,intro:=false) -> void:
	g.chosen_map=index
	g.start_round(kit,{}, {})
	g.notice_time=0.
	if point!=Vector2.ZERO:
		g.player=point
		g.camera=g.clamp_camera(point)
	if not intro:g.art.round_started-=2.

func _ready() -> void:
	if DisplayServer.get_name()=="headless":
		print("Paper renderer needs a graphics context.")
		get_tree().quit(2)
		return
	movie="--movie" in OS.get_cmdline_user_args()
	if movie:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	get_window().mode=Window.MODE_WINDOWED
	get_window().size=Vector2i(1280,720)
	var cfg:=ConfigFile.new()
	cfg.set_value("controls","fullscreen",false)
	cfg.set_value("controls","lock_mouse",false)
	cfg.set_value("mix","music_enabled",false)
	g=preload("res://game.gd").new()
	g.profile_path="user://paper-test-%d.cfg"%OS.get_process_id()
	verify(cfg.save(g.profile_path+".audio")==OK,"Could not isolate display settings")
	add_child(g)
	g.set_process(false)
	g.rng.seed=5031
	kit=[g.Catalog.node_item(6,9,1),g.Catalog.node_item(6,9,0),g.seal(1)]
	if "--bench" in OS.get_cmdline_user_args():
		await benchmark()
		get_tree().quit()
		return
	start(0,Vector2.ZERO,true)
	await advance(2,"flat")
	var stage=g.art.stage
	verify(stage.paper!=null and stage.cache.has("whiteblade") and stage.cache.has("well"),"Imported mesh library missing")
	verify(Theatre.lift(.28,true)>1. and Theatre.lift(1.5,true)==1.,"Spring is not settling")
	var state:int=g.rng.state
	stage.paper.compose()
	verify(state==g.rng.state,"Set dressing changed combat randomness")
	await advance(12,"opening")
	await advance(48,"origin")
	g.route_to(g.CAMPS[0],true)
	await advance(21,"path")
	if movie:await advance(52)
	start(0,g.CAMPS[0]-Vector2(69,13))
	verify(g.cast(0,g.CAMPS[0]),"Could not cast sword rain")
	await advance(39,"rain")
	await advance(82,"planted")
	g.swords.target=g.player+Vector2(91,0)
	verify(g.cast(1,g.swords.target,{},1.),"Could not recall blades")
	await advance(7,"return")
	await advance(41,"dragon")
	if movie:await advance(51)
	start(1,g.map_layout(1).pools[0]+Vector2(-35,4))
	await advance(4,"spring")
	var target:Vector2=g.player+Vector2(19,-60)
	verify(g.cast(2,target),"Could not cast wall")
	await advance(8,"hinge")
	await advance(33,"wall")
	verify(g.walls.size()>1,"Missing separate wall cells")
	g.route_to(g.POOLS[0]+Vector2(38,11),true)
	await advance(42,"crossing")
	if movie:await advance(21)
	start(2,g.map_layout(2).camps[0]-Vector2(74,3))
	var plant:Dictionary=g.forest.plant(g,1,g.player+Vector2(-39,36),"")
	verify(not plant.is_empty(),"No planted tree")
	await advance(42,"grove")
	if not plant.is_empty():
		g.forest.wake(g,plant,"")
		g.forest.command(g,g.screen_point(g.enemies[0].p),true)
	await advance(42,"walker")
	if movie:await advance(43)
	var gate:Vector2=g.map_layout(0).gates[0]
	start(0,gate+Vector2(-61,19))
	g.route_to(gate+Vector2(-6,12),true)
	await advance(35,"gate")
	await advance(26)
	g.update_interact()
	g.do_interact()
	verify(g.extraction>0,"Gate interaction failed")
	await advance(74,"portal")
	if movie:await advance(68)
	print("Paper captured %d frames"%frame)
	await settings()
	await disguises()
	print("Paper checks: %d failures"%failures)
	get_tree().quit(1 if failures>0 else 0)

func settings() -> void:
	start(0)
	await advance(2,"before",false)
	var p:Vector2=g.player
	var menu=g.mix_panel
	menu.open()
	var frozen:float=g.clock
	await advance(4,"settings",false)
	verify(g.clock==frozen,"Settings must pause the page")
	menu.pointer(menu.STYLE.position+Vector2(15,8),true)
	menu.close(false)
	verify(menu.saved_detail and menu.detail_mode,"Cancel must preserve the detail level")
	var original_stage = g.art.stage
	for detailed in [false,true]:
		menu.open()
		menu.pointer(menu.STYLE.position+Vector2(75 if detailed else 15,8),true)
		menu.close(true)
		await advance(3,"after" if detailed else "smooth",false)
		verify(g.art.stage==original_stage and g.art.stage.paper!=null and g.state=="play","Detail change lost the paper scene")
		verify(g.art.stage.high_detail==detailed and (g.art.stage.msaa_3d!=Viewport.MSAA_DISABLED)==detailed,"Quality not applied")
		verify(g.art.stage.paper.directional==detailed,"Wrong shadow mode")
		verify(g.player==p,"Camera switch moved the player")
		verify(g.art.get_children().filter(func(child):return child is SubViewport).size()==1,"Old stage still drawing")
		var disk:=ConfigFile.new()
		verify(disk.load(menu.path)==OK and disk.get_value("display","high_detail")==detailed,"Lost detail preference")
		verify(not menu.saved_controls[1],"Lost unrelated controls")

func disguises() -> void:
	var forms:={
		"pine":{"aspect":"prop","kind":0,"v":0},
		"rock":{"aspect":"prop","kind":1,"v":1},
		"foldgate":{"aspect":"gate"},"well":{"aspect":"pool"},"beacon":{"aspect":"stone"},
		"whiteblade":{"aspect":"sword"},"seal":{"aspect":"drop","id":1},
		"relic":{"aspect":"chest","kind":"relic","open":false,"tag":""},
		"orb":{"aspect":"mote","tag":""},"goldfold":{"aspect":"wall","metal":true},
		"lapels":{"aspect":"ally"},"guard":{"aspect":"foe","kind":1,"boss":false},
		"visage":{"aspect":"device","device":"lure"}
	}
	for kind in forms:
		g.guise=forms[kind].merged({"until":g.clock+2.,"rank":9,"foot":g.player,"seen":{}})
		await advance(3,"mask-"+kind if kind in ["guard","pine","foldgate","visage"] else "",false)
		var stage=g.art.stage
		verify(not stage.actor.knot.visible,"Original hair ribbons leaked through disguise")
		if kind=="guard":
			verify(stage.models.has(-1) and stage.models[-1].visible,"Guard disguise not displayed")
		elif kind=="visage":
			var chest:MultiMesh=stage.groups.get("lapels-echo")
			var mask:MultiMesh=stage.groups.get("visage-echo")
			verify(mask!=null and mask.visible_instance_count==1,"Lure mask not rendered")
			verify(chest!=null and chest.visible_instance_count==1,"Lure robe not rendered")
			if chest:
				var pivot:Vector3=chest.get_instance_transform(0).origin
				verify(Vector2(pivot.x,pivot.z).distance_to(g.player)<.1,"Lure not above player")
		else:
			var found:=false
			for batch in stage.groups.values():
				if batch.mesh==stage.cache[kind] and batch.visible_instance_count>0:
					for i in batch.visible_instance_count:
						var p:Vector3=batch.get_instance_transform(i).origin
						if Vector2(p.x,p.z).distance_to(g.player)<1.:found=true
			verify(found,"No disguise at player for "+kind)
	g.guise.clear()
	await advance(3,"",false)
	verify(not g.art.stage.models[-1].visible,"Disguise survived removal")
	verify(g.art.stage.actor.knot.visible,"Hair ribbons did not return")
	await inspect_echoes()

func inspect_echoes() -> void:
	var stage=g.art.stage
	var unit:Dictionary=g.enemies[0].duplicate()
	unit.id=500
	unit.kind=8
	unit.p=g.player+Vector2(89,0)
	unit.rift={"origin":g.player+Vector2(51,0),"arrived":true,"face":1,"left":.35}
	g.art.refresh_stage()
	stage.rift_echo(unit)
	stage.lure(g.player-Vector2(81,0),g.clock,1.)
	stage.silhouette(g.player-Vector2(44,0),g.clock,-.8,Color("#ff7373",.8))
	verify(stage.used.get("visage-echo",0)==2 and stage.used.get("rift-head-0-echo",0)==1,"Missing echo meshes")
	# Instance counts were already flushed by refresh_stage. Publish only the additional test poses.
	for key in stage.used:stage.groups[key].visible_instance_count=stage.used[key]
	stage.used.clear()
	await RenderingServer.frame_post_draw
	var picture:=get_viewport().get_texture().get_image()
	verify(picture.save_png("res://build/paper-echoes.png")==OK,"No echo capture")
	await advance(2,"",false)
	verify(stage.groups["visage-echo"].visible_instance_count==0,"Ghosts leaked into live scene")

func sample(label:String) -> void:
	var costs:=PackedFloat32Array()
	var cpu:=0.
	for i in 115:
		var stamp:=Time.get_ticks_usec()
		g.art.refresh_stage()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		g.clock+=1./60.
		var update:=(Time.get_ticks_usec()-stamp)*.001
		await RenderingServer.frame_post_draw
		if i>=25:
			cpu+=update
			costs.append((Time.get_ticks_usec()-stamp)*.001)
	costs.sort()
	print("%s: frame p50 %.2f, p95 %.2f ms; stage CPU %.2f ms; %d calls / %d triangles" % [
		label,costs[45],costs[85],cpu/90.,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])

func benchmark() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	start(0,g.CAMPS[0]-Vector2(69,13))
	await advance(4,"",false)
	for quality in [true,false,false,true]:
		g.mix_panel.saved_detail=quality
		await sample("High" if quality else "Smooth")
