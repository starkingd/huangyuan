extends SceneTree

const Water=preload("res://spring_water.gd")
const P:=Vector2(705,645)
var g
var errors:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->void:
	if not ok:
		errors+=1
		printerr(note)
func wear(rank:int)->void:
	g.enemies.clear()
	g.props.clear()
	g.floods.clear()
	g.walls.clear()
	g.player=P
	g.slots[0]=g.seal(27)
	g.slots[0].rank=rank
	g.refresh_traits()
	g.casts[0]=0
	g.energy=g.max_energy()
	g.health=g.max_health()
func cast_here()->void:check(g.cast(0,P),"Legal cast succeeds")
func drink(rank:int,offset:Vector2,loss:float,duration:float)->float:
	wear(rank)
	cast_here()
	g.player=P+offset
	g.health-=loss
	var before:float=g.health
	g.tick_effects(duration)
	return g.health-before

func run()->void:
	g=load("res://main.tscn").instantiate()
	var path:="user://spring-water-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	g.profile.data.manual=""
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		wear(rank)
		var spec:Dictionary=g.Catalog.describe(g.slots[0])
		var words:String=spec.name+"".join(g.Details.lines(g.slots[0],0))
		for i in words.length():check(font.has_char(words.unicode_at(i)),"Missing offline glyph")
		check(spec.program.spring_rank==rank and spec.program.shape=="" and spec.program.signature=="","No generic healing or mana fields")
	check(drink(1,Vector2.ZERO,30,1)==4 and not g.floods[0].has("spring_rank"),"Root remains unchanged")
	check(drink(2,Vector2.ZERO,40,2)==18 and g.floods.is_empty(),"Finite ladle empties once")
	check(drink(3,Vector2.ZERO,30,2)==0,"Quiet well cannot fill underneath an injured drinker")
	g.player=P+Vector2(80,0)
	g.tick_effects(1.5)
	check(g.floods[0].water==12,"Empty well stores three beats")
	g.player=P
	var before:float=g.health
	g.tick_effects(.5)
	check(g.health==before+12,"Quiet well pays the existing reserve")
	check(drink(4,Vector2(27.99,0),50,.5)==0 and drink(4,Vector2(28,0),50,.5)==8,"Annulus includes its shore, not dry middle")
	check(drink(5,Vector2.ZERO,11,.5)==0 and drink(5,Vector2.ZERO,12,.5)==12,"Whole portions only")
	check(drink(6,Vector2.ZERO,55,.5)==12,"Either fork can go to the only injured player")
	check(drink(7,Vector2.ZERO,15,.5)==0,"Emergency spring waits for serious injury")
	g.health=13
	g.tick_effects(.5)
	check(g.health==73,"Qualified drinker consumes emergency reserve")
	check(drink(8,Vector2.ZERO,60,2.99)==0,"No early crest")
	before=g.health
	g.tick_effects(.01)
	check(g.health-before==36,"Full crest opens on exact time")
	wear(9)
	cast_here()
	g.tick_effects(6)
	var w:Dictionary=g.floods[0]
	check(w.water==72 and w.ttl==4,"Full bank after six seconds, bounded, full HP spends nothing")
	g.health-=80
	before=g.health
	g.player=P+Vector2(30,0)
	g.walls.append({"box":Rect2(P+Vector2(9,-6),Vector2(12,12)),"hp":24,"ttl":INF})
	g.tick_effects(.5)
	check(g.health==before and w.water==72,"Real wall stops water")
	g.casts[0]=0
	check(not g.cast(0,P+Vector2(15,0)) and is_same(w,g.floods[0]),"Invalid replacement does not destroy stored water")
	g.walls.clear()
	g.tick_effects(.5)
	check(g.health==before+72 and w.water==0,"Single drinker can take full bank")
	g.health=g.max_health()
	g.tick_effects(1)
	g.casts[0]=0
	cast_here()
	check(g.floods.size()==1 and g.floods[0].water==0 and not is_same(g.floods[0],w),"New spring starts dry")
	g.tick_effects(10)
	check(g.floods.is_empty(),"Coarse frame cannot extend the spring")
	wear(9)
	g.coop.active=true
	check(not g.cast(0,P) and g.casts[0]==0,"Old rooms refuse the new skill before payment")
	g.coop.spring_supported=true
	cast_here()
	check(g.floods.is_empty(),"No duplicate client-side well while waiting for room")
	var seq:int=g.coop.field_serial
	g.coop.receive({"t":"spring_result","seq":seq-1,"uid":g.slots[0].uid,"error":"old"})
	check(g.coop.field_pending.has(g.slots[0].uid),"Reject out-of-order reply")
	g.coop.receive({"t":"spring_result","seq":seq,"uid":g.slots[0].uid,"error":"泉眼被占"})
	check(g.casts[0]==0 and g.energy==g.max_energy(),"Rejected room cast refunded")
	g.health=g.max_health()-2
	var grant:={"t":"spring_grant","id":1,"p":[P.x,P.y],"rank":9,"amount":10}
	g.coop.receive(grant)
	check(g.coop.water_used==2 and g.health==g.max_health(),"Acknowledge only actual recovered health")
	g.health-=3
	g.coop.receive(grant)
	check(g.health==g.max_health()-3,"Repeated receipt does not heal again")
	g.player=P+Vector2(99,0)
	grant.id=2
	g.coop.receive(grant)
	check(g.coop.water_used==0 and g.coop.water_ack_pending,"Leaving range gives all reserved water back")
	g.coop.receive({"t":"state","left":98,"team":[],"foes":[],"springs":[[9,P.x,P.y,42,3,"peer"]]})
	check(g.coop.room_springs[0].water==42 and g.floods.is_empty(),"Shared snapshot is visual, not another healer")
	g.coop.receive({"t":"state","left":97,"team":[],"foes":[]})
	check(g.coop.room_springs.is_empty(),"Missing room bank removes expired visual")
	g.coop.active=false
	if "--spring-preview" in OS.get_cmdline_user_args():
		wear(9)
		var replay:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://build/spring-room-replay.json"))
		g.coop.active=true
		g.coop.account=replay.owner
		g.coop.water_receipt=0
		g.player=Vector2(replay.pos[0],replay.pos[1])
		g.attributes[1]=0
		g.health=100
		g.arcs.clear()
		g.hit_labels.clear()
		g.camera=g.clamp_camera(P)
		g.notice_time=0
		g.mix_panel.saved_modes[0]=true
		g.art.show()
		g.hud.show()
		g.logistics.hide()
		g.coop.receive(replay.charged)
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/spring-full.png")==OK,"Charged reservoir rendered")
		g.health=20
		for message in replay.messages:g.coop.receive(message)
		check(g.health==64 and g.arcs.size()==2,"Actual room replay grants 44 locally, only displays peer's 28")
		for stream in g.arcs:stream.ttl=.24
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/spring-water.png")==OK,"Actual reservoir rendered")
		g.coop.active=false
	g.free()
	DirAccess.remove_absolute(path)
	print("Spring water: ","passed" if errors==0 else errors)
	quit(int(errors>0))
