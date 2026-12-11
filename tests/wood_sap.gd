extends SceneTree

const P:=Vector2(700,620)
var g
var errors:=0
var paths:Array[String]=[]

func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->void:
	if not ok:
		errors+=1
		printerr(note)

func client():
	var w=load("res://main.tscn").instantiate()
	var path:="user://wood-sap-%d-%d.cfg"%[OS.get_process_id(),paths.size()]
	paths.append(path)
	w.profile_path=path
	root.add_child(w)
	w.set_process(false)
	w.deploy()
	w.profile.data.manual=""
	return w

func wear(w,rank:int)->void:
	w.walls.clear()
	w.props.clear()
	w.floods.clear()
	w.motes.clear()
	w.arcs.clear()
	w.player=P
	w.fly_left=0
	w.sap.configure(0)
	w.sealed=w.seal(21)
	w.sealed.rank=rank
	w.passive={}
	w.refresh_traits()
	w.energy=0

func ball(w,p:Vector2,age:=4.0)->Dictionary:
	var b:={"p":p,"born":w.clock-age,"amount":5,"tag":""}
	w.motes.append(b)
	return b

func tree(w,p:Vector2,kind:=0)->Dictionary:
	var b:={"p":p,"kind":kind,"v":0,"r":9,"hp":40,"max_hp":40}
	w.props.append(b)
	return b

func tap(w,dt:=0.5):
	w.tick_motes(dt)

