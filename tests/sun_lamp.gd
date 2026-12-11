extends SceneTree

const Lamp=preload("res://sun_lamp.gd")
const P:=Vector2(700,620)
var g
var errors:=0

func _initialize()->void:call_deferred("run")

func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr(msg)

func put(i:int,rank:int,id:=33)->void:
	g.slots[i]=g.seal(id)
	g.slots[i].rank=rank
	g.casts[i]=0

func hits(rank:int,dir:=Vector2.RIGHT)->Array:
	var l:=Lamp.make(rank,P,dir,Color.WHITE,1)
	return Lamp.plan(g,l).hits.map(func(e):return e.id)

func run()->void:
	g=load("res://main.tscn").instantiate()
	var path:="user://sun-check-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.chosen_map=2
	g.deploy()
	g.mix_panel.saved_modes[0]=true
	var original:Array=g.enemies.duplicate(true)
	var scenery:Array=g.props.duplicate()
	g.props.clear()
	g.enemies.clear()
	var a:Dictionary=original[0].duplicate(true)
	var b:Dictionary=original[1].duplicate(true)
	var c:Dictionary=original[2].duplicate(true)
	var d:Dictionary=original[3].duplicate(true)
	for pair in [[a,12,0],[b,55,0],[c,80,25],[d,100,0]]:
		pair[0].p=P+Vector2(pair[1],pair[2])
		g.enemies.append(pair[0])
	var font:Font=load("res://fonts/game-ui.ttf")
	for r in range(2,10):
		put(0,r)
		var s:Dictionary=g.Catalog.describe(g.slots[0])
		check(s.program.shape=="" and s.program.signature=="" and s.program.lamp_rank==r,"A single authored light rule per tier")
		for ch in s.name+"".join(g.Details.lines(g.slots[0],0)):check(font.has_char(ch.unicode_at(0)),"Missing glyph "+ch)
	check(hits(2)==[a.id] and hits(3)==[c.id],"Two defends its feet; three picks the farthest visible within 94")
	check(hits(4)==[a.id] and hits(5)==[b.id] and hits(8)==[a.id,b.id,d.id],"Fixed beam picks front, second or full line")
	check(hits(4,Vector2.LEFT).is_empty(),"Placement bearing is fixed")
	check(hits(7).is_empty(),"An idle target is not an attack startup")
	b.swing={"struck":false,"left":0.5}
	c.swing={"struck":false,"left":0.2}
	check(hits(7)==[c.id],"Attacker closer to striking is selected regardless of range order")
	c.swing.struck=true
	check(hits(7)==[b.id],"A committed attack is no longer a cue to fire")
	g.walls.append({"box":Rect2(P+Vector2(36,-18),Vector2(8,36)),"hp":20,"ttl":INF})
	check(hits(4)==[a.id] and hits(5).is_empty() and hits(8).is_empty() and hits(9)==[a.id],"Wall before second body clips the lane")
	var waiting:=Lamp.make(8,P,Vector2.RIGHT,Color.WHITE,1)
	g.tick_beacon(waiting,2)
	check(waiting.timer==0 and waiting.charges==6,"A single visible body cannot spend the paired lamp")
	g.walls.clear()
	g.tick_beacon(waiting,0.05)
	check(waiting.charges==5,"When the line opens the lamp fires once, no banked pulses")
	for e in [a,b,c,d]:e.hp=1000
	var fixed:=Lamp.make(6,P,Vector2.RIGHT,Color.WHITE,1)
	g.tick_beacon(fixed,1.71)
	check(a.hp==881 and b.hp==1000,"Sixth turn 17/34/68 never pierces")
	var t:=Lamp.make(9,P,Vector2.RIGHT,Color.WHITE,1)
	g.tick_beacon(t,1.51)
	var heat:int=t.stack
	var before_a:float=a.hp
	var before_b:float=b.hp
	g.walls.append({"box":Rect2(P+Vector2(36,-16),Vector2(4,32)),"hp":20})
	g.tick_beacon(t,0.75)
	check(t.stack==3 and a.hp==before_a-96 and b.hp==before_b,"Cover behind the hot lock shields only the rear rank, without resetting focus")
	g.walls.clear()
	g.walls.append({"box":Rect2(P+Vector2(4,-16),Vector2(4,32)),"hp":20})
	g.tick_beacon(t,0.01)
	g.walls.clear()
	g.tick_beacon(t,0.74)
	check(heat==2 and t.stack==0,"Momentary cover between two pulses resets focus")
	g.props.assign(scenery)
	g.floods.clear()
	var boss_home:Vector2=original.back().home
	# Pick open terrain near the actual boss; leave the map and its resources intact.
	var p:=boss_home-Vector2(50,0)
	var open:=false
	for j in 81:
		var q:=p+Vector2((j%9)-4,int(j/9)-4)*28
		if not g.unobstructed(q,q+Vector2(180,0),181,8):continue
		if g.collision(q+Vector2(-5,44),8) or g.collision(q+Vector2(123,44),8):continue
		p=q
		open=true
		break
	check(open,"A real open lane near the ferryman")
	var capture:="--lamp-preview" in OS.get_cmdline_user_args()
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/sun-frames"))
	for shift:bool in [false,true]:
		var boss:Dictionary=original.back().duplicate(true)
		var rear:Dictionary=original[0].duplicate(true)
		boss.p=p+Vector2(48,0)
		rear.p=p+Vector2(123,44)
		g.enemies.assign([boss,rear])
		g.player=p+Vector2(-5,44)
		g.attributes=[0,0,0,0,0]
		g.profile.data.manual=""
		g.energy=100
		g.floods.clear()
		g.arcs.clear()
		g.hit_labels.clear()
		put(0,9)
		put(1,3,37)
		var bh:float=boss.hp
		var rh:float=rear.hp
		check(g.cast(0,p),"Real legendary lamp placed")
		g.camera=g.clamp_camera(p+Vector2(72,0))
		g.art.show()
		g.hud.show()
		g.logistics.hide()
		g.notice_time=0
		for i in 55:
			if i==37 and shift:
				check(g.cast(1,rear.p+Vector2(0,-7)) and rear.p.is_equal_approx(p+Vector2(123,0)),"Third-turn lateral shift moves the actual rear foe onto the hot beam")
				check(rear.hp==rh,"The shift itself deals no damage")
			g.clock+=0.05
			g.tick_effects(0.05)
			if capture and shift:
				g.art.queue_redraw()
				g.hud.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				img.resize(960,540,Image.INTERPOLATE_NEAREST)
				check(img.save_png("res://build/sun-frames/%02d.png"%i)==OK,"Rendered gameplay frame")
		print("Ferryman setup: shifted=",shift," boss lost=",bh-boss.hp," rear HP=",rh," -> ",maxf(0,rear.hp))
		check(is_equal_approx(bh-boss.hp,180) and (rear.hp<=0 if shift else rear.hp==rh),"Identical boss takes 180; rear survives or dies solely by its real final footing")
	var before:float=g.enemies[0].hp
	g.coop.active=true
	g.coop.receive({"t":"apex_fx","art":"sun_lock","points":[[p.x,p.y],[p.x+180,p.y]],"stack":3})
	check(g.arcs.back().sunbeam and g.arcs.back().points[1]==p+Vector2(180,0) and g.arcs.back().stack==3 and g.enemies[0].hp==before,"Ally sees the long hot beam without applying damage twice")
	g.coop.active=false
	g.free()
	DirAccess.remove_absolute(path)
	print("Sun lamp: ","passed" if errors==0 else errors)
	quit(int(errors>0))
