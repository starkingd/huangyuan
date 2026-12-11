extends SceneTree

var failures:=0
func check(ok:bool,msg:String)->void:
	if not ok:
		printerr(msg)
		failures+=1
func _initialize()->void:call_deferred("run")

func run()->void:
	var g=load("res://main.tscn").instantiate()
	var path:="user://void-test-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	var p:=Vector2(720,640)
	g.player=p
	g.camera=g.clamp_camera(p)
	var ball=g.void_ball
	var sig:Dictionary=g.Catalog.node_item(13,9,2)
	sig.uid="void-test"
	g.slots[0]=sig
	check(g.Catalog.describe(sig).name=="湮灭虚空" and g.Catalog.describe(g.Catalog.node_item(13,9,0)).name=="归门","Orb branch leaves home fold intact")
	var font:Font=load("res://fonts/game-ui.ttf")
	var words:String=g.Catalog.describe(sig).name+"".join(g.Details.lines(sig,0))
	for i in words.length():check(font.has_char(words.unicode_at(i)),"Missing glyph: "+words[i])
	g.props.clear()
	g.walls.clear()
	var foe:Dictionary=g.enemies.front()
	foe.p=p+Vector2(57,0)
	foe.hp=400
	g.enemies.assign([foe])
	check(g.request_cast(0,p) and ball.rank==9,"Equip and cast the real branch")
	var old:Vector2=foe.p
	ball.remains.append(p)
	var prop:Dictionary={"p":p+Vector2(25,10),"kind":0,"hp":1,"r":5.0}
	g.props.append(prop)
	var r:float=ball.reach()
	var cost:float=ball.upkeep()
	ball.tick(g,.01)
	check(foe.hp<400 and foe.p!=old and g.props.is_empty() and ball.remains.is_empty(),"Pulse pulls, damages, devours remains and destroys a real obstacle")
	check(ball.mass==10 and ball.reach()>r and ball.upkeep()>cost,"Corpse and terrain grow both radius and upkeep")
	g.motes.assign([{"p":p,"born":g.clock,"tag":"","amount":5}])
	g.energy=20
	g.tick_motes(.02)
	check(g.energy==24 and ball.mass==11,"Real pickup is split 4 mana to the player and 1 to the spirit")
	var order:=InputEventMouseButton.new()
	order.button_index=MOUSE_BUTTON_RIGHT
	order.alt_pressed=true
	order.pressed=true
	order.position=g.get_canvas_transform()*g.screen_point(p+Vector2(65,0))
	var goal:Vector2=g.move_goal
	g._input(order)
	check(ball.goal.distance_to(p+Vector2(65,0))<2 and g.move_goal==goal,"Alt-right steers only the orb")
	g.touch_controls=true
	var button:Vector2=g.hud.skill_rect(0).get_center()
	g.action_finger=8
	g.touch_field_input(button,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=8
	drag.device=g.TOUCH_POINTER
	drag.position=g.get_canvas_transform()*(button+Vector2(-23,0))
	g._input(drag)
	var original_pos:Vector2=ball.pos
	for i in 12:ball.tick(g,.02)
	check(ball.pos.distance_to(original_pos)>15,"Holding the stick moves independently of pointer event frequency")
	var up:=InputEventScreenTouch.new()
	up.index=8
	up.device=g.TOUCH_POINTER
	up.position=drag.position
	g._input(up)
	var parked:Vector2=ball.pos
	g.player+=Vector2(600,0)
	ball.tick(g,.12)
	check(ball.finger<0 and ball.rank==9 and ball.dragged and ball.pos==parked,"A parked orb stays put even when its owner leaves the area")
	g.energy=.01
	ball.tick(g,.05)
	check(ball.rank==0,"Mana starvation dismisses the orb")
	g.free()
	DirAccess.remove_absolute(path)
	print("Void spirit: ","passed" if not failures else failures)
	quit(int(failures>0))
