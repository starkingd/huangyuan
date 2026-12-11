extends SceneTree

const Wind=preload("res://feather_wind.gd")
const P:=Vector2(700,650)
var g
var errors:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->void:
	if not ok:
		errors+=1
		printerr(note)
func near(a:float,b:float)->bool:return absf(a-b)<.015
func wear(rank:int)->void:
	g.passive=g.seal(17)
	g.passive.rank=rank
	g.refresh_traits()
	g.feather.reset()
func result(rank:int,points:Array,areas:Array,pause:=.05,miss:=true,caster:=P+Vector2(100,0))->float:
	wear(rank)
	var owner:={}
	for i in range(1,points.size()):
		g.clock+=.1
		g.feather.segment(owner,areas,P+Vector2(points[i-1],0),P+Vector2(points[i],0),g.clock,.1)
	g.clock+=pause
	g.player=P+Vector2(points.back(),0)
	return g.feather.settle(g,owner,areas,caster,miss)
func frame(t:=.05)->void:
	g.clock+=t
	g.simulate(t)
func run()->void:
	g=load("res://main.tscn").instantiate()
	var path:="user://wind-check-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.chosen_map=2
	g.deploy()
	g.profile.data.manual=""
	var boss:Dictionary=g.enemies.back().duplicate(true)
	var terrain_props:Array=g.props.duplicate()
	g.enemies.clear()
	g.props.clear()
	g.walls.clear()
	g.floods.clear()
	var circle:=[Wind.circle(P,20)]
	var ring:=[Wind.circle(P,70,30)]
	var font:Font=load("res://fonts/game-ui.ttf")
	for r in range(2,10):
		wear(r)
		var spec:Dictionary=g.Catalog.describe(g.passive)
		check(spec.program.draft==r and spec.program.shape=="" and spec.program.signature=="" and spec.program.trigger!="equipped_cast","No unrelated trigger on this rank")
		var txt:String=spec.name+spec.hint+"".join(g.Details.lines(g.passive,0))
		for i in txt.length():check(font.has_char(txt.unicode_at(i)),"Missing glyph "+txt[i])
	wear(1)
	check(g.passive_totals.get("move",0)==1 and g.feather.rank==0,"Rank one still grants ordinary movement speed")
	check(result(2,[8,24],circle)==16 and result(2,[8,33],circle)==0,"Skirt outer edge, do not reward retreating too far")
	check(result(3,[50,20],ring)==24 and result(3,[50,75],ring)==0,"Seeking the inner eye differs from crossing the outside")
	check(result(4,[-25,25],circle)==32 and result(4,[-25,-5,-25],circle)==0,"Traverse a chord, not a toe in and out")
	check(result(5,[-15,25],circle)==36 and result(5,[15,-25],circle)==0,"Closing on the actual caster versus backing away")
	check(result(6,[0,25],circle,.15)==40 and result(6,[0,25],circle,.25)==0,"Only the late exit earns wind")
	check(result(7,[0,25],circle,.35)==48 and result(7,[0,25,26],circle,.02)==0,"Actually stop moving on safe ground")
	check(result(8,[-30,0,25,0,-30],circle)==64 and result(8,[0,25],circle)==0,"Escape twice inside one windup")
	check(near(result(9,[-80,80],ring),80),"Only walked ring material counts; the eye gives no distance")
	check(near(result(9,[-40,40],[Wind.circle(P-Vector2(10,0),20),Wind.circle(P+Vector2(10,0),20)]),60),"Overlapping regions form one union")
	check(result(9,[-90,90],[Wind.circle(P,80)])==96,"Credit capped at 96")
	check(result(9,[25,26],circle)==0 and result(9,[0,25],circle,.05,false)==0,"Nearby spectator and absorbed direct hit earn nothing")
	wear(9)
	g.sealed=g.seal(17)
	g.sealed.rank=3
	g.refresh_traits()
	check(g.feather.rank==9 and not g.passive_totals.has("move"),"Sealed and passive slots choose a single highest wind rule")
	var owner:={}
	g.feather.segment(owner,circle,P,P+Vector2(25,0),g.clock,.2,.5)
	g.player=P+Vector2(25,0)
	check(near(g.feather.settle(g,owner,circle,P,true),10),"Previously borrowed steps do not pay for fresh wind")
	check(g.feather.settle(g,owner,circle,P,true)==0,"Same pulse cannot pay twice")
	owner={}
	g.feather.segment(owner,circle,P,P+Vector2(25,0),g.clock,.2)
	g.slots[0]=g.seal(13)
	g.casts[0]=0
	g.energy=g.max_energy()
	check(g.cast(0,P+Vector2(50,0)),"Real blink succeeds")
	check(g.feather.settle(g,owner,circle,P,true)==0,"A teleport cannot complete the dodge")
	g.sealed={}
	wear(9)
	g.player=P
	g.feather.until=g.clock+2
	g.feather.reserve=50
	var base:float=g.movement_speed(false)
	g.order_ground_move(P+Vector2(200,0))
	for i in 10:frame(.05)
	check(near(g.player.x-P.x,base*.5+50) and near(g.feather.reserve,0),"Ground movement spends exactly the extra distance, not all travel")
	g.feather.reserve=32
	g.feather.until=g.clock+2
	g.waypoints.clear()
	for i in 42:frame()
	check(g.feather.available(g.clock)==0,"Idle wind expires even if unspent")
	g.player=P
	g.feather.reserve=50
	g.feather.until=g.clock+2
	g.walls.append({"box":Rect2(P+Vector2(10,-24),Vector2(12,48)),"ttl":100,"hp":24,"max_hp":24,"color":Color.GRAY})
	g.stick_finger=0
	g.stick_axis=Vector2.RIGHT
	for i in 7:frame()
	check(g.player.x<P.x+10 and g.feather.reserve>47,"Holding a thumbstick into a wall cannot spend or tunnel through it")
	g.clear_stick()
	g.walls.clear()
	var replay:="--wind-preview" in OS.get_cmdline_user_args()
	if replay:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/feather-frames"))
	g.props.assign(terrain_props)
	var home:Vector2=boss.home
	var axis:=Vector2.RIGHT
	for i in 16:
		axis=Vector2.from_angle(.4+TAU*i/16)
		if g.unobstructed(home+20*axis,home+115*axis,100,7):break
	g.mix_panel.saved_modes[0]=true
	g.art.show()
	g.hud.show()
	g.logistics.hide()
	for assisted:bool in [false,true]:
		g.feather.configure(9 if assisted else 0)
		g.feather.reset()
		var foe:=boss.duplicate(true)
		g.enemies.assign([foe])
		g.player=home+88*axis
		g.health=g.max_health()
		g.hurt=0
		g.arcs.clear()
		g.hit_labels.clear()
		g.order_ground_move(g.player)
		g.notice_time=0
		foe.attack=0
		var hp:float=g.health
		frame()
		check(foe.get("species","")=="ferryman" and foe.has("pattern"),"Map-native ferryman starts its two-beat tide")
		g.order_ground_move(home+20*axis)
		var earned:=false
		var turned:=false
		var index:=0
		var launch_gap:=-1.0
		var landed_at:=-1.0
		for i in 123:
			if not turned and foe.has("pattern") and foe.pattern.stage==1 and foe.pattern.left<=.101:
				turned=true
				launch_gap=g.player.distance_to(home)
				g.order_ground_move(home+110*axis)
			frame(1.0/60)
			if turned and landed_at<0 and not foe.has("pattern"):landed_at=g.player.distance_to(home)
			if not earned and g.feather.available(g.clock)>0:
				earned=true
				check(near(g.feather.last_gain,49),"Real 88-to-39 tide crossing returns precisely 49")
			if replay and assisted and i%3==0:
				g.camera=g.clamp_camera(home+30*axis)
				g.art.queue_redraw()
				g.hud.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				if earned and index==0:
					index=i
					check(img.save_png("res://build/feather-wind.png")==OK,"Capture the successful turn")
				img.resize(960,540,Image.INTERPOLATE_NEAREST)
				check(img.save_png("res://build/feather-frames/%02d.png"%int(i/3))==OK,"Capture the two-stage attack")
		print("Tide comparison: wind=",assisted," start=",launch_gap," impact=",landed_at," health lost=",hp-g.health)
		check(turned and earned==assisted and (near(g.health,hp) if assisted else g.health<hp),"Same stats and commands: only the real wind clears the follow-up with 0.10s left")
	g.enemies.clear()
	g.props.clear()
	g.feather.reset()
	g.coop.active=true
	g.coop.foes[1]={"id":1,"p":P-Vector2(30,0)}
	var wire:={"t":"wind","id":1,"stamp":77,"p":[P.x,P.y],"r":20,"inner":0,"ms":500}
	g.player=P
	g.coop.receive(wire)
	g.order_ground_move(P+Vector2(30,0))
	for i in 6:frame()
	g.coop.receive({"t":"clear","id":1,"stamp":76,"miss":true})
	check(g.coop.warnings.has(1) and g.feather.reserve==0,"Out-of-order resolution cannot complete a newer mark")
	g.coop.receive({"t":"clear","id":1})
	check(not g.coop.warnings.has(1) and g.feather.reserve==0,"Cancellation gives no wind")
	g.player=P
	g.coop.receive(wire)
	g.order_ground_move(P+Vector2(50,0))
	for i in 3:frame()
	wire.ms=700
	wire.delayed=true
	g.coop.receive(wire)
	for i in 8:frame()
	g.coop.receive({"t":"clear","id":1,"stamp":77,"miss":true})
	check(near(g.feather.reserve,20),"Delayed warning preserves its own walked distance; server confirms the actual miss")
	g.coop.receive({"t":"clear","id":1,"stamp":77,"miss":true})
	g.coop.receive({"t":"apex_fx","art":"borrow_wind","points":[[680,650],[700,650]]})
	check(near(g.feather.reserve,20),"Duplicate confirmation and ally visual cannot mint extra steps")
	g.feather.reset()
	g.player=P
	g.coop.receive(wire)
	g.order_ground_move(P+Vector2(30,0))
	for i in 6:frame()
	g.coop.receive({"t":"clear","id":1,"stamp":77,"miss":false})
	check(g.feather.reserve==0,"Local prediction must defer to a hit confirmed by the room")
	g.coop.active=false
	g.free()
	DirAccess.remove_absolute(path)
	print("Feather wind: ","passed" if errors==0 else errors)
	quit(int(errors>0))
