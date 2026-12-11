extends SceneTree

var games := []
var errors := 0
var test_id := Crypto.new().generate_random_bytes(4).hex_encode()

func _initialize() -> void:
	call_deferred("run")

func check(ok:bool,msg:String) -> bool:
	if not ok:
		errors+=1
		printerr("FAIL: ",msg)
	return ok

func until(cb:Callable,msg:String,seconds:=12.0) -> bool:
	var start:=Time.get_ticks_msec()
	while not cb.call() and Time.get_ticks_msec()-start<seconds*1000:
		await create_timer(0.04).timeout
	return check(cb.call(),msg)

func run() -> void:
	if not OS.get_environment("ELEMENTAL_COOP_URL").begins_with("http://127.0.0.1:"):
		printerr("Set ELEMENTAL_COOP_URL to a local Wrangler server")
		quit(2)
		return
	for prefix in ["A","B"]:
		var g=load("res://main.tscn").instantiate()
		g.profile_path="user://test-party-"+prefix+test_id+".cfg"
		root.add_child(g)
		games.append(g)
		g.set_process(false)
		g.logistics.chart.open(true)
		g.logistics.chart.click(g.logistics.chart.PARTY.get_center(),MOUSE_BUTTON_LEFT)
		check(g.coop.box.visible and g.profile.data.pending.is_empty(),"Opening online mode must not consume loadout")
		g.coop.user.text=prefix+test_id
		g.coop.auth("register")
	var a=games[0]
	var b=games[1]
	if not await until(func():return a.coop.account!="" and b.coop.account!="","Both users register"):return done()
	var original:Dictionary=a.seal(3)
	var next:Dictionary=a.profile.data.duplicate(true)
	next.vault.append(original)
	next.plan[0]=original.uid
	var fruit:Dictionary=a.seal(30)
	fruit.rank=9
	next.vault.append(fruit)
	next.plan[1]=fruit.uid
	var mountain:Dictionary=a.seal(18)
	mountain.rank=9
	next.vault.append(mountain)
	next.plan[4]=mountain.uid
	var mobile:Dictionary=a.seal(34)
	mobile.rank=8
	var cloak:Dictionary=a.seal(11)
	next.vault.append_array([mobile,cloak])
	next.plan[2]=mobile.uid
	next.plan[3]=cloak.uid
	if "--earth-pair" in OS.get_cmdline_user_args():next.plan[4]=""
	check(a.profile.commit(next)==OK,"Host carries the mountain passive")
	var needle:Dictionary=b.seal(38)
	needle.rank=9
	var ready:Dictionary=b.profile.data.duplicate(true)
	ready.vault.append(needle)
	ready.plan[3]=needle.uid
	var guest_walk:Dictionary=b.seal(34)
	guest_walk.rank=8
	ready.vault.append(guest_walk)
	ready.plan[0]=guest_walk.uid
	var tracker:Dictionary=b.seal(36)
	tracker.rank=9
	ready.vault.append(tracker)
	ready.plan[4]=tracker.uid
	var exchange:Dictionary=b.seal(37)
	exchange.rank=9
	ready.vault.append(exchange)
	ready.plan[1]=exchange.uid
	if "--vigil-pair" in OS.get_cmdline_user_args():
		var light:Dictionary=b.seal(10)
		light.rank=9;ready.vault.append(light);ready.plan[2]=light.uid
	if "--coil-pair" in OS.get_cmdline_user_args():
		var coil:Dictionary=b.seal(31)
		coil.rank=9;ready.vault.append(coil);ready.plan[2]=coil.uid
	if "--face-pair" in OS.get_cmdline_user_args():
		for slot in [2,3]:
			var face:Dictionary=b.seal(24)
			face.rank=9;ready.vault.append(face);ready.plan[slot]=face.uid
	if "--stride-pair" in OS.get_cmdline_user_args():
		var stride:Dictionary=b.seal(8)
		stride.rank=9;ready.vault.append(stride);ready.plan[2]=stride.uid;ready.plan[1]=""
	if "--earth-pair" in OS.get_cmdline_user_args():
		var stone:Dictionary=b.seal(26)
		stone.rank=9;ready.vault.append(stone);ready.plan[2]=stone.uid
	if "--forest-pair" in OS.get_cmdline_user_args():
		var sapling:Dictionary=b.seal(39)
		var march:Dictionary=b.seal(39);march.rank=9
		ready.vault.append_array([sapling,march]);ready.plan[0]=sapling.uid;ready.plan[2]=march.uid
	check(b.profile.commit(ready)==OK,"Guest carries a sealed time needle")
	a.coop.connect_room(true)
	if not await until(func():return a.coop.joined,"Host creates room"):return done()
	b.coop.room.text=a.coop.room_id
	b.coop.connect_room(false)
	if not await until(func():return b.coop.joined and not a.coop.go.disabled,"Two clients ready"):return done()
	a.coop.go.pressed.emit()
	if not await until(func():return a.coop.active and b.coop.active and a.coop.teammates.size()==1,"Both games deploy and show teammate"):return done()
	if "--vigil-pair" in OS.get_cmdline_user_args():
		await shared_vigil(a,b)
		return done()
	if "--coil-pair" in OS.get_cmdline_user_args():
		await shared_coil(a,b)
		return done()
	if "--face-pair" in OS.get_cmdline_user_args():
		await shared_face(a,b)
		return done()
	if "--stride-pair" in OS.get_cmdline_user_args():
		await shared_stride(a,b)
		return done()
	if "--forest-pair" in OS.get_cmdline_user_args():
		await shared_forest(a,b)
		return done()
	if "--earth-pair" in OS.get_cmdline_user_args():
		await shared_earth(a,b)
		return done()
	var spawn:Vector2=a.player
	check(a.cast(3,spawn),"Plant host's ordinary veil")
	if not await until(func():return b.coop.foreign_veils.size()==1 and b.veil_left()>0,"Guest shares the existing veil"):return done()
	check(not b.cast(0,b.player+Vector2(50,0)) and b.casts[0]==0,"Guest cannot carry away someone else's field")
	check(a.cast(2,spawn+Vector2(48,0)),"Host can move it on foot")
	a.advance_movement(.045)
	if not await until(func():return b.coop.foreign_veils.size()==1 and b.coop.foreign_veils[0].p.distance_to(a.player)<0.1 and b.coop.shade_headings.has(a.coop.account),"Guest sees one relocated veil and host's moving shadow"):return done()
	a.cast(2,a.player)
	a.player=spawn
	a.floods.clear()
	a.energy=a.max_energy()
	check(a.cast(1,a.player),"Plant shared annual fruit")
	if not await until(func():return a.floods.any(func(f):return f.has("shared_bud")) and b.floods.any(func(f):return f.has("shared_bud")),"Single shared plant appears on both clients"):return done()
	var first:Dictionary=a.floods.filter(func(f):return f.has("shared_bud"))[0]
	var second:Dictionary=b.floods.filter(func(f):return f.has("shared_bud"))[0]
	check(first.shared_bud==second.shared_bud,"Both clients get the same plant ID")
	a.health=30
	b.health=30
	a.harvest_buds(first)
	b.harvest_buds(second)
	if not await until(func():return a.coop.bud_wait.is_empty() and b.coop.bud_wait.is_empty() and not a.floods.has(first) and not b.floods.has(second),"Exactly one pick removes the plant for both clients"):return done()
	check(a.health+b.health==68 and (a.health==30 or b.health==30),"Exactly one early fruit receipt heals, not both")
	a.player=a.CAMPS[0]
	b.player=a.player
	await create_timer(0.4).timeout
	a.update_interact()
	b.update_interact()
	a.do_interact()
	b.do_interact()
	if not await until(func():return a.chests[0].open and b.chests[0].open and a.drops.size()==1 and b.drops.size()==1,"One shared relic from simultaneous opens"):return done()
	a.swap_ground_item(a.drops[0],0)
	b.swap_ground_item(b.drops[0],0)
	if not await until(func():return a.bag_count()+b.bag_count()==1 and not a.coop.taking and not b.coop.taking,"Only one pickup wins; losing bag unlocked"):return done()
	var e:Dictionary=a.enemies[0]
	b.health=b.max_health()
	a.health=a.max_health()
	b.energy=b.max_energy()
	b.player=e.p
	if not await until(func():return b.coop.needle_supported and b.coop.needle_beat(e.id).get("left",0)>0.17,"Guest sees a fresh authoritative enemy windup"):return done()
	var paid:float=b.energy-b.cast_cost(b.Catalog.describe(b.sealed))
	check(b.cast(3,b.coop.foes[e.id].p),"Guest casts a sealed ninth-rank needle")
	if not await until(func():return b.coop.field_pending.is_empty() and a.arcs.any(func(v):return v.get("needle",0)==9) and b.arcs.any(func(v):return v.get("needle",0)==9),"Both clients see the same confirmed interrupt"):return done()
	check(b.casts[3]==0 and b.energy==paid and not a.coop.warnings.has(e.id) and not b.coop.warnings.has(e.id),"Success removes warning on both ends; only caster pays and may cast again")
	a.player=e.p-Vector2(12,0)
	a.waypoints.clear()
	a.mountain.face(Vector2.RIGHT)
	a.advance_movement(1.5)
	if not await until(func():
		var pose:Array=b.coop.ally_pose.get(a.coop.account,[])
		return pose.size()>4 and pose[4][1]==4,"Guest sees a fully planted stance"):return done()
	if not await until(func():return a.recent_hits.any(func(h):return h.guard>0 and h.lost==6) and b.arcs.any(func(v):return v.has("mountain")),"Real room attack uses its origin; teammate sees the rock absorb it"):return done()
	var full:float=e.hp
	a.damage_enemy(e,15)
	if not await until(func():return e.hp<full and is_equal_approx(b.coop.foes[e.id].hp,e.hp),"Guest receives host's real wound from the room"):return done()
	var prey:Dictionary=b.coop.foes[e.id]
	var clear_lane:=false
	for i in 16:
		var bearing:=Vector2.RIGHT.rotated(TAU*i/16)
		b.player=Vector2(prey.p)-bearing*58
		if not b.collision(b.player,7) and b.clear_walk(b.player,prey.p) and is_same(b.hunt.pick(b,bearing),prey):
			clear_lane=true
			break
	if not check(clear_lane,"A physical approach to the wounded monster exists"):return done()
	var before_chase:Vector2=b.player
	var reserve:float=b.hunt.reserve(prey)
	b.order_ground_move(prey.p,true)
	b.advance_movement(.04)
	check(b.player.distance_to(before_chase)>b.movement_speed()*.04 and b.hunt.reserve(prey)<reserve and not e.has("hunt_spent"),"Guest alone spends the shared wound chasing; no extra hit or host debit")
	var spent:float=prey.get("hunt_spent",0)
	await create_timer(.28).timeout
	check(spent>0 and prey.get("hunt_spent",0)==spent and is_equal_approx(prey.hp,e.hp),"Room snapshots do not refill pursuit or change shared health")
	a.damage_enemy(e,500)
	if not await until(func():return not a.coop.foes.has(e.id) and not b.coop.foes.has(e.id) and a.motes.any(func(v):return v.tag=="") and b.motes.any(func(v):return v.tag==""),"Shared monster death creates personal mana for both"):return done()
	var before:int=b.motes.size()
	for orb in a.motes:
		if orb.tag=="":orb.p=a.player
	a.energy=0
	a.tick_motes(0.0)
	check(a.energy>=5 and b.motes.size()==before,"One player's mana pickup cannot consume teammate's")
	if not await shared_seats(a,b):return done()
	a.finish("dead")
	if not await until(func():return a.state=="logistics" and b.drops.any(func(d):return d.item.uid==original.uid),"Death releases owner's carried seal"):return done()
	var lost:Dictionary=b.drops.filter(func(d):return d.item.uid==original.uid)[0]
	b.swap_ground_item(lost,1)
	if not await until(func():return b.bag[1].get("uid","")==original.uid,"Teammate picks up fallen seal"):return done()
	check(not b.move_item(4,0).is_empty(),"Courier cannot equip owner's property")
	b.player=b.GATES[0]
	await create_timer(3.1).timeout
	b.finish("escaped")
	if not await until(func():return b.state=="logistics","Courier escapes"):return done()
	check(b.profile.find_item(original.uid).is_empty(),"No foreign seal in courier warehouse")
	await create_timer(1.0).timeout
	a.coop.inbox_left=0
	await until(func():return not a.profile.find_item(original.uid).is_empty(),"Server return mail credited original owner's warehouse")
	done()

