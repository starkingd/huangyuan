extends SceneTree

const Meter=preload("res://time_share.gd")
var errors:=0
var g

func _initialize() -> void:call_deferred("run")

func check(ok:bool,msg:String) -> void:
	if not ok:
		errors+=1
		printerr(msg)

func near(a:Array,b:Array,msg:String) -> void:
	for i in 4:
		check(absf(a[i]-b[i])<0.00002,"%s [%d]: %s vs %s"%[msg,i,a,b])

func item(id:int,rank:=1) -> Dictionary:
	var s:Dictionary=g.seal(id)
	s.rank=rank
	return s

func run() -> void:
	var clocks:=[8.,4.,2.,0.]
	var c:={"rank":2,"focus":0,"enabled":[true,true,true,true],"tags":[["A"],["A","B"],["C"],[]],"paid":[false,true,false,true],"aid":[false,true,false,false],"low":true}
	near(Meter.run(clocks,c,1).left,[7.5,3,0.5,0],"Half a tick from longest to shortest")
	c.rank=3
	near(Meter.run([8.,4.,0.,0.],c).eta,[6,6,0,0],"Pair meet and finish together")
	near(Meter.run(clocks,c,1).left,[7,3,1,0],"A third clock disables paired rhythm")
	c.rank=4
	near(Meter.run(clocks,c,1).left,[8,2,1,0],"Shared element only")
	c.rank=5
	near(Meter.run(clocks,c,1.5).left,[6.75,2.75,0,0],"Cross tail threshold inside frame")
	c.rank=6
	near(Meter.run(clocks,c,1).left,[8,1,2,0],"Two unaffordable clocks help one affordable")
	c.paid.fill(false)
	near(Meter.run(clocks,c,1).left,[7,3,1,0],"No affordable recipient does not freeze time")
	c.rank=7
	near(Meter.run(clocks,c,1).left,[8,2,1,0],"First rescue uses longest non-rescue donor")
	c.low=false
	near(Meter.run(clocks,c,1).left,[7,3,1,0],"No triage above threshold")
	c.rank=8
	near(Meter.run(clocks,c,1).left,[8,2.5,0.5,0],"Rear clock distributes one tick")
	c.rank=9
	near(Meter.run(clocks,c).eta,[8./3,8./3+4,8./3+2,0],"Actual ETA includes frozen intervals")
	near(Meter.run(clocks,c,3).left,[0,4-1./3,2-1./3,0],"Remainder after focus readies is not lost")
	near(Meter.run([8.,8.,8.,8.],c,1).left,[4,8,8,8],"All four real slots can contribute")
	near(Meter.run([0.,4.,2.,0.],c,1).left,[0,3,1,0],"No gift to a ready clock")
	check(clocks==[8.,4.,2.,0.],"Forecast is read-only")
	c.paid=[false,true,false,true]
	c.low=true
	for rank in range(2,10):
		c.rank=rank
		var left:=[7.12,5.8,3.55,2.61]
		var whole:=Meter.run(left,c,5.3)
		for frame in 159:left=Meter.run(left,c,5.3/159).left
		near(left,whole.left,"Same results at different frame rates, rank %d"%rank)
	g=load("res://main.tscn").instantiate()
	var path:="user://time-share-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	g.enemies.clear()
	g.profile.data.manual=""
	for i in 3:g.slots[i]=item([0,4,2][i])
	g.sealed={}
	g.passive=item(20)
	g.refresh_traits()
	check(is_equal_approx(g.cooldown_rate(g.passive_totals),1.15),"Root still gives global rate")
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		g.passive=item(20,rank)
		g.refresh_traits()
		var spec:Dictionary=g.Catalog.describe(g.passive)
		check(spec.program.trigger=="cooling" and spec.program.shape=="" and g.cooldown_rate(g.passive_totals)==1.0,"No inherited on-cast effects or global haste")
		var words:String=spec.name+spec.hint+"".join(g.Details.lines(g.passive,0))+"后钟主钟让时"
		for i in words.length():check(font.has_char(words.unicode_at(i)),"Missing offline glyph "+words[i])
	g.passive=item(20,6)
	g.refresh_traits()
	g.energy=g.cast_cost(g.Catalog.describe(g.slots[0]))
	g.casts=clocks.duplicate()
	near(g.clock_forecast().rate,[3,0,0,1],"Affordability reads actual energy and loadout cost")
	g.sealed=item(10)
	g.passive=item(20,7)
	g.refresh_traits()
	g.casts[3]=4.
	g.health=g.max_health()*.5
	near(g.clock_forecast().rate,[1,1,1,1],"Exactly half health is not triage")
	g.health-=1
	near(g.clock_forecast().rate,[0,1,1,2],"Injured rescue in active sealed slot can receive time")
	g.health=g.max_health()
	g.sealed={}
	g.passive=item(20,9)
	g.refresh_traits()
	g.casts=clocks.duplicate()
	g.handle_key(KEY_W,false,true)
	check(g.clock_slot==1 and g.casts==clocks,"Shift designates without casting")
	g.touch_controls=true
	g.set_inventory(true)
	g.inventory.press(g.inventory.slot_rect(2).get_center())
	g.inventory.release(g.inventory.slot_rect(2).get_center())
	check(g.clock_slot==1,"Merely inspecting cannot redirect the clock")
	g.inventory.press(g.inventory.CLOCK.get_center())
	check(g.clock_slot==2,"Explicit touch action designates without casting")
	g.set_inventory(false)
	g.select_clock(0)
	check(absf(g.cast_wait(0)-8./3)<.00002,"HUD and input buffer use actual ETA")
	g.simulate(1)
	near(g.casts,[5,4,2,0],"Battle advances the real cooldowns")
	g.coop.field_pending[g.slots[1].uid]={}
	near(g.clock_forecast().rate,[2,1,0,1],"Unconfirmed cooldown cannot lend or borrow")
	g.coop.field_pending.clear()
	g.sealed=item(20,8)
	g.refresh_traits()
	g.casts=[8.,4.,2.,5.]
	near(g.clock_forecast().rate,[3,0,0,1],"Sealed passive does not donate; highest form wins")
	g.select_clock(3)
	check(g.clock_slot==0,"Passive seal cannot be designated")
	g.sealed=item(10)
	g.refresh_traits()
	g.casts=[0.4,3.,2.,1.]
	g.energy=g.max_energy()
	check(g.request_cast(0,g.player+Vector2(80,0)) and g.queued_cast.get("slot",-1)==0,"Queues a cast inside its real 0.1s window")
	g.simulate(0.101)
	check(g.queued_cast.is_empty() and g.casts[0]>.4 and not g.shots.is_empty(),"Queued attack fires when master clock readies")
	var count:int=g.shots.size()
	g.simulate(.01)
	check(g.shots.size()==count,"Queued attack is not repeated")
	if "--clock-preview" in OS.get_cmdline_user_args():
		g.touch_controls=false
		g.casts=[0.55,2.3,1.9,0.]
		g.camera=g.clamp_camera(g.player)
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.shots.clear()
		g.notice_time=0
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/time-share.png")==OK,"Rendered master clock")
		g.touch_controls=true
		g.set_inventory(true)
		g.inventory.inspect(g.SEALED_SLOT)
		g.inventory.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/time-share-touch.png")==OK,"Rendered mobile clock selector")
		g.inventory.press(g.inventory.CLOCK.get_center())
		check(g.clock_slot==3,"Touch can choose an active sealed slot")
	g.free()
	DirAccess.remove_absolute(path)
	print("Time share: ","passed" if errors==0 else errors)
	quit(int(errors>0))
