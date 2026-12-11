extends SceneTree

var g
var errors:=0
var path:="user://life-vigil-%d.cfg"%OS.get_process_id()
var units:Array
func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr(msg)
func seal(id:int,rank:int)->Dictionary:
	var item:Dictionary=g.seal(id)
	item.rank=rank
	return item
func reset(rank:int,hp:float)->void:
	g.vigils.clear();g.blood_book.wounds.clear();g.floods.clear()
	g.recent_hits.clear();g.blood_shield=0;g.energy=g.max_energy()
	g.casts=[0.,0.,0.,0.];g.health=hp
	g.slots[0]=seal(10,rank)
func hurt(n:float,e:Dictionary)->void:g.hit_player(n,e.p,"攻击",e.id)
func lit()->bool:return g.vigils.has("")
func test_forms()->void:
	var a:Dictionary=units[0];var b:Dictionary=units[1]
	a.p=g.player+Vector2(72,0);b.p=g.player+Vector2(23,0)
	g.enemies.assign([a,b])
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(2,10):
		reset(rank,45)
		var s:Dictionary=g.Catalog.describe(g.slots[0])
		check(s.type=="vigil" and s.program.shape=="" and s.program.signature=="" and g.cast(0,g.player),"Authored single light, not the old heal zone")
		check(g.health==45 and g.floods.is_empty(),"Casting does not heal immediately")
		for c in s.name+"".join(g.Details.lines(g.slots[0],0)):check(font.has_char(c.unicode_at(0)),"Missing glyph "+c)
	reset(2,45);g.cast(0,g.player);hurt(13,a);hurt(12,a)
	check(g.health==44 and not lit() and g.blood_book.account(a.id,g.clock)==13,"Only the light hit turns")
	reset(3,45);g.cast(0,g.player);g.blood_shield=14;hurt(8,a);hurt(15,a)
	check(g.health==54 and not lit() and g.blood_shield==0,"Full block preserves the light; a partial block turns exactly its excess")
	reset(4,45);g.cast(0,g.player);g.player.x+=13;hurt(4,a);g.player.x-=1;hurt(11,a);g.player.x-=12
	check(g.health==52 and not lit(),"Leaving the footprint loses protection; the exact rim works on return")
	reset(5,45);g.cast(0,g.player);hurt(10,b);hurt(16,a)
	check(g.health==51 and not lit(),"Distance is measured to the source, not the explosion center")
	reset(6,g.max_health()*.5+5);g.cast(0,g.player);hurt(5,a)
	check(lit() and g.health==g.max_health()*.5,"Exactly half is not below half")
	hurt(2,a);check(not lit() and g.health==g.max_health()*.5+2,"Crossing from half pays the actual hit")
	reset(7,45);g.cast(0,g.player);hurt(5,a);hurt(5,a);hurt(15,b)
	check(g.health==50 and not lit(),"Two strikes from one named enemy cannot satisfy the second-source condition")
	reset(8,45);g.cast(0,g.player);g.clock+=1.59;hurt(5,a);g.clock+=.02;hurt(10,a)
	check(g.health==50 and not lit(),"Only the final four tenths work")
	reset(9,15);g.cast(0,g.player);hurt(5,a);g.blood_shield=10;hurt(10,b);hurt(10,b)
	check(g.health==20 and g.blood_shield==0 and not lit() and g.blood_book.account(b.id,g.clock)==0,"Small hits land, all-shield hit does not spend, exact lethal hit turns")
	check(g.recent_hits[0].light==10 and g.recent_hits[0].lost==0 and not g.recent_hits[0].lethal,"Visible hit recap distinguishes light from life lost")
	reset(9,9);g.cast(0,g.player);g.hit_player(2);hurt(500,a)
	check(g.health==g.max_health() and g.recent_hits[0].light==500,"Healing is capped; an unowned cost is not turned")
	reset(9,15);g.cast(0,g.player);g.clock+=4;hurt(15,a)
	check(g.health==0 and g.recent_hits[0].lethal,"At exact expiry there is no rescue or revival")
	reset(9,15);g.cast(0,g.player);g.casts[0]=0
	var mana:float=g.energy
	check(not g.cast(0,g.player) and g.energy==mana and g.casts[0]==0,"No refreshing or stacking a live mark")