func shared_forest(a,b)->void:
	var spot:=Vector2.INF
	for i in 16:
		var place:Vector2=b.player+Vector2.from_angle(TAU*i/16)*32
		if b.forest.site(b,place)=="":spot=place;break
	if not check(spot.is_finite() and b.cast(0,spot),"Guest plants a real group tree"):return
	if not await until(func():return a.forest.planted.size()==1 and b.forest.planted.size()==1,"One shared tree on both clients"):return
	var id:int=b.forest.planted[0].prop_id
	check(a.forest.planted[0].prop_id==id and a.forest.aura(a,"mana")>0 and a.collision(spot,3),"Ally receives the canopy and cannot walk through the trunk")
	b.damage_prop(b.forest.planted[0],12)
	if not await until(func():return b.forest.planted[0].hp==48 and a.forest.planted[0].hp==48,"Both see the wound before the chant"):return
	b.selected=2;b.touch_controls=true
	var button:Vector2=b.hud.skill_rect(2).get_center()
	if not check(b.touch_field_input(button,true),"Guest begins touch chant"):return
	await create_timer(1.65).timeout
	b.clock+=1.5
	var expected:int=b.forest.eligible(b,b.forest.radius(.5)).size()
	if not check(b.touch_field_input(button,false),"Guest releases the half-grown minimap circle"):return
	if not await until(func():return a.forest.walkers.size()==expected and b.forest.walkers.size()==expected and a.forest.planted.is_empty() and b.forest.planted.is_empty(),"Same natural and planted warriors on both ends"):return
	var tree:Dictionary=a.forest.walkers.filter(func(w):return w.prop_id==id)[0]
	check(tree.hp==48 and a.forest.aura(a,"mana")==0 and not a.collision(spot,3),"Wounded original is awake, no doubled health or remaining aura")
	b.player+=Vector2(128,0)
	if not await until(func():return tree.p.distance_to(spot)>46,"Ally observes the shared tree walking after its owner",5):return
	print("Two clients / forest: ",expected," originals; tree HP ",tree.hp,", walked ",tree.p.distance_to(spot))

