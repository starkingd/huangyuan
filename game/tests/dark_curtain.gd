extends SceneTree

const Cloth=preload("res://dark_curtain.gd")
const Night=preload("res://night_walk.gd")
const P:=Vector2(700,620)
var g
var model:Dictionary
var lord:Dictionary
var errors:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->void:
	if not ok:
		errors+=1
		printerr(note)

func wear(rank:int,clean:=true)->Dictionary:
	if clean:
		g.player=P
		g.floods.clear()
		g.walls.clear()
		g.props.clear()
		g.enemies.clear()
		g.guise.clear()
	g.casts[0]=0.0
	g.energy=100
	var s:Dictionary=g.seal(11)
	s.rank=rank
	g.slots[0]=s
	return s

func foe(x:float,y:float,boss:=false)->Dictionary:
	var e:Dictionary=(lord if boss else model).duplicate(true)
	e.merge({"id":g.enemies.size(),"hp":100.0,"max_hp":100.0,"p":P+Vector2(x,y),"home":P+Vector2(x,y),"boss":boss,"attack":0.0,"face":-1},true)
	if not boss:
		e.kind=2
		e.erase("species")
	g.enemies.append(e)
	return e

func tree(x:float,y:float,kind:=0)->Dictionary:
	var v:={"p":P+Vector2(x,y),"kind":kind,"hp":60.0,"max_hp":60.0,"v":1,"r":9}
	g.props.append(v)
	return v

func wall(x:float,y:float)->Dictionary:
	var v:={"box":Rect2(P+Vector2(x-6,y-6),Vector2(12,12)),"hp":24,"max_hp":24,"ttl":INF,"born":0,"color":Color.BURLYWOOD,"metal":false}
	g.walls.append(v)
	return v

func sight(x1:float,y1:float,x2:float,y2:float)->bool:
	return Cloth.blocked(P+Vector2(x1,y1),P+Vector2(x2,y2),Cloth.screens(g))

