extends RefCounted

enum Kind { SWORD, BOW, STAFF, SHIELD }
const NAMES:=["刀剑","弓箭","法杖","盾牌"]
const COLORS:=[Color("#ffdd8d"),Color("#99edba"),Color("#8adfff"),Color("#ffb375")]
const DELAY:=[.48,.66,.87,.92]
const CUES:=["cut","string","wisp","bash"]
const FLIGHT:=[0.,.68,.49,0.]
const MELEE_DOT:=.35
const HINTS:=["扇形斩击 · 近身群攻","直线飞箭 · 远程单体","追踪灵弹 · 可穿透一个目标","盾击 · 正面减伤 65%，持续 0.5 秒"]
var kind:=Kind.SWORD
var remaining:=0.0
# Tapping A primes one click. Holding A also permits subsequent clicks until key-up.
var primed:=false
var key_down:=false
var aiming:bool:
	get:return primed or key_down
var held:=false
var thumb:=false
var direction:=Vector2.RIGHT
var focus:Dictionary={}
var pending:=Vector2.INF
var repeating:=false
var chase_goal:=Vector2.INF
var chase_time:=0.
var repath:=0.
var reverse:=false
var contact:=0.
var swing_origin:=Vector2.ZERO

func reset()->void:
	primed=false
	key_down=false
	thumb=false
	repeating=false
	held=false
	remaining=0.
	focus={}
	pending=Vector2.INF
	chase_goal=Vector2.INF
	contact=0.
	reverse=false

func stop_chase(g)->void:
	# Never erase a route set by a later move or a movement spell.
	if chase_goal.is_finite() and g.move_goal==chase_goal:
		g.waypoints.clear()
		g.waypoint=0
	chase_goal=Vector2.INF

func cancel(g)->void:
	primed=false
	key_down=false
	thumb=false
	clear_order(g)

func clear_order(g)->void:
	stop_chase(g)
	repeating=false
	held=false
	focus={}
	pending=Vector2.INF

func arm(g)->void:
	if g.touch_controls or not g.pickup_drag.is_empty() or not available(g):return
	cancel(g)
	g.steering=false
	g.hot_swap=-1
	g.cast_feedback.clear()
	primed=true
	key_down=true

func confirm(g,pointer:Vector2)->void:
	if not aiming or g.touch_controls:return
	primed=false
	if not available(g) or not g.world_pointer_at(pointer):
		cancel(g)
		return
	held=true
	attack(g,pointer)

func release_button(g)->void:
	held=false
	if repeating:clear_order(g)

func guarding()->bool:
	return kind==Kind.SHIELD and remaining>DELAY[kind]-.5

func reduce(g,origin:Vector2,amount:float)->float:
	if guarding() and origin.is_finite() and g.player.direction_to(origin).dot(direction)>.25:
		g.burst(g.player+direction*10,COLORS[kind],5,36)
		contact=.12
		g.cue("guard_clang")
		return amount*.35
	return amount

func tick(g,dt:float)->void:
	remaining=maxf(0.,remaining-dt)
	contact=maxf(0.,contact-dt)
	if thumb:
		fire_thumb(g)
		return
	if held and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):release_button(g)
	if pending.is_finite():
		chase_time-=dt
		repath-=dt
		advance_order(g)
	elif held and remaining<=0:
		attack(g,g.get_global_mouse_position())

func available(g)->bool:
	return g.state=="play" and not g.coop.active and not g.inventory_open and not g.mix_panel.visible \
		and g.extraction<=0 and g.armed_item.is_empty() and g.queued_cast.is_empty() \
		and g.voyage.is_empty() and g.bolt.is_empty() and g.hunt.quarry.is_empty() and g.night.is_empty()

func attack(g,pointer:Vector2)->void:
	if not available(g) or not g.world_pointer_at(pointer):return
	stop_chase(g)
	repeating=false
	focus=g.hud.foe_at(pointer)
	pending=g.unproject(pointer+g.camera.round())
	repath=0.
	chase_time=3.5
	advance_order(g,true)

func reach(g)->float:
	if kind==Kind.SWORD:return 34.
	if kind==Kind.SHIELD:return 26.
	return g.SHOT_SPEED*FLIGHT[kind]

func fire_thumb(g)->void:
	if remaining>0 or g.gesture>0 or not available(g):return
	# A thumb attack must never commandeer the movement stick.
	var target:Vector2=g.player+Vector2(g.facing,0)
	var closest:=INF
	for foe in g.enemies:
		if foe.hp<=0:continue
		var d:float=g.player.distance_to(foe.p)
		if d>=closest or d>reach(g)+g.FoeContact.body(foe):continue
		if g.preview_ray(g.player,g.player.direction_to(foe.p),d,0).distance_squared_to(foe.p)>1.:continue
		closest=d
		target=foe.p
	fire(g,target)

