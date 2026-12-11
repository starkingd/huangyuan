extends SceneTree

const P:=Vector2(680,650)
var g
var prototype:Dictionary
var errors:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->void:
	if not ok:
		errors+=1
		printerr(note)
func fresh()->void:
	g.player=P
	g.floods.clear()
	g.enemies.clear()
	g.props.clear()
	g.walls.clear()
	g.arcs.clear()
	g.shots.clear()
func plant(rank:int,offset:=Vector2.ZERO)->Dictionary:
	g.slots[0]=g.seal(22)
	g.slots[0].rank=rank
	g.refresh_traits()
	g.casts[0]=0
	g.energy=g.max_energy()
	check(g.cast(0,P+offset),"Plant %d at the actual aimed position"%rank)
	return g.floods.back()
func enemy(offset:Vector2,id:int)->Dictionary:
	var e:=prototype.duplicate(true)
	e.merge({"id":id,"hp":5000.0,"max_hp":5000.0,"p":P+offset},true)
	g.enemies.append(e)
	return e
func lit(m:Dictionary)->void:
	g.travel_shot({"p":m.p-Vector2(0,15),"dir":Vector2.DOWN,"damage":1,"flame":true,"color":Color.WHITE},16)
func wall(off:Vector2)->void:g.walls.append({"box":Rect2(P+off-Vector2(6,6),Vector2(12,12)),"hp":40,"max_hp":40,"ttl":100,"color":Color.GOLD})
func fight_frame()->void:
	g.clock+=.05
	g.simulate(.05)
