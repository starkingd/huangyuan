extends Node

# Inspect the same meshes and motion code used in the live battle, without scenery hiding joints.
var game
var stage
var prefix:="hero-"
var failures:=0

func check(pass_condition:bool,reason:String) -> void:
	if pass_condition:return
	failures+=1
	push_error(reason)

func _ready() -> void:
	var args:=OS.get_cmdline_user_args()
	if "--before" in args:prefix+="before-"
	if DisplayServer.get_name()=="headless":
		get_tree().quit(2)
		return
	var path:="user://hero-inspection-%d.cfg"%OS.get_process_id()
	var cfg:=ConfigFile.new()
	cfg.set_value("controls","fullscreen",false)
	cfg.set_value("controls","lock_mouse",false)
	cfg.set_value("mix","music_enabled",false)
	cfg.set_value("display","high_detail",not "--smooth" in args)
	check(cfg.save(path+".audio")==OK,"Could not isolate settings")
	get_window().mode=Window.MODE_WINDOWED
	get_window().size=Vector2i(1280,720)
	game=preload("res://game.gd").new()
	game.profile_path=path
	add_child(game)
	game.set_process(false)
	game.rng.seed=4902
	var kit:Array[Dictionary]=[game.seal(0),game.seal(1),game.seal(2)]
	game.start_round(kit,{}, {})
	game.notice_time=0.
	game.art.round_started=-3.
	game.clock=2.25
	game._process(0.)
	stage=game.art.stage
	stage.heading=.5
	game.art.refresh_stage()
	await RenderingServer.frame_post_draw
	write_image(get_viewport().get_texture().get_image(),"battle")
	game.hud.hide()
	game.art.hide()
	for rig in stage.models.values():rig.visible=false
	stage.size=Vector2i(600,600)
	stage.eye.set_orthogonal(60.,.5,1500.)
	stage.eye.environment.background_color=Color("#8aa7a1")
	stage.transparent_bg=false
	for i in 8:
		await pose("turn-%d"%i,i*PI/4.,.803)
	for k in 4:
		game.basic.kind=k
		game.basic.direction=Vector2.from_angle(.44)
		game.basic.remaining=game.basic.DELAY[k]-.09
		await pose("stance-%d"%k,1.13,.803)
	game.basic.kind=0
	game.basic.reset()
	await pose("portrait",.53,.32)
	check(game.art.stage.get_texture().get_size()==Vector2(600,600),"Rig inspection target is missing")
	check(stage.high_detail==not ("--smooth" in args),"Detail setting was not respected")
	await compare_silhouettes()
	await inspect_devices()
	game.queue_free()
	await get_tree().process_frame
	for suffix in ["",".audio"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("Hero turntable checks: ",failures," failures")
	get_tree().quit(1 if failures else 0)

func pose(label:String,angle:float,pitch:float) -> void:
	stage.heading=angle
	stage.eye.rotation=Vector3(-pitch,0.,0.)
	stage.eye.position=stage.to_world(game.player,18.)+stage.eye.basis.z*660.
	stage.traveler(1./60.)
	for key in stage.groups:stage.groups[key].visible_instance_count=stage.used.get(key,0)
	stage.used.clear()
	stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	write_image(stage.get_texture().get_image(),label)

func write_image(picture:Image,label:String) -> void:
	check(not picture.is_empty(),"Missing "+label)
	check(picture.save_png("res://build/"+prefix+label+".png")==OK,"Could not save "+label)

func compare_silhouettes() -> void:
	stage.size=Vector2i(1760,480)
	stage.eye.set_orthogonal(72.,.5,1500.)
	var poses:=[-.11,-.803]
	for pass_id in 2:
		stage.eye.rotation=Vector3(poses[pass_id],0.,0.)
		stage.eye.position=stage.to_world(game.player+Vector2(21,0),23.)+stage.eye.basis.z*660.
		for j in 5:
			var foe:Dictionary=game.enemies.back().duplicate() if j==4 else game.enemies[0].duplicate()
			foe.id=1200+j
			foe.kind=[1,0,2,4,0][j]
			foe.p=game.player+Vector2([-82,-43,39,77,116][j],0)
			foe.model_dir=Vector2(.24,1).normalized()
			foe.phase=0.
			stage.sync_guard(foe,1./60.)
		await pose_at_current_eye("scale-%d"%pass_id)
	var patrol=stage.models[1201]
	var shoulder:float=patrol.joints.arm1.global_position.y
	var hero_shoulder:float=stage.actor.HEIGHT_SCALE*(stage.actor.WAIST+stage.actor.SHOULDER*stage.actor.JACKET.y.y)
	check(absf(shoulder-hero_shoulder)<2.,"Shoulders must share the patrol's scale")
	print("Shoulder height, hero: %.2f, patrol: %.2f, boss: %.2f"%[hero_shoulder,shoulder,stage.models[1204].joints.arm1.global_position.y])

func pose_at_current_eye(label:String) -> void:
	stage.heading=.24
	stage.traveler(1./60.)
	stage.flush_instances()
	await RenderingServer.frame_post_draw
	write_image(stage.get_texture().get_image(),label)

func inspect_devices() -> void:
	for rig in stage.models.values():rig.visible=false
	stage.actor.knot.hide()
	stage.eye.rotation.x=-.57
	stage.eye.position=stage.to_world(game.player,14.)+stage.eye.basis.z*660.
	var origin:Vector2=game.player
	for i in 2:
		var lamp:Dictionary=game.Catalog.Program.Lamp.make(9,origin+Vector2(-104+36*i,0),Vector2.DOWN,Color.WHITE,1.)
		if i:lamp.charges=2
		stage.field_fx(lamp,game.clock)
	var young:Dictionary=game.new_bud(origin+Vector2(-35,0),1)
	young.ttl=.1
	young.picked=1
	stage.field_fx(young,game.clock)
	var ripe:Dictionary=game.new_bud(origin,9)
	ripe.ttl=.1
	stage.field_fx(ripe,game.clock)
	for i in 2:
		stage.field_fx({"p":origin+Vector2(36+26*i,0),"deployable":"mine","ttl":2.,"element":["雷","火"][i]},game.clock)
	stage.field_fx({"p":origin+Vector2(98,0),"r":21.,"stone_hp":game.Catalog.Program.STONE_SHIELD.capacity*.65},game.clock)
	var counts:={"wickstand":2,"lightpetal":10,"budBough":2,"budFruit":2,"thunderCoil":1,"fireMine":1,"clayShard":6}
	for kind in counts:
		var emitted:=0
		for key in stage.used:
			if stage.groups[key].mesh==stage.cache[kind]:emitted+=stage.used[key]
		check(emitted==counts[kind],"Wrong live device part count: %s (%d)"%[kind,emitted])
	stage.flush_instances()
	await RenderingServer.frame_post_draw
	write_image(stage.get_texture().get_image(),"devices")
