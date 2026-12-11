extends SceneTree

const P:=Vector2(600,600)
var g
var model:Dictionary
var failed:=0

func _initialize() -> void:call_deferred("run")

func check(ok:bool,why:String) -> void:
	if not ok:
		failed+=1
		printerr(why)

func setup(rank:int) -> void:
	g.player=P
	g.enemies.clear()
	g.walls.clear()
	g.props.clear()
	g.floods.clear()
	g.energy=100
	g.casts[0]=0
	g.slots[0]=g.seal(5)
	g.slots[0].rank=rank
	g.recent_hits.clear()

func foe(x:int,y:=0) -> Dictionary:
	var e:=model.duplicate(true)
	e.merge({"p":P+Vector2(x,y),"id":g.enemies.size(),"hp":1000.0,"max_hp":1000.0,"boss":false},true)
	g.enemies.append(e)
	return e

func wall(x:int,y:int,height:int) -> void:
	g.walls.append({"box":Rect2(P+Vector2(x,y),Vector2(12,height)),"hp":24,"max_hp":24,"ttl":INF,"metal":false,"color":Color.BURLYWOOD,"born":0})

func advance(time:float,steps:int) -> void:
	for i in steps:g.tick_effects(time/steps)

func launch(x:=100) -> void:check(g.cast(0,P+Vector2(x,0)),"Can cast this tide form")

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://tide-forms-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	model=g.enemies[0].duplicate(true)
	g.profile.data.manual=""
	g.attributes=[0,0,0,0,0]
	for steps in [1,13,120]:
		setup(1)
		var e:=foe(112)
		var near:=foe(32)
		launch()
		advance(2,steps)
		check(e.hp==981 and near.hp==981,"R1 washes across both targets")
		setup(2)
		e=foe(112)
		near=foe(32)
		var flank:=foe(112,12)
		launch()
		advance(2,steps)
		check(e.hp==1000 and near.hp==961 and flank.hp==961,"R2 front body stops only its own channel, regardless of enemy order")
		setup(3)
		e=foe(75)
		near=foe(75,-24)
		flank=foe(75,24)
		launch()
		advance(2,steps)
		check(e.hp==1000 and near.hp==952 and flank.hp==952,"R3 center stays dry; both flanks hit")
		setup(4)
		e=foe(96)
		near=foe(72)
		flank=foe(112,20)
		wall(35,14,30)
		launch(96)
		advance(2,steps)
		check(e.hp==945 and near.hp==1000 and flank.hp==1000,"R4 surfaces at the selected depth, not behind blocked channels")
		setup(5)
		wall(95,-42,84)
		e=foe(38)
		launch()
		advance(.35,steps)
		check(e.hp==1000 and not e.has("wave_slow"),"R5 outward scout never damages or slows")
		advance(1.8,steps)
		check(e.hp==926,"R5 one shared reflected hit")
		setup(6)
		e=foe(100)
		near=foe(24)
		flank=foe(100,20)
		wall(52,-45,38)
		wall(52,7,38)
		launch()
		advance(2,steps)
		check(e.hp==874 and near.hp==982 and flank.hp==1000,"R6 pressure is measured at the target, not the end of the simulation frame")
		setup(7)
		e=foe(60)
		near=foe(112)
		flank=foe(35,20)
		wall(65,15,15)
		launch(90)
		advance(2,steps)
		check(e.hp==926 and near.hp==1000 and flank.hp==982,"R7 reflects only at the named range; early landfall absorbs")
		setup(8)
		e=foe(0)
		near=foe(0,27)
		wall(90,-45,90)
		launch()
		g.player=P+Vector2(0,48)
		advance(2,steps)
		check(e.hp==874 and near.hp==1000,"R8 all seven reach the old foot, not new foot (steps %d, old %s, side %s)"%[steps,e.hp,near.hp])
		setup(9)
		e=foe(56)
		flank=foe(56,26)
		wall(100,-6,12)
		launch()
		advance(2,steps)
		check(e.hp==856 and flank.hp==964,"R9 only the part that hits shore returns")
	setup(8)
	var live:=foe(4)
	wall(110,-42,84)
	launch()
	advance(.61,50)
	wall(48,-42,84)
	advance(1.4,100)
	check(live.hp==1000,"A newly raised wall can intercept converging returns after reflection")
	setup(9)
	g.player=Vector2(75,600)
	var rim:=foe(0)
	rim.p=Vector2(42,600)
	g.cast(0,Vector2(0,600))
	advance(2,90)
	check(rim.hp==964,"The invisible map boundary is not a shore")
	setup(8)
	var untouched:=foe(0)
	wall(96,-42,84)
	g.launch_tide(P,Vector2.RIGHT,8,0,100)
	advance(2,120)
	check(untouched.hp==1000 and not untouched.has("wave_slow"),"A teammate's cosmetic wave can never deal a second hit or apply slow")
	if "--tide-preview" in OS.get_cmdline_user_args():
		setup(8)
		for y in range(-42,42,12):wall(112,y,12)
		g.camera=g.clamp_camera(P+Vector2(28,0))
		g.selected=0
		g.slots[1]=g.seal(1)
		g.mix_panel.saved_modes[0]=true
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.queued_cast={"slot":0,"item":g.slots[0],"target":P+Vector2(115,0),"until":g.clock+.15}
		g.notice_time=0
		g.hit_labels.clear()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/tide-aim.png")==OK,"Capture true return paths")
		g.queued_cast.clear()
		launch()
		g.player=P+Vector2(-9,40)
		foe(10)
		advance(.80,45)
		g.notice_time=0
		g.queued_cast.clear()
		g.hit_labels.clear()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/tide-confluence.png")==OK,"Capture converging water")
	g.free()
	DirAccess.remove_absolute(path)
	print("Tide route: ","passed" if failed==0 else failed)
	quit(int(failed>0))
