extends SceneTree

const Night=preload("res://night_walk.gd")
const P:=Vector2(700,620)
var failures:=0
var g
var model:Dictionary

func _initialize() -> void:call_deferred("run")

func check(ok:bool,msg:String) -> void:
	if not ok:
		failures+=1
		printerr(msg)

func wear(rank:int) -> void:
	g.night.clear()
	g.player=P
	g.enemies.clear()
	g.props.clear()
	g.walls.clear()
	g.floods.clear()
	g.waypoints.clear()
	g.anchors.clear()
	g.casts[0]=0
	g.energy=100
	g.slots[0]=g.seal(34)
	g.slots[0].rank=rank

func watcher(offset:Vector2) -> Dictionary:
	var e:=model.duplicate(true)
	e.id=g.enemies.size()
	e.home=P+offset
	e.p=e.home
	g.enemies.append(e)
	return e

func wall(x:float,y:float,w:float,h:float) -> Dictionary:
	var f:={"box":Rect2(P+Vector2(x,y),Vector2(w,h)),"hp":24,"max_hp":24,"color":Color("#bd975f"),"ttl":INF}
	g.walls.append(f)
	return f

func blind_corner() -> void:
	watcher(Vector2(0,-50))
	wall(-42,-27,57,4)

func move_for(t:float) -> void:g.advance_movement(t)
func start(x:float) -> bool:return g.cast(0,P+Vector2(x,0))

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://night-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	model=g.enemies[0].duplicate(true)
	var scenery:Array=g.props.duplicate()
	var font:Font=load("res://fonts/game-ui.ttf")
	for i in range(1,10):
		wear(i)
		var spec:Dictionary=g.Catalog.describe(g.slots[0])
		check(spec.type=="nightwalk" and spec.program.night==i and spec.program.signature=="" and spec.program.shape=="","No blink or inherited fields in rank %d"%i)
		var text:String=spec.name+"".join(g.Details.lines(g.slots[0],0))
		for j in text.length():check(font.has_char(text.unicode_at(j)),"Missing glyph: "+text[j])
	wear(1)
	wall(24,-15,12,30)
	check(start(80) and g.player==P and g.floods.is_empty(),"A cast starts motion, it doesn't teleport or lay a veil")
	move_for(1)
	check(g.player.x>P.x and g.player.x<=P.x+17 and g.night.is_empty() and g.anchors.is_empty(),"Solid wall stops the sweep and leaves no return anchor")
	wear(2)
	check(not start(96) and g.casts[0]==0 and g.energy==100,"Cannot hug empty ground")
	wall(-10,-18,38,5)
	check(start(96),"Can follow a wall")
	move_for(1)
	check(g.player.x>P.x+32 and g.player.x<P.x+49 and g.night.is_empty(),"Leaving real cover stops rank two")
	wear(3)
	watcher(Vector2(0,-50))
	check(not start(72),"Cannot dash from lit to lit")
	wall(17,-27,35,4)
	check(start(72) and g.player==P,"A sighted player may run to a shadow beyond a corner")
	move_for(1)
	check(g.player.is_equal_approx(P+Vector2(72,0)),"Entered the nominated shadow on foot")
	wear(4)
	var e:=watcher(Vector2(25,-42))
	check(not start(80),"Idle watcher sees the starting point")
	g.start_swing(e)
	check(start(80),"Windup lends a blind interval")
	move_for(.05)
	var old:Vector2=g.player
	e.erase("swing")
	move_for(.2)
	check(g.player==old and g.night.is_empty(),"The watcher resumes sight as soon as the windup is gone")
	wear(5)
	blind_corner()
	check(start(120),"Start rank five in shadow")
	move_for(1)
	var crossed:float=g.player.x-P.x
	check(crossed>44 and crossed<52 and g.night.is_empty(),"Only sixteen exposed units beyond the shadow edge")
	wear(6)
	e=watcher(Vector2(10,-50))
	check(start(120) and g.night.ignore==e.id,"Ignore the actual original witness, not an arbitrary count")
	move_for(.08)
	old=g.player
	e.p=P+Vector2(0,-300)
	watcher(Vector2(30,-40))
	move_for(.05)
	check(g.player==old and g.night.is_empty(),"Another sole witness still catches you")
	wear(7)
	blind_corner()
	check(start(120),"Run out of cover")
	for k in 100:
		move_for(.01)
		if g.night.get("back",false):break
	check(g.night.get("back",false) and g.player.x>P.x+20,"First exposure starts a real return, not an instant rewind")
	old=g.player
	wall(9,-8,3,16)
	move_for(1)
	check(g.night.is_empty() and g.player.x<old.x and g.player.x>P.x+12,"A new wall can block the retreat")
	wear(8)
	check(not start(110),"Cannot move a nonexistent dark veil")
	g.slots[1]=g.seal(11)
	g.casts[1]=0
	check(g.cast(1,P),"Cast an ordinary veil")
	var fog:Dictionary=g.floods.back()
	fog.ttl=.4
	watcher(Vector2(0,-70))
	check(start(150),"Move an existing veil")
	move_for(.12)
	g.tick_effects(.12)
	check(g.player!=P and g.floods.size()==1 and is_same(g.floods[0],fog) and fog.p==g.player and is_equal_approx(fog.ttl,.28),"The same single field moves and ages")
	move_for(.5)
	g.tick_effects(.5)
	check(g.night.is_empty() and g.floods.is_empty(),"Movement ends when original lifetime expires")
	wear(9)
	check(not start(150) and g.energy==100,"No patrol, no free travel")
	e=watcher(Vector2(0,-50))
	check(not start(150) and g.casts[0]==0,"Visible start spends nothing")
	var screen:=wall(-200,-28,650,5)
	watcher(Vector2(180,-55))
	check(start(150) and g.energy==75,"Begin under actual cover")
	for k in 4:
		g.order_ground_move(g.player+Vector2(150,0),true)
		move_for(.14)
	check(not g.night.is_empty() and P.distance_to(g.player)>180 and g.energy==75,"Renewing the order can exceed a single cast's reach without more mana")
	old=g.player
	screen.hp=0
	move_for(.05)
	check(g.night.is_empty() and g.player==old,"Removing the occluder breaks the path immediately")
	wear(9)
	watcher(Vector2(0,-55))
	wall(-180,-28,400,5)
	check(start(175),"Patrol boundary run starts hidden")
	move_for(1)
	check(g.night.is_empty() and P.distance_to(g.player)>110 and P.distance_to(g.player)<117,"Last guard out of range ends the path, even with the screen intact")
	wear(9)
	blind_corner()
	check(start(110),"Start another backlit path")
	g.night.goal=P+Vector2(-80,0)
	g.hit_player(1,P+Vector2(10,10))
	check(g.night.is_empty() and g.health<g.max_health(),"Shadow travel never prevents an incoming hit")
	for frames in [1,60]:
		wear(9)
		blind_corner()
		start(120)
		for k in frames:move_for(.8/frames)
		check(g.player.x>=P.x+29 and g.player.x<=P.x+35,"Frame rate cannot move the player through the lit region")
	wear(9)
	blind_corner()
	start(100)
	var mana:float=g.energy
	g.select_cast(0,Vector2.ZERO)
	check(g.night.is_empty() and g.energy==mana,"Second press ends the run without spending")
	if "--night-preview" in OS.get_cmdline_user_args():
		wear(9)
		g.props.assign(scenery)
		g.props=g.props.filter(func(o):return o.p.distance_to(P)>120)
		g.slots[1]=g.seal(11)
		g.slots[2]=g.seal(1)
		var viewer:=watcher(Vector2(15,-80))
		for k in 9:wall(-44+k*12,-35,12,12)
		check(start(164),"Preview begins in cover")
		move_for(.08)
		var route:Dictionary=g.night.duplicate()
		var rule=g.Catalog.Program.Night
		var preview:Dictionary=rule.trace(g,g.player,route,180,rule.context(g,g.player,route.goal))
		check(preview.stop=="被敌人看见" and preview.witness==viewer.p and preview.p.x<route.goal.x,"Preview identifies the watcher and the corner where the route breaks")
		g.camera=g.clamp_camera(P+Vector2(16,-18))
		g.notice_time=0
		g.hit_labels.clear()
		g.hurt=0
		g.flinch=0
		g.gesture=0
		viewer.face=1
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/night-walk.png")==OK,"Render shadow route")
	g.free()
	DirAccess.remove_absolute(path)
	print("Night walk checks: ","passed" if failures==0 else failures)
	quit(int(failures>0))