func shared_earth(a,b)->void:
	var boss:Dictionary=b.enemies.filter(func(e):return e.get("boss",false))[0]
	var lhs:=Vector2.ZERO;var rhs:=Vector2.ZERO
	for i in 24:
		var v:=Vector2.from_angle(TAU*i/24)*47
		if not b.collision(boss.p+v,7) and not b.collision(boss.p-v,7):lhs=boss.p+v;rhs=boss.p-v;break
	if not check(lhs!=Vector2.ZERO,"Two clear feet on opposite sides of the boss"):return
	while a.player.distance_to(lhs)>1 or b.player.distance_to(rhs)>1:
		a.player=a.player.move_toward(lhs,160);b.player=b.player.move_toward(rhs,160)
		if not await until(func():return a.coop.teammates[b.coop.account].distance_to(b.player)<2 and b.coop.teammates[a.coop.account].distance_to(a.player)<2,"Both progress to boss",2):return
	if not check(b.cast(2,rhs),"Protect the guest only"):return
	if not await until(func():return not b.Catalog.Program.Earth.own(b,b.slots[2].uid).is_empty(),"Ward confirmed by the room"):return
	if not await until(func():return b.recent_hits.any(func(h):return h.stone>0) and a.recent_hits.any(func(h):return h.lost>0),"First real boss hit takes guest stone, not host's",6):return
	var original:Dictionary=b.Catalog.Program.Earth.own(b,b.slots[2].uid)
	var reserve:float=original.reserve;var mana:float=b.energy
	if not check(b.request_cast(2,lhs),"Pass the same damaged reserve to visible ally"):return
	if not await until(func():return a.floods.any(func(w):return w.has("earth_rank") and w.p.distance_to(lhs)<2 and w.reserve==reserve),"Host takes over the exact remainder"):return
	b.recent_hits.clear();a.recent_hits.clear()
	if not await until(func():return b.recent_hits.any(func(h):return h.lost>0) and a.recent_hits.any(func(h):return h.stone>0),"Next boss attack wounds the old side and debits the same reserve on the new side",6):return
	check(b.energy==mana and b.player==rhs and a.player==lhs,"Relocation never moves either person or charges twice")
	print("Two clients / earth: initial 112 -> ",reserve," -> ",b.Catalog.Program.Earth.own(b,b.slots[2].uid).get("reserve",0))

