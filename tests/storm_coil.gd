extends SceneTree

const Coil=preload("res://storm_coil.gd")
var errors:=0
var g
var save_path:="user://coil-test-%d.cfg"%OS.get_process_id()
func _initialize()->void:call_deferred("run")
func check(b:bool,note:String)->void:
	if not b:
		errors+=1
		printerr("FAIL: ",note)

func unit(x,y,hp:=200)->Dictionary:return {"p":Vector2(x,y),"hp":hp}
func calc(rank:int,enemies:Array,manual:=false)->Dictionary:return Coil.plan(enemies,Vector2.ZERO,rank,manual)
func shapes()->void:
	var tip:=unit(12,0);var edge:=unit(24,0);var out:=unit(24.01,0);var dead:=unit(1,1,0)
	check(calc(2,[out,edge,dead,tip]).hits==[tip],"Nearest live foot alone; inclusive trip radius")
	check(calc(3,[edge,out,dead]).hits.is_empty() and calc(3,[edge,out,tip]).hits==[tip,edge],"Two feet required at the same instant")
	var far:=unit(75,0);var off:=unit(50,5.1);var on:=unit(40,5);var side:=unit(1,8)
	check(calc(4,[side,far,off,on]).hits==[far,on],"Conductor line can miss its own trigger; actual width matters")
	var back:=unit(-88,0)
	check(calc(5,[tip,far,back]).hits==[tip,back] and calc(5,[tip,far,side,back]).hits.is_empty(),"The nearest foot sets the orientation, not merely the two farthest")
	check(calc(5,[tip,far]).hits.is_empty() and calc(5,[unit(0,0),back]).hits.is_empty(),"Same side and undefined center bearing cannot close opposing poles")
	var a:=unit(64,-42);var b:=unit(64,42);var deep:=unit(40,0);var seam:=unit(64,12);var beyond:=unit(-10,0)
	var crowd:=[tip,a,b,deep,seam,beyond]
	check(calc(6,crowd).hits.has(seam) and not calc(6,crowd).hits.has(deep),"Border-only rank, not a filled polygon")
	check(calc(7,crowd).hits.has(deep) and not calc(7,crowd).hits.has(seam) and not calc(7,crowd).hits.has(a),"Hollow poles conduct without taking damage")
	check(calc(7,[unit(0,0),a,b]).hits.is_empty(),"Seventh waits if only poles are present")
	check(calc(8,crowd).hits.is_empty() and calc(8,[a,b,deep],true).hits==[a,b,deep],"An eighth-rank trap cannot be sprung by a foot")
	check(calc(9,[a,b,deep,beyond],true).hits==[a,b,deep],"Manual ninth does not need a foot and does not hit outside")
	check(calc(9,[tip,far]).base==32 and calc(9,[tip,far],true).hits.is_empty(),"No emergency payout on manual release")

func equip(rank:int)->Dictionary:
	var item:Dictionary=g.seal(31);item.rank=rank
	g.slots[0]=item;g.selected=0;g.casts=[0.,0.,0.,0.];g.energy=g.max_energy()
	return item
func controls()->void:
	var feet:Array=g.enemies.duplicate()
	var p:Vector2=g.player
	g.enemies.clear();g.floods.clear()
	var item:=equip(8)
	check(g.request_cast(0,p),"Arm physical mine")
	var mine:Dictionary=g.coil_at(item,p+Vector2(18,0))
	check(not mine.is_empty() and g.coil_at(item,p+Vector2(18.01,0)).is_empty(),"Only actual mine selection radius")
	var initial:float=g.energy
	g.casts[0]=.06
	check(not g.request_cast(0,p) and g.queued_cast.is_empty() and g.floods.has(mine) and g.energy==initial,"Failed closure is free, does not buffer or consume")
	g.slots[1]=g.seal(31);g.slots[1].rank=8
	check(g.coil_at(g.slots[1],p).is_empty(),"Identically named second seal is not its owner")
	g.extraction=1;check(not g.request_cast(0,p) and g.floods.has(mine),"Cannot discharge during extraction");g.extraction=0
	g.tick_effects(10)
	check(g.coil_at(item).is_empty(),"Unspent mine expires")
	g.enemies.assign(feet)

func duel(rank:int,photo:bool)->void:
	g.chosen_map=0
	var gear:Array[Dictionary]=[g.seal(31),g.seal(1),g.seal(2)]
	g.start_round(gear,{},{})
	var boss:Dictionary=g.enemies.back()
	var left:Dictionary=g.enemies[0];var right:Dictionary=g.enemies[1]
	var p:=Vector2(600,600)
	g.player=p+Vector2(-42,0);g.camera=g.clamp_camera(p);g.enemies.assign([boss,left,right])
	for pair in [[boss,Vector2(44,0)],[left,Vector2(71,-43)],[right,Vector2(71,43)]]:
		pair[0].p=p+pair[1];pair[0].home=pair[0].p
	g.attributes=[0,0,0,0,0];g.profile.data.manual="";var item:=equip(rank)
	g.floods.clear();g.arcs.clear()
	check(g.cast(0,p),"Plant against the actual native lord")
	g.notice_time=0
	var full:float=boss.hp
	var mine:Dictionary=g.coil_at(item,p)
	var release_mana:=0.0
	for i in 54:
		g.clock+=1./60;g.simulate(1./60)
		if i==7:
			print("Positions at order relative to core: ",boss.p-p," / ",left.p-p," / ",right.p-p,"; mine count ",g.floods.size())
			check(g.enemies.all(func(e):return e.p.distance_to(p)>Coil.TRIP) and boss.hp==full,"No foot present before the order")
			release_mana=g.energy
			var wait:float=g.casts[0]
			var fired:bool=g.request_cast(0,p)
			if rank==9:
				check(fired and not g.floods.has(mine) and g.energy==release_mana and g.casts[0]==wait,"Manual release spends only the original planted mine")
				check(is_equal_approx(full-boss.hp,138.0),"Lord takes one actual 138 damage via a manual flank closure")
				check(not g.request_cast(0,p) and is_equal_approx(full-boss.hp,138.0),"No second release")
				g.cast_feedback.clear()
			else:check(not fired and boss.hp==full,"Rank one cannot manually detonate")
			print("Real lord rank ",rank," after command: ",full," -> ",boss.hp,"; two flanks ",left.hp," / ",right.hp,"; extra mana ",release_mana-g.energy)
		if photo and i%2==0:
			g.logistics.hide();g.art.show();g.hud.show();g.hud.queue_redraw();g.art.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			img.resize(960,540,Image.INTERPOLATE_NEAREST)
			check(img.save_png("res://build/coil-frames/%02d.png"%(i/2))==OK,"Capture")
	check(boss.hp>0,"Lord remained alive for the comparison")

func run()->void:
	g=load("res://main.tscn").instantiate();g.profile_path=save_path;root.add_child(g)
	await process_frame
	g.set_process(false);g.deploy();shapes();controls()
	for rank in range(2,10):
		var s:Dictionary=g.Catalog.describe(equip(rank))
		check(s.program.coil==rank and s.program.shape=="" and s.program.signature=="" and g.Details.lines(g.slots[0],0).size()>1,"No inherited damage program")
	var photo:="--coil-preview" in OS.get_cmdline_user_args()
	if photo:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/coil-frames"))
	await duel(1,false);await duel(9,photo)
	for sound in g.find_children("*","AudioStreamPlayer",true,false):sound.stop()
	await create_timer(.2).timeout
	g.free();DirAccess.remove_absolute(save_path)
	print("Storm coils: ","passed" if errors==0 else errors)
	quit(int(errors>0))
