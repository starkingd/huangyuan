extends SceneTree

var g
var failures:=0
func _initialize()->void:
	run.call_deferred()

func verify(ok:bool,note:String)->void:
	if not ok:
		printerr(note)
		failures+=1

func click(button:int,p:Vector2,alt:=false,shift:=false)->void:
	var ev:=InputEventMouseButton.new()
	ev.position=g.get_canvas_transform()*p
	ev.button_index=button
	ev.alt_pressed=alt
	ev.shift_pressed=shift
	ev.pressed=true
	g._input(ev)
	ev.pressed=false
	g._input(ev)

func run()->void:
	g=load("res://main.tscn").instantiate()
	g.profile_path="user://command-test-%d.cfg"%OS.get_process_id()
	root.add_child(g)
	await process_frame
	g.mix_panel.enabled=false
	g.set_process(false)
	var chart=g.logistics.chart
	chart.open(true)
	chart.click(chart.weapon_rect(2).get_center(),MOUSE_BUTTON_LEFT)
	verify(chart.equipment==2,"Select staff")
	chart.close(false)
	verify(g.basic.kind==0,"Cancel equipment change")
	var kit:Array[Dictionary]=[g.seal(0),g.seal(1),g.seal(2)]
	g.start_round(kit,{},{})
	g._process(0)
	g.enemies.resize(1)
	var e:Dictionary=g.enemies[0]
	e.p=g.player+Vector2(24,0)
	e.hp=300.
	e.max_hp=300.
	var target:Vector2=g.screen_point(e.p)
	var energy:float=g.energy
	click(MOUSE_BUTTON_LEFT,target)
	verify(e.hp<300 and g.energy==energy and not g.basic.held,"Sword damage, no mana")
	var hp:float=e.hp
	click(MOUSE_BUTTON_LEFT,target)
	verify(e.hp==hp,"Attack cooldown")
	g.gesture=0
	g.basic.tick(g,.39)
	click(MOUSE_BUTTON_LEFT,target)
	verify(e.hp==hp and g.basic.pending.is_finite(),"Early input buffered")
	g.basic.tick(g,.10)
	verify(e.hp<hp and not g.basic.pending.is_finite(),"Buffered swing fires once after release")
	g.basic.reset()
	g.gesture=0
	var start:Vector2=g.player
	e.p=start+Vector2(82,0)
	var far:Vector2=g.screen_point(e.p)
	hp=e.hp
	click(MOUSE_BUTTON_LEFT,far)
	verify(is_same(g.basic.focus,e) and g.basic.remaining==0 and not g.waypoints.is_empty(),"Chase without wasting swing")
	click(MOUSE_BUTTON_RIGHT,g.screen_point(start-Vector2(18,0)))
	g.basic.tick(g,.04)
	verify(not g.basic.pending.is_finite() and g.move_goal.x<start.x and not g.waypoints.is_empty(),"Right click interrupts chase")
	click(MOUSE_BUTTON_LEFT,far)
	g.set_inventory(true)
	verify(g.waypoints.is_empty() and g.basic.focus.is_empty(),"Inventory cancels pursuit")
	g.set_inventory(false)
	click(MOUSE_BUTTON_LEFT,far)
	e.p+=Vector2(-5,15)
	for i in 36:
		g.advance_movement(.03)
		g.basic.tick(g,.03)
		if e.hp<hp:break
	verify(e.hp<hp and g.waypoints.is_empty() and g.player!=start,"Reach and hit moving target")
	hp=e.hp
	g.player=start
	e.p=start+Vector2(24,0)
	for i in [1,2]:
		g.basic.kind=i
		g.basic.reset()
		g.gesture=0
		click(MOUSE_BUTTON_LEFT,target)
		verify(g.shots.size()==1 and g.shots[0].seeks==(i==2),"Distinct ranged attacks")
		if not g.shots.is_empty():g.travel_shot(g.shots[0],40)
		verify(e.hp<hp,"Projectile damage")
		hp=e.hp
		g.shots.clear()
	g.basic.kind=3
	g.basic.reset()
	g.gesture=0
	click(MOUSE_BUTTON_LEFT,target)
	verify(g.basic.guarding() and is_equal_approx(g.basic.reduce(g,e.p,10.),3.5) and g.basic.reduce(g,g.player-Vector2.RIGHT,10.)==10.,"Directional shield")
	g.basic.reset()
	g.gesture=0
	g.set_normal_cast(true)
	g.handle_key(KEY_Q,false,false,target)
	click(MOUSE_BUTTON_LEFT,target)
	verify(g.casts[0]>0 and g.basic.remaining==0,"Aimed seal takes precedence")
	g.gesture=0
	var tree:Dictionary=g.forest.plant(g,1,g.player+Vector2(30,28),"")
	g.forest.wake(g,tree,"")
	g.void_ball.rank=1
	var goal:Vector2=g.screen_point(g.player+Vector2(62,0))
	click(MOUSE_BUTTON_RIGHT,goal,true)
	verify(g.forest.destination.is_finite() and not g.steering,"Tree move only")
	for i in 50:g.forest.advance(g,.04)
	verify(tree.p.distance_to(g.forest.destination)<10,"Tree reached order")
	click(MOUSE_BUTTON_RIGHT,target,true,true)
	verify(g.void_ball.goal.distance_to(e.p)<2 and g.forest.destination.distance_to(tree.p)<10,"Void command separated")
	hp=e.hp
	click(MOUSE_BUTTON_LEFT,target,true)
	verify(is_same(g.forest.focus,e) and g.basic.remaining==0,"Focus without attacking")
	for i in 40:g.forest.advance(g,.04)
	verify(e.hp<hp,"Tree strikes focus")
	click(MOUSE_BUTTON_RIGHT,g.screen_point(g.player),true)
	verify(g.forest.focus.is_empty() and not g.forest.destination.is_finite(),"Recall")
	g.void_ball.rank=0
	g.queue_free()
	await process_frame
	print("Combat control failures: ",failures)
	quit(int(failures>0))