func shared_stride(a,b)->void:
	var corner:=Vector2.INF
	var spawn:Vector2=b.player
	for dx in [120,84,168,60,36]:
		for dy in [48,-48,84,-84,120,-120,0]:
			var p:Vector2=((spawn+Vector2(dx,dy))/12).round()*12
			b.player=p-Vector2(120,0)
			var plan:Dictionary=b.wall_plan(p+Vector2(-24,48),false)
			if b.clear_walk(b.player,p) and b.clear_walk(p,p+Vector2(0,72)) and plan.error=="" and not b.collision(b.player,7):
				corner=p;break
		if corner.is_finite():break
	if not check(corner.is_finite(),"Room has a clear two-leg route near spawn"):return
	if not await until(func():return a.coop.teammates[b.coop.account].distance_to(b.player)<2,"Guest arrives at turn approach"):return
	if not check(b.cast(1,corner+Vector2(-24,48)),"Plant ordinary earth wall in the room"):return
	var peg:=corner+Vector2(-24,24)
	if not await until(func():return not a.wall_at(peg).is_empty() and not b.wall_at(peg).is_empty(),"Both players have the same real support cell"):return
	var host_foot:Vector2=a.player
	var host_mana:float=a.energy
	var fee:float=b.cast_cost(b.Catalog.describe(b.slots[2]))
	var initial:float=b.energy
	if not check(b.cast(2,corner),"Guest takes a real wind run"):return
	for i in 100:
		b.advance_movement(1./60)
		if b.player.distance_to(corner)<.05:break
	if not check(b.player.distance_to(corner)<.05 and b.wind_stride.stock>95,"Guest builds full pace on the approach"):return
	if not await until(func():return a.coop.teammates[b.coop.account].distance_to(corner)<2,"Room sees the actual turning point"):return
	b.order_ground_move(corner+Vector2(0,72),true)
	b.advance_movement(.1)
	if not check(b.arcs.any(func(v):return v.get("wind_bend",false)),"Guest borrows the actual wall"):return
	if not await until(func():return a.arcs.any(func(v):return v.get("wind_bend",false)),"Host sees the same supported turn"):return
	var local:Dictionary=b.arcs.filter(func(v):return v.get("wind_bend",false))[0]
	var mirror:Dictionary=a.arcs.filter(func(v):return v.get("wind_bend",false))[0]
	for i in 4:check(local.points[i].distance_to(mirror.points[i])<1,"Identical world-space curve and support")
	check(a.player==host_foot and a.energy==host_mana and is_equal_approx(b.energy,initial-fee),"Only the caster moves and pays once")
	print("Two clients / borrowed corner: ",corner,"; exit distance ",b.player.distance_to(corner),"; fee ",fee)

