extends SceneTree

const P:=Vector2(740,620)
var g
var failures:=0

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,message:String) -> void:
	if not ok:
		failures+=1
		printerr(message)

func seal_at(rank:int) -> Dictionary:
	var item:Dictionary=g.seal(19)
	item.rank=rank
	return item

func wear(rank:int) -> void:
	g.afterlight.clear()
	g.player=P
	g.floods.clear()
	g.walls.clear()
	g.props.clear()
	g.enemies.clear()
	g.sealed={}
	g.passive=seal_at(rank)
	g.refresh_traits()
	g.health=90
	g.blood_shield=0
	g.arcs.clear()

func tick(dt:float) -> void:
	g.afterlight.advance(g,dt)

func run() -> void:
	g=load("res://main.tscn").instantiate()
	var path:="user://light-test-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	var scenery:Array=g.props.duplicate()
	g.raid_difficulty=0
	for i in g.slots.size():g.slots[i]={}
	for rank in range(2,10):
		var spec:Dictionary=g.Catalog.describe(seal_at(rank))
		check(spec.program.trigger=="wounded" and spec.program.light==rank and spec.program.shape=="","Only damage events power advanced light")
		var font:Font=load("res://fonts/game-ui.ttf")
		var copy:String=spec.name+spec.hint+"".join(g.Details.lines(seal_at(rank),0))
		for j in copy.length():
			check(font.has_char(copy.unicode_at(j)),"Bundled font covers "+copy[j])
	wear(1)
	check(g.passive_totals.get("renew")==1 and g.afterlight.rank==0,"Original rank one regen")
	wear(2)
	g.hit_player(34)
	tick(1.24)
	check(g.health==56 and g.afterlight.amount==12,"Half damage with cap, delayed")
	tick(.02)
	check(g.health==68 and g.afterlight.amount==0,"Pay capped wound once")
	wear(3)
	g.hit_player(14)
	check(g.afterlight.amount==0,"Unknown origin cannot fund cover")
	g.hit_player(14,P-Vector2(48,0))
	g.player+=Vector2(100,0)
	tick(.1)
	check(g.health==62 and g.afterlight.amount==14,"Distance alone is not cover")
	g.walls.append({"box":Rect2(P-Vector2(26,10),Vector2(12,20)),"hp":24,"ttl":INF})
	tick(.1)
	check(g.health==76,"Cover breaks line to the original attacker")
	wear(4)
	g.hit_player(28)
	var lamp:Dictionary=g.new_bud(P-Vector2(26,0),9)
	g.floods.append(lamp)
	g.walls.append({"box":Rect2(P-Vector2(20,8),Vector2(8,16)),"ttl":INF,"hp":20})
	tick(.1)
	check(g.health==62,"Wall blocks borrowed light")
	g.walls.clear()
	lamp.picked=1
	tick(.1)
	check(g.health==62,"An empty lamp gives no light")
	lamp.picked=0
	tick(.1)
	check(g.health==90 and lamp.picked==0,"Borrowing light does not consume shared fruit")
	g.hit_player(16)
	g.floods.clear()
	g.floods.append({"p":P,"ttl":1,"deployable":"beacon","charges":2})
	tick(.1)
	check(g.health==90 and g.floods[0].charges==2,"Beacon can lend light without attacking")
	wear(5)
	g.hit_player(38)
	g.player+=Vector2(21,0)
	tick(.1)
	check(g.afterlight.amount==0,"Leaving before payout loses a stationary wound")
	g.hit_player(24)
	tick(2)
	check(g.health==52,"Staying two seconds earns the latest wound")
	wear(6)
	g.hit_player(30)
	g.blood_shield=5
	g.hit_player(13)
	check(g.health==52 and g.afterlight.amount==8,"Partial block replaces the stored wound")
	g.blood_shield=11
	g.hit_player(10)
	check(g.health==60 and g.blood_shield==1 and g.afterlight.amount==0,"Full block pays exactly that wound")
	g.blood_shield=0
	g.hit_player(8)
	tick(5)
	g.blood_shield=5
	g.hit_player(5)
	check(g.health==52,"Late block doesn't pay")
	wear(7)
	g.hit_player(30)
	g.player=P+Vector2(71,0)
	tick(1)
	check(g.health==60,"Distance to the wound must reach 72")
	g.player.x+=1
	tick(.05)
	check(g.health==90,"Escaping the circle recovers the wound")
	wear(8)
	g.hit_player(34)
	tick(2)
	g.restore_health(10,"bud")
	g.hit_player(15)
	tick(2)
	check(g.health==51 and g.afterlight.amount==24,"Other treatment subtracts; small hit delays but does not add")
	tick(1)
	check(g.health==75,"Only biggest remaining single wound heals")
	wear(9)
	g.bag.append(seal_at(9))
	g.sealed=seal_at(9)
	g.refresh_traits()
	g.hit_player(20)
	tick(1)
	g.hit_player(30)
	tick(2.5)
	check(g.health==40 and g.afterlight.amount==50 and not g.afterlight.flowing,"Quiet threshold without double credit or early healing")
	tick(.5)
	check(g.health==55 and g.afterlight.amount==35 and g.afterlight.flowing,"Dawn refunds 30 health per second")
	g.blood_shield=5
	g.hit_player(4)
	check(g.afterlight.flowing and g.afterlight.amount==35,"Fully shielding does not interrupt dawn")
	g.hit_player(7)
	check(g.health==49 and g.afterlight.amount==6 and not g.afterlight.flowing,"Even a small real wound extinguishes old light")
	g.restore_health(24,"bud")
	check(g.afterlight.amount==0,"Prior treatment prevents a second payout")
	g.slots[0]=g.seal(35)
	g.energy=g.max_energy()
	check(g.cast(0,P) and g.health<73 and g.afterlight.amount==0,"Paying life for a shield creates no light")
	g.blood_shield=0
	g.hit_player(10)
	g.passive={}
	g.refresh_traits()
	check(g.afterlight.rank==9 and g.afterlight.amount==10,"Sealed passive alone remains active")
	g.sealed={}
	g.refresh_traits()
	check(g.afterlight.rank==0 and g.afterlight.amount==0,"Backpack does not keep the passive or its credit")
	wear(9)
	g.hit_player(12)
	g.hit_player(999)
	tick(5)
	check(g.health==0 and g.afterlight.amount==0,"Light cannot prevent lethal damage or revive")
	for frames in [1,120]:
		wear(9)
		g.hit_player(50)
		for j in frames:tick(3.5/frames)
		check(is_equal_approx(g.health,70) and is_equal_approx(g.afterlight.amount,20),"Identical dawn payout at both frame rates")
	if "--light-preview" in OS.get_cmdline_user_args():
		wear(9)
		g.hit_player(56)
		tick(2.8)
		g.arcs.back().ttl=0.45
		g.flinch=0
		g.hurt=0
		g.recovery_glow=0
		g.shield_flash=0
		g.gesture=0
		g.slots[0]=g.seal(0)
		g.casts[0]=0
		g.props.assign(scenery)
		g.camera=g.clamp_camera(P)
		g.hit_labels.clear()
		g.notice_time=0
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/afterlight.png")==OK,"Rendered dawn and recoverable health")
	g.free()
	DirAccess.remove_absolute(path)
	print("Afterlight checks: ","passed" if failures==0 else failures)
	quit(int(failures>0))
