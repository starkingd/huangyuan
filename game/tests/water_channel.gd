extends SceneTree

const Water=preload("res://water_channel.gd")
const P:=Vector2(700,620)
var g
var errors:=0
var mob:Dictionary

func _initialize()->void:call_deferred("run")
func check(ok:bool,s:String)->void:
	if not ok:
		errors+=1
		printerr(s)
func step(rank:int,offset:Vector2,t:float,coarse:=true)->Vector2:
	var w:=Water.make(rank,P,Vector2.RIGHT)
	mob.p=P+offset
	g.enemies.assign([mob])
	if coarse:Water.advance(g,w,t)
	else:
		for i in roundi(t*100):Water.advance(g,w,.01)
	return mob.p-P
func near(a:Vector2,b:Vector2)->bool:return a.distance_to(b)<.14
func wear(r:int)->void:
	g.slots[0]=g.seal(23)
	g.slots[0].rank=r
	g.casts[0]=0
	g.energy=g.max_energy()

func run()->void:
	g=load("res://main.tscn").instantiate()
	var path:="user://channel-check-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	var native:Array=g.enemies.duplicate(true)
	var scenery:Array=g.props.duplicate()
	g.props.clear()
	g.enemies.clear()
	mob=native.back().duplicate(true)
	g.player=P
	var font:Font=load("res://fonts/game-ui.ttf")
	for r in range(2,10):
		wear(r)
		var s:Dictionary=g.Catalog.describe(g.slots[0])
		check(s.elements==["水","风"] and s.program.channel==r and s.program.shape=="" and s.program.signature=="","One water rule, not an additional wind field")
		for ch in s.name+"".join(g.Details.lines(g.slots[0],0)):check(font.has_char(ch.unicode_at(0)),"Missing glyph "+ch)
	for v in [[2,50,22],[3,0,12],[4,122,12],[5,50,0],[6,125,12],[7,50,12],[9,50,44]]:
		check(near(step(v[0],Vector2(50,12),1),Vector2(v[1],v[2])),"Current ends on specified bank, tier "+str(v[0]))
	check(near(step(6,Vector2(50,-12),1),Vector2(0,-12)),"Left side runs upstream")
	g.player=P+Vector2(0,-25)
	check(near(step(7,Vector2(50,-8),1),Vector2(50,38)),"Steer from one bank to the other")
	g.player=P
	check(near(step(8,Vector2(50,12),2),Vector2(142.8,12)) and near(step(8,Vector2(50,12),2,false),Vector2(142.8,12)),"Eighth turn reverses exactly halfway even across a coarse frame")
	check(near(step(9,Vector2(50,45),1),Vector2(50,45)) and near(step(9,Vector2(50,0),.1),Vector2(50,0)),"Outside the banks or ahead of the crest is safe")
	g.walls.append({"box":Rect2(P+Vector2(40,14),Vector2(20,7)),"hp":20,"ttl":INF})
	check(near(step(9,Vector2(50,0),1),Vector2(50,7)),"A living boss swept sideways cannot tunnel through a tile")
	check(near(step(9,Vector2(50,28),1),Vector2(50,28)),"A side wall shelters the far side")
	g.walls.clear()
	var w:=Water.make(9,P,Vector2.RIGHT)
	mob.p=P+Vector2(100,-10)
	g.walls.append({"box":Rect2(P+Vector2(32,-5),Vector2(12,10)),"hp":20,"ttl":INF})
	Water.advance(g,w,1)
	g.walls.clear()
	Water.advance(g,w,.15)
	check(near(mob.p-P,Vector2(100,-10)) and absf(w.depth-62)<.1,"Breaking a dam cannot make distant water arrive instantly")
	Water.advance(g,w,.4)
	check(near(mob.p-P,Vector2(100,-36.46)) and mob.hp==mob.max_hp,"Only time actually underwater pays for movement; no damage")
	var committed:Dictionary=native.back().duplicate(true)
	g.BiomeFoes.assign(committed,"ferryman")
	committed.p=P+Vector2(50,0)
	g.player=P+Vector2(50,-97)
	g.enemies.assign([committed])
	var before:float=g.health
	g.hurt=0
	g.tick_pattern(committed,.001,true)
	Water.advance(g,Water.make(9,P,Vector2.RIGHT),1)
	check(near(committed.p-P,Vector2(50,44)) and committed.pattern.stages[0][0].p==P+Vector2(50,0),"Moving the boss does not move its already committed warning")
	g.tick_pattern(committed,.86,true)
	check(g.health<before,"Being outside the moved boss's radius does not cancel a committed hit at the old center")
	g.player=P
	wear(9)
	check(g.cast(0,P+Vector2.RIGHT*100),"Actual cast")
	wear(5)
	check(g.cast(0,P+Vector2.UP*40) and g.floods.filter(func(f):return f.has("channel")).size()==1,"Opening a second course replaces one's old course")
	g.floods.clear()
	g.coop.active=true
	wear(9)
	var mana:float=g.energy
	check(not g.cast(0,P+Vector2.RIGHT*100) and g.energy==mana and g.casts[0]==0,"An old online room refuses the action without charging")
	g.coop.active=false
	g.props.assign(scenery)
	wear(9)
	var models:=native.filter(func(e):return e.kind in [0,1] and not e.get("boss",false) and not e.has("species"))
	check(models.size()>=2,"Two map-native melee actors")
	var gate:Vector2=g.GATES[0]
	var dir:=Vector2.RIGHT
	var open:=false
	for point:Vector2 in g.GATES:
		for n in 12:
			var d:=Vector2.from_angle(TAU*n/12)
			if g.unobstructed(point,point+d*160,161,9) and g.unobstructed(point+d*35-d.orthogonal()*45,point+d*35+d.orthogonal()*45,92,8):
				gate=point
				dir=d
				open=true
				break
		if open:break
	check(open,"Map-native exit with an open approach")
	var capture:="--channel-preview" in OS.get_cmdline_user_args()
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/channel-frames"))
	for assisted:bool in [false,true]:
		g.player=gate
		g.camera=g.clamp_camera(g.player)
		g.health=g.max_health()
		g.hurt=0
		g.extraction=0
		g.waypoints.clear()
		g.floods.clear()
		g.recent_hits.clear()
		g.enemies.clear()
		g.hit_labels.clear()
		g.art.show()
		g.hud.show()
		g.logistics.hide()
		g.notice_time=0
		g.mix_panel.saved_modes[0]=true
		for k in 2:
			var e:Dictionary=models[k].duplicate(true)
			e.p=gate+dir*30+dir.orthogonal()*(-6 if k==0 else 6)
			e.home=e.p
			e.attack=0
			g.enemies.append(e)
		wear(9)
		var hp:float=g.health
		if assisted:check(g.cast(0,gate+dir*120),"Cast before channeling extraction")
		g.update_interact()
		g.do_interact()
		check(is_equal_approx(g.extraction,g.EXTRACT_TIME),"Both runs start the real extraction timer")
		var states:=0
		for i in 166:
			if g.state!="play":break
			g.clock+=1.0/60
			g.simulate(1.0/60)
			if capture and assisted and i%3==0 and g.state=="play":
				g.art.queue_redraw()
				g.hud.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				img.resize(960,540,Image.INTERPOLATE_NEAREST)
				check(img.save_png("res://build/channel-frames/%02d.png"%states)==OK,"Rendered escape")
				states+=1
		print("Exit comparison: water=",assisted," lost=",hp-g.health," state=",g.state," enemies_alive=",g.enemies.size()," frames=",states)
		check((g.state=="logistics" and g.profile.data.last.outcome=="escaped" and g.enemies.size()==2 and is_equal_approx(hp,g.health)) if assisted else (g.state=="play" and g.extraction==0 and g.health<hp),"Only the actual current protects the full extraction; both pursuers live")
		if capture and assisted and g.state=="logistics":
			g._process(0)
			g.logistics.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var report:=root.get_texture().get_image()
			report.resize(960,540,Image.INTERPOLATE_NEAREST)
			check(report.save_png("res://build/channel-frames/%02d.png"%states)==OK,"Actual extraction settlement")
	g.free()
	DirAccess.remove_absolute(path)
	print("Water channel: ","passed" if errors==0 else errors)
	quit(int(errors>0))