func shared_face(a,b)->void:
	var boss:Dictionary=b.enemies.filter(func(e):return e.get("boss",false))[0]
	var marker:Vector2=b.SPAWN+Vector2(-30,-19)
	var before:float=b.health
	if not check(b.coop.guise_supported and b.cast(2,marker),"Borrow a real landmark far from the boss"):return
	if not await until(func():return a.coop.ally_forms.has(b.coop.account) and not b.guise.is_empty(),"Both clients see the landmark disguise"):return
	check(b.guise.seen.is_empty() and a.coop.ally_forms[b.coop.account].aspect==b.guise.aspect,"Only room-issued witnesses; teammate sees the same silhouette")
	var destination:Vector2=boss.p+Vector2(2,0)
	while b.player.distance_to(destination)>1:
		b.player=b.player.move_toward(destination,160)
		if not await until(func():return a.coop.teammates[b.coop.account].distance_to(b.player)<1,"Disguised guest advances toward the actual boss site",2):return
	await create_timer(1.5).timeout
	check(b.health==before and not b.guise.is_empty() and not b.coop.warnings.has(boss.id),"An unwitnessed guest can remain in melee range past a complete boss windup")
	if not check(b.cast(3,boss.p),"Use another face visibly under the boss's eyes"):return
	if not await until(func():return b.guise.get("seen",[]).has(boss.id) and a.coop.ally_forms.get(b.coop.account,{}).get("boss",false),"Room registers the witness; host sees the guest change form"):return
	if not await until(func():return b.health<before and b.guise.is_empty() and not a.coop.ally_forms.has(b.coop.account),"Real boss hits the exposed guest and reveals them on both clients",5):return
	print("Two clients / unnoticed lost 0; recast in sight lost ",before-b.health)

