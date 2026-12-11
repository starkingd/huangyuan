extends SceneTree

const Roots=preload("res://living_roots.gd")
const P:=Vector2(720,620)
var g
var model:Dictionary
var errors:=0

func _initialize() -> void:call_deferred("run")
func check(ok:bool,note:String) -> void:
	if not ok:
		errors+=1
		printerr(note)

func item(id:int,rank:int) -> Dictionary:
	var s:Dictionary=g.seal(id)
	s.rank=rank
	return s

func tree(x:float,y:=0.,hp:=60.,kind:=0) -> Dictionary:
	var s:={"p":P+Vector2(x,y),"hp":hp,"max_hp":60.0,"kind":kind,"v":0,"r":7}
	g.props.append(s)
	return s

func foe(x:float,y:float) -> Dictionary:
	var e:=model.duplicate(true)
	e.merge({"p":P+Vector2(x,y),"home":P+Vector2(x,y),"hp":500.0,"max_hp":500.0,"id":g.enemies.size(),"boss":false},true)
	g.enemies.append(e)
	return e

func form(rank:int,dir:=Vector2.RIGHT) -> Dictionary:return Roots.plan(g,P,dir,rank)
func hit(f:Dictionary,x:float,y:=0.0) -> bool:return Roots.hits(f,P+Vector2(x,y))
func reset(rank:int) -> void:
	g.slots[0]=item(7,rank)
	g.casts=[0.,0.,0.,0.]
	g.energy=100
	g.player=P

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://living-roots-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	model=g.enemies[0].duplicate(true)
	g.enemies.clear()
	g.floods.clear()
	g.props.clear()
	g.walls.clear()
	g.arcs.clear()
	g.profile.data.manual=""
	g.attributes=[0,0,0,0,0]
	reset(1)
	check(g.cast(0,P) and g.floods.back().roots,"Root still restrains on bare ground")
	g.floods.clear()
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		reset(rank)
		var spec:Dictionary=g.Catalog.describe(g.slots[0])
		var words:String=spec.name+spec.hint+"".join(g.Details.lines(g.slots[0],0))
		for i in words.length():check(font.has_char(words.unicode_at(i)),"Offline glyph "+words[i])
		check(spec.program.grove==rank and spec.program.signature=="" and spec.program.shape=="" and spec.program.weave.is_empty(),"One mechanic per form")
		if rank<9:check(not g.cast(0,P) and g.energy==100 and g.casts[0]==0,"No imaginary tree, no payment")
	tree(65)
	tree(125)
	tree(195)
	tree(50,0,0)
	tree(5,0,90,1)
	var f:=form(2)
	check(hit(f,91) and not hit(f,91.01) and not hit(f,0),"Exact tree disk; stone and dead tree cannot relay")
	f=form(3)
	check(hit(f,30,9) and not hit(f,30,9.01) and hit(f,74),"Capsule includes end caps and has exact width")
	f=form(4)
	check(hit(f,125) and not hit(f,65),"Second tree only")
	f=form(5)
	check(f.error!="","Two first-hop trees required")
	tree(0,68)
	f=form(5)
	check(hit(f,32,34) and not hit(f,0),"Viaduct strikes the chord, not the seed")
	f=form(6)
	check(f.edges.size()==8 and hit(f,160) and not hit(f,0,40) and form(6,Vector2.LEFT).error!="","Directional strand does not branch or turn backwards")
	f=form(7)
	check(hit(f,32) and not hit(f,65) and not hit(f,0),"Middle third emerges, both segment ends are safe in this layout")
	f=form(8)
	check(hit(f,195) and hit(f,0,68) and not hit(f,125),"Only outward tips, not transit nodes")
	g.props.clear()
	tree(40,30)
	tree(40,-30)
	var tied:PackedVector2Array=form(2).disks
	g.props.reverse()
	check(tied==form(2).disks,"Tie resolution independent of scenery insertion order")
	g.props.clear()
	tree(60)
	tree(200)
	tree(221)
	var far:=foe(205,0)
	var twice:=foe(30,0)
	reset(9)
	check(g.cast(0,P) and twice.hp==404 and far.hp==500 and g.floods.is_empty(),"Disconnected crown stays dark; overlapping crowns hit only once")
	g.slots[1]=item(30,3)
	g.energy=100
	check(g.cast(1,P+Vector2(130,0)),"Cast a real regrowing bud between trees")
	var lamp:Dictionary=g.floods.back()
	check(not hit(form(9),205),"Fresh sapling cannot bridge")
	g.tick_effects(1.01)
	f=form(9)
	check(hit(f,205) and f.disks.size()==4,"New ripe bud connects both woods but not a tree beyond 220")
	reset(9)
	check(g.cast(0,P) and far.hp==404 and lamp.picked==0,"Real network applies one hit and leaves the fruit untouched")
	g.health=50
	g.player=lamp.p
	g.harvest_buds(lamp)
	check(lamp.picked==1 and not hit(form(9),205),"Real harvest interrupts the bridge before next cast")
	g.tick_effects(3.01)
	check(hit(form(9),205),"A new ripe fruit restores the bridge")
	g.floods.clear()
	var crown:Dictionary=g.new_bud(P+Vector2(130,0),9)
	g.floods.append(crown)
	crown.ttl=4.01
	check(not hit(form(9),205),"A young nine-turn fruit is edible, not yet a bridge")
	crown.ttl=4.
	check(hit(form(9),205),"Fully mature at exactly eight seconds")
	g.floods.clear()
	g.coop.active=true
	var message:={"t":"bud_state","id":95,"rank":2,"p":[P.x+130,P.y],"ttl":2.9,"picked":0,"used":0}
	g.coop.receive(message)
	check(hit(form(9),205),"Teammate's replicated ripe bud extends the same graph")
	g.coop.receive({"t":"bud_state","id":95,"gone":true})
	check(not hit(form(9),205),"Shared harvest severs next cast")
	g.arcs.clear()
	var fx:={"t":"apex_fx","art":"grove_path","stack":7,"points":[[P.x,P.y],[P.x,P.y],[P.x,P.y],[P.x+60,P.y]]}
	g.coop.receive(fx)
	check(g.arcs.size()==1 and hit(g.arcs[0].grove,30) and not hit(g.arcs[0].grove,60) and far.hp==404,"Ally reconstructs identical damaging segment as visual only")
	g.coop.active=false
	g.props.clear()
	for x in range(10,101,10):tree(x)
	check(form(9).disks.size()==9,"Seed plus at most eight unique relays")
	if "--wood-preview" in OS.get_cmdline_user_args():
		g.props.clear()
		g.enemies.clear()
		g.arcs.clear()
		tree(55,-8)
		tree(193,8)
		tree(174,-50)
		g.floods.append(g.new_bud(P+Vector2(123,9),2))
		foe(188,25)
		foe(48,-25)
		reset(9)
		g.camera=g.clamp_camera(P+Vector2(68,6))
		g.cast(0,P)
		g.arcs.back().ttl=.47
		g.mix_panel.saved_modes[0]=true
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.notice_time=0
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/living-roots.png")==OK,"Capture real grove joined by a fruit")
	g.free()
	DirAccess.remove_absolute(path)
	print("Living roots: ","passed" if errors==0 else errors)
	quit(int(errors>0))
