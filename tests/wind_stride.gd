extends SceneTree

var g
const P:=Vector2(600,600)
var errors:=0
var path:="user://wind-stride-%d.cfg"%OS.get_process_id()
func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->bool:
	if not ok:
		errors+=1
		printerr("FAIL: ",note)
	return ok

func setup(rank:int,p:=P)->void:
	var s:Dictionary=g.seal(8);s.rank=rank
	var gear:Array[Dictionary]=[s,g.seal(1),g.seal(2)]
	g.start_round(gear,{},{})
	g.props.clear();g.walls.clear();g.enemies.clear();g.floods.clear()
	g.player=p;g.camera=g.clamp_camera(p);g.attributes=[0,0,0,0,0]
	g.profile.data.manual="";g.energy=g.max_energy();g.selected=0
	g.build_navigation();g.notice_time=0
func rock(p:Vector2)->Dictionary:
	var obj:={"kind":1,"r":6,"p":p,"hp":90,"max_hp":90,"v":1}
	g.props.append(obj)
	return obj
func straight(rank:int,p:=P)->void:
	setup(rank,p)
	check(g.cast(0,p+Vector2(240,0)),"Actual ground cast")
	check(g.floods.is_empty() and g.Catalog.describe(g.slots[0]).program.signature=="","No summoned haste or slow area")
func factor(d:Vector2)->float:return g.wind_stride.read(g,g.player,d).factor
func drive(p:Vector2,dt:float)->void:
	g.route_to(p);g.advance_movement(dt)

func forms()->void:
	straight(2);drive(P+Vector2(18,0),.14)
	check(absf(g.wind_stride.stock-18)<.01,"Actual ground distance, not time, consumes the burst")
	g.waypoints.clear();g.advance_movement(.3)
	check(absf(g.wind_stride.stock-18)<.01,"Waiting does not spend the other half")
	drive(P+Vector2(240,0),.16)
	check(g.wind_stride.rank==0 and g.player.x<P.x+54,"Exactly the remainder is boosted")
	straight(3)
	check(factor(Vector2.RIGHT.rotated(PI/12))==2.5 and factor(Vector2.RIGHT.rotated(PI/12+.002))==1,"Directional boundary, not generic haste")
	straight(4);drive(P+Vector2(42,0),.45)
	check(factor(Vector2.LEFT)==2.8 and factor(Vector2.RIGHT)==1,"Only the return route has wind")
	drive(P,.1);check(g.player.distance_to(P)<16,"Reversing actually covers the accelerated leg")
	straight(5);rock(P+Vector2(24,0))
	check(factor(Vector2.DOWN)>2.5 and factor(Vector2.RIGHT)==1,"One flank, not any nearby obstacle")
	straight(6);rock(P+Vector2(0,35));check(factor(Vector2.RIGHT)==1,"One shore is not a lane")
	var second:=rock(P-Vector2(0,38))
	check(factor(Vector2.RIGHT)==3.4,"Two real sides at or within 32 from their surfaces")
	g.props.erase(second);check(factor(Vector2.RIGHT)==1,"Removing one side closes the lane")
	straight(7);g.advance_movement(.85)
	check(g.wind_stride.stock>95 and factor(Vector2.DOWN)==1,"Direct right angle sheds stored pace")
	g.waypoints.clear();g.advance_movement(.1)
	check(factor(Vector2.DOWN)>2.59 and g.sprint_left<3.1,"Stopping banks the pace, not the timer")
	straight(8);g.advance_movement(.45)
	check(g.wind_stride.stock==0,"Straight running never primes the eight-rank burst")
	var turn:Vector2=g.player
	rock(turn+Vector2(-18,18))
	check(factor(Vector2.DOWN)==2.8 and factor(Vector2.UP)==1 and factor(Vector2.LEFT)==1,"Only an actual supported inside turn pays")
	drive(turn+Vector2(0,300),.06)
	check(g.wind_stride.stock>32 and g.wind_stride.stock<40 and g.arcs.any(func(a):return a.get("wind_bend",false)),"Burst applies on the current turn, then actual steps consume its reserve")
	straight(9);drive(P+Vector2(124,0),1.0)
	# Route endpoint causes a stop after arrival; keep the runner moving for the corner.
	g.route_to(P+Vector2(400,0));g.advance_movement(.7)
	var at:Vector2=g.player
	var inner:=rock(at+Vector2(-18,18))
	check(factor(Vector2.DOWN)>2.99 and factor(Vector2.UP)==1,"A full runner keeps speed on the inside, never on the opposite side")
	inner.p=at+Vector2(-44,44)
	check(factor(Vector2.DOWN)==1,"Distant support cannot be borrowed")
	g.player.x+=42;g.advance_movement(.01)
	check(g.wind_stride.rank==0 and g.sprint_left==0,"Teleporting does not smuggle ground momentum")
	straight(3);g.stick_finger=2;g.stick_axis=(g.project(Vector2.RIGHT)-g.project(Vector2.ZERO)).normalized()*.5
	g.advance_movement(.15);g.clear_stick()
	check(absf(g.player.distance_to(P)-112*.5*2.5*.15)<.1,"Mobile half stick applies exactly half the real stride")

