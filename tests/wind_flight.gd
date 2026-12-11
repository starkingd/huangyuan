extends SceneTree

var g
var failures:=0
var dummy:Dictionary
const ORIGIN:=Vector2(700,620)

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,label:String) -> void:
	if not ok:
		failures+=1
		printerr(label)

func prepare(rank:int) -> void:
	g.player=ORIGIN
	g.safe_landing=ORIGIN
	g.walls.clear()
	g.props.clear()
	g.enemies.clear()
	g.arcs.clear()
	g.hit_labels.clear()
	g.particles.clear()
	g.wing.clear()
	g.fly_left=0
	g.sprint_left=0
	g.waypoints.clear()
	g.sealed={}
	g.stick_finger=-1
	g.action_finger=-1
	g.cancel_pending_input()
	g.touch_controls=false
	g.energy=100
	g.selected=0
	g.casts=[0.0,0.0,0.0,0.0]
	g.slots[0]=g.seal(15)
	g.slots[0].rank=rank
	g.profile.data.manual=""
	g.attributes=[0,0,0,0,0]
	g.health=g.max_health()
	g.passive_totals={}
	g.camera=g.clamp_camera(ORIGIN)

func wall() -> void:
	g.walls.append({"box":Rect2(ORIGIN+Vector2(45,-35),Vector2(22,70)),"hp":24,"max_hp":24,"ttl":INF,"metal":false,"color":Color.BURLYWOOD,"born":g.clock})

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://wing-test-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	dummy=g.enemies[0].duplicate(true)
	prepare(2)
	g.cast(0,ORIGIN+Vector2(24,0))
	g.advance_movement(.25)
	check(g.fly_left==0 and g.player.distance_to(ORIGIN+Vector2(24,0))<0.01,"Short crossing lands on arrival")
	prepare(3)
	check(not g.cast(0,ORIGIN+Vector2(130,0)) and g.energy==100 and g.casts[0]==0,"Cannot borrow a cliff on the flat")
	wall()
	check(not g.cast(0,ORIGIN+Vector2(55,0)) and g.cast(0,ORIGIN+Vector2(130,0)),"Vault requires a real obstacle and a free far shore")
	g.advance_movement(.25)
	check(g.player.x>ORIGIN.x and g.player.x<ORIGIN.x+130 and g.collision(g.player,7),"Flight crosses occupied space, not an instant move")
	prepare(4)
	g.cast(0,ORIGIN+Vector2(8,0))
	g.route_to(ORIGIN+Vector2(0,160))
	g.advance_movement(.65)
	check(g.player.distance_to(ORIGIN+Vector2(218.4,0))<.02,"Locked flight ignores later steering and a near cursor")
	prepare(5)
	g.cast(0,ORIGIN)
	g.advance_movement(3)
	check(is_equal_approx(g.fly_left,.6),"Hover spends one third of time only when still")
	g.route_to(ORIGIN+Vector2(450,0))
	g.advance_movement(.6)
	check(g.fly_left==0,"Moving restarts normal countdown")
	prepare(6)
	wall()
	var victim:=dummy.duplicate(true)
	victim.merge({"id":0,"hp":1000,"max_hp":1000,"p":ORIGIN+Vector2(110,0)},true)
	g.enemies.append(victim)
	g.cast(0,ORIGIN+Vector2(110,0))
	g.advance_movement(.27)
	check(not g.cast(0,g.player) and g.fly_left>0,"Blocked shadow cannot donate a voluntary dive")
	g.advance_movement(.4)
	var paid:float=g.energy
	check(g.cast(0,g.player) and g.fly_left==0 and g.energy==paid and absf(victim.hp-888)<.03,"Dive uses actual flight distance once and doesn't charge twice")
	prepare(6)
	victim.hp=1000
	g.enemies.append(victim)
	g.cast(0,victim.p)
	g.advance_movement(2.1)
	check(victim.hp==1000,"An unattended touchdown never executes a dive attack")
	prepare(7)
	g.cast(0,ORIGIN+Vector2(500,0))
	g.advance_movement(.8)
	check(is_equal_approx(g.player.distance_to(ORIGIN),100),"Tether holds at range even at full speed")
	g.route_to(ORIGIN+Vector2(0,400))
	g.advance_movement(1)
	check(g.player.distance_to(ORIGIN+Vector2(0,100))<.01,"Tether still permits moving to another point on the rim")
	for reverse in [true,false]:
		prepare(8)
		wall()
		g.cast(0,ORIGIN+Vector2(160,0))
		g.advance_movement(.27)
		if reverse:g.route_to(ORIGIN)
		g.advance_movement(.45)
		check(g.wing.renewed!=reverse,"Only crossing to the far side grants renewal")
		if not reverse:
			var before:float=g.fly_left
			g.route_to(ORIGIN)
			g.advance_movement(.8)
			check(absf(g.fly_left-(before-.8))<.001,"Second crossing cannot farm another extension")
	prepare(9)
	wall()
	g.energy=12
	check(not g.cast(0,ORIGIN) and g.energy==12 and g.casts[0]==0,"No launch with just the startup fee")
	g.energy=18
	g.cast(0,ORIGIN+Vector2(60,0))
	var withheld:float=g.advance_movement(.75)
	check(is_equal_approx(withheld,.5) and g.fly_left==0 and not g.collision(g.player,7) and g.player.x<ORIGIN.x+45,"Fuel ends at exact sub-frame and safe fallback is on near bank")
	prepare(9)
	g.player=g.POOLS[0]
	g.cast(0,g.player)
	g.simulate(.25)
	check(is_equal_approx(g.energy,85),"Even an on-map mana spring cannot maintain free flight")
	g.restore_energy(5)
	check(is_equal_approx(g.energy,90),"Pickup restoration is still possible")
	var mana:float=g.energy
	g.cast(1,g.player+Vector2(80,0))
	check(g.fly_left>0 and g.energy<mana,"Other casts compete for the same remaining flight budget")
	g.hit_player(10)
	check(g.health<g.max_health() and g.fly_left>0,"Flight doesn't dodge real damage")
	var right:Vector2=g.screen_point(g.player+Vector2(60,0))
	prepare(9)
	g.mix_panel.saved_modes[0]=false
	right=g.screen_point(ORIGIN+Vector2(60,0))
	g.select_cast(0,right)
	check(g.wing.get("hold","")=="key","Quick keyboard holds the original slot")
	g.selected=1
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_Q
	g._input(key)
	check(g.fly_left==0,"Original key release lands even after another slot is selected")
	prepare(9)
	g.mix_panel.saved_modes[0]=true
	g.select_cast(0,right)
	check(g.wing.is_empty() and not g.armed_item.is_empty(),"Normal cast waits for confirmation")
	g.request_cast(0,ORIGIN+Vector2(60,0))
	g.select_cast(0,right)
	check(g.fly_left==0,"Normal recast lands immediately")
	prepare(9)
	g.touch_controls=true
	g.mix_panel.saved_phone_modes[0]=false
	g.action_finger=3
	g.touch_field_input(g.hud.skill_rect(0).get_center(),true)
	check(g.wing.get("finger",-1)==3 and g.action_finger==-1,"Quick phone flight leaves second finger free")
	g.action_finger=8
	var touch:=InputEventScreenTouch.new()
	touch.index=3
	g._input(touch)
	check(g.fly_left==0 and g.action_finger==8,"Lifting the flight finger doesn't steal another held control")
	prepare(9)
	g.touch_controls=true
	g.mix_panel.saved_phone_modes[0]=true
	var button:Vector2=g.hud.skill_rect(0).get_center()
	g.touch_field_input(button,true)
	g.touch_field_input(button+Vector2(12,0),false)
	check(g.wing.get("mode","")=="upkeep" and not g.wing.has("finger"),"Normal phone press-aim-release starts sustained flight")
	g.touch_field_input(button,true)
	check(g.fly_left==0,"Second tap lands without requiring another drag")
	prepare(7)
	g.slots[1]=g.seal(13)
	g.cast(0,ORIGIN)
	g.cast(1,ORIGIN+Vector2(112,0))
	check(g.fly_left==0 and g.wing.is_empty() and g.player.distance_to(ORIGIN)>100,"Space can leave the tether only by ending the original flight")
	if "--wing-preview" in OS.get_cmdline_user_args():
		prepare(9)
		for i in range(-2,3):
			g.walls.append({"box":Rect2(ORIGIN+Vector2(54,i*12-6),Vector2(12,12)),"hp":24,"max_hp":24,"ttl":INF,"metal":false,"color":Color.BURLYWOOD,"born":-2})
		g.cast(0,ORIGIN+Vector2(60,0))
		g.advance_movement(.6)
		g.clock+=.6
		g.gesture=0
		g.camera=g.clamp_camera(g.player)
		g.notice_time=0
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/wind-soaring.png")==OK,"Capture the actual ninth-turn flight")
	g.free()
	DirAccess.remove_absolute(path)
	print("Wind flight checks: ", "passed" if failures==0 else failures)
	quit(int(failures>0))
