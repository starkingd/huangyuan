extends SceneTree

const P:=Vector2(720,620)
var g
var model:Dictionary
var errors:=0

func _initialize() -> void:call_deferred("run")
func check(ok:bool,msg:String) -> void:
	if not ok:
		errors+=1
		printerr(msg)

func stamp(rank:int) -> Dictionary:
	var item:Dictionary=g.seal(36)
	item.rank=rank
	return item

func wear(rank:int) -> void:
	g.enemies.clear()
	g.walls.clear()
	g.floods.clear()
	g.props.clear()
	g.player=P
	g.sealed={}
	g.passive=stamp(rank)
	g.refresh_traits()
	g.hunt.last_kill=-INF
	g.profile.data.manual=""
	g.health=g.max_health()
	g.fly_left=0
	g.sprint_left=0
	g.nav_dirty=false
	g.stick_finger=-1
	g.waypoints.clear()
	g.route_revision=g.nav_revision
	g.inventory_open=false

func foe(x:int,y:int,hp:float,cap:=100.0) -> Dictionary:
	var e:=model.duplicate(true)
	e.merge({"id":g.enemies.size(),"p":P+Vector2(x,y),"home":P+Vector2(x,y),"hp":hp,"max_hp":cap,"boss":false},true)
	g.enemies.append(e)
	return e