func room_checks()->void:
	reset(9,12)
	var a:Dictionary=units[0]
	g.coop.account="recipient";g.coop.active=true
	check(not g.cast(0,g.player) and g.casts[0]==0,"No spend in an incompatible room")
	g.coop.teammates["ally"]=g.player+Vector2.RIGHT*100
	var pick:Dictionary=g.Catalog.Program.Vigil.plan(g,g.coop.teammates.ally)
	check(pick.who=="ally" and g.Catalog.Program.Vigil.plan(g,g.player+Vector2.LEFT*60).who=="recipient","Ally targeting and empty-ground self-cast are distinct")
	g.walls.append({"box":Rect2(g.player+Vector2(46,-6),Vector2(12,12)),"hp":24})
	check(not g.Catalog.Program.Vigil.plan(g,g.coop.teammates.ally).error.is_empty(),"A wall blocks casting to a teammate; no redirect to self")
	g.walls.clear()
	g.coop.foes[a.id]=a
	g.coop.receive({"t":"vigil_on","owner":"ally","who":"recipient","id":7,"rank":9,"p":[g.player.x,g.player.y]})
	g.coop.receive({"t":"hurt","id":a.id,"amount":4,"ticket":81})
	var hit:={"t":"hurt","id":a.id,"amount":20,"ticket":82,"vigil":{"id":7,"left":.15}}
	g.clock+=4.1
	g.coop.receive(hit);g.coop.receive(hit)
	check(g.health==28 and g.vigils.is_empty() and g.recent_hits.size()==2,"Delayed delivery uses server impact time; duplicate ticket cannot hurt twice")
	g.coop.receive({"t":"vigil_on","owner":"ally","who":"recipient","id":8,"rank":9,"p":[g.player.x,g.player.y]})
	g.coop.receive({"t":"vigil_off","who":"recipient","id":7,"spent":true})
	check(g.vigils.recipient.id==8,"An old notice cannot put out a new light")
	g.coop.teammates.clear();g.coop.foes.clear();g.coop.active=false;g.coop.account=""
	g.vigils.clear()

func run()->void:
	g=load("res://main.tscn").instantiate();g.profile_path=path;root.add_child(g)
	await process_frame
	g.set_process(false);g.chosen_map=0;g.profile.data.manual="";g.deploy()
	units=g.enemies.duplicate(true)
	test_forms();room_checks()
	var preview:="--vigil-preview" in OS.get_cmdline_user_args()
	if preview:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/vigil-frames"))
	for rank in [1,9]:await duel(rank,preview)
	for sound in g.find_children("*","AudioStreamPlayer",true,false):sound.stop()
	await create_timer(.25).timeout
	g.free();DirAccess.remove_absolute(path)
	print("Life vigil: ","passed" if errors==0 else errors)
	quit(int(errors>0))

func duel(rank:int,preview:bool)->void:
	var gear:Array[Dictionary]=[seal(10,rank),seal(35,4),seal(2,1)]
	g.start_round(gear,{},{})
	var boss:Dictionary=g.enemies.back()
	var mage:Dictionary=g.enemies.filter(func(e):return e.kind==2)[0]
	g.player=boss.home
	boss.p=g.player+Vector2(43,-8);boss.home=boss.p;boss.slam_cd=0.0;boss.attack=30.0
	mage.p=g.player+Vector2(-76,10);mage.home=mage.p;mage.attack=1.08
	g.enemies.assign([boss,mage])
	g.health=14;g.camera=g.clamp_camera(g.player)
	check(g.cast(1,g.player) and g.health==9 and g.blood_shield==8,"Real fourth-turn blood stitch leaves 9 life and 8 shield")
	g.art.show();g.hud.show();g.logistics.hide();g.notice_time=0
	var struck:=false
	var armed:=false
	var finished:=false
	var last_steps:=0
	for i in 210:
		if g.state=="play" and not finished:
			g.clock+=1./60
			g.simulate(1./60)
			if not armed and boss.get("charge",0)>.1:
				check(g.cast(0,g.player),"Cast against a real visible slam")
				armed=true
			if not struck and not g.recent_hits.is_empty():
				struck=true
				check(armed and g.recent_hits[0].blood==8 and g.health==(31 if rank==9 else 7),"30-point impact: 8 shield and 22 remaining; rank 9 converts while rank 1 loses it")
				print("Lord / rank ",rank,": after slam ",g.health," converted ",g.recent_hits[0].get("light",0))
			if g.recent_hits.size()>=2:
				finished=true
				print("Mage / rank ",rank,": after ember ",g.health," outcome ",g.state)
				check(g.health==(16 if rank==9 else 0),"The following 15-point ember never gets a second conversion")
		elif g.state=="play":
			g.clock+=1./60;g.tick_effects(1./60)
		if preview and i%3==0 and g.state=="play":
			g.art.queue_redraw();g.hud.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image()
			img.resize(960,540,Image.INTERPOLATE_NEAREST)
			check(img.save_png("res://build/vigil-frames/%d-%02d.png"%[rank,i/3])==OK,"Capture the actual fight")
		if finished:
			last_steps+=1
			if last_steps>=17:break
	check(finished and struck and armed,"Both native attacks resolved")