func run()->void:
	g=client()
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(1,10):
		wear(g,rank)
		var text:String=" ".join(g.Details.lines(g.sealed,0))
		var spec:Dictionary=g.Catalog.describe(g.sealed)
		for i in (text+spec.name).length():check(font.has_char((text+spec.name).unicode_at(i)),"Bundled glyph")
		if rank>1:
			check(g.sap.rank==rank and not g.passive_totals.has("regen") and not text.contains("成功施法时") and spec.program.shape=="" and spec.program.signature=="","No legacy cast or innate regeneration at rank "+str(rank))
		else:check(g.sap.rank==0 and g.passive_totals.regen==1,"Original root gives passive regeneration")
	var near_ball:=P+Vector2(66,0)
	wear(g,2)
	ball(g,near_ball)
	tree(g,P+Vector2(0,15))
	tap(g)
	check(g.energy==0,"Rank two needs a tree by the ball")
	tree(g,near_ball+Vector2(0,24))
	tap(g)
	check(g.energy==5,"Remote deposits include exact root boundary")
	wear(g,3)
	ball(g,near_ball)
	tree(g,near_ball+Vector2(0,14))
	tap(g)
	check(g.energy==0,"Tree at ball does not substitute for tree at player")
	tree(g,P+Vector2(0,18))
	tap(g)
	check(g.energy==5,"Rank three draws from open ground while standing by tree")
	wear(g,4)
	ball(g,near_ball)
	ball(g,near_ball+Vector2(19,0))
	tap(g)
	check(g.motes.size()==2,"No pair outside 18")
	g.motes[1].p=near_ball+Vector2(18,0)
	g.energy=g.max_energy()-9
	tap(g)
	check(g.motes.size()==2,"No partial paired purchase")
	g.energy=g.max_energy()-10
	tap(g)
	check(g.motes.is_empty() and g.energy==g.max_energy(),"Pair consumed together")
	wear(g,5)
	ball(g,near_ball)
	tap(g)
	check(g.energy==0,"Clear line cannot draw through stone")
	g.walls.append({"box":Rect2(P+Vector2(30,-6),Vector2(12,12)),"hp":24,"metal":false})
	tap(g)
	check(g.energy==5,"Solid wall is an actual condition for rank five")
	wear(g,6)
	ball(g,near_ball,2.9)
	tap(g)
	check(g.energy==0,"No premature harvest")
	g.clock+=.11
	tap(g)
	check(g.energy==5,"Clock age permits late dew")
	wear(g,7)
	ball(g,near_ball)
	ball(g,near_ball)
	ball(g,near_ball)
	tap(g,2)
	check(g.energy==10 and g.motes.size()==1,"Co-located distinct drops leave one seed, and do not accumulate empty beats")
	g.player=near_ball
	tap(g)
	check(g.energy==15 and g.motes.is_empty(),"Walking onto seed still collects it")
	wear(g,8)
	ball(g,P+Vector2(140,0))
	tree(g,P)
	tree(g,P+Vector2(140,5))
	tap(g)
	check(g.energy==0,"Two separate trees do not satisfy the one-tree form")
	tree(g,P+Vector2(70,12))
	tap(g)
	check(g.energy==5,"A common third tree works even though it is nearest to neither")
	wear(g,9)
	var distant:=P+Vector2(600,72)
	tree(g,P+Vector2(0,-22),1)
	tree(g,distant+Vector2(0,20))
	for i in 6:ball(g,distant+Vector2(i,0))
	tap(g)
	check(g.energy==0 and g.sap.stock==6 and g.sap.sources.size()==1,"Rock is no outlet; stranded player can read true forest stock")
	check(not g.world_pointer_at(Vector2(65,60)) and g.world_pointer_at(Vector2(65,71)),"Resource status row does not send steering into the world")
	var lamp:Dictionary=g.new_bud(P+Vector2(0,-20),1)
	g.floods.append(lamp)
	tap(g)
	check(g.energy==0,"Unripe bud does not connect")
	lamp.ttl-=1.1
	g.energy=g.max_energy()-1
	tap(g)
	check(g.sap.linked and g.motes.size()==6,"Missing one does not waste a whole ball")
	g.energy=0
	tap(g,.49)
	check(g.energy==0,"No saved empty beats")
	tap(g,.01)
	check(g.energy==5 and g.sap.stock==5 and lamp.picked==0,"Exact beat, a real ball taken, no fruit picked")
	lamp.picked=1
	tap(g)
	check(g.energy==5 and not g.sap.linked,"Picking last ripe fruit breaks outlet")
	var outlet:=tree(g,P+Vector2(-12,-12))
	g.fly_left=1
	tap(g)
	check(g.energy==5 and not g.sap.linked,"Airborne player cannot use underground supply")
	g.fly_left=0
	tap(g,2.5)
	check(g.energy==30 and g.sap.sources.is_empty() and g.motes.is_empty(),"Six real balls give thirty and no more")
	ball(g,distant)
	outlet.hp=0
	tap(g)
	check(g.energy==30 and g.sap.stock==1 and not g.sap.linked,"Dead tree cuts supply without deleting ball")
	var other=client()
	for w in [g,other]:
		wear(w,9)
		tree(w,P+Vector2(-12,-12))
		tree(w,distant)
		w.coop.active=true
		var e:Dictionary=w.enemies[0]
		w.coop.foes[42]=e
		w.coop.receive({"t":"kill","id":42,"killer":"peer","mana":3,"p":[distant.x,distant.y]})
		w.coop.receive({"t":"drop","entry":{"id":11,"p":[distant.x,distant.y],"shard":"金"}})
	tap(g,1.5)
	check(g.energy==15 and g.motes.size()==1 and g.motes[0].tag=="金" and other.energy==0 and other.motes.size()==4,"Shared kill, private bank; shards never enter roots")
	tap(other,.5)
	check(other.energy==5 and other.sap.stock==2 and g.energy==15,"Second client draws independently from its own identical drop")
	other.coop.active=false
	other.free()
	g.coop.active=false
	if "--sap-preview" in OS.get_cmdline_user_args():
		wear(g,9)
		g.enemies.clear()
		g.hit_labels.clear()
		tree(g,P+Vector2(-21,-12))
		var deposit:=P+Vector2(110,-17)
		tree(g,deposit)
		for i in 4:ball(g,deposit+Vector2(-12+i*4,15+i))
		g.energy=30
		tap(g)
		g.arcs.back().ttl=.34
		g.mix_panel.saved_modes[0]=true
		g.camera=g.clamp_camera(P+Vector2(35,0))
		g.art.show()
		g.hud.show()
		g.logistics.hide()
		g.notice_time=0
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/wood-sap.png")==OK,"Saved gameplay image")
	g.free()
	for path in paths:DirAccess.remove_absolute(path)
	print("Wood sap: ","passed" if errors==0 else errors)
	quit(int(errors>0))
