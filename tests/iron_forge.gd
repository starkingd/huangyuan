extends SceneTree

const P:=Vector2(600,600)
var g
var errors:=0
var path:="user://iron-forge-%d.cfg"%OS.get_process_id()
func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr(msg)
func seal(id:int,rank:int)->Dictionary:
	var item:Dictionary=g.seal(id)
	item.rank=rank
	return item
func start(rank:int)->void:
	var worn:Array[Dictionary]=[seal(29,rank),seal(29,1),seal(6,9)]
	g.start_round(worn,{},{})
func run()->void:
	g=load("res://main.tscn").instantiate()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.chosen_map=0;g.profile.data.manual=""
	g.deploy()
	var scenery:Array=g.props.duplicate()
	var font:Font=load("res://fonts/game-ui.ttf")
	for r in range(2,10):
		start(r)
		var s:Dictionary=g.Catalog.describe(g.slots[0])
		check(s.program.unforge==r and s.program.signature=="" and s.program.shape=="","Authored single mechanic, no previous repair pulse")
		for c in s.name+"".join(g.Details.lines(g.slots[0],0)):check(font.has_char(c.unicode_at(0)),"Missing glyph "+c)
		g.props.clear();g.enemies.clear();g.player=P+Vector2(-60,36)
		check(g.cast(0,P),"First cast raises exactly five independent plates")
		var cells:Array=g.forge_cells(g.slots[0])
		check(cells.size()==5,"Five plates")
		g.wall_at(P+Vector2.UP*12).hp=8
		g.player=P+Vector2(-26,22)
		var e:={"p":P+Vector2(20,-24),"hp":10}
		g.enemies.append(e)
		var own:=g.slots[0] as Dictionary
		var pos:=P
		if r==9:pos=g.player
		g.energy=0
		var cd:float=g.casts[0]
		check(g.cast(0,pos) and g.casts[0]==cd and g.energy==0,"Drawing actual blades is a free second press")
		var y_want:Array={2:[0],3:[-12,0,12],4:[-12],5:[-24,-12,12,24],6:[12,24],7:[-24],8:[-24,-12,0,12,24],9:[-24,-12,0,12,24]}[r]
		check(g.swords.planted.size()==y_want.size() and g.forge_cells(own).size()==5-y_want.size(),"Wall/sword conservation at rank "+str(r))
		for dy in y_want:
			check(g.swords.planted.any(func(b):return b.p==P+Vector2(0,dy)) and g.wall_at(P+Vector2(0,dy)).is_empty(),"Correct cells physically open")
	start(9)
	g.props.clear();g.enemies.clear();g.player=P+Vector2(-60,36)
	g.coop.active=true
	check(not g.cast(0,P) and g.casts[0]==0,"Old room rejects before spending")
	g.coop.forge_supported=true
	var mana:float=g.energy
	check(g.cast(0,P) and g.walls.is_empty(),"New room decides placement; no cosmetic ghost wall")
	var seq:int=g.coop.field_serial
	var receipt:={"t":"forge_result","uid":g.slots[0].uid,"seq":seq-1,"error":"位置已被占用"}
	g.coop.receive(receipt)
	check(g.casts[0]>0,"A stale refusal cannot clear the current cooldown")
	receipt.seq=seq
	g.coop.receive(receipt);g.coop.receive(receipt)
	check(g.casts[0]==0 and g.energy==mana,"Exactly one refund after placement is refused")
	g.coop.active=false
	for recalled in [false,true]:relay(recalled)
	g.props.assign(scenery)
	var preview:="--forge-preview" in OS.get_cmdline_user_args()
	if preview:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/iron-frames"))
	var early:Dictionary=await native_fight(true,preview)
	var late:Dictionary=await native_fight(false,preview)
	check(early.stored==10 and late.stored==5 and early.mana==late.mana and early.dragon>late.dragon,"Cutting one real joint reduces both stored swords and final dragon size at the same charge and mana")
	for sound in g.find_children("*","AudioStreamPlayer",true,false):sound.stop()
	await create_timer(.25).timeout
	g.free()
	DirAccess.remove_absolute(path)
	print("Iron forge: ","passed" if errors==0 else errors)
	quit(int(errors>0))

