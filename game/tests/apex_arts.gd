extends SceneTree

var errors:=0
var g
var model:Dictionary
const P:=Vector2(600,600)

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,note:String) -> void:
	if not ok:
		errors+=1
		printerr(note)

func prepare(id:int) -> void:
	g.player=P
	g.camera=g.clamp_camera(P)
	g.enemies.clear()
	g.props.clear()
	g.walls.clear()
	g.floods.clear()
	g.arcs.clear()
	g.recent_hits.clear()
	g.blood_book.wounds.clear()
	g.attributes=[0,0,0,0,0]
	g.profile.data.manual=""
	g.energy=100.0
	g.health=100.0
	g.casts=[0.0,0.0,0.0,0.0]
	g.slots[0]=g.seal(id)
	g.slots[0].rank=9

func foe(offset:Vector2) -> Dictionary:
	var e:=model.duplicate(true)
	e.merge({"p":P+offset,"hp":1000.0,"max_hp":1000.0,"id":g.enemies.size(),"boss":false},true)
	g.enemies.append(e)
	return e

func photo(name:String) -> void:
	if not "--apex-preview" in OS.get_cmdline_user_args():return
	g.logistics.hide()
	g.art.show()
	g.hud.show()
	g.notice_time=0
	g.hud.queue_redraw()
	g.art.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/apex-"+name+".png")==OK,"Capture "+name)

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://apex-test-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	model=g.enemies[0].duplicate(true)
	prepare(7)
	for x in [65,125,198,284]:
		g.props.append({"kind":0,"hp":60,"max_hp":60,"p":P+Vector2(x,0),"r":7,"v":0.3})
	var inside:=foe(Vector2(95,0))
	var far:=foe(Vector2(202,0))
	var out:=foe(Vector2(284,0))
	check(g.cast(0,P) and inside.hp==904 and far.hp==904 and out.hp==1000,"Living roots relay, overlap never doubles, distant tree is excluded")
	await photo("grove")
	g.props.remove_at(1)
	check(g.Catalog.Program.Roots.plan(g,P,Vector2.RIGHT,9).disks.size()==2,"Felling the bridge tree severs both later crowns")

	prepare(5)
	g.walls.append({"box":Rect2(P+Vector2(100,-40),Vector2(12,80)),"hp":24,"max_hp":24,"ttl":INF,"metal":false,"born":0,"color":Color.BURLYWOOD})
	var surfer:=foe(Vector2(50,0))
	g.cast(0,P+Vector2.RIGHT*140)
	for j in 120:g.tick_effects(1.0/60)
	check(surfer.hp==856,"All seven channels share one outbound and one reflected hit")
	g.walls.clear()
	g.casts[0]=0
	g.energy=100
	g.cast(0,P+Vector2.RIGHT*140)
	for j in 120:g.tick_effects(1.0/60)
	check(surfer.hp==820,"Open water has no return strike")

	prepare(31)
	var trigger:=foe(Vector2(10,6))
	var b:=foe(Vector2(68,-34))
	var c:=foe(Vector2(65,50))
	var outside:=foe(Vector2(-1,0))
	g.cast(0,P)
	g.tick_effects(0.01)
	check(b.hp==862 and c.hp==862 and trigger.hp==862 and outside.hp==1000,"Closed circuit hits the two poles and interior, not just anybody in pickup radius")
	await photo("circuit")
	prepare(31)
	var inline:=foe(Vector2(12,0))
	var behind:=foe(Vector2(48,0))
	g.cast(0,P)
	g.tick_effects(0.01)
	check(inline.hp==968 and behind.hp==1000,"Collinear conductors cannot enclose an area")

	prepare(33)
	var marked:=foe(Vector2(52,0))
	g.cast(0,P)
	g.tick_effects(0.01)
	var nearer:=foe(Vector2(20,18))
	var back:=foe(Vector2(160,0))
	var edge:=foe(Vector2(122,8.1))
	for i in 3:g.tick_effects(0.75)
	check(marked.hp==820 and nearer.hp==1000,"Sun keeps its lock even when a nearer off-axis foe arrives")
	check(back.hp==832 and edge.hp==1000,"Rear rank takes 24+48+96 without a lock of its own; stepping beyond width eight avoids every pulse")
	await photo("sun")
	g.walls.append({"box":Rect2(P+Vector2(31,-8),Vector2(12,16)),"ttl":INF,"hp":24})
	g.tick_effects(0.75)
	check(nearer.hp==988 and marked.hp==820,"Occlusion breaks focus even with a new visible target")
	check(back.hp==832,"Cover and a changed bearing do not burn the old rear rank")

	prepare(12)
	var debtor:=foe(Vector2(75,0))
	g.hit_player(20,debtor.p,"近战",debtor.id)
	check(not g.cast(0,P+Vector2.UP*115) and g.energy==100 and g.blood_book.account(debtor.id,g.clock)==20,"A miss does not collect a wound")
	g.cast(0,debtor.p)
	check(debtor.hp==920 and g.health==100 and g.blood_book.account(debtor.id,g.clock)==0,"Only the named debtor owes four times actual loss; the same injury pays once")
	g.blood_shield=50
	g.hit_player(20,debtor.p,"近战",debtor.id)
	check(g.blood_book.account(debtor.id,g.clock)==0,"Shield absorption never funds a blood claim")

	prepare(14)
	g.slots[1]=g.seal(0)
	g.slots[2]=g.seal(3)
	g.casts[1]=8.0
	g.casts[2]=8.0
	check(g.cast(0,P) and g.casts[1]==0 and g.casts[2]==8,"Borrow breaks ties by slot and can borrow a starter seal")
	g.cast(1,P+Vector2.RIGHT*30)
	check(is_equal_approx(g.casts[1],8.65) and g.borrowed_time.is_empty(),"Repayment extends next real cast without waiving its normal cost")
	g.casts=[0.0,0.0,0.0,0.0]
	check(not g.cast(0,P),"No outstanding cooldown: refuse without starting another loan")
	var available:={}
	for id in range(3,g.BLUEPRINTS.size()):
		var s:Dictionary=g.Catalog.describe({"id":id,"rank":9})
		if s.program.signature=="" and s.program.shape=="":available[s.tag]=true
		var font:Font=load("res://fonts/game-ui.ttf")
		for ch in s.name+s.hint:
			var cp:int=ch.unicode_at(0)
			if cp>=0x4e00 and cp<=0x9fff:check(font.has_char(cp),"Missing glyph: "+ch)
	check(available.size()==12,"Every element has a ninth turn not made from generic payload patterns")
	g.free()
	DirAccess.remove_absolute(path)
	print("Apex gameplay checks: ", "passed" if errors==0 else errors)
	quit(int(errors>0))
