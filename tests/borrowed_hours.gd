extends SceneTree

const Hours=preload("res://borrowed_hours.gd")
var g
var errors:=0
var path:="user://borrowed-hours-%d.cfg"%OS.get_process_id()

func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr(msg)
func seal(id:int,rank:=1)->Dictionary:
	var item:Dictionary=g.seal(id)
	item.rank=rank
	return item
func prepare(rank:int,clocks:Array)->void:
	g.slots[0]=seal(14,rank)
	g.slots[1]=seal(0)
	g.slots[2]=seal(3)
	g.sealed=seal(10)
	g.borrowed_time.clear()
	g.casts=clocks.duplicate()
	g.energy=100
func plan(rank:int,d:Vector2)->Dictionary:return Hours.plan(g,0,rank,g.player+d)

func run()->void:
	g=load("res://main.tscn").instantiate()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.chosen_map=0
	g.deploy()
	g.profile.data.manual=""
	var font:Font=load("res://fonts/game-ui.ttf")
	for r in range(2,10):
		prepare(r,[0,8,5,2])
		var s:Dictionary=g.Catalog.describe(g.slots[0])
		check(s.program.hours==r and s.program.shape=="" and s.program.signature=="" and not "减速" in s.search_text,"One real clock rule; no misleading slow field")
		for c in s.name+"".join(g.Details.lines(g.slots[0],0)):check(font.has_char(c.unicode_at(0)),"Missing glyph "+c)
	prepare(2,[0,8,5,2])
	check(plan(2,Vector2.ZERO).loans=={3:2},"The shortest clock inside the final two seconds")
	g.casts[3]=2.01
	check(not g.cast(0,g.player) and g.energy==100 and g.casts[0]==0,"Missing the window charges nothing")
	check(plan(3,Vector2.ZERO).loans=={1:4.0},"Half only the longest")
	check(plan(4,Vector2.ZERO).loans=={1:3},"Only the gap to the runner-up")
	g.casts[2]=8
	check(not plan(4,Vector2.ZERO).error.is_empty(),"Tied leaders owe no difference")
	prepare(5,[0,8,5,2])
	check(plan(5,Vector2.DOWN*55).loans=={2:3.0},"Screen-down selects E, not the longest")
	check(plan(6,Vector2.LEFT*55).loans=={3:2},"Exactly a third of the selected base cooldown is valid")
	g.casts[3]=2.001
	check(not plan(6,Vector2.LEFT*55).error.is_empty(),"A longer base window must not be mistaken for current recovery rate")
	g.slots[1]=seal(22,3);g.slots[2]=seal(9)
	check(plan(7,Vector2.RIGHT*55).loans=={1:5.0,2:5.0},"A fire/lightning seal can match a single-element lightning seal")
	check(not plan(7,Vector2.LEFT*55).error.is_empty(),"An unrelated seal cannot provide the second clock")
	check(plan(8,Vector2.DOWN*55).loans=={1:8,3:2.001},"Guarded hand is untouched, other two are borrowed fully")
	prepare(9,[0,8,5,2])
	check(plan(9,Vector2.DOWN*55).loans=={1:5.0,2:5.0,3:2.0},"Advance by the selected five seconds; do not mint excess credit")
	check(plan(9,Vector2.ZERO).loans=={1:8.0} and plan(9,Vector2.UP*55).loans.is_empty(),"Center and an invalid explicit hand are different")
	g.aim_origin=Vector2(100,120)
	g.selected=0
	check(g.thumb_target(g.aim_origin)==g.player and Hours.hand(g.project(g.thumb_target(g.aim_origin+Vector2.DOWN*18))-g.project(g.player))==2,"Thumb tap is center; downward drag selects E")
	g.slots[1]=seal(3)
	var original:Dictionary=g.slots[1]
	check(g.cast(0,g.player+Vector2.DOWN*55) and g.casts==[24.0,3.0,0.0,0.0] and g.floods.is_empty(),"Nine advances actual clocks, never spawns a slow zone")
	check(plan(9,Vector2.ZERO).loans.is_empty(),"A second copy cannot lend again against an unpaid clock")
	g.casts[1]=0.0
	g.energy=0.0
	check(not g.cast(1,g.player) and g.borrowed_time[original.uid]==5,"Insufficient mana does not consume debt")
	check(g.move_item(1,2)=="" and g.slots[2].uid==original.uid,"Real bag/skill swap moves the actual indebted instance")
	g.simulate(1.01);g.energy=100
	check(g.cast(2,g.player+Vector2.RIGHT*50) and is_equal_approx(g.casts[2],5.85) and not g.borrowed_time.has(original.uid),"Debt travels with the instance and is paid by the actual spell")
	prepare(9,[0,8,5,2])
	g.slots[1]=seal(14,4);g.slots[2]=seal(19);g.sealed=seal(13,9)
	check(plan(9,Vector2.ZERO).loans.is_empty(),"No borrowing from a time lender, passive or persistent return gate")
	g.slots[1]=seal(13,2);g.slots[2]=seal(30,4)
	g.anchors[1]={"uid":g.slots[1].uid}
	g.coop.field_pending[g.slots[2].uid]={"paid":21,"slot":2}
	check(plan(9,Vector2.ZERO).loans.is_empty(),"Pending acknowledgment and open return are not ordinary clocks")
	g.anchors.clear();g.coop.field_pending.clear()
	# On failed confirmation a real borrowed cast must remain available, including unsequenced abilities.
	g.coop.active=true;g.coop.fruit_supported=true
	g.casts[2]=0;g.borrowed_time[g.slots[2].uid]=5.0;g.energy=80
	check(g.cast(2,g.player) and g.coop.field_pending.get(g.slots[2].uid,{}).get("debt",0)==5,"Remote fruit cast tracks exactly the advance being repaid")
	var rejection:={"t":"bud_result","uid":g.slots[2].uid,"error":"种植处已被占用"}
	g.coop.receive(rejection);g.coop.receive(rejection)
	check(g.energy==80 and g.casts[2]==0 and g.borrowed_time.get(g.slots[2].uid,0)==5,"No duplicate refund and no forgiveness on room refusal")
	g.coop.active=false
	var preview:="--hours-preview" in OS.get_cmdline_user_args()
	var first:Dictionary=await duel(false,false)
	var second:Dictionary=await duel(true,preview)
	check(second.damage>first.damage and is_equal_approx(first.mana-second.mana,15),"The extra firebolt dealt real damage and cost its normal mana")
	for sound in g.find_children("*","AudioStreamPlayer",true,false):sound.stop()
	await create_timer(0.25).timeout
	g.free()
	DirAccess.remove_absolute(path)
	print("Borrowed hours: ","passed" if errors==0 else errors)
	quit(int(errors>0))

