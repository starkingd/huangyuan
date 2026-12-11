extends SceneTree

const P:=Vector2(700,630)
var g
var errors:=0
var native:Array

func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr(msg)
func wear(rank:int)->void:
	g.slots[0]=g.seal(12)
	g.slots[0].rank=rank
	g.casts[0]=0
	g.energy=g.max_energy()
func owe(e:Dictionary,n:float)->void:g.hit_player(n,e.p,"近战",e.id)
func debt(e:Dictionary)->float:return g.blood_book.account(e.id,g.clock)
func run()->void:
	g=load("res://main.tscn").instantiate()
	var path:="user://blood-contract-check-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.chosen_map=0
	g.deploy()
	native=g.enemies.duplicate(true)
	g.player=P
	g.attributes=[0,0,0,0,0]
	g.profile.data.manual=""
	var props:Array=g.props.duplicate()
	g.props.clear()
	g.enemies.clear()
	var a:Dictionary=native[0].duplicate(true)
	var b:Dictionary=native[1].duplicate(true)
	var c:Dictionary=native[2].duplicate(true)
	for row in [[a,22,180],[b,47,210],[c,40,80]]:
		row[0].p=P+Vector2(row[1],0)
		row[0].max_hp=250
		row[0].hp=float(row[2])
		g.enemies.append(row[0])
	var font:Font=load("res://fonts/game-ui.ttf")
	for r in range(2,10):
		wear(r)
		var s:Dictionary=g.Catalog.describe(g.slots[0])
		check(s.program.shape=="" and s.program.signature=="" and s.program.contract==r,"Contract supplies exactly one targeting/damage rule")
		for ch in s.name+"".join(g.Details.lines(g.slots[0],0)):check(font.has_char(ch.unicode_at(0)),"Missing glyph "+ch)
	var h:float
	for r in [2,3,4,5]:
		wear(r)
		a.hp=180.0;b.hp=210.0;c.hp=80.0
		g.health=20
		check(g.cast(0,a.p),"Valid lower-tier cast")
		if r==2:check(a.hp==156 and b.hp==210 and g.health==32,"Point at a particular foe")
		if r==3:check(a.hp==180 and b.hp==176 and g.health==37,"Pick the richest remaining life, not the cursor-nearest")
		if r==4:check(a.hp==132 and g.health==44,"Only the existing wound funds the capped attack")
		if r==5:check(is_equal_approx(180-a.hp,64.0/3) and is_equal_approx(b.hp-c.hp,130) and is_equal_approx(g.health,52),"One budget really is divided across three bodies")
	wear(4)
	a.hp=250
	check(not g.cast(0,a.p) and g.casts[0]==0,"No wound, no cast")
	wear(9)
	g.health=90
	g.blood_shield=12
	owe(a,12)
	g.hit_player(3)
	check(debt(a)==0,"Neither shield-only hits nor unowned damage mint blood")
	owe(a,10);owe(b,5)
	check(not g.cast(0,c.p) and g.energy==g.max_energy(),"An innocent bystander cannot trigger the other attackers' claims")
	wear(8)
	b.p=a.p+Vector2(85,0)
	check(not g.cast(0,a.p) and debt(a)==10,"Two debtors are too far apart")
	b.p=a.p+Vector2(55,0)
	var first:float=a.hp
	var second:float=b.hp
	check(g.cast(0,a.p) and a.hp==first-25 and b.hp==second-25 and debt(a)==5 and debt(b)==0,"Paired claim leaves the unmatched balance with its actual owner")
	g.blood_book.wounds.clear()
	wear(7);g.clock=100;g.health=90
	owe(a,12);g.clock+=1;owe(a,7);g.clock+=.5
	check(g.cast(0,a.p) and debt(a)==7,"Old 12 mature while new 7 remain unspent")
	g.clock+=5.5
	check(debt(a)==0,"Expiry is exclusive at six seconds")
	wear(6);g.health=100
	owe(a,25);owe(a,25)
	check(g.cast(0,a.p) and debt(a)==10,"Per-cast cap does not erase excess principal")
	g.blood_book.wounds.clear()
	wear(9)
	a.hp=200;b.hp=200;c.hp=200
	owe(a,5)
	c.weave={"ally":a,"armor":25.0,"t":0.5}
	h=g.health
	check(g.cast(0,a.p) and a.hp==200 and g.health==h and c.weave.armor==5 and debt(a)==0,"Armor pays no healing and a settled principal cannot be sued twice")
	c.erase("weave")
	g.blood_book.wounds.clear()
	wear(9)
	g.health=90
	for i in 8:owe(a,1)
	check(g.recent_hits.size()==5 and debt(a)==8,"Full wound ledger is independent of the five-line settlement recap")
	g.coop.active=true
	check(not g.cast(0,a.p) and debt(a)==8 and g.casts[0]==0,"An old room cannot silently spend a new blood skill")
	g.blood_book.wounds.clear()
	g.coop.foes[a.id]=a
	g.coop.receive({"t":"hurt","id":a.id,"amount":5,"ticket":92})
	g.coop.field_pending.test={"serial":6,"paid":0,"slot":0}
	h=g.health
	var receipt:={"t":"contract_result","uid":"test","seq":5,"error":"","spent":[[92,5]],"heal":2.5}
	g.coop.receive(receipt)
	check(g.health==h and debt(a)==5,"Stale receipt cannot settle a newer cast")
	receipt.seq=6
	g.coop.receive(receipt);g.coop.receive(receipt)
	check(g.health==h+2.5 and debt(a)==0,"Only one confirmed payment heals its owner")
	g.coop.active=false
	g.props.assign(props)
	var preview:="--blood-preview" in OS.get_cmdline_user_args()
	if preview:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/blood-frames"))
	var origin:Vector2=native.back().home
	for r in [6,9]:
		var boss:Dictionary=native.back().duplicate(true)
		var mage:Dictionary=native.filter(func(e):return e.kind==2)[0].duplicate(true)
		var quiet:=mage.duplicate(true)
		quiet.id=native.size()+1
		g.player=origin
		boss.p=origin+Vector2(43,-8)
		mage.p=origin+Vector2(-76,10)
		quiet.p=origin+Vector2(35,67)
		for e in [mage,quiet,boss]:e.home=e.p
		boss.slam_cd=0.0;boss.attack=30.0
		mage.attack=1.08;quiet.attack=30.0
		g.enemies.assign([boss,mage,quiet])
		g.health=80;g.hurt=0;g.blood_shield=0
		g.blood_book.wounds.clear();g.recent_hits.clear();g.hit_labels.clear();g.arcs.clear();g.floods.clear()
		g.waypoints.clear()
		wear(r)
		g.slots[1]=g.seal(16)
		g.slots[1].rank=6
		g.casts[1]=0
		g.art.show();g.hud.show();g.logistics.hide()
		g.mix_panel.saved_modes[0]=true
		g.notice_time=0;g.camera=g.clamp_camera(origin)
		var fired:=false
		var crossing:=false
		var landing:Vector2
		var after:=0
		for i in 220:
			g.clock+=1.0/60
			g.simulate(1.0/60)
			if not crossing and debt(boss)>0:
				for angle in [0.0,.25,-.25,.5,-.5]:
					landing=mage.p+boss.p.direction_to(mage.p).rotated(angle)*126
					if g.Catalog.Program.Passage.blocker(g,landing)=="":break
				check(g.cast(1,landing),"Prepare the real sixth-turn passage after the first blow")
				crossing=true
			if not fired and debt(mage)>0 and debt(boss)>0:
				after+=1
				if after==13:
					check(debt(mage)==15 and debt(boss)==30 and debt(quiet)==0,"Native slam and detached ember keep separate, genuine wound owners")
					check(g.player.distance_to(landing)<1 and g.player.distance_to(boss.p)>178 and g.player.distance_to(mage.p)<148,"Ember triggered a real crossing: boss is outside even the 148+30 picking distance")
					h=g.health
					check(g.cast(0,mage.p),"Collect by naming the caster of the ember")
					fired=true
					print("Native fight rank ",r,": before=",h," after=",g.health," boss=",boss.hp," mage=",maxf(0,mage.hp)," bystander=",quiet.hp," boss distance=",g.player.distance_to(boss.p))
					check(mage.hp<=0 and quiet.hp==quiet.max_hp,"Same-species bystander is innocent")
					check((boss.hp==boss.max_hp and g.health==h+17.5) if r==6 else (boss.hp==boss.max_hp-120 and g.health==g.max_health()),"Only the ninth turn settles the boss's remote debt as well")
			if preview and r==9 and i%3==0:
				# Frame both endpoints of the real cross-map payment for the replay.
				g.camera=g.clamp_camera(g.player.lerp(boss.p,.45))
				g.art.queue_redraw();g.hud.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				var img:=root.get_texture().get_image()
				img.resize(960,540,Image.INTERPOLATE_NEAREST)
				check(img.save_png("res://build/blood-frames/%02d.png"%int(i/3))==OK,"Capture the real attack and settlement")
			if fired:
				after+=1
				if after>55:break
		check(fired,"Both actual attacks landed, not a scripted health deduction")
	g.free()
	DirAccess.remove_absolute(path)
	print("Blood contracts: ","passed" if errors==0 else errors)
	quit(int(errors>0))
