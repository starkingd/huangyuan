extends SceneTree

const P:=Vector2(600,600)
var errors:=0
var g
var path:="user://borrowed-face-%d.cfg"%OS.get_process_id()
func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->void:
	if not ok:
		errors+=1
		printerr("FAIL: ",note)

func start()->void:
	var mask:Dictionary=g.seal(24);mask.rank=9
	var gate:Dictionary=g.seal(4);gate.rank=9
	var gear:Array[Dictionary]=[mask,gate,g.seal(2)]
	g.start_round(gear,{},{})
	g.player=P;g.camera=g.clamp_camera(P);g.props.clear();g.walls.clear();g.floods.clear()
	g.chests[0].p=P+Vector2(0,-48);g.chests[0].open=false
	g.energy=g.max_energy();g.notice_time=0
func tests()->void:
	start()
	var a:Dictionary=g.enemies[0];var b:Dictionary=g.enemies[1];var lord:Dictionary=g.enemies.back()
	a.kind=0;b.kind=1;a.p=P+Vector2(45,0);b.p=P+Vector2(0,60);lord.p=P+Vector2(-62,0)
	a.home=a.p;b.home=b.p;lord.home=lord.p
	g.enemies.assign([a,b,lord])
	var tree:={"p":P+Vector2(60,46),"kind":0,"r":8,"hp":60,"v":2,"prop_id":901}
	var rock:={"p":P+Vector2(-62,46),"kind":1,"r":6,"hp":90,"v":1,"prop_id":902}
	g.props.assign([tree,rock])
	var pos:Dictionary={2:tree.p,3:rock.p,4:g.chests[0].p,5:a.p,6:a.p,7:a.p,8:tree.p,9:g.chests[0].p}
	for r in range(2,10):
		g.guise.clear();g.slots[0].rank=r;g.energy=g.max_energy();g.casts[0]=0
		check(not g.cast(0,P+Vector2(160,160)) and g.energy==g.max_energy() and g.casts[0]==0,"Missing model costs nothing")
		var spec:Dictionary=g.Catalog.describe(g.slots[0])
		check(spec.type=="guise" and spec.program.shape=="" and spec.program.signature=="" and g.cast(0,pos[r]) and g.floods.is_empty(),"Only the actual physical disguise, no generic lure release")
		match r:
			2:
				g.player.x+=12;check(not g.sees_player(a,false),"At the footprint rim")
				g.player.x+=.1;check(g.sees_player(a,false),"Walk out to lose the pose");g.player=P
			3:
				a.p=P+Vector2(40,0);check(not g.sees_player(a,false),"Forty away accepts the stone")
				a.p.x-=.1;check(g.sees_player(a,false),"Close observer reads the stone")
			4:
				check(not g.sees_player(a,false),"Closed original lends credibility")
				g.chests[0].open=true;check(g.sees_player(a,false),"Shared chest opening matters")
				g.chests[0].open=false
			5,6:
				check(g.sees_player(a,false)==(r==6) and g.sees_player(b,false)==(r==5),"Opposite kin rule, not a stronger version of the same buff")
			7:
				a.p=P+Vector2(48,0);check(not g.sees_player(b,false),"Standing with the original deceives other breeds")
				a.p.x+=.1;check(g.sees_player(b,false),"Not any neighboring monster can serve as the original")
				a.p=P+Vector2(40,0);a.hp=0;check(g.sees_player(b,false),"A defeated original cannot vouch for the copy");a.hp=42
			8,9:
				check(g.sees_player(lord,false) and g.sees_player(a,false)==(r==8),"Independent witnesses; ordinary monsters always buy rank nine")
				var fresh:Dictionary=lord.duplicate();fresh.id=90001
				check(not g.sees_player(fresh,false),"Arriving later cannot retroactively witness the cast")
	g.guise.clear();g.props.clear();g.enemies.assign([lord])
	g.floods.append({"p":P,"ttl":2.0,"veil":true,"r":40.0,"slow":1.0})
	check(g.Catalog.Program.Face.witnesses(g,9).is_empty(),"Existing veil shortens witnessing reach")
	g.floods.clear()
	g.clock+=20;check(not g.Catalog.Program.Face.fools(g,{},lord),"End of disguise gives no cover")

func photo(hidden:bool,n:int)->void:
	g.logistics.hide();g.art.show();g.hud.show();g.art.queue_redraw();g.hud.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	img.resize(960,540,Image.INTERPOLATE_NEAREST)
	check(img.save_png("res://build/mask-frames/%s-%02d.png"%["hidden" if hidden else "seen",n])==OK,"Capture actual play")

func duel(hidden:bool,committed:bool,capture:bool)->void:
	start()
	var lord:Dictionary=g.enemies.back();lord.p=P+Vector2(57,0);lord.home=lord.p;lord.slam_cd=0;g.enemies.assign([lord])
	var doorway:=P+Vector2(36,24)
	if committed:
		g.clock+=1./60;g.simulate(1./60)
		check(lord.charge>0,"Boss starts a real slam before the mask")
	if capture:await photo(hidden,0)
	if hidden:check(g.cast(1,doorway),"Raise an actual earth gate before changing")
	else:check(g.cast(0,g.chests[0].p),"Borrow the real chest in open sight")
	if capture:await photo(hidden,1)
	if hidden:check(g.cast(0,g.chests[0].p),"Borrow the real chest behind cover")
	else:check(g.cast(1,doorway),"Raise the identical gate after changing")
	check(g.guise.aspect=="chest","Disguise is the actual chest")
	check(g.guise.seen.has(lord.id)!=hidden,"Only a line between observer and caster counts")
	var before:float=g.health
	var wound:float=0
	for i in 132:
		if i==27:
			check(g.cast(1,P+Vector2(36,0)) and g.unobstructed(lord.p,g.player,145),"Shift the original door so both fields are open")
		if i>=27 or committed:
			g.clock+=1./60;g.simulate(1./60)
			wound=maxf(wound,before-g.health)
		if capture and i%4==0:
			await photo(hidden,2+floori(i/4.0))
	check(wound==(0.0 if hidden and not committed else 30.0),"Unseen passes; eyewitness remembers; already-winding slam still hits")
	print("Real lord / hidden=",hidden,", pending slam=",committed,", lost=",wound,", guise=",not g.guise.is_empty())

func run()->void:
	g=load("res://main.tscn").instantiate();g.profile_path=path;root.add_child(g)
	await process_frame
	g.set_process(false);g.chosen_map=0;g.deploy();tests()
	var capture:="--face-preview" in OS.get_cmdline_user_args()
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/mask-frames"))
	await duel(false,false,capture);await duel(true,false,capture);await duel(true,true,false)
	for sound in g.find_children("*","AudioStreamPlayer",true,false):sound.stop()
	await create_timer(.2).timeout;g.free();DirAccess.remove_absolute(path)
	print("Borrowed faces: ","passed" if not errors else errors);quit(int(errors>0))
