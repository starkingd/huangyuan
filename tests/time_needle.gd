extends SceneTree

const Needle=preload("res://time_needle.gd")
const P:=Vector2(620,620)
var failures:=0
var g
var model:Dictionary

func _initialize() -> void:call_deferred("run")

func check(ok:bool,why:String) -> void:
	if not ok:
		failures+=1
		printerr(why)

func wind(id:int,offset:int,left:float) -> Dictionary:
	var e:=model.duplicate(true)
	e.id=id
	e.kind=0
	e.boss=false
	e.p=P+Vector2(offset,0)
	e.home=e.p
	e.attack=2.0
	g.start_swing(e)
	e.swing.left=left
	g.enemies.append(e)
	return e

func equip(rank:int) -> void:
	g.enemies.clear()
	g.floods.clear()
	g.arcs.clear()
	g.player=P
	g.energy=100
	g.casts[0]=0
	g.slots[0]=g.seal(38)
	g.slots[0].rank=rank

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://needle-test-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	model=g.enemies[0].duplicate(true)
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		equip(rank)
		var spec:Dictionary=g.Catalog.describe(g.slots[0])
		check(spec.program.needle==rank and spec.program.shape=="" and spec.program.signature=="","No leftover field/pulses")
		var text:String=spec.name+spec.hint+"".join(g.Details.lines(g.slots[0],0))
		for j in text.length():check(font.has_char(text.unicode_at(j)),"Missing glyph "+text[j])
	equip(1)
	check(g.cast(0,P) and g.floods[0].hold_attack,"The original preventive field still works")
	equip(2)
	var e:=wind(0,20,0.399)
	check(Needle.select(g,e.p,2).is_empty(),"Too late for the opening")
	e.swing.left=0.4
	check(g.cast(0,e.p) and not e.has("swing") and g.floods.is_empty(),"Opening beat interrupts, without a silence field")
	equip(3)
	e=wind(0,12,0.221)
	check(Needle.select(g,e.p,3).is_empty(),"Too early for the tail")
	e.swing.left=0.22
	check(g.cast(0,e.p) and not e.has("swing"),"Tail includes its boundary")
	equip(4)
	e=wind(0,71,0.25)
	check(Needle.select(g,e.p,4).is_empty(),"Not a distant foe")
	e.p.x+=1
	check(g.cast(0,e.p) and not e.has("swing"),"Distant target")
	equip(5)
	e=wind(0,14,0.5)
	var f:=wind(1,28,0.2)
	check(g.cast(0,P+Vector2(145,0)) and not f.has("swing") and e.has("swing"),"Wrist stroke is self-centered and chooses imminent hit")
	equip(6)
	e=wind(0,5,0.18)
	g.health=90
	check(g.cast(0,e.p) and e.swing.left==1.18 and Needle.select(g,e.p,6).is_empty(),"Postpone once, cannot stack")
	g.tick_swing(e,.3)
	check(not e.swing.struck and g.health==90,"It did not hit on its old beat")
	g.tick_swing(e,.9)
	check(e.swing.struck and g.health<90 and Needle.beat(e).is_empty(),"It still hits on the postponed beat; recovery is not a windup")
	equip(7)
	e=wind(0,2,.4)
	f=wind(1,44,.5)
	check(Needle.select(g,e.p,7).is_empty(),"A living neighbor prevents the solo interrupt")
	f.hp=0
	check(g.cast(0,e.p) and not e.has("swing"),"Dead neighbors do not protect a caster")
	equip(8)
	e=wind(0,10,.3)
	f=wind(1,25,.501)
	check(Needle.select(g,P,8).is_empty(),"No matched pair")
	f.swing.left=.5
	var third:=wind(2,44,.33)
	check(g.cast(0,P) and not e.has("swing") and not f.has("swing") and third.has("swing"),"Exactly the nearest aligned pair stops")
	equip(9)
	e=wind(0,25,.4)
	var hp:float=e.hp
	g.borrowed_time[g.slots[0].uid]=3.0
	check(g.cast(0,e.p) and g.casts[0]==3 and is_equal_approx(g.energy,78) and e.hp==hp,"Successful stroke spends mana, leaves time debt, no damage")
	g.casts[0]=0
	g.start_swing(e)
	var before:float=e.attack
	check(g.cast(0,e.p) and g.casts[0]==0 and e.attack==before,"Success adds no cooldown or silence")
	check(g.cast(0,e.p) and g.casts[0]==9 and g.energy==34,"Empty stroke is real: costs mana and nine seconds")
	for fields in [{"prism":{"t":0.01}},{"weave":{"t":0.0}},{"lance":{"wind":0.0}},{"siphon":{"wind":0.0}},{"swing":{"struck":true,"left":-0.1}}]:
		check(Needle.beat(fields).is_empty(),"Committed action is not a preparatory beat")
	for fields in [{"prism":{"t":-.4}},{"weave":{"t":-.4}},{"lance":{"wind":.4}},{"siphon":{"wind":.4}},{"charge":.4},{"rift":{"left":.4}},{"pattern":{"left":.4,"stage":1}}]:
		check(is_equal_approx(Needle.beat(fields).left,.4),"Recognize heterogeneous windup clocks")
	equip(9)
	e=wind(0,35,.1)
	e.erase("swing")
	e.kind=g.DISC_WARDEN
	g.props.clear()
	g.walls.clear()
	e.attack=0
	check(g.tick_throw(e,.8,1,true) and not g.discs.is_empty() and not e.has("throw_disc"),"Disc has actually been released")
	check(g.cast(0,e.p) and g.casts[0]==9 and not g.discs.is_empty(),"Needle cannot remove an airborne disc")
	equip(9)
	e=wind(0,36,.3)
	e.erase("swing")
	e.boss=true
	e.charge=.7
	check(g.cast(0,e.p) and e.charge==0 and g.casts[0]==0,"A charging boss can be interrupted")
	e.species="ferryman"
	e.pattern={"stages":[[],[]],"stage":0,"left":.45,"span":.65}
	check(g.cast(0,e.p) and e.pattern.stage==1 and is_equal_approx(e.pattern.left,1.1),"Only the current stage is skipped; next boss strike keeps its original deadline")
	check(g.cast(0,e.p) and not e.has("pattern"),"The second beat needs its own paid cast")
	if "--needle-preview" in OS.get_cmdline_user_args():
		equip(8)
		e=wind(0,50,.3)
		f=wind(1,88,.42)
		g.selected=0
		g.camera=g.clamp_camera(P)
		g.cast(0,P+Vector2(68,0))
		for arc in g.arcs:arc.ttl=.32
		g.notice_time=0
		g.hit_labels.clear()
		g.hurt=0
		g.flinch=0
		g.discs.clear()
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/time-needle.png")==OK,"Capture the two clock breaks")
	g.free()
	DirAccess.remove_absolute(path)
	print("Time needle checks: ","passed" if failures==0 else failures)
	quit(int(failures>0))
