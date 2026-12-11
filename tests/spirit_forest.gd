extends SceneTree

const P:=Vector2(672,624)
var g
var errs:=0
var path:="user://woods-%d.cfg"%OS.get_process_id()
func _initialize()->void:call_deferred("run")
func ck(ok:bool,msg:String)->bool:
	if not ok:errs+=1;printerr("FAIL: ",msg)
	return ok
func start(rank:int)->void:
	var tree:Dictionary=g.seal(39);tree.rank=rank
	var march:Dictionary=g.seal(39);march.rank=9
	var gear:Array[Dictionary]=[tree,march,g.seal(0)]
	g.start_round(gear,{},{});g.props.clear();g.walls.clear();g.static_nav.clear();g.nav.clear()
	g.build_navigation();g.forest.reset();g.player=P;g.camera=g.clamp_camera(P);g.energy=g.max_energy();g.notice_time=0
func natural(p:Vector2,id:int,hp:=60)->Dictionary:
	var t:={"kind":0,"p":p,"v":id%3,"r":8.0,"hp":float(hp),"max_hp":60.0,"prop_id":id}
	g.props.append(t);g.update_prop_cells(t);return t
func forms()->void:
	var workshop=g.logistics
	workshop.shard_tag="木"
	var ids:Array=workshop.shard_forms()
	ck(ids.size()==4 and ids.back()==39 and workshop.form_cell(3).end.x<=192,"Fourth wood root stays entirely inside the reforge column")
	var before:Dictionary=g.profile.data.duplicate(true);before.shards["木"]=3
	ck(g.profile.commit(before)==OK and g.profile.forge_shards(39,1)=="" and g.profile.data.vault.back().id==39 and g.profile.data.shards["木"]==0,"Normal warehouse can forge a real rank-one seed from three wood shards")
	for r in range(1,9):
		var recipe:Dictionary=g.Craft.recipe(g.Craft.key_for(39,r))
		ck(recipe.child.id==39 and recipe.child.rank==r+1,"The planted route has a discoverable next step up to the ninth turn")
	g.deploy()
	for r in range(1,9):
		start(r);g.enemies.clear()
		var spot:=P+Vector2(30,0)
		var mana:float=g.energy
		ck(not g.cast(0,P) and g.energy==mana,"Refuse to root a tree inside a player")
		ck(g.cast(0,spot),"Plant the actual seal on clear ground")
		var t:Dictionary=g.forest.planted[0]
		ck(g.props.has(t) and g.collision(spot,5) and g.floods.is_empty(),"Physical obstacle, never an expiring zone")
		g.tick_effects(120);ck(t.hp==t.max_hp,"Survives two minutes without a lifetime")
		match r:
			1:ck(g.forest.aura(g,"mana")==.8,"Rest below the first canopy")
			2:
				g.energy=0;ck(g.forest.aura(g,"mana")==2,"Low-mana well")
				g.energy=g.max_energy();ck(g.forest.aura(g,"mana")==0,"Does not refill high mana")
			3:ck(g.movement_speed()>=1.25*g.ground_speed(g.attributes,g.passive_totals),"Actual grounded speed increases")
			4:
				var base:float=g.attack_power();natural(spot+Vector2(62,0),6)
				ck(is_equal_approx(g.attack_power(),base*1.2),"Natural canopy connects a real attack buff")
			5:
				g.heal_wait=3;ck(g.forest.aura(g,"heal")==0,"Cannot mend during a fresh hit")
				g.heal_wait=.01;ck(g.forest.aura(g,"heal")==2,"Can mend when safe")
			6:
				g.hit_player(20,P+Vector2(84,0));ck(is_equal_approx(g.recent_hits[0].lost,15.2),"Actual damage arriving through trunk loses 24 percent")
			7:
				natural(P-Vector2(36,0),5);ck(g.forest.aura(g,"speed")==1.55,"Two real trees delimit a path")
				g.player.y+=20;ck(g.forest.aura(g,"speed")==0,"Near a tree but off the path does not qualify")
			8:
				ck(g.forest.aura(g,"damage")==0,"King has no gift at full health")
				g.damage_prop(t,1);ck(is_equal_approx(g.forest.aura(g,"damage"),.38),"Actually hurting the tree starts protection")
		g.damage_prop(t,999)
		ck(not g.collision(spot,5) and not g.props.has(t) and not g.forest.planted.has(t),"Real damage clears the tree, its collision and its aura")
