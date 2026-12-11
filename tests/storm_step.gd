extends SceneTree

const Bolt=preload("res://storm_step.gd")
const P:=Vector2(700,620)
var g
var model:Dictionary
var errors:=0

func _initialize()->void:call_deferred("run")
func check(ok:bool,note:String)->void:
	if not ok:
		errors+=1
		printerr(note)
func equip(rank:int)->void:
	g.player=P
	g.sprint_left=0
	g.bolt.clear()
	g.walls.clear()
	g.props.clear()
	g.floods.clear()
	g.enemies.clear()
	g.arcs.clear()
	g.swords.planted.clear()
	g.swords.dragons.clear()
	g.casts[0]=0
	g.slots[0]=g.seal(32)
	g.slots[0].rank=rank
	g.refresh_traits()
	g.energy=g.max_energy()
	g.facing=1
func man(x:float,y:=0.0)->Dictionary:
	var e:=model.duplicate(true)
	e.merge({"id":g.enemies.size(),"p":P+Vector2(x,y),"hp":200,"max_hp":200},true)
	g.enemies.append(e)
	return e
func sword(x:float,y:=0.0,landed:=true)->Dictionary:
	g.swords.sow([[P.x+x,P.y+y]],"ally",1,landed)
	return g.swords.planted.back()
func aim(p:Vector2)->bool:return g.cast(0,p)
func step(dt:float)->void:g.advance_movement(dt)

