extends SceneTree

const P:=Vector2(730,620)
var g
var problems:=0

func _initialize() -> void:call_deferred("run")

func check(ok:bool,why:String) -> void:
	if not ok:
		problems+=1
		printerr(why)

func imprint(rank:int) -> Dictionary:
	var item:Dictionary=g.seal(18)
	item.rank=rank
	return item

func wear(rank:int) -> void:
	g.sealed={}
	g.passive=imprint(rank)
	g.refresh_traits()
	g.player=P
	g.fly_left=0
	g.blood_shield=0
	g.walls.clear()
	g.floods.clear()
	g.waypoints.clear()
	g.mountain.face(Vector2.RIGHT)
	g.mountain.uproot()
	g.health=90
	g.hurt=0
	g.arcs.clear()
	g.hit_labels.clear()

func strike(value:float,angle:=0.0) -> Dictionary:
	g.health=90
	g.hit_player(value,g.player+Vector2.RIGHT.rotated(deg_to_rad(angle))*30)
	return g.recent_hits[0]

func wall(offset:Vector2) -> Dictionary:
	var plate:={"box":Rect2(g.player+offset-Vector2(6,6),Vector2(12,12)),"hp":24,"ttl":INF,"color":Color("#dbbb86")}
	g.walls.append(plate)
	return plate

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://mountain-test-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	var scenery:Array=g.props.duplicate()
	var foe:Dictionary=g.enemies[0].duplicate(true)
	g.props.clear()
	g.enemies.clear()
	g.raid_difficulty=0
	for i in g.slots.size():g.slots[i]={}
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		wear(rank)
		var spec:Dictionary=g.Catalog.describe(g.passive)
		check(spec.program.trigger=="incoming_hit" and spec.program.signature=="" and spec.program.shape=="","No attached on-cast fields")
		var copy:String=spec.name+spec.hint+"".join(g.Details.lines(g.passive,0))+g.mountain.status(g)
		for i in copy.length():check(font.has_char(copy.unicode_at(i)),"Bundled font covers "+copy[i])
	wear(1)
	check(strike(40,180).guard==6 and g.mountain.rank==0,"First rank keeps ordinary all-angle mitigation")
	wear(2)
	check(strike(3).lost==0 and strike(10,60).lost==6 and strike(10,61).lost==10,"Flat chip reduction has an inclusive forward cone")
	g.fly_left=1
	check(strike(10).lost==10,"All rocks need the ground")
	wear(3)
	check(strike(20).lost==20,"No backing in open ground")
	var plate:=wall(Vector2(-28,0))
	check(strike(20).lost==10,"A real plate behind the defender counts")
	plate.hp=0
	check(strike(20).lost==20,"Destroyed wall ceases to help immediately")
	g.player=Vector2(12,200)
	check(strike(20).lost==20,"The map boundary is not a prop")
	wear(4)
	g.advance_movement(.64)
	check(strike(26).lost==26,"Not quite braced")
	g.advance_movement(.01)
	check(strike(26,180).lost==26 and strike(26).lost==12 and strike(26).lost==26,"Back hit does not spend the next frontal catch")
	wear(5)
	wall(Vector2(0,-26))
	check(strike(40).lost==40,"One shoulder is not a choke")
	plate=wall(Vector2(0,26))
	check(is_equal_approx(strike(40).lost,12),"Two real sides hold a choke")
	plate.hp=0
	check(strike(40).lost==40,"Destroying just one side opens the choke")
	wear(6)
	check(strike(40,12).lost==40 and is_equal_approx(strike(40,24).lost,14),"First blow establishes a line, subsequent aligned blow is reduced")
	check(strike(40,-20).lost==40,"A different bearing starts a new line")
	g.player+=Vector2(1,0)
	check(strike(40,-20).lost==40,"Even forced displacement forgets the line")
	wear(7)
	g.advance_movement(1)
	check(strike(19).lost==19 and strike(20).lost==8 and strike(20).lost==20,"Light hits do not steal the saved heavy catch")
	wear(8)
	check(strike(25,-30).lost==25 and strike(25,0).lost==25 and strike(25,30).lost==5 and strike(25,30).lost==25,"Alternate shoulders; middle hits do not change the rule")
	wear(9)
	g.advance_movement(1.49)
	check(strike(48).lost==48,"No early cap")
	g.advance_movement(.01)
	check(strike(48,45).lost==6 and strike(12,-45).lost==6 and strike(4).lost==4,"Heavy blows capped individually and small hits still hurt")
	check(strike(48,46).lost==48 and strike(48,180).lost==48,"Sides and back are exposed")
	g.health=90
	g.hit_player(30,g.player)
	check(g.recent_hits[0].lost==30,"An explosion directly underfoot has no blockable bearing")
	g.hit_player(20)
	check(g.recent_hits[0].lost==20,"Unknown direction is not front")
	g.health=90
	for i in 8:g.hit_player(6,P+Vector2(30,0))
	check(g.health==42,"Eight small frontal hits bypass the heavy-hit cap individually")
	g.cast_gesture("fire",Vector2.RIGHT.rotated(deg_to_rad(7)),Color.WHITE,g.player)
	check(g.mountain.held>=1.5,"A tiny correction is not a turn")
	g.cast_gesture("fire",Vector2.RIGHT.rotated(deg_to_rad(12)),Color.WHITE,g.player)
	check(g.mountain.held==0,"Small turns accumulate against the planted direction")
	g.advance_movement(1.5)
	g.cast_gesture("fire",Vector2.UP,Color.WHITE,g.player,false)
	check(strike(48,12).lost==6,"An automatic repeat is not a manual turn")
	g.slots[0]=g.seal(10)
	g.casts[0]=0
	g.energy=g.max_energy()
	check(g.cast(0,g.player) and g.mountain.held>=1.5,"A self-cast at the feet cannot pivot to an arbitrary default heading")
	g.passive=imprint(9)
	g.sealed=imprint(1)
	g.refresh_traits()
	g.blood_shield=3
	check(g.place_stone(g.player,Color.WHITE),"Plant a real shield")
	var stone:Dictionary=g.covering_stone()
	stone.stone_hp=2
	var report:=strike(40,12)
	check(report.guard==34 and report.stone==2 and report.blood==3 and report.lost==1,"Defense ledger: armor first, then field, blood, health")
	g.sealed=imprint(9)
	g.refresh_traits()
	g.passive={}
	g.refresh_traits()
	check(g.mountain.held>=1.5 and strike(40,12).lost==6,"Sealed alone works; duplicate does not multiply the cap")
	g.bag.append(g.sealed.duplicate(true))
	g.sealed={}
	g.refresh_traits()
	check(g.mountain.rank==0 and strike(40).lost==40,"Backpack cannot grant stance")
	wear(2)
	g.sealed=g.seal(19)
	g.sealed.rank=6
	g.refresh_traits()
	strike(14)
	check(g.afterlight.amount==10 and strike(3).lost==0 and g.afterlight.amount==10,"Unloading damage is not a shield and cannot cash a sun wound")
	wear(9)
	g.advance_movement(1.5)
	foe.kind=4
	foe.p=P+Vector2(25,0)
	g.start_swing(foe)
	g.tick_swing(foe,g.BASH.wind+.01)
	check(g.recent_hits[0].lost==6 and g.player.distance_to(P)>20 and g.mountain.held==0 and strike(24).lost==24,"Shield bash is capped but actual knockback uproots the next defense")
	for frames in [1,120]:
		wear(9)
		var end:Vector2=P+Vector2(20,0)
		g.route_to(end)
		var total:float=20/g.movement_speed()+.75
		for j in frames:g.advance_movement(total/frames)
		check(g.player.distance_to(end)<.01 and absf(g.mountain.held-.75)<.002,"Only the remaining stationary fraction counts at either frame rate")
	if "--mountain-preview" in OS.get_cmdline_user_args():
		wear(9)
		g.props.assign(scenery)
		g.slots[0]=g.seal(0)
		g.slots[1]=g.seal(1)
		g.slots[2]=g.seal(2)
		g.mountain.face(Vector2.RIGHT.rotated(-.35))
		g.advance_movement(1.6)
		foe.erase("swing")
		foe.p=P+g.mountain.axis*38
		g.enemies.append(foe)
		g.hit_player(48,foe.p)
		g.arcs.back().ttl=.30
		g.hurt=0
		g.flinch=0
		g.shield_flash=0
		g.recovery_glow=0
		g.gesture=0
		g.camera=g.clamp_camera(P)
		g.notice_time=0
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/mountain-stance.png")==OK,"Draw mountain guard and its bearing")
	g.free()
	DirAccess.remove_absolute(path)
	print("Mountain stance checks: ","passed" if problems==0 else problems)
	quit(int(problems>0))