func run()->void:
	g=load("res://main.tscn").instantiate()
	var path:="user://cinder-check-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	g.profile.data.manual=""
	prototype=g.enemies[0].duplicate(true)
	var lord:Dictionary=g.enemies.back().duplicate(true)
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		var item:Dictionary=g.seal(22)
		item.rank=rank
		var spec:Dictionary=g.Catalog.describe(item)
		var text:String=spec.name+spec.hint+"".join(g.Details.lines(item,0))
		for i in text.length():check(font.has_char(text.unicode_at(i)),"Missing cinder UI glyph: "+text[i])
	fresh()
	var m:=plant(2)
	var e:=enemy(Vector2(10,0),1)
	g.tick_effects(.1)
	check(e.hp==5000 and not m.has("spent"),"No pressure ignition for rank two")
	e.p=P+Vector2(38,0)
	lit(m)
	g.tick_effects(0)
	check(e.hp<5000 and m.spent,"Ray may ignite without stepping into the core")
	fresh()
	m=plant(3)
	e=enemy(Vector2(16.1,0),1)
	g.tick_effects(0)
	check(e.hp==5000,"Outside the small core")
	e.p=P+Vector2(16,0)
	g.tick_effects(0)
	check(m.spent,"Boundary counts as a step")
	fresh()
	m=plant(4)
	e=enemy(Vector2(10,0),1)
	g.tick_effects(.1)
	enemy(Vector2(40,0),2)
	g.tick_effects(.1)
	check(not m.has("spent"),"Unrelated outsider cannot complete another target's exit")
	e.p=P+Vector2(37,0)
	g.tick_effects(0)
	check(m.spent and e.hp<5000,"The same living target leaving the core trips it")
	fresh()
	m=plant(5)
	e=enemy(Vector2(7,0),1)
	g.tick_effects(.5)
	e.p=P+Vector2(60,0)
	var other:=enemy(Vector2(7,0),2)
	g.tick_effects(.5)
	check(not m.has("spent"),"Dwell is individual, not pooled")
	g.tick_effects(.25)
	check(m.spent and other.hp<5000 and e.hp==5000,"Uninterrupted presence for 0.75s")
	fresh()
	m=plant(6)
	e=enemy(Vector2(20,0),1)
	other=enemy(Vector2(8,7),2)
	g.tick_effects(.3)
	check(not m.has("spent"),"Same-side targets do not flank a furnace")
	other.p=P+Vector2(-14,0)
	g.tick_effects(0)
	check(m.spent,"Two opposite sides ignite")
	fresh()
	m=plant(7)
	e=enemy(Vector2(12,0),1)
	g.tick_effects(.1)
	check(not m.has("spent"),"An idle target is not a windup")
	e.charge=.4
	g.tick_effects(0)
	check(m.spent and e.hp<5000,"Live attack clock triggers; damage does not cancel that attack")
	fresh()
	var src:=plant(2,Vector2(-45,0))
	m=plant(8,Vector2(35,0))
	e=enemy(Vector2(35,0),1)
	g.tick_effects(.25)
	check(e.hp==5000,"Rank eight waits for a flame")
	lit(src)
	g.tick_effects(.21)
	check(not m.has("spent") and m.wicks.size()==1 and e.hp==5000,"Receiver hears a low-rank source; unarrived fire cannot hurt")
	wall(Vector2(-5,0))
	g.tick_effects(.35)
	check(not m.has("spent") and m.wicks.is_empty() and e.hp==5000,"Mid-flight terrain permanently severs this path")
	g.walls.clear()
	g.tick_effects(.5)
	check(not m.has("spent"),"Removing the wall does not resurrect spent fire")
	fresh()
	src=plant(9,Vector2(-50,0))
	m=plant(2,Vector2(46,0))
	m.ttl=.6
	lit(src)
	g.tick_effects(.61)
	check(m.get("spent",false)==false and not g.floods.has(m),"A furnace expiring at the exact arrival instant does not burst")
	for coarse in [true,false]:
		fresh()
		var ends:=[Vector2(-64,0),Vector2(0,-48),Vector2(0,48),Vector2(64,0)]
		if not coarse:ends.reverse()
		var by_pos:={}
		for off in ends:by_pos[off]=plant(9,off)
		g.tick_effects(3)
		e=enemy(Vector2(129,0),5)
		var hit:float=240*g.attack_power()
		lit(by_pos[Vector2(-64,0)])
		g.tick_effects(0)
		if coarse:g.tick_effects(.99)
		else:
			for i in 99:g.tick_effects(.01)
		check(e.hp==5000,"Downstream target still safe before fire arrives")
		g.tick_effects(.02)
		check(is_equal_approx(5000-e.hp,hit),"Two simultaneous incoming fires consume one furnace, for exactly one hit")
		check(g.floods.filter(func(f):return f.has("ember")).is_empty(),"Diamond consumed at either framerate and placement order")
	fresh()
	wall(Vector2.ZERO)
	g.slots[0]=g.seal(22)
	g.slots[0].rank=9
	g.refresh_traits()
	g.casts[0]=0
	var cost:float=g.energy
	check(not g.cast(0,P) and g.casts[0]==0 and g.energy==cost,"Blocked ground doesn't spend a cast")
	fresh()
	g.coop.active=true
	g.coop.receive({"t":"fx","p":[680,650],"from":[680,650],"coal":[9,7],"owner":"甲","color":"ed9058"})
	g.coop.receive({"t":"fx","p":[760,650],"from":[680,650],"coal":[8,8],"owner":"甲","color":"ed9058"})
	e=enemy(Vector2.ZERO,1)
	g.tick_effects(.3)
	check(g.floods.size()==2 and e.hp==5000,"Ally's planted marker doesn't sense or damage on peer")
	g.coop.receive({"t":"cinder_fx","p":[680,650],"r":84,"owner":"甲","coal":7,"wicks":[[760,650,8]]})
	check(g.arcs.size()==1 and g.floods.filter(func(f):return f.has("remote_coal")).size()==1,"Peer sees the correct source consumed and a moving wick")
	g.coop.receive({"t":"cinder_fx","p":[760,650],"r":80,"owner":"甲","coal":8})
	check(g.arcs.is_empty() and e.hp==5000,"Premature ignition retires incoming cosmetic, never doubles damage")
	g.coop.active=false
	# Start a full-energy encounter; from here on use actual costs, timers, steering and projectiles.
	fresh()
	g.slots.assign([g.seal(22),g.seal(22),g.seal(0)])
	g.slots[0].rank=9
	g.slots[1].rank=8
	g.refresh_traits()
	g.energy=g.max_energy()
	g.casts.fill(0)
	var west:=P+Vector2(-64,0)
	check(g.cast(0,west) and g.cast(1,P+Vector2(0,48)),"Two paid setup casts")
	for i in 102:fight_frame()
	check(g.cast(0,P+Vector2(0,-48)) and g.cast(1,P+Vector2(64,0)),"Natural cooldown permits a second set without resetting mana")
	g.order_ground_move(P+Vector2(-88,26))
	for i in 61:fight_frame()
	lord.p=P+Vector2(120,8)
	lord.home=lord.p
	g.enemies.append(lord)
	var boss_hp:float=lord.hp
	check(g.floods.filter(func(f):return f.has("ember")).size()==4,"All four paid furnaces coexist")
	check(g.cast(2,west),"Enough actual mana remains for the player's fire arrow")
	var preview:="--cinder-preview" in OS.get_cmdline_user_args()
	if preview:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/cinder-frames"))
	g.mix_panel.saved_modes[0]=true
	g.art.show()
	g.hud.show()
	g.logistics.hide()
	for i in 40:
		fight_frame()
		if preview:
			g.camera=g.clamp_camera(P)
			g.art.queue_redraw()
			g.hud.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var frame:=root.get_texture().get_image()
			if i==5:check(frame.save_png("res://build/fire-cinders.png")==OK,"Capture branching fire")
			frame.resize(960,540,Image.INTERPOLATE_NEAREST)
			check(frame.save_png("res://build/cinder-frames/%02d.png"%i)==OK,"Capture the playable sequence")
	check(lord.hp<boss_hp and g.floods.filter(func(f):return f.has("ember")).is_empty(),"Paid fire arrow completes the diamond against an advancing real boss")
	g.free()
	DirAccess.remove_absolute(path)
	print("Fire cinders: ","passed" if errors==0 else errors)
	quit(int(errors>0))