func escape_run(broken:bool,capture:bool)->void:
	var gate:Vector2=g.GATES[1]
	var corner:Vector2=(gate/12).round()*12-Vector2(0,108)
	var from:=corner-Vector2(120,0)
	setup(9,from)
	if g.profile.data.pending.is_empty():check(g.profile.deploy()==OK,"Real extraction settlement has a pending expedition")
	check(g.cast(1,corner+Vector2(-24,48)),"Build a normal five-cell wall beside the evacuation turn: %s at %s"%[g.cast_feedback,corner])
	var peg:Dictionary=g.wall_at(corner+Vector2(-24,24))
	if not check(not peg.is_empty(),"Closest actual wall tile exists"):return
	if broken:
		var shot:={"p":corner+Vector2(-24,-12),"dir":Vector2.DOWN,"damage":30,"color":Color.WHITE}
		check(g.travel_shot(shot,36),"A real shot breaks just the near cell");g.tick_effects(.01)
		check(g.walls.size()==4,"Remaining wall does not restore the corner")
	g.remaining=3.4
	check(g.cast(0,corner),"Take the same full-speed approach")
	var bent:=false;var checked:=false;var arrival:=0.0;var rate:=0.0
	for i in 240:
		if g.state!="play":break
		if not bent and g.player.distance_to(corner)<.05:
			rate=factor(corner.direction_to(gate))
			g.order_ground_move(gate,true);bent=true
		g.clock+=1./60;g.simulate(1./60)
		if g.state=="play" and not checked and g.player.distance_to(gate)<g.LOOT_RADIUS:
			g.update_interact()
			if g.interact.get("kind","")=="gate":
				g.do_interact();checked=true;arrival=(i+1)/60.0
		if capture and i%3==0 and i<100 and g.state=="play":
			g.logistics.hide();g.art.show();g.hud.show();g.art.queue_redraw();g.hud.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image();img.resize(960,540,Image.INTERPOLATE_NEAREST)
			check(img.save_png("res://build/stride-frames/%s-%02d.png"%["broken" if broken else "intact",i/3])==OK,"Capture the physical run")
	var outcome:String=g.profile.data.last.get("outcome",g.settlement)
	print("Gate / broken=",broken," turn pace=",rate," channel at ",arrival," result=",outcome)
	check(bent and checked and (rate<1.15 if broken else rate>2.95),"Different physical footing, same real route")
	check(outcome==("timeout" if broken else "escaped"),"The turn gains just enough time to finish a real 2.6-second extraction")

func run()->void:
	g=load("res://main.tscn").instantiate();g.profile_path=path;root.add_child(g)
	await process_frame
	g.set_process(false);g.chosen_map=0;g.deploy();forms()
	var capture:="--stride-preview" in OS.get_cmdline_user_args()
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/stride-frames"))
	await escape_run(false,capture);await escape_run(true,capture)
	for sound in g.find_children("*","AudioStreamPlayer",true,false):sound.stop()
	await create_timer(.2).timeout;g.free();DirAccess.remove_absolute(path)
	print("Wind stride: ","passed" if not errors else errors);quit(int(errors>0))