func relay(recalled:bool)->void:
	var worn:Array[Dictionary]=[seal(29,9),seal(29,1),seal(32,9)]
	g.start_round(worn,{},{})
	g.player=P+Vector2(-72,0)
	var boss:Dictionary=g.enemies.back()
	boss.p=P+Vector2(65,0);g.enemies.assign([boss])
	var hp:float=boss.hp
	check(g.cast(0,P) and not g.cast(2,boss.p),"A standing iron wall is not a lightning conductor")
	check(g.cast(0,P) and g.cast(2,boss.p) and not g.bolt.nodes[0].has("hp"),"The same material on the ground is a genuine stepping sword")
	g.Catalog.Program.Bolt.advance(g,.04)
	var foot:Vector2=g.player
	if recalled:
		g.coop.active=true
		g.coop.receive({"t":"recall","owner":"ally","from":[500,600],"p":[600,600],"power":1,"points":g.swords.points(),"fresh":4})
		g.coop.active=false
		check(g.swords.dragons["ally"].count==9,"A real remote muster took all five planted blades")
	g.Catalog.Program.Bolt.advance(g,2)
	check(g.bolt.is_empty(),"The dash has resolved")
	if recalled:check(g.player==foot and boss.hp==hp,"Removing the upcoming step mid-stride breaks the route before damage")
	else:check(boss.hp<hp and g.swords.planted.is_empty(),"Lightning reaches the rear enemy and consumes each visited bridge blade")
	print("Forged lightning bridge / recalled=",recalled,": rear loss=",hp-boss.hp," distance travelled=",g.player.distance_to(P+Vector2(-72,0)))

func native_fight(early:bool,preview:bool)->Dictionary:
	start(9)
	var breaker:Dictionary=g.enemies.filter(func(e):return e.kind==g.BREAKER)[0]
	g.enemies.assign([breaker])
	var center:=Vector2.ZERO
	for dx in range(-6,7):
		for dy in range(-6,7):
			var test:Vector2=(breaker.home/12).round()*12+Vector2(dx,dy)*12
			g.player=test+Vector2(54,-32);breaker.p=test+Vector2(-16,56)
			if not g.collision(g.player,7) and not g.collision(breaker.p,7) and g.wall_plan(test,false).error=="" and g.wall_plan(test+Vector2(24,36),false).error=="":
				center=test
				break
		if center!=Vector2.ZERO:break
	check(center!=Vector2.ZERO,"Playable ground in the breaker's actual camp")
	breaker.home=breaker.p;breaker.attack=0
	g.camera=g.clamp_camera(g.player)
	g.art.show();g.hud.show();g.logistics.hide()
	g.touch_controls=false
	g.selected=0;g.mix_panel.saved_modes[0]=true
	check(g.cast(0,center) and g.cast(1,center+Vector2(24,36)) and g.walls.size()==10,"Two legal iron walls form a hooked array with a single joint")
	var own:Array=g.forge_cells(g.slots[0])
	check(g.Catalog.Program.Forge.plan(g,8,own,center).cells.size()==6 and g.Catalog.Program.Forge.plan(g,9,own,center).cells.size()==10,"Eighth follows the straight six; ninth reaches all ten around the bend")
	check(not g.cast(0,center+Vector2(48,36)),"Pointing at the far ordinary wall is not an implicit mass recast")
	var original:Dictionary=g.wall_at(center+Vector2(0,36))
	var prefix:="early" if early else "late"
	var placed:=-1
	var dragon_size:=0
	var mana:=0
	var saw_wind:=false
	g.touch_controls=true;g.mix_panel.saved_phone_modes[0]=true
	g.touch_field_input(g.hud.skill_rect(0).get_center(),true)
	var aim_screen:Vector2=g.project(center)-g.project(g.player)
	g.touch_point=g.aim_origin+aim_screen.normalized()*g.THUMB_RANGE*center.distance_to(g.player)/g.CAST_REACH
	for i in 220:
		g.clock+=1./60;g.simulate(1./60)
		if breaker.has("breach") and is_same(breaker.breach.tile,original):saw_wind=true
		if placed<0 and saw_wind:
			if (early and breaker.has("breach") and breaker.breach.left<.10) or (not early and original.hp<=0):
				check(g.touch_field_input(g.touch_point,false),"Release the real directional touch cast on the near side of the joint")
				placed=g.swords.planted.size()
				check(g.walls.size()==(0 if early else 4),"Broken bridge keeps the far four plates standing")
		if i==65:
			g.touch_controls=false
			g.mix_panel.saved_modes[2]=false
			g.handle_key(KEY_E,false,false,g.screen_point(breaker.p))
			check(g.armed_item==g.slots[2],"Begin holding E for the real charge")
		if i==188:
			mana=floori(g.energy)
			var expected:=g.swords.summon_plan(g.energy,g.swords.planted.size(),1) as Dictionary
			check(g.focus_amount()==1.0 and g.release_focus_key(KEY_E,g.screen_point(breaker.p)) and g.energy==0,"Release E after two actual seconds; full charge spends every mana point")
			if g.swords.dragons.has(""):dragon_size=g.swords.dragons[""].count
			check(dragon_size==expected.count and g.swords.planted.is_empty(),"Exactly the remaining forged steel was mustered")
		if preview and i%4==0:
			g.hud.queue_redraw();g.art.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			img.resize(960,540,Image.INTERPOLATE_NEAREST)
			check(img.save_png("res://build/iron-frames/%s-%02d.png"%[prefix,i/4])==OK,"Save actual forge fight")
	check(saw_wind and placed>=0,"Real siege AI committed to the ordinary first plate")
	var out:={"stored":placed,"mana":mana,"dragon":dragon_size}
	print("Native forge / ",prefix,": ",out)
	return out
