extends SceneTree

const P:=Vector2(720,620)
var g
var model:Dictionary
var failed:=0

func _initialize() -> void:call_deferred("run")
func check(ok:bool,why:String) -> void:
	if not ok:
		failed+=1
		printerr(why)

func wear(rank:int) -> void:
	g.player=P
	g.props.clear()
	g.walls.clear()
	g.enemies.clear()
	g.arcs.clear()
	g.swords.planted.clear()
	g.coop.teammates.clear()
	g.profile.data.manual=""
	g.energy=100.0
	g.attributes=[0,0,0,0,0]
	g.casts=[0.0,0.0,0.0,0.0]
	g.slots[0]=g.seal(37)
	g.slots[0].rank=rank

func foe(x:int,y:=0) -> Dictionary:
	var e:=model.duplicate(true)
	e.merge({"id":g.enemies.size(),"p":P+Vector2(x,y),"home":P+Vector2(x,y),"hp":100.0,"max_hp":100.0,"boss":false},true)
	g.enemies.append(e)
	return e
func wall(x:int,y:=0) -> void:
	g.walls.append({"box":Rect2(P+Vector2(x-6,y-6),Vector2(12,12)),"hp":24,"max_hp":24,"ttl":INF,"color":Color.BURLYWOOD,"born":0,"metal":false})
func cast(x:int,y:=0) -> bool:return g.cast(0,P+Vector2(x,y))

func store_frame(file:String) -> void:
	g.art.queue_redraw()
	g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/"+file)==OK,"Capture "+file)

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://space-seats-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	model=g.enemies[0].duplicate(true)
	var font:Font=load("res://fonts/game-ui.ttf")
	for r in range(2,10):
		wear(r)
		var spec:Dictionary=g.Catalog.describe(g.slots[0])
		check(spec.program.seat==r and spec.program.signature=="" and spec.program.shape=="","No inherited attack or extra field")
		var copy:String=spec.name+spec.hint+"".join(g.Details.lines(g.slots[0],0))
		for i in copy.length():check(font.has_char(copy.unicode_at(i)),"Bundled font covers "+copy[i])
		check(not cast(110) and g.energy==100 and g.casts[0]==0,"No target, no cost")
	wear(1)
	var a:=foe(100)
	check(cast(100) and a.p==P+Vector2(132,0),"Root still does the old radial migration")
	wear(2)
	a=foe(66)
	var b:=foe(66,16)
	wall(91)
	check(cast(66) and a.p==P+Vector2(114,0) and b.p==P+Vector2(66,16),"Single named foot crosses a wall and leaves the bystander")
	wear(3)
	a=foe(100)
	check(not cast(100) and g.energy==100,"Aimed at the center cannot silently choose a side")
	check(cast(100,12) and a.p==P+Vector2(100,44),"Side comes from the cursor, not facing sprite")
	wear(4)
	a=foe(62)
	check(not cast(62),"Cannot draw an enemy through the caster")
	a.p.x+=2
	check(cast(64) and a.p==P+Vector2(12,0),"Exactly enough space permits inward relocation")
	wear(5)
	a=foe(55)
	check(not cast(55),"Empty ground cannot serve as a barrier")
	wall(89)
	check(cast(55) and a.p==P+Vector2(103,0),"Uses first free 4-unit sample after the barrier")
	wear(6)
	a=foe(94)
	check(not cast(99),"A pivot too close to target has no leverage")
	check(cast(115,5) and a.p==P+Vector2(136,10),"Mirrors both coordinates about the chosen pivot")
	wear(7)
	a=foe(70)
	a.hp=32
	a.attack=.7
	check(not cast(70),"Enemy at home cannot be returned")
	a.p.x+=60
	check(cast(130) and a.p==a.home and a.hp==32 and a.attack==.7,"Home only restores coordinates, not HP or action timers")
	wear(8)
	a=foe(86,-18)
	b=foe(86,18)
	var c:=foe(94,0)
	check(not cast(86),"Third living body inside spoils the pair")
	c.hp=0
	wall(86,58)
	check(not cast(86) and a.p==a.home and b.p==b.home and g.energy==100,"If one end is blocked neither moves")
	g.walls.clear()
	check(cast(86) and a.p==P+Vector2(86,-58) and b.p==P+Vector2(86,58),"Both surviving enemies split symmetrically")
	wear(9)
	a=foe(130)
	a.boss=true
	a.charge=.7
	check(not cast(130),"A lone boss supplies no second seat")
	b=foe(31)
	c=foe(150)
	wall(76)
	g.coop.teammates.test_mate=b.p
	check(not cast(130) and g.energy==100 and a.p==a.home,"A teammate standing at a seat vetoes the entire cast")
	g.coop.teammates.clear()
	c.p=b.p+Vector2(8,0)
	check(not cast(130) and b.p==b.home,"An overlapping third enemy cannot be silently overwritten")
	c.hp=0
	var near_foot:Vector2=b.p
	var far_foot:Vector2=a.p
	g.swords.sow([[near_foot.x,near_foot.y]],"",1,true)
	g.swords.tick(g,.01)
	var before:float=b.hp
	check(before==91,"Existing sword has already wounded the near occupant")
	check(cast(130) and a.p==near_foot and b.p==far_foot and a.hp==100 and b.hp==before and a.charge==.7,"Atomic swap through cover with no artificial damage or interruption")
	g.swords.tick(g,.01)
	check(a.hp==91 and b.hp==before and g.swords.planted[0].p==near_foot,"Stationary sword hits the new occupant, not the departed one")
	g.energy=55
	g.casts[0]=14
	var uid:String=g.slots[0].uid
	g.borrowed_time[uid]=4.0
	g.coop.seat_request(0,g.slots[0],a.p,[{"unit":a},{"unit":b}],34)
	var receipt:int=g.coop.field_serial
	g.borrowed_time.erase(uid)
	g.coop.receive({"t":"seats_result","uid":uid,"seq":receipt-1,"error":"原目标已离开"})
	check(g.coop.field_pending.has(uid) and g.energy==55,"An unrelated late receipt does not refund a new cast")
	g.coop.receive({"t":"seats_result","uid":uid,"seq":receipt,"error":"原目标已离开"})
	check(g.energy==89 and g.casts[0]==0 and g.borrowed_time.get(uid,0)==4 and g.coop.field_pending.is_empty(),"Room denial refunds mana and retains borrowed cooldown for the next actual cast")
	if "--seat-preview" in OS.get_cmdline_user_args():
		wear(9)
		b=foe(30,4)
		a=foe(127,-13)
		a.boss=true
		a.charge=0
		a.slam_cd=1.5
		g.camera=g.clamp_camera(P+Vector2(39,0))
		for k in 4:wall(76,-18+k*12)
		g.swords.sow([[b.p.x,b.p.y],[b.p.x-5,b.p.y+8],[b.p.x+6,b.p.y-4]],"",1,true)
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.mix_panel.saved_modes[0]=true
		g.selected=0
		g.notice_time=0
		g.hit_labels.clear()
		g.queued_cast={"slot":0,"item":g.slots[0],"target":a.p,"until":g.clock+.15}
		await store_frame("space-seats-aim.png")
		g.queued_cast.clear()
		check(g.cast(0,a.p),"Cast the previewed exchange")
		g.swords.tick(g,.05)
		await store_frame("space-seats-hit.png")
	g.free()
	DirAccess.remove_absolute(path)
	print("Space seating: ","passed" if failed==0 else failed)
	quit(int(failed>0))