func shared_coil(a,b)->void:
	var pos:=Vector2.INF
	for foe in b.enemies:
		for angle in 16:
			var candidate:Vector2=foe.p+Vector2.from_angle(angle*TAU/16)*64
			if b.collision(candidate,7) or not b.enemies.all(func(e):return e.p.distance_to(candidate)>36):continue
			if b.Catalog.Program.Coil.plan(b.enemies,candidate,9,true).hits.size()>=2:
				pos=candidate;break
		if pos.is_finite():break
	if not check(pos.is_finite(),"Find a real flank formation from the room floor"):return
	b.player=pos
	if not await until(func():return a.coop.teammates.get(b.coop.account,Vector2.ZERO).distance_to(pos)<3,"Caster near the site on both clients"):return
	if not check(b.cast(2,pos),"Plant the guest's coil"):return
	if not await until(func():return a.floods.any(func(f):return f.has("remote_coil")),"Physical mine visible on host"):return
	var mirror:Dictionary=a.floods.filter(func(f):return f.has("remote_coil"))[0]
	check(not mirror.has("deployable") and a.coil_at(b.slots[2],pos).is_empty(),"Mirror cannot inflict damage or be recalled by the host")
	var plan:Dictionary=b.Catalog.Program.Coil.plan(b.enemies,pos,9,true)
	if not check(plan.hits.size()>=2,"Two flank enemies still close the real room triangle"):return
	var ids:=[];var hp_before:={}
	for e in plan.hits:
		ids.append(e.id);hp_before[e.id]=e.hp
	var mana:float=b.energy
	if not check(b.request_cast(2,pos) and b.energy==mana,"Remote-synced caster closes without a second fee"):return
	if not await until(func():return not a.floods.has(mirror) and a.arcs.any(func(v):return v.get("circuit",false)),"Host sees mine disappear and the same circuit flash"):return
	await until(func():return ids.all(func(id):return a.coop.foes.get(id,{"hp":0}).hp<hp_before[id] and a.coop.foes.get(id,{"hp":0}).hp==b.coop.foes.get(id,{"hp":0}).hp),"Both clients agree on real monster losses")
	print("Two clients / coil: ",ids.size()," room foes hit, host mine cleared, extra mana ",mana-b.energy)