func parade(capture:bool)->void:
	start(1)
	ck(g.aim_surface(g.hud.MAP_AREA.get_center(),g.slots[1]) and not g.aim_surface(g.hud.MAP_AREA.get_center(),g.slots[0]),"Self-centered chant can be released while reading the minimap, targeted planting cannot")
	var prey:Dictionary=g.enemies[0];prey.p=P+Vector2(60,6);prey.home=prey.p;prey.hp=500;prey.max_hp=500
	g.enemies.assign([prey])
	var near_tree:=natural(P+Vector2(47,15),1,37)
	var distant:=natural(P+Vector2(-142,-40),2);var far:=natural(P+Vector2(390,-130),3);var outside:=natural(P+Vector2(560,0),4)
	var rock:={"p":P+Vector2(72,63),"kind":1,"v":1,"r":7,"hp":90,"max_hp":90,"prop_id":9};g.props.append(rock)
	ck(g.cast(0,P+Vector2(26,32)),"Add a real permanent player tree to the natural stand")
	var planted:Dictionary=g.forest.planted[0];g.damage_prop(planted,12)
	ck(g.forest.eligible(g,70).size()==2 and g.forest.eligible(g,305).size()==3 and g.forest.eligible(g,540).size()==4,"Tap, half chant, full chant select two, three and four actual trees")
	g.selected=1;g.touch_controls=true
	var button:Vector2=g.hud.skill_rect(1).get_center()
	ck(g.touch_field_input(button,true) and g.tree_chant(g.armed_item),"Real touch input begins the chant")
	for i in 31:
		g.clock=g.aim_started+i*.1
		if capture:await photo(i)
	ck(g.focus_amount()==1 and g.touch_field_input(button,false),"Release the charged touch button")
	ck(g.touch_field_input(button,true) and not g.touch_aim_drag and g.armed_item.is_empty(),"A press during cooldown cannot show an unusable charge circle")
	ck(g.forest.walkers.size()==4 and g.forest.planted.is_empty() and g.props.has(outside) and g.props.has(rock) and not g.props.has(near_tree),"Only the circle's living trees actually leave terrain")
	ck(planted.hp==48 and near_tree.hp==37 and g.forest.aura(g,"mana")==0 and not g.collision(P+Vector2(26,32),4),"Wounds follow both kinds of tree; old ground no longer blocks or buffs")
	var start_hp:float=prey.hp;var from:Vector2=far.p
	for i in 100:
		g.clock+=.05;g.forest.advance(g,.05)
		if capture and i%3==0:await photo(31+i/3)
	ck(far.p.distance_to(from)>220 and g.forest.walkers.has(distant),"Faraway tree walks across the map instead of teleporting")
	ck(prey.hp<start_hp and near_tree.hp<37,"Awake tree damages a real living target and can be struck back")
	g.casts[1]=0;g.energy=g.max_energy()
	ck(not g.cast(1,P,{},1.) and g.energy==g.max_energy(),"The same forest cannot be recruited twice; empty attempt costs nothing")
	print("Forest / touch chant 70→305→540; recruited 4, far marched ",far.p.distance_to(from),", enemy lost ",start_hp-prey.hp)
func real_battle(capture:bool)->void:
	var march:Dictionary=g.seal(39);march.rank=9
	var gear:Array[Dictionary]=[march,g.seal(1),g.seal(2)]
	g.chosen_map=1;g.start_round(gear,{},{})
	var boss:Dictionary=g.enemies.back()
	for j in 16:
		var foot:Vector2=boss.p+Vector2.from_angle(TAU*j/16)*80
		if not g.collision(foot,8):g.player=foot;break
	g.camera=g.clamp_camera(g.player);g.notice_time=0;g.energy=g.max_energy()
	var trees:=int(g.forest.eligible(g,540).size())
	ck(trees>=4 and g.cast(0,g.player,{},1.0),"Full chant recruits a real forest around the second map boss")
	var starting:float=boss.hp;var costs:=PackedInt64Array()
	var alive:=0
	for i in 600:
		if g.state!="play" or g.health<=0:break
		var begin:=Time.get_ticks_usec()
		g.clock+=1./60;g.simulate(1./60);costs.append(Time.get_ticks_usec()-begin)
		if capture and i%8==0:await photo(i/8,"boss")
		alive=g.forest.walkers.size()
	costs.sort()
	print("Natural boss / called ",trees,", alive ",alive,", boss lost ",starting-boss.hp,", frames ",costs.size(),", logic median/p95 us ",costs[costs.size()/2],"/",costs[floori(costs.size()*.95)])
	ck(starting>boss.hp and (alive<trees or g.forest.walkers.any(func(w):return w.hp<w.max_hp)),"A real forest reaches and hurts the live boss; the trees take actual retaliation")
func photo(i:int,prefix:="f")->void:
	g.logistics.hide();g.art.show();g.hud.show();g.art.queue_redraw();g.hud.queue_redraw()
	await process_frame;await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image();img.resize(960,540,Image.INTERPOLATE_NEAREST)
	ck(img.save_png("res://build/forest-frames/%s-%02d.png"%[prefix,i])==OK,"Capture the real minimap and field")
func run()->void:
	g=load("res://main.tscn").instantiate();g.profile_path=path;root.add_child(g);await process_frame
	g.set_process(false);forms()
	var capture:="--forest-preview" in OS.get_cmdline_user_args()
	if capture:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/forest-frames"))
	await parade(capture)
	await real_battle(capture)
	for s in g.find_children("*","AudioStreamPlayer",true,false):s.stop()
	await create_timer(.15).timeout;g.free();DirAccess.remove_absolute(path)
	print("Spirit forest: ","passed" if not errs else errs);quit(int(errs>0))
