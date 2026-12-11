extends SceneTree

var failures:=0
var g
var foe:Dictionary
const P:=Vector2(740,620)

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,message:String) -> void:
	if not ok:
		failures+=1
		printerr(message)

func plant(rank:int) -> Dictionary:
	g.floods.clear()
	g.walls.clear()
	g.props.clear()
	g.enemies.clear()
	g.player=P
	g.health=20
	g.energy=100
	g.casts[0]=0
	g.slots[0]=g.seal(30)
	g.slots[0].rank=rank
	check(g.cast(0,P),"Rank %d plants in clear soil"%rank)
	return g.floods[0]

func use_fruit(lamp:Dictionary) -> void:
	g.update_interact()
	check(g.interact.get("kind","")=="fruit" and is_same(g.interact.target,lamp),"Reachable ripe fruit gets an interaction")
	g.do_interact()

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://bud-test-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	g.attributes=[0,0,0,0,0]
	foe=g.enemies[0].duplicate(true)
	var lamp:=plant(2)
	g.tick_effects(0.1)
	check(g.health==20,"Walking into a grafted plant never auto-picks it")
	use_fruit(lamp)
	check(g.health==34 and g.fruit_offer(lamp).is_empty(),"Instant early fruit pays once")
	lamp=plant(3)
	g.tick_effects(5)
	check(g.ripe_buds(lamp)==1,"Second fruit does not grow before picking the first")
	use_fruit(lamp)
	g.tick_effects(2.99)
	check(g.fruit_offer(lamp).is_empty(),"New bud starts its clock at the first pick")
	g.tick_effects(.02)
	use_fruit(lamp)
	check(g.health==56,"Two successive harvests")
	lamp=plant(4)
	g.tick_effects(.6)
	check(g.fruit_offer(lamp).is_empty(),"Flowers stay closed without an enemy")
	foe.p=P+Vector2(42,0)
	g.enemies.assign([foe])
	check(not g.fruit_offer(lamp).is_empty(),"Live nearby enemy opens the petals")
	foe.hp=0
	check(g.fruit_offer(lamp).is_empty() and lamp.picked==0,"When danger leaves fruit is kept")
	lamp=plant(5)
	g.tick_effects(2)
	g.player=P+Vector2(86,0)
	var tree:={"p":P+Vector2(75,-9),"kind":0,"r":6,"hp":60,"max_hp":60,"v":0}
	g.props.append(tree)
	g.walls.append({"box":Rect2(P+Vector2(40,-15),Vector2(12,30)),"hp":12,"ttl":INF})
	check(not g.fruit_offer(lamp).is_empty(),"Living root can carry fruit past cover")
	g.props.clear()
	check(g.fruit_offer(lamp).is_empty(),"Destroying the tree cuts off remote harvest")
	lamp=plant(6)
	g.tick_effects(1)
	g.health=34
	check(g.fruit_offer(lamp).is_empty(),"Bruises do not qualify for emergency fruit")
	g.health=30
	use_fruit(lamp)
	check(g.health==100,"Critical patient can consume full medicine")
	lamp=plant(7)
	g.tick_effects(2)
	g.health=96.5
	use_fruit(lamp)
	check(g.health==100 and g.Crop.yield_now(lamp)==56.5,"Only actual missing health comes out of the shared reserve")
	g.health=30
	use_fruit(lamp)
	check(g.health==86.5 and g.Crop.empty(lamp),"Reserve can never pay its initial amount twice")
	lamp=plant(8)
	g.tick_effects(2)
	check(g.fruit_offer(lamp).is_empty(),"Light fruit cannot be picked point-blank")
	g.player=P+Vector2(60,0)
	g.walls.append({"box":Rect2(P+Vector2(25,-10),Vector2(12,20)),"ttl":INF,"hp":24})
	check(g.fruit_offer(lamp).is_empty(),"A wall cuts the beam")
	g.walls.clear()
	use_fruit(lamp)
	check(g.health==78,"Visible ranged fruit is harvestable")
	lamp=plant(9)
	for stage in [[0,8],[4,32],[4,104],[3.9,104]]:
		g.tick_effects(stage[0])
		check(g.Crop.yield_now(lamp)==stage[1] and lamp.picked==0,"Growth curve and full ripeness window")
	g.health=95
	use_fruit(lamp)
	check(g.health==100 and g.Crop.empty(lamp),"A tiny wound still consumes the entire annual fruit")
	lamp=plant(9)
	g.tick_effects(12)
	check(g.floods.is_empty() and g.fruit_offer(lamp).is_empty(),"Exact expiry wins over late harvest")
	if "--fruit-preview" in OS.get_cmdline_user_args():
		lamp=plant(9)
		g.camera=g.clamp_camera(P)
		g.player=P+Vector2(13,0)
		g.health=45
		g.floods.clear()
		for i in 3:
			var display:Dictionary=g.new_bud(P+Vector2((i-2)*46,0),9)
			display.ttl=[12,8,4][i]
			g.floods.append(display)
		g.update_interact()
		g.notice_time=0
		g.hit_labels.clear()
		g.gesture=0
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/annual-fruit.png")==OK,"Capture all three ripeness stages")
	g.free()
	DirAccess.remove_absolute(path)
	print("Budding fruit checks: ","passed" if failures==0 else failures)
	quit(int(failures>0))