func shared_vigil(a,b)->void:
	a.player+=Vector2(28,0)
	if not await until(func():return b.coop.vigil_supported and b.coop.teammates.get(a.coop.account,Vector2.ZERO).distance_to(a.player)<1,"Named teammate is visible"):return
	var before:float=b.energy
	var cost:float=b.cast_cost(b.Catalog.describe(b.slots[2]))
	if not check(b.cast(2,a.player),"Guest can dedicate their single light to the host"):return
	if not await until(func():return a.vigils.has(a.coop.account) and b.vigils.has(a.coop.account) and b.coop.field_pending.is_empty(),"Both clients see the same mark on the host only"):return
	check(b.energy==before-cost and a.vigils.size()==1 and not b.vigils.has(b.coop.account),"Only the caster pays, only the named recipient is protected")
	a.health=1
	var foe:Dictionary=a.enemies[0]
	a.player=foe.p
	if not await until(func():return a.recent_hits.any(func(h):return h.get("light",0)>0) and a.vigils.is_empty() and b.vigils.is_empty(),"Authoritative hit turns once; both clients see the mark go out",4.5):return
	var h:Dictionary=a.recent_hits.filter(func(v):return v.get("light",0)>0)[0]
	check(h.lost==0 and a.health==1+h.light and b.health==b.max_health() and b.energy==before-cost,"One real monster hit healed the host; no echo or heal for the guest")
	print("Two clients / guest guarded host: 1 -> ",a.health,", turned ",h.light,", mana ",cost)

func shared_seats(a,b) -> bool:
	var prior:Vector2=b.player
	var mark:Dictionary={}
	for near in b.enemies:
		if near.p.distance_to(prior)>435:continue
		for far in b.enemies:
			var gap:float=far.p.distance_to(near.p)
			if gap<24 or gap>142:continue
			for k in 8:
				var spot:Vector2=near.p+Vector2.RIGHT.rotated(k*TAU/8)*30
				if b.collision(spot,7) or far.p.distance_to(spot)>136:continue
				b.player=spot
				var plan:Dictionary=b.Catalog.Program.Seats.plan(b,9,far.p)
				if plan.error=="":mark=far;break
			if not mark.is_empty():break
		if not mark.is_empty():break
	if not check(not mark.is_empty(),"Map provides a pair of real enemies for the exchange"):return false
	if not await until(func():return b.coop.seat_supported and a.coop.teammates[b.coop.account].distance_to(b.player)<1,"Room knows the guest's two-seat origin"):return false
	b.energy=b.max_energy()
	var mana:float=b.energy
	var cost:float=b.cast_cost(b.Catalog.describe(b.slots[1]))
	var plan:Dictionary=b.Catalog.Program.Seats.plan(b,9,mark.p)
	if not check(plan.error=="" and b.cast(1,mark.p),"Guest casts the actual QWER exchange"):return false
	if not await until(func():return b.coop.field_pending.is_empty() and a.arcs.filter(func(v):return v.has("seat")).size()==2 and b.arcs.filter(func(v):return v.has("seat")).size()==2,"One confirmed pair appears on both clients"):return false
	var fx:Array=b.arcs.filter(func(v):return v.has("seat"))
	var host:Array=a.arcs.filter(func(v):return v.has("seat"))
	if not check(fx[0].points[0]==fx[1].points[1] and fx[1].points[0]==fx[0].points[1] and fx[0].points==host[0].points and b.energy==mana-cost,"Same reciprocal coordinates; only the guest pays once"):return false
	b.player=prior
	return await until(func():return a.coop.teammates[b.coop.account].distance_to(prior)<1,"Guest returns to the loot test site")

func done() -> void:
	for g in games:
		var path:String=g.profile_path
		g.free()
		for tail in ["",".coop",".bak",".tmp"]:
			if FileAccess.file_exists(path+tail):DirAccess.remove_absolute(path+tail)
	if not errors:print("Two-client expedition: passed ",OS.get_cmdline_user_args())
	quit(1 if errors else 0)