func duel(group:bool,preview:bool)->Dictionary:
	var loadout:Array[Dictionary]=[seal(14,9),seal(9),seal(0)]
	g.start_round(loadout,{},{})
	var boss:Dictionary=g.enemies.back()
	g.enemies.assign([boss])
	g.profile.data.manual=""
	g.energy=100
	g.casts=[0.,0.,0.,0.]
	g.player=boss.p+Vector2(-54,0)
	g.camera=g.clamp_camera(g.player)
	g.waypoints.clear()
	var initial:float=boss.hp
	var debt:={}
	var mid:Vector2=g.player+Vector2.RIGHT*70 if group else g.player
	g.art.show();g.hud.show();g.logistics.hide()
	g.mix_panel.saved_modes[0]=true
	for step in 60:
		match step:
			0:check(g.cast(1,boss.p),"First chain")
			4:check(g.cast(2,boss.p),"First bolt")
			10:
				if preview:
					g.selected=0;g.armed_item=g.slots[0]
					g.touch_controls=true;g.touch_aim_drag=true;g.aim_origin=g.hud.skill_rect(0).get_center();g.touch_point=g.aim_origin+Vector2.RIGHT*25
					await photo("dial")
					g.touch_controls=false;g.touch_aim_drag=false;g.armed_item={}
				var hp:float=boss.hp
				check(g.cast(0,mid) and boss.hp==hp,"Time itself inflicts zero damage")
				debt=g.borrowed_time.duplicate()
			13:
				check(g.cast(1,boss.p) and is_equal_approx(g.casts[1],2.8+debt[g.slots[1].uid]),"Chain fires immediately and pays back its own advance")
			17:
				check(g.cast(2,boss.p)==group,"Only group mode makes the second firebolt available before its natural clock")
				if group:check(is_equal_approx(g.casts[2],.65+debt[0]),"The second bolt repays its own shorter advance")
			21:
				if preview:await photo("strike")
		g.clock+=1.0/60;g.simulate(1.0/60)
	var out:={"damage":initial-boss.hp,"mana":g.energy}
	print("Native boss / ","group" if group else "single",": ",out," borrowed ",debt.values())
	return out

func photo(label:String)->void:
	g.art.queue_redraw();g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	img.resize(960,540,Image.INTERPOLATE_NEAREST)
	check(img.save_png("res://build/borrowed-hours-"+label+".png")==OK,"Save gameplay preview")