func run()->void:
	g=load("res://main.tscn").instantiate()
	var path:="user://storm-step-%d.cfg"%OS.get_process_id()
	g.profile_path=path
	root.add_child(g)
	await process_frame
	g.set_process(false)
	g.deploy()
	model=g.enemies[0].duplicate(true)
	g.profile.data.manual=""
	var font:Font=load("res://fonts/game-ui.ttf")
	for r in range(2,10):
		equip(r)
		var d:Dictionary=g.Catalog.describe(g.slots[0])
		var words:String=d.name+"".join(g.Details.lines(g.slots[0],0))
		for i in words.length():check(font.has_char(words.unicode_at(i)),"Missing glyph: "+words[i])
		check(d.program.bolt==r and d.program.shape=="" and d.program.signature=="" and d.range==Bolt.FORMS[r][2]*maxi(1,Bolt.FORMS[r][3]),"Only the authored relay route executes")
	equip(1)
	check(aim(P+Vector2(80,0)) and g.sprint_left>0 and g.bolt.is_empty(),"Root dash can sprint on empty ground")
	for r in [2,3,4]:
		equip(r)
		var e:=man(70)
		check(aim(e.p+Vector2(0,-6)) and g.player==P and e.hp==200,"Windup never teleports or deals instant damage")
		step(.04)
		check(g.player!=P and not g.bolt.is_empty() and e.hp==200,"True intermediate ground positions")
		step(.5)
		var to:Vector2=e.p+[Vector2(-12,0),Vector2(16,0),Vector2(0,-16)][r-2]
		check(g.player.distance_to(to)<.01 and e.hp<200 and g.bolt.is_empty(),"Three different sides of the same enemy")
	equip(5)
	var end:=man(72)
	check(not aim(end.p) and g.casts[0]==0 and g.energy==g.max_energy(),"Forced handoff requires a second live enemy, costs nothing on rejection")
	var first:=man(34,12)
	check(aim(end.p) and g.bolt.nodes.size()==2,"Rank five must make its detour, even within direct range")
	step(.7)
	check(first.hp<200 and end.hp<200,"Forced intermediary and terminal each take a hit")
	equip(6)
	first=man(60)
	end=man(145)
	check(not aim(end.p),"Rank six cannot relay via another enemy")
	var stake:=sword(66,7,false)
	check(not aim(end.p),"Falling sword is no foothold")
	stake.age=0
	check(aim(end.p) and is_same(g.bolt.nodes[0],stake),"Foreign planted sword makes the exact route possible")
	step(1)
	check(is_same(g.swords.planted[0],stake) and stake.age==0 and first.hp==200 and end.hp<200,"No damage to a bystander, no consumption or refresh of the blade")
	equip(7)
	first=man(75)
	end=man(149)
	check(not aim(end.p),"Idle enemy cannot relay approach")
	first.swing={"left":1,"struck":false}
	check(aim(end.p),"Committed windup opens the route")
	step(.03)
	first.swing.struck=true
	step(.5)
	check(g.bolt.is_empty() and first.hp==200 and end.hp==200 and g.player.x<P.x+75,"Windup finishing breaks the moving contact")
	equip(8)
	first=man(68)
	end=man(138)
	var route:=Bolt.plan(g,8,end.p)
	check(route.points.size()==3 and aim(end.p),"Return trip uses actual relay points")
	step(.32)
	var paid:float=end.hp
	check(g.bolt.get("back",false) and g.player!=P and paid<200,"Only a fully reached terminal unlocks return")
	step(1)
	check(g.player.distance_to(P)<.001 and end.hp==paid,"Returned to origin with no second damage")
	equip(8)
	end=man(75)
	aim(end.p)
	step(.15)
	g.walls.append({"box":Rect2(P+Vector2(27,-6),Vector2(12,12)),"hp":24})
	step(1)
	check(g.player.x>P.x+46 and g.bolt.is_empty() and end.hp<200,"New wall blocks a return after the real outward hit")
	equip(9)
	first=man(71)
	var by:=man(-59)
	g.walls.append({"box":Rect2(P+Vector2(30,-7),Vector2(13,14)),"hp":24})
	check(aim(first.p) and is_same(g.bolt.nodes[0],by),"Skip the blocked farthest link, regardless of cursor")
	step(1)
	check(first.hp==200 and by.hp<200 and g.bolt.is_empty(),"An isolated unit is not hit")
	equip(9)
	first=man(38)
	stake=sword(73)
	end=man(90)
	check(aim(P) and is_same(g.bolt.nodes[0],first),"A closer enemy outranks a farther blade")
	step(.06)
	check(first.hp<200 and is_same(g.bolt.nodes[1],end),"Within 60ms reach the first enemy, then again prefer a live enemy to a blade")
	step(.3)
	check(end.hp<200 and g.swords.planted.is_empty(),"When no unvisited enemy remains, borrow and break the blade")
	for ticks in [1,8]:
		equip(9)
		first=man(32,9)
		end=man(72)
		end.hp=1
		var onward:=man(136)
		check(Bolt.plan(g,9,P).nodes==[end,onward] and first.hp==200,"Preview skips the brushed enemy as a future hop without dealing damage")
		check(aim(P),"Start on a route through an unselected enemy")
		for frame in ticks:step(.05/ticks)
		var brushed:float=first.hp
		check(brushed<200 and end.hp==1 and is_equal_approx(g.player.x,P.x+44),"Deal contact damage on the way, before touching the selected enemy")
		step(.023)
		check(end.hp<=0 and g.player.x<end.p.x,"The carrier dies on first body contact, not at its center")
		step(.3)
		check(g.bolt.is_empty() and g.player==onward.p and first.hp==brushed and onward.hp<200,"A killed carrier still leads onward; no second hit at arrival or on later frames")
	equip(9)
	var stock:float=g.energy
	check(not aim(P+Vector2(90,0)) and g.energy==stock,"Empty ground cannot be a destination")
	first=man(66)
	stake=sword(136)
	end=man(205)
	check(aim(P) and is_same(g.bolt.nodes[0],first),"Start automatically from a live enemy")
	step(.11)
	check(is_same(g.bolt.nodes[1],stake),"Pick the actual next blade on arrival")
	g.swords.recall("other",P,P,1,[[stake.p.x,stake.p.y]],0)
	sword(136)
	step(.2)
	check(g.bolt.is_empty() and end.hp==200 and first.hp<200 and g.energy==stock-32,"Recalled original sword cannot be replaced by a colocated one; no free refund")
	equip(9)
	for i in range(1,8):man(i*70)
	check(Bolt.plan(g,9,P).nodes.size()==Bolt.PREVIEW_HOPS,"Preview is bounded, not the actual journey")
	check(aim(P-Vector2(800,0)),"A release aimed at empty ground starts the same route")
	step(2)
	check(g.bolt.is_empty() and g.enemies.all(func(e):return e.hp==g.enemies[0].hp and e.hp<200) and g.player==g.enemies[6].p,"Seven separate arrivals, no second hits on the way back")
	equip(9)
	first=man(55)
	end=man(118)
	g.selected=0
	g.aim_origin=Vector2(365,205)
	g.facing=-1
	check(g.thumb_target(g.aim_origin)==P and g.thumb_target(g.aim_origin-Vector2(106,35))==P,"Rank nine needs no thumb aim or facing")
	g.touch_controls=true
	g.mix_panel.saved_phone_modes[0]=true
	var button:Vector2=g.hud.skill_rect(0).get_center()
	g.touch_field_input(button,true)
	check(g.touch_aim_drag and Bolt.plan(g,9,P).nodes[0]==first and g.bolt.is_empty(),"Normal touch hold previews before departure")
	g.touch_field_input(button-Vector2(95,14),false)
	check(not g.bolt.is_empty() and is_same(g.bolt.nodes[0],first),"Normal release over unrelated ground follows the displayed first link")
	step(.02)
	var before:Vector2=g.player
	g.walls.append({"box":Rect2(P+Vector2(30,-6),Vector2(12,12)),"hp":24})
	step(.5)
	check(g.bolt.is_empty() and g.player.x>=before.x and g.player.x<P.x+23 and not g.collision(g.player,7) and first.hp==200,"Swept radius stops short of a newly raised wall")
	equip(9)
	first=man(-25)
	end=man(70)
	g.touch_field_input(button,true)
	g.touch_field_input(g.thumb_cancel_center(),false)
	check(g.bolt.is_empty() and g.energy==g.max_energy() and g.casts[0]==0,"Explicit touch cancel neither spends nor starts")
	g.mix_panel.saved_phone_modes[0]=false
	g.touch_field_input(button,true)
	check(not g.bolt.is_empty() and is_same(g.bolt.nodes[0],end),"Quick cast launches immediately to the farthest eligible unit")
	g.touch_field_input(button,false)
	var late:=sword(144)
	step(.10)
	check(is_same(g.bolt.nodes[1],late),"Each hop sees blades that landed after the cast began")
	step(1)
	check(g.player==late.p and end.hp<200 and first.hp==200 and g.swords.planted.is_empty(),"Borrowed sword breaks on arrival; no backtracking through a visited relay")
	g.touch_controls=false
	equip(9)
	first=man(0)
	end=man(30)
	g.swords.sow([[P.x,P.y]],"",1,false,0,true)
	g.swords.tick(g,.41)
	check(first.hp==200,"No rain damage before impact")
	g.swords.tick(g,.02)
	var impact:float=200-first.hp
	end.p=P
	g.swords.tick(g,.01)
	var contact:float=200-end.hp
	check(impact>0 and is_equal_approx(impact,10*contact) and is_equal_approx(first.hp,200-impact),"Impact is ten times contact; no double hit, even if another target walks in")
	g.swords.tick(g,1.51)
	check(is_equal_approx(first.hp,200-impact-contact) and is_equal_approx(end.hp,200-2*contact),"Only weak contact repeats for each target")
	equip(9)
	first=man(24,13)
	end=man(44,18)
	end.boss=true
	var ray:Dictionary=g.trace_ray(P,Vector2.RIGHT,75,2)
	check(ray.hits.size()==2 and is_same(ray.hits[0].unit,first) and is_same(ray.hits[1].unit,end),"Projectile tangencies count and a larger boss presents a larger body")
	g.walls.append({"box":Rect2(P+Vector2(16,-5),Vector2(4,10)),"hp":24})
	check(g.trace_ray(P,Vector2.RIGHT,75,2).hits.is_empty(),"Cover before either contact still wins")
	first.p=P+Vector2(22,0)
	end.p=P+Vector2(28,0)
	g.swords.sow([[P.x,P.y]],"",1,false,0,true)
	g.swords.tick(g,.43)
	check(first.hp<200 and end.hp<200,"A rain impact touches the outer edge of either body's footprint")
	var after_impact:float=end.hp
	g.swords.tick(g,1.51)
	check(end.hp==after_impact,"Remaining at the impact-only edge does not trigger contact damage")
	equip(9)
	stake=sword(70)
	check(is_same(Bolt.plan(g,9,P).nodes[0],stake) and aim(P),"Preview and depart for a grounded blade")
	step(.04)
	g.hit_player(3,P-Vector2.RIGHT)
	check(g.bolt.is_empty() and g.swords.planted.has(stake),"An interrupted approach never spends the blade")
	equip(9)
	end=man(72)
	check(aim(end.p),"Start following live contact")
	end.p+=Vector2(6,0)
	step(.2)
	check(g.bolt.is_empty() and g.player==P and end.hp==200,"An enemy crossing the hop range can escape")
	equip(9)
	end=man(70)
	check(aim(end.p),"Start an uninterrupted line")
	g.hit_player(3,P-Vector2.RIGHT)
	check(g.bolt.is_empty() and end.hp==200,"Ride grants no immunity or contact damage after interruption")
	equip(9)
	end=man(70)
	aim(end.p)
	check(g.request_cast(0,P) and g.bolt.is_empty() and g.casts[0]>0,"Repress works even during cooldown")
	equip(9)
	for i in 264:sword(18+i%22*3,-35+floori(i/22.)*6)
	end=man(195)
	var start:=Time.get_ticks_usec()
	for i in 6:
		var line:=Bolt.plan(g,9,end.p)
		check(line.nodes.size()==Bolt.PREVIEW_HOPS and not line.nodes.has(end),"Dense sword preview does not jump to an isolated target")
	print("264 planted swords, four visible hops: ",(Time.get_ticks_usec()-start)/6," us per preview")
	equip(9)
	first=man(54,-25)
	stake=sword(115,6)
	end=man(178,-12)
	if "--bolt-preview" in OS.get_cmdline_user_args():
		g.camera=g.clamp_camera(P+Vector2(70,-10))
		g.logistics.hide()
		g.art.show()
		g.hud.show()
		g.mix_panel.saved_modes[0]=true
		g.notice_time=0
		g.hit_labels.clear()
		g.hurt=0
		g.flinch=0
		g.touch_controls=true
		g.touch_aim_drag=true
		g.armed_item=g.slots[0]
		g.aim_origin=g.hud.skill_rect(0).get_center()
		g.touch_point=g.aim_origin+(g.project(end.p)-g.project(P)).normalized()*g.THUMB_RANGE*P.distance_to(end.p)/456
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/storm-step-aim.png")==OK,"Preview from actual thumb aim")
		g.armed_item={}
		g.touch_controls=false
		g.touch_aim_drag=false
		aim(end.p)
		step(.25)
		g.art.queue_redraw()
		g.hud.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/storm-step.png")==OK,"Real relay rendered")
	g.free()
	DirAccess.remove_absolute(path)
	print("Storm step: ","passed" if errors==0 else errors)
	quit(int(errors>0))
