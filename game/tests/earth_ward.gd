extends SceneTree

const P:=Vector2(600,600)
var g
var errors:=0
var path:="user://earth-ward-%d.cfg"%OS.get_process_id()
func _initialize()->void:call_deferred("run")
func check(ok:bool,msg:String)->bool:
	if not ok:
		errors+=1;printerr("FAIL: ",msg)
	return ok
func start(rank:int)->void:
	var seal:Dictionary=g.seal(26);seal.rank=rank
	var gear:Array[Dictionary]=[seal,g.seal(1),g.seal(2)]
	g.start_round(gear,{},{});g.props.clear();g.walls.clear();g.floods.clear()
	g.player=P;g.camera=g.clamp_camera(P);g.energy=g.max_energy();g.notice_time=0
func forms()->void:
	for r in range(2,10):
		start(r);g.player=P-Vector2(24,0)
		check(g.cast(0,P),"Cast a grounded stone seal")
		var w:Dictionary=g.floods[0]
		var rule=g.Catalog.Program.Earth
		var spec:Dictionary=g.Catalog.describe(g.slots[0])
		check(w.earth_rank==r and spec.program.signature=="" and spec.program.shape=="" and g.floods.size()==1 and g.shots.is_empty(),"No extra hits, blades, or hidden secondary shields")
		match r:
			2:check(rule.accepts(w,P,P+Vector2(70,5),14,2) and not rule.accepts(w,P,P-Vector2(70,0),14,2),"Only incoming damage from the chosen face")
			3:check(not rule.accepts(w,P,P+Vector2(36,0),14,2) and rule.accepts(w,P,P+Vector2(37,0),14,2),"Source outside, recipient inside")
			4:check(rule.covers(w,P+Vector2(14,0)) and not rule.covers(w,P+Vector2(15,0)),"Concentrated core")
			5:check(not rule.covers(w,P) and rule.covers(w,P+Vector2(22,0)) and rule.covers(w,P+Vector2(44,0)),"Hollow courtyard protects the band, never the center")
			6:check(not rule.accepts(w,P,P,23.99,2) and rule.accepts(w,P,P,24,2),"Actual incoming hit decides whether to spend")
			7:check(rule.accepts(w,P+Vector2(40,0),P-Vector2(40,0),14,2) and not rule.accepts(w,P+Vector2(40,0),P+Vector2(80,0),14,2),"Core must lie between the two parties, not merely on the infinite line")
			8:
				g.player=P;var hp:float=g.health
				g.hit_player(14,P+Vector2.RIGHT,"前锋",7)
				g.hit_player(18,P+Vector2.RIGHT,"后卫",6)
				check(w.foe==7 and w.reserve==110 and g.health==hp-18,"First real attacker claims the whole reserve")
			9:
				g.player=P;g.hit_player(28,P+Vector2.LEFT);g.tick_effects(1.2)
				var ttl:float=w.ttl;var mana:float=g.energy;var cd:float=g.casts[0]
				g.player=P+Vector2(88,0)
				check(not g.cast(0,P+Vector2(0,86)) and g.thumb_target(g.aim_origin)==g.player,"Empty point never takes the ward; touch tap calls it home")
				check(g.request_cast(0,g.player) and w.p==g.player and w.reserve==84 and w.ttl==ttl and g.casts[0]==cd and g.energy==mana,"Moving the same ward preserves HP, duration, cooldown, and mana")
				g.blood_shield=12;g.hit_player(101)
				check(g.floods.is_empty() and g.blood_shield==0 and g.recent_hits[0].stone==84 and g.recent_hits[0].lost==5,"Reserve depletes before the blood shield, only overflow wounds")
func duel(move:bool,capture:bool)->void:
	start(9)
	var from:=P-Vector2(85,0);g.player=from
	var lord:Dictionary=g.enemies.back();lord.p=P+Vector2(54,0);lord.home=lord.p;lord.slam_cd=0;g.enemies.assign([lord])
	check(g.cast(0,from),"Place the real ward at the old position");g.hit_player(26,from,"先前的攻击",999)
	var w:Dictionary=g.floods[0];g.player=P
	var hp:float=g.health
	for i in 108:
		if i==14:
			check(lord.charge>0,"Boss has already committed")
			if move:check(g.request_cast(0,P) and w.reserve==86,"Catch the telegraphed attack with the original, partly spent stone")
		g.clock+=1./60;g.simulate(1./60)
		if capture and i%3==0:
			g.logistics.hide();g.art.show();g.hud.show();g.art.queue_redraw();g.hud.queue_redraw()
			await process_frame;await RenderingServer.frame_post_draw
			var img:=root.get_texture().get_image();img.resize(960,540,Image.INTERPOLATE_NEAREST)
			check(img.save_png("res://build/earth-frames/%s-%02d.png"%["moved" if move else "left",i/3])==OK,"Capture battle")
	print("Boss / moved=",move," lost=",hp-g.health," reserve=",w.reserve)
	check(g.health==hp-(0 if move else 30) and w.reserve==(56 if move else 86),"Moving the ward intercepts the same committed 30-point slam; no damage or teleport to the boss")
func run()->void:
	g=load("res://main.tscn").instantiate();g.profile_path=path;root.add_child(g);await process_frame
	g.set_process(false);g.chosen_map=0;g.deploy();forms()
	var capture:="--earth-preview" in OS.get_cmdline_user_args()
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/earth-frames"))
	await duel(false,capture);await duel(true,capture)
	for s in g.find_children("*","AudioStreamPlayer",true,false):s.stop()
	await create_timer(.2).timeout;g.free();DirAccess.remove_absolute(path)
	print("Earth ward: ","passed" if not errors else errors);quit(int(errors>0))