func chase() -> Dictionary:return g.hunt.pick(g,Vector2.RIGHT)
func direct(goal:Vector2) -> void:
	g.waypoints=PackedVector2Array([goal])
	g.waypoint=0
	g.move_goal=goal
	g.route_revision=g.nav_revision

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://blood-hunt-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	model=g.enemies[0].duplicate(true)
	for i in g.slots.size():g.slots[i]={}
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		wear(rank)
		var spec:Dictionary=g.Catalog.describe(g.passive)
		check(spec.program.trigger=="pursue" and spec.program.signature=="" and spec.program.shape=="","No stacked spell on cast or kill")
		var s:String=spec.name+spec.hint+"".join(g.Details.lines(g.passive,0))+"可多追"
		for i in s.length():check(font.has_char(s.unicode_at(i)),"Offline glyph "+s[i])
		g.health=32
		g.kill_rewards({"p":P})
		check(g.health==32 and g.floods.is_empty(),"Higher form is not a kill-heal or field")
	wear(1)
	g.health=40
	g.kill_rewards({"p":P})
	check(g.health==45 and g.hunt.rank==0,"Root keeps its original small heal")
	wear(2)
	var e:=foe(96,0,100)
	check(chase().is_empty(),"No quarry at full life")
	e.hp=99
	check(is_same(chase(),e),"Inclusive range and a single true HP of injury suffice")
	e.p.x+=.1
	check(chase().is_empty(),"No tracking beyond the radius")
	e.p=P+Vector2(54,42)
	check(chase().is_empty(),"Cannot carry the buff sideways")
	wear(3)
	e=foe(80,0,50)
	var other:=foe(-45,8,20)
	check(chase().is_empty(),"Second visible wound behind hunter mixes the scent")
	other.hp=0
	check(is_same(chase(),e),"Dead foe is not a second scent")
	wear(4)
	e=foe(110,0,60)
	foe(48,5,100)
	check(is_same(chase(),e),"R4 can see past one full-health interceptor")
	foe(68,-2,100)
	check(chase().is_empty(),"Two interceptors screen even R4")
	wear(5)
	e=foe(90,0,50)
	g.health=g.max_health()*.5
	check(chase().is_empty(),"Equal health fractions offer no rush")
	g.health-=1
	check(is_same(chase(),e),"Only the more wounded hunter gets the rush")
	wear(6)
	e=foe(108,0,20)
	g.health=g.max_health()-19
	check(chase().is_empty(),"R6 prey has too much real life remaining")
	g.health-=1
	check(is_same(chase(),e),"R6 includes the exact life threshold")
	wear(7)
	e=foe(105,0,45)
	check(chase().is_empty(),"R7 cannot start without a personal kill")
	g.kill_rewards({"p":P})
	g.clock+=2.99
	check(is_same(chase(),e),"R7 can relay before three seconds")
	g.clock+=.02
	check(chase().is_empty(),"R7 expires")
	wear(8)
	e=foe(110,0,50)
	g.walls.append({"box":Rect2(P+Vector2(46,-30),Vector2(12,60)),"hp":22,"ttl":INF})
	check(is_same(chase(),e),"Only the scent crosses a wall")
	direct(e.p)
	g.advance_movement(.8)
	check(g.player.x<P.x+46 and not g.collision(g.player,7),"R8 physically stops at the wall")
	g.player=P
	g.passive=stamp(9)
	g.refresh_traits()
	check(chase().is_empty(),"R9 does not inherit smelling through terrain")
	for frames in [1,13,120]:
		wear(9)
		var speed:float=g.movement_speed()
		e=foe(200,0,40)
		direct(P+Vector2(260,0))
		for i in frames:g.advance_movement(.5/frames)
		check(absf(g.player.x-P.x-speed*.5-60)<.08,"60 missing HP yields exactly 60 extra distance (%d samples, at %.3f)"%[frames,g.player.x])
		check(g.hunt.reserve(e)<.001,"Spent distance does not regenerate")
		g.player=P
		g.passive={}
		g.sealed=stamp(9)
		g.refresh_traits()
		check(g.hunt.rank==9 and chase().is_empty(),"Moving between passive and sealed slots does not reset the budget")
		var another:=foe(170,15,90)
		check(is_same(chase(),another) and g.hunt.reserve(another)==10,"Separate wound, separate budget")
		g.damage_enemy(e,10)
		check(absf(g.hunt.reserve(e)-10)<.01,"New true damage extends that enemy's budget")
		e.hp+=6
		check(absf(g.hunt.reserve(e)-4)<.01,"Partial healing reduces remaining budget")
		e.hp=e.max_hp
		g.damage_enemy(e,5)
		check(absf(g.hunt.reserve(e)-5)<.01,"An entirely healed wound can reopen with fresh credit")
	wear(9)
	e=foe(190,0,40)
	var screen:=foe(96,4,100)
	check(chase().is_empty(),"Healthy body screens the red line even at legendary rank")
	screen.p.y+=20
	var base:float=g.movement_speed()
	direct(P-Vector2(180,0))
	g.advance_movement(.1)
	check(absf(P.x-g.player.x-base*.1)<.02 and g.hunt.reserve(e)==60,"Retreat never spends or grants extra distance")
	g.player=P
	g.stick_finger=2
	g.stick_axis=(g.project(Vector2.RIGHT)-g.project(Vector2.ZERO)).normalized()*.5
	g.advance_movement(.1)
	check(absf(g.player.x-P.x-base*.5*.1*3)<.03,"Half-tilt phone stick gets exactly half chase speed")
	check(is_equal_approx(g.movement_speed(),base*3),"The active chase changes movement speed, independent of stick tilt")
	check(is_equal_approx(g.movement_speed(false,1.),base),"Planning the next step never reuses the previous pursuit bonus")
	g.stick_finger=-1
	g.player=P
	var saved:float=g.hunt.reserve(e)
	g.wing={}
	g.fly_left=1
	direct(P+Vector2(100,0))
	g.advance_movement(.1)
	check(is_equal_approx(g.hunt.reserve(e),saved) and g.hunt.quarry.is_empty(),"Flight cannot spend a grounded pursuit")
	g.fly_left=0
	g.passive={}
	g.sealed={}
	g.bag[0]=stamp(9)
	g.refresh_traits()
	check(g.hunt.rank==0,"Bagged passive confers no pursuit")
	wear(9)
	e=foe(140,0,100)
	var weaver:=foe(140,18,100)
	weaver.weave={"ally":e,"t":0.2,"armor":12}
	g.damage_enemy(e,10)
	check(chase().is_empty() and g.hunt.reserve(e)==0,"Armor absorbs without creating true blood")
	g.damage_enemy(e,7)
	check(is_same(chase(),e) and g.hunt.reserve(e)==5,"Only damage left after armor is chaseable")
	if "--hunt-preview" in OS.get_cmdline_user_args():
		wear(9)
		g.slots[0]=g.seal(12)
		g.slots[1]=g.seal(35)
		g.slots[2]=g.seal(1)
		e=foe(138,0,35)
		foe(85,34,100)
		g.camera=g.clamp_camera(P+Vector2(45,0))
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.mix_panel.saved_modes[0]=true
		direct(e.p)
		g.advance_movement(.09)
		g.notice_time=0
		g.hit_labels.clear()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/blood-hunt.png")==OK,"Render pursuit and unspent real wound")
	g.free()
	DirAccess.remove_absolute(path)
	print("Blood hunt: ","passed" if errors==0 else errors)
	quit(int(errors>0))