func advance_order(g,initial:=false)->void:
	if not available(g) or chase_time<=0 or (not focus.is_empty() and focus.hp<=0):
		cancel(g)
		return
	var p:Vector2=pending if focus.is_empty() else focus.p
	if not focus.is_empty():
		var distance:float=g.player.distance_to(p)
		if distance>reach(g)+g.FoeContact.body(focus) or g.preview_ray(g.player,g.player.direction_to(p),distance,0).distance_squared_to(p)>1.:
			if repath<=0:
				if g.wing.has("line_end") or g.steering:
					cancel(g)
					return
				g.route_to(p)
				chase_goal=g.move_goal
				repath=.12
			return
	stop_chase(g)
	if initial and maxf(remaining,g.gesture)>g.CAST_BUFFER:
		if held and not focus.is_empty():
			repeating=true
			return
		focus={}
		pending=Vector2.INF
		return
	if remaining>0. or g.gesture>0.:return
	repeating=held and not focus.is_empty()
	if repeating:
		chase_time=3.5
	else:
		focus={}
		pending=Vector2.INF
	fire(g,p)

func fire(g,p:Vector2)->void:
	direction=g.player.direction_to(p)
	if direction.is_zero_approx():direction=Vector2(g.facing,0)
	reverse=not reverse
	swing_origin=g.player
	remaining=DELAY[kind]
	var tint:Color=COLORS[kind]
	var melee:=kind in [Kind.SWORD,Kind.SHIELD]
	g.break_guise()
	g.cast_gesture("basic",direction,tint,g.player)
	g.cue(CUES[kind])
	if not melee:
		var staff:=kind==Kind.STAFF
		var power:float=1.+.025*g.attributes[3] if staff else g.attack_power()
		g.shots.append({"p":g.player,"dir":direction,"age":FLIGHT[kind],
			"damage":(10. if staff else 13.)*power,"color":tint,"basic":true,
			"blade":not staff,"pierce":1 if staff else 0,"hit":{},"seeks":staff})
		return
	var radius:=reach(g)
	for foe in g.enemies:
		if foe.hp<=0:continue
		var delta:Vector2=foe.p-g.player
		if delta.length()>radius+g.FoeContact.body(foe):continue
		if not delta.is_zero_approx() and delta.normalized().dot(direction)<MELEE_DOT:continue
		if g.preview_ray(g.player,delta.normalized(),delta.length(),0).distance_squared_to(foe.p)>1.:continue
		g.damage_enemy(foe,(9. if guarding() else 15.)*g.attack_power())
		g.burst(foe.p,tint,5,46.)
		if contact<=0:g.cue("contact")
		contact=.10
		foe.recoil=direction
		foe.recoil_end=g.clock+.14

func draw_aim(art,pointer:Vector2)->void:
	var g=art.game
	if held or not available(g) or not g.world_pointer_at(pointer):return
	var tint:Color=COLORS[kind]
	var radius:=reach(g)
	var foe:Dictionary=g.hud.foe_at(pointer)
	var target:Vector2=g.unproject(pointer+g.camera.round()) if foe.is_empty() else foe.p
	var dir:Vector2=g.player.direction_to(target)
	if dir.is_zero_approx():dir=Vector2(g.facing,0)
	art.aim_ring(g.player,radius,Color(tint,.58))
	if kind in [Kind.SWORD,Kind.SHIELD]:
		var arc:=PackedVector2Array([art.at(g.player)])
		var half_angle:=acos(MELEE_DOT)
		for i in 25:
			var ray:=dir.rotated(lerpf(-half_angle,half_angle,i/24.))
			arc.append(g.project(g.player+ray*radius)-g.camera.round())
		art.draw_colored_polygon(arc,Color(tint,.19))
		arc.append(arc[0])
		art.draw_polyline(arc,tint,1.15,true)
	else:
		var end:Vector2=g.preview_ray(g.player,dir,radius,2 if kind==Kind.STAFF else 1)
		art.aim_arrow(g.player,end,tint,kind==Kind.STAFF)
	if not foe.is_empty():
		art.aim_ring(foe.p,g.FoeContact.body(foe)+2.,tint)

func draw(art)->void:
	if not focus.is_empty():
		var foot:Vector2=art.at(focus.p)
		var radius:float=art.game.FoeContact.body(focus)+5.
		for side in [-1,1]:
			var edge:=foot+Vector2(side*radius,0)
			art.draw_polyline(PackedVector2Array([edge+Vector2(-side*3,-3),edge,edge+Vector2(-side*3,3)]),COLORS[kind],1.3,true)
	if remaining<=0 or kind not in [Kind.SWORD,Kind.SHIELD]:return
	var time:float=DELAY[kind]-remaining
	var shield:=kind==Kind.SHIELD
	if time>(.5 if shield else .24):return
	var g=art.game
	var points:=PackedVector2Array()
	var phase:=clampf(time/.24,0.,1.)
	var radius:=20. if shield else 29.+5.*phase
	var center:Vector2=g.player if shield else swing_origin
	var sweep:=1.-pow(1.-phase,3)
	for i in 20:
		var angle:=lerpf(-1.2,1.2,i/19.*(1. if shield else .3+.7*sweep))
		if reverse:angle=-angle
		points.append(art.at(center+direction.rotated(angle)*radius)-Vector2(0,7))
	var k:=.95 if shield else 1.-phase
	art.draw_polyline(points,Color(COLORS[kind],k*.4),4,true)
	art.draw_polyline(points,Color(COLORS[kind],k),1.4,true)