func run()->void:
	g=load("res://main.tscn").instantiate()
	var path:="user://curtains-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	model=g.enemies[0].duplicate(true)
	lord=g.enemies.filter(func(e):return e.get("boss",false)).front().duplicate(true)
	g.profile.data.manual=""
	var aim:=P+Vector2(50,0)
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		var s:=wear(rank)
		var spec:Dictionary=g.Catalog.describe(s)
		var words:String=spec.name+spec.hint+"".join(g.Details.lines(s,0))
		for i in words.length():check(font.has_char(words.unicode_at(i)),"Offline glyph "+words[i])
		check(spec.program.curtain==rank and spec.program.signature=="" and spec.program.shape=="" and spec.program.weave.is_empty(),"Authored sight effect only")
	wear(1)
	check(g.cast(0,aim) and g.veil_left()==3.0 and Cloth.screens(g).is_empty(),"Root keeps the old close smoke")
	wear(2)
	var e:=foe(100,0)
	check(g.cast(0,aim) and g.veil_left()==0 and not g.sees_player(e,false),"Player can be outside every smoke disk and still be screened")
	g.tick_enemies(.02)
	check(not e.has("lob"),"Occluded foe cannot acquire a new aimed attack")
	check(sight(100,34,0,34) and not sight(100,34.1,0,34.1),"Finite edge includes its post, not the rest of the infinite line")
	check(sight(64,0,36,0) and not sight(63.99,0,36,0),"Under 28 pierces; at exactly 28 the cloth works")
	check(not sight(50,-30,50,30) and not sight(0,0,40,0),"Collinear and same-side rays are unchanged")
	g.tick_effects(3.41)
	g.tick_enemies(.02)
	check(e.has("lob"),"Enemy reacquires at expiry")
	g.casts[0]=0
	g.cast(0,aim)
	g.tick_enemies(g.EMBER_WIND+0.01)
	check(g.floods.any(func(f):return f.get("hostile",false)),"A committed lob still lands after raising a curtain")
	wear(3)
	g.cast(0,aim)
	check(not sight(100,0,0,0) and sight(50,60,50,0),"Alley leaves both ends open")
	wear(4)
	g.cast(0,aim)
	check(sight(100,0,0,0) and not sight(0,0,100,0),"One-way cloth distinguishes the observer side")
	wear(5)
	g.cast(0,aim)
	check(not sight(100,0,0,0) and sight(100,13,0,13),"The open seam admits actual sight")
	wear(6)
	g.cast(0,aim)
	check(sight(60,0,0,0) and not sight(-60,0,0,0),"Carried screen starts ahead of the hero")
	foe(65,55)
	var ghost:=P+Vector2(0,55)
	check(Night.observers(g,ghost,Night.context(g,P,ghost),{"rank":9}).seen==0,"Night-walk prediction carries the personal screen along")
	g.player=ghost
	check(sight(65,55,0,55),"Real carried screen matches that prediction")
	wear(7)
	tree(30,-40)
	var w:=wall(30,40)
	g.cast(0,aim)
	check(sight(100,0,0,0),"Forest and built wall can support one shared cloth")
	g.walls.erase(w)
	wall(30,40)
	check(not sight(100,0,0,0),"Replacing the wall with an identical tile does not restore the old screen")
	wear(8)
	tree(50,0)
	g.cast(0,aim)
	check(sight(95,45,95,-45) and not sight(95,45,5,45),"Initial rotating blade points along the aim direction")
	g.tick_effects(1)
	check(not sight(95,45,95,-45) and sight(95,45,5,45),"After one second the same screen turns ninety degrees")
	wear(9)
	tree(10,0)
	tree(50,0)
	tree(90,0)
	check(not g.cast(0,aim) and g.casts[0]==0 and g.energy==100,"Collinear supports cannot enclose a target")
	g.props.clear()
	var a:=tree(-40,-45)
	var b:=wall(110,-40)
	tree(25,72,1)
	tree(45,0,2)
	aim=P+Vector2(18,-2)
	var outside:=foe(112,22,true)
	var inside:=foe(35,1)
	check(g.cast(0,aim) and g.energy==65 and g.floods.size()==1 and Cloth.screens(g)[0].edges.size()==6,"Real terrain produces one three-sided perceptual field")
	check(not g.sees_player(outside,false) and g.sees_player(inside,false),"Even a boss outside is screened; an enemy inside sees normally")
	check(Night.observers(g,P,Night.context(g,P,P),{"rank":9}).seen==1,"Night-walk sees the internal witness")
	g.enemies.erase(inside)
	check(Night.plan(g,P+Vector2(5,2),9).error=="","A screened living boss can supply a blind route, unlike an empty map")
	if "--curtain-preview" in OS.get_cmdline_user_args():
		g.enemies.append(inside)
		g.camera=g.clamp_camera(P+Vector2(24,0))
		g.mix_panel.saved_modes[0]=true
		g.art.show()
		g.hud.show()
		g.logistics.hide()
		g.notice_time=0
		g.hit_labels.clear()
		g.particles.clear()
		g.arcs.clear()
		g.hurt=0
		g.flinch=0
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/dark-curtain.png")==OK,"Render actual tree, stone and wall supporting the three-sided curtain")
	g.walls.erase(b)
	check(Cloth.screens(g)[0].edges.size()==2 and g.sees_player(outside,false) and sight(-100,0,0,0),"One cut opens two faces, surviving edge still screens")
	g.casts[0]=0
	check(not g.cast(0,aim) and sight(-100,0,0,0),"A failed replacement leaves the surviving cloth in place")
	g.props.erase(a)
	check(Cloth.screens(g)[0].edges.is_empty(),"Last edge loses its support")
	wear(2,false)
	check(g.cast(0,P+Vector2(50,0)) and g.floods.size()==1,"New successful cast replaces own previous advanced cloth")
	g.coop.active=true
	wear(4)
	check(not g.cast(0,aim) and g.energy==100,"Older room never pretends to screen real enemies")
	g.coop.curtain_supported=true
	check(g.cast(0,aim) and g.floods.is_empty(),"No unconfirmed local cloth in co-op")
	var uid:String=g.slots[0].uid
	g.coop.receive({"t":"curtain_result","uid":uid,"seq":g.coop.field_serial-1,"error":"stale"})
	check(g.coop.field_pending.has(uid),"Out-of-order reply ignored")
	g.coop.receive({"t":"curtain_result","uid":uid,"seq":g.coop.field_serial,"error":"支点已变"})
	check(g.energy==100 and g.casts[0]==0,"Room rejection refunds cost and slot")
	g.coop.receive({"t":"state","left":100,"team":[],"foes":[],"curtains":[[4,3.0,"other",750,580,750,660]]})
	check(sight(100,0,0,0) and not sight(0,0,100,0),"Shared snapshot preserves one-way visibility")
	g.coop.receive({"t":"state","left":99.9,"team":[],"foes":[]})
	check(Cloth.screens(g).is_empty(),"Room cleanup removes stale lines")
	g.coop.active=false
	g.free()
	DirAccess.remove_absolute(path)
	print("Dark curtain: ","passed" if errors==0 else errors)
	quit(int(errors>0))
