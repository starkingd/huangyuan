extends SceneTree

const P:=Vector2(560,520)
var g
var errors:=0

func _initialize() -> void:call_deferred("run")
func check(ok:bool,msg:String) -> void:
	if not ok:
		errors+=1
		printerr(msg)

func wear(rank:int) -> Dictionary:
	var s:Dictionary=g.seal(16)
	s.rank=rank
	g.slots[0]=s
	g.selected=0
	g.voyage.clear()
	g.player=P
	g.energy=100
	g.health=100
	g.casts=[0.0,0.0,0.0,0.0]
	g.blood_shield=0
	g.walls.clear()
	g.enemies.clear()
	g.waypoints.clear()
	g.floods.clear()
	g.pinned_site={}
	g.pinned_gate=-1
	g.stick_finger=-1
	g.extract_gate=-1
	g.extraction=0
	g.clock=0
	return s

func wall(p:Vector2) -> void:
	g.walls.append({"box":Rect2(p-Vector2(6,16),Vector2(12,32)),"ttl":INF,"hp":40,"max_hp":40,"metal":false,"born":0,"color":Color.BURLYWOOD})

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://far-passage-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	g.profile.data.manual=""
	var scenery:Array=g.props.duplicate(true)
	g.props.clear()
	g.passive={}
	g.sealed={}
	g.refresh_traits()
	var land:=P+Vector2(180,0)
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		var s:=wear(rank)
		var spec:Dictionary=g.Catalog.describe(s)
		check(spec.program.passage==rank and spec.program.shape=="" and spec.program.signature=="","No inherited additional payload")
		var words:String=spec.name+spec.hint+"".join(g.Details.lines(s,0))+"渡往隔岸等候落点腾空"
		for i in words.length():check(font.has_char(words.unicode_at(i)),"Missing offline glyph "+words[i])
	wear(1)
	check(g.cast(0,P+Vector2(440,0)) and g.player==P+Vector2(315,0) and g.voyage.is_empty(),"One-turn still crosses 315 immediately")
	wear(2)
	check(g.cast(0,land) and g.player==P and g.energy==82 and g.casts[0]==4,"Pay once and stay on the near bank")
	g.simulate(.3)
	check(g.player==P,"No gradual flight")
	g.simulate(.25)
	check(g.player==land and g.voyage.is_empty() and g.floods.is_empty() and g.anchors.is_empty(),"Transfer on final tick; no concealment or return anchor")
	wear(3)
	check(not g.cast(0,land) and g.energy==100,"Open path is not a cliff")
	wall(P+Vector2(70,0))
	check(g.cast(0,land),"Intervening wall is a real cliff")
	g.tick_voyage(.25)
	check(g.player==land,"Teleports across but not inside wall")
	wear(4)
	g.cast(0,P+Vector2(300,0))
	check(is_equal_approx(g.voyage.hold,1.75),"Distance determines exact wait")
	g.order_ground_move(P+Vector2(0,40))
	check(g.voyage.is_empty() and g.player==P and g.energy==83 and g.casts[0]>0,"Active movement interrupts without refund")
	wear(5)
	wall(land)
	check(g.cast(0,land),"May prepare an occupied arrival")
	g.tick_voyage(2.9)
	check(g.player==P and not g.voyage.is_empty(),"No forcing the exit")
	g.walls.clear()
	g.tick_voyage(.04)
	check(g.player==land,"Clearing exit in grace admits passage")
	wear(5)
	wall(land)
	g.cast(0,land)
	g.tick_voyage(3)
	check(g.voyage.is_empty() and g.player==P,"Window expires on blocked shore")
	g.player=Vector2(25,40)
	g.casts[0]=0
	var unspent:float=g.energy
	check(not g.cast(0,Vector2(-20,40)) and g.energy==unspent,"Map boundary is not a door that can reopen")
	wear(6)
	g.blood_shield=30
	g.cast(0,land)
	g.hit_player(20,P+Vector2(20,0))
	check(g.player==P and g.health==100 and not g.voyage.is_empty(),"Full shield is not invitation")
	g.hit_player(20,P+Vector2(20,0))
	check(g.player==land and g.health<100,"Only a surviving true hit triggers the passage")
	wear(6)
	g.cast(0,land)
	g.hit_player(400,P)
	check(g.player==P and g.health==0 and g.voyage.is_empty(),"Cannot escape lethal damage")
	wear(6)
	g.cast(0,land)
	g.tick_voyage(2.5)
	check(g.player==P and g.voyage.is_empty(),"No hit, no trip")
	wear(7)
	var a:Dictionary=g.chests[0]
	a.p=P+Vector2(580,0)
	check(not g.cast(0,a.p),"Unsearched site cannot serve as rank-seven station")
	a.open=true
	check(not g.cast(0,P+Vector2.UP*100) and g.cast(0,a.p),"Requires direction and actual open station")
	g.tick_voyage(1.1)
	check(g.player==a.p,"Rank-seven navigates beyond local viewport")
	wear(8)
	g.player=g.SPAWN+Vector2(950,100)
	g.cast(0,land)
	g.tick_voyage(1.65)
	check(g.player==g.SPAWN and g.state=="play","Returns to raid spawn, not warehouse")
	wear(9)
	check(not g.cast(0,land) and g.casts[0]==0 and g.energy==100,"No pin, no fee")
	a.open=false
	g.pinned_site=a
	g.cast(0,land)
	a.open=true
	g.tick_voyage(.2)
	check(g.voyage.is_empty() and g.player==P and g.energy==60,"Ally loots the station mid-channel")
	wear(9)
	g.touch_controls=true
	g.touch_pointer(g.hud.map_point(g.GATES[2]),true)
	g.touch_pointer(g.hud.map_point(g.GATES[2]),false)
	check(g.pinned_gate==2,"Actual touch selects far gate on minimap")
	var key:Vector2=g.hud.skill_rect(0).get_center()
	g.mix_panel.saved_phone_modes[0]=true
	g.touch_field_input(key,true)
	g.touch_field_input(key+Vector2(18,-5),false)
	check(not g.voyage.is_empty() and g.voyage.point==g.GATES[2],"Normal thumb release preserves pinned destination")
	g.pinned_gate=1
	g.tick_voyage(3.99)
	check(g.player==P and not g.voyage.is_empty(),"Cannot arrive early or redirect by changing map pin")
	g.tick_voyage(.01)
	check(g.player==g.GATES[2] and g.extraction==0 and g.state=="play","No automatic extraction or retarget")
	wear(9)
	g.pinned_gate=2
	g.cast(0,land)
	g.blood_shield=3
	g.hit_player(2,P)
	check(not g.voyage.is_empty(),"Shielded hit does not break normal passage")
	g.hit_player(9,P)
	check(g.player==P and g.voyage.is_empty(),"True damage interrupts normal passage")
	wear(9)
	g.pinned_gate=2
	g.cast(0,land)
	g.coop.teammates["b"]=g.GATES[2]
	g.tick_voyage(4)
	check(g.player==P and g.voyage.is_empty(),"Another player occupies the exit")
	g.coop.teammates.clear()
	wear(9)
	g.pinned_gate=2
	g.coop.active=true
	check(not g.cast(0,land) and g.energy==100,"An old room cannot silently desynchronize the player")
	g.coop.passage_supported=true
	check(g.cast(0,land),"Room trip submitted")
	var seq:int=g.voyage.seq
	g.tick_voyage(10)
	check(g.voyage.phase=="starting" and g.player==P,"Wait for start receipt")
	g.coop.receive({"t":"passage_reply","op":"start","seq":seq})
	g.tick_voyage(4)
	check(g.voyage.phase=="landing" and g.player==P,"Client cannot relocate before room commitment")
	g.coop.receive({"t":"passage_reply","op":"land","seq":seq-1,"p":[0,0]})
	check(g.player==P,"Stale response ignored")
	g.coop.receive({"t":"passage_reply","op":"land","seq":seq,"p":[g.GATES[2].x,g.GATES[2].y]})
	check(g.player==g.GATES[2] and g.voyage.is_empty(),"Exact shared position committed once")
	g.coop.receive({"t":"state","left":200,"team":[["other",320,300,null]],"foes":[],"passages":[["other",1400,500,4,1.5]]})
	check(g.coop.ally_passages.size()==1 and g.coop.ally_passages[0].point==Vector2(1400,500) and g.coop.ally_passages[0].elapsed==2.5,"Peer uses authoritative destination and channel progress")
	g.coop.receive({"t":"state","left":199.8,"team":[["other",320,300,null]],"foes":[]})
	check(g.coop.ally_passages.is_empty(),"Cancel removes the peer sign")
	g.coop.active=false
	if "--passage-preview" in OS.get_cmdline_user_args():
		wear(9)
		g.props.assign(scenery)
		g.player=g.SPAWN
		g.hit_labels.clear()
		g.particles.clear()
		g.hurt=0
		g.flinch=0
		g.shield_flash=0
		g.touch_controls=false
		g.pinned_gate=2
		g.camera=g.clamp_camera(g.player)
		g.cast(0,land)
		for frame in 46:
			g.clock+=.05
			g.simulate(.05)
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.notice_time=0
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/far-passage.png")==OK,"Render folded banks, map destination and timer")
	g.free()
	DirAccess.remove_absolute(path)
	print("Far passage: ","passed" if errors==0 else errors)
	quit(int(errors>0))
