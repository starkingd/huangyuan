extends RefCounted

# Keep the shoulder line close to a patrol; lengthen the legs rather than scaling the entire rig.
const MODEL = preload("res://paper/wayfarer.glb")
const HEIGHT_SCALE := .81
const WAIST := 13.87
const SHOULDER := 7.7
const JACKET := Basis(Vector3(.826,0,0),Vector3(0,1.045,0),Vector3(0,0,.87))
const SKIRT := Basis(Vector3(.83,0,0),Vector3(0,1.15,0),Vector3(0,0,.84))
const HOSEN := Basis(Vector3(.92,0,0),Vector3(0,1.163,0),Vector3(0,0,.94))
const UP := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var stage
var ribbon := ImmediateMesh.new()
var knot:MeshInstance3D
var lag := 0.
var turn := 0.
var first := true

func setup(viewport) -> void:
	stage = viewport
	var pieces := MODEL.instantiate()
	for piece in pieces.find_children("*","MeshInstance3D",true,false):
		stage.cache[String(piece.name)] = piece.mesh
	pieces.free()
	knot = MeshInstance3D.new()
	knot.mesh = ribbon
	knot.material_override = stage.material_for(Color.WHITE)
	knot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(knot)

func battle(dt:float) -> void:
	var g = stage.g
	var basic = g.basic
	var age:float = basic.DELAY[basic.kind]-basic.remaining
	var casting:bool = g.gesture>0 and g.gesture_kind!="basic"
	var striking:bool = not casting and age<(.5 if basic.kind==3 else .32)
	var travel:Vector2 = g.walk_heading/g.FLAT
	var dir:Vector2 = g.gesture_dir/g.FLAT if casting else travel
	var action:String = g.gesture_kind if casting else ""
	var cast:float = sin(PI*g.gesture/g.gesture_span) if casting else 0.
	if striking:
		dir = basic.direction
	elif g.extraction>0:
		action = "gather"
		cast = smoothstep(0.,.2,g.EXTRACT_TIME-g.extraction)
	elif g.chest_notice_left>0 and not casting and not g.walking and g.flinch<=0:
		var site:Dictionary = g.chest_receipt.chest
		if not site.is_empty() and g.player.distance_to(site.p)<g.LOOT_RADIUS:
			var phase:float = g.site_phase(site)
			if phase<1.:
				dir = site.p-g.player
				action = "plant"
				cast = sin(PI*phase)
	if (cast>0 or g.walking or striking) and dir.length_squared()>.001:
		var goal := atan2(dir.x,dir.y)
		stage.heading = lerp_angle(stage.heading,goal,1.-exp(-dt*(44. if striking else 24.)))
	stage.motion = move_toward(stage.motion,float(g.walking),dt*10.)
	var strike := 0.
	var sweep := 0.
	if striking:
		strike = 1.-smoothstep(.07,.31,age)
		if basic.kind==0:
			sweep = (1. if basic.reverse else -1.)*(1.-2.*smoothstep(.0,.15,age))*strike
		elif basic.kind==3:
			strike = (.79+.21*strike-.2*basic.contact/.12)*(1.-smoothstep(.4,.5,age))
	if first:
		lag = stage.heading
		first = false
	lag = lerp_angle(lag,stage.heading,1.-exp(-9.*dt))
	turn = clampf(angle_difference(lag,stage.heading),-.78,.78)
	var lift:float = stage.view.flight_height(g.wing_pose_time())/.694
	var position:Vector3 = stage.to_world(g.player,lift)
	var run:float = atan2(travel.x,travel.y) if g.walking else stage.heading
	var impact:float = g.flinch/g.FLINCH_SPAN
	pose(position,g.clock,stage.heading,stage.motion,g.stride,run,basic.kind,strike,sweep,action,cast,lift,impact,age)

func pose(origin:Vector3,t:float,yaw:float,moving:=0.,stride:=0.,run:=0.,gear:=0,strike:=0.,sweep:=0.,action:="",cast:=0.,lift:=0.,impact:=0.,age:=1.,ally:=false) -> void:
	var axes := Basis(UP,yaw)*HEIGHT_SCALE
	var step := sin(stride)*moving
	var hover := clampf(lift/9.,0.,1.)
	var breath := sin(t*2.6)
	var weight := .55*absf(step)+.2*breath-.8*impact
	var waist := origin+axes*Vector3(.42*step,WAIST+weight,0)
	var hue := Color("#a2e5ff") if ally else Color.WHITE.lerp(Color("#ff857a"),impact)
	var bow := .105*moving+.13*strike+.08*cast+.24*hover-.18*impact
	if action=="plant":bow+=.19*cast
	var torso := axes*Basis(UP,sweep*.43-.1*step)*Basis(X,bow)*Basis(Z,.035*step)*JACKET
	var walk := Basis(UP,run)*HEIGHT_SCALE
	stage.instance("lapels",hue,waist,torso)
	var hem := torso*Basis(X,.12+.38*moving+.22*hover+.04*sin(t*3))
	stage.instance("surcoat",hue,waist+torso*Vector3(0,9.41,-3.21),hem*Basis(UP,PI)*Basis.from_scale(Vector3(1.,1.046,1.)))
	for s:float in [-1.,1.]:
		var leg := walk*Basis(X,-s*.58*step-.2*moving+.37*hover)
		var shin := leg*Basis(X,.06+.4*moving*(1.-cos(stride)*s)+.45*hover)
		var hip := waist+walk.x*s*2.01
		leg *= HOSEN
		shin *= HOSEN
		var knee := hip-leg.y*4.88
		var ankle := knee-shin.y*5.16
		ankle.y = maxf(ankle.y,origin.y+1.96*HEIGHT_SCALE)
		stage.instance("insole",hue,hip,leg)
		stage.instance("gaiter",hue,knee,shin)
		stage.instance("shoe",hue,ankle,walk*Basis(UP,s*.095)*Basis(X,.33*hover)*.96)
		var drape := axes*Basis(X,.07+.24*moving-.23*s*step+.18*hover+.038*sin(t*3.+s))*Basis(Z,s*.054)
		stage.instance("robeR" if s>0 else "robeL",hue,waist,drape*SKIRT)
	var tassel := torso*Basis(Z,-.12-.27*step+.07*sin(t*3.1))*Basis(X,-.21-.26*moving)
	stage.instance("pendant",hue,waist+torso*Vector3(-3.03,.62,3.72),tassel)
	var face := axes*Basis(UP,.065*sin(t*1.7)+.12*sweep)*Basis(X,-.30+.09*bow+.032*breath)*.835
	var skull := waist+torso*Vector3(0,14.85,.51)
	var top := skull+face*Vector3(0,7.18,-3.14)
	stage.instance("visage",hue,skull,face)
	stage.instance("chignon",hue,top,face)
	var wind := .53*moving+.22*hover
	var sway := -.11+.071*sin(t*3.)+(.5*turn if not ally else 0.)
	var locks := axes*Basis(UP,sway)*Basis(X,-.18+wind+.062*sin(t*3.2))*Basis(Z,-.18+sway*.58)
	stage.instance("longhair",hue,top,locks*Basis.from_scale(Vector3(.89,1.08,.92)))
	if not ally:streamers(top,axes*Basis(UP,.46*sway),t,wind)
	for s:float in [-1.,1.]:
		var shoulder := waist+torso*Vector3(s*5.66,SHOULDER,.12)
		var reach := -.21+s*step*.56
		var spread := .34+.69*hover
		var fold := -.38
		var twist := .0
		if s>0:
			reach = -.25+.17*step
			spread += .14
			reach = lerpf(reach,-1.28,strike)
			twist = .63*sweep-.49*strike
			spread = lerpf(spread,.12,strike)
		elif gear==1:
			reach = lerpf(reach,-1.37,strike)
			twist = .45*strike
		elif strike>0:
			reach += .38*strike
			spread += .3*strike
		match action:
			"gather","fold":
				reach = lerpf(reach,-1.,cast)
				fold = lerpf(fold,-1.13,cast)
				twist = -.54*s*cast
				spread = lerpf(spread,-.13,cast)
			"launch","sweep":
				spread += 1.1*cast
				reach -= .66*cast
			"plant":
				reach -= cast*(1.13 if s<0 else .38)
			"conduct":
				reach -= cast*(1.94 if s<0 else 1.1)
			"shot":
				reach -= cast*(1.28 if s<0 else .52)
				twist = .49*cast
		var arm := torso*Basis(UP,twist)*Basis(Z,s*spread)*Basis(X,reach)
		var elbow := shoulder-arm.y*5.32
		var forearm := arm*Basis(X,fold)
		var wrist := elbow-forearm.y*5.07
		stage.instance("upperSleeve",hue,shoulder,arm)
		if s<0:stage.instance("pauldron",hue,shoulder,arm)
		stage.instance("sleeveFan",hue,elbow,forearm)
		stage.instance("hand",hue,wrist,forearm)
		if s>0 and gear>=0:
			equip(gear,wrist-forearm.y*1.05,axes,strike,sweep,cast,age)

func equip(gear:int,grip:Vector3,axes:Basis,strike:float,sweep:float,cast:float,age:float) -> void:
	var rot := axes
	match gear:
		0:
			var arc := 1.19*(1.-strike)+1.16*sweep
			var dir := axes*Vector3(sin(arc),-.24+.41*strike-.2*cast,cos(arc))
			rot = stage.blade_frame(dir.normalized(),.22*sweep)*HEIGHT_SCALE
			stage.instance("jadeSword",Color.WHITE,grip,rot)
		1:
			rot = axes*Basis(Z,-.67+.36*strike)*Basis(X,.06)
			var draw := grip-rot.z*(3.35+5.2*strike*exp(-age*21.))
			for s in [-1,1]:
				stage.streak(grip+rot*Vector3(0,14.92*s,-3.14),draw,.54,Color("#ffe5a0"))
			stage.instance("jadeBow",Color.WHITE,grip,rot)
		2:
			rot = axes*Basis(Z,-.28*(1.-strike))*Basis(X,.13+1.14*strike+.42*cast)
			stage.instance("jadeStaff",Color.WHITE,grip,rot)
			if strike>0.:
				stage.instance("ring",Color("#98f7ff"),grip+rot.y*13.4,rot*(2.+5.*strike),true)
		3:
			rot = axes*Basis(UP,.51*(1.-strike))*Basis(X,-.16*strike)
			stage.instance("jadeShield",Color.WHITE,grip+rot.z*(1.+2.6*strike),rot)

# Two folded strands share one mesh. No square sprites between the moving folds.
func streamers(top:Vector3,axes:Basis,t:float,wind:float) -> void:
	knot.visible = true
	knot.position = top
	ribbon.clear_surfaces()
	ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var previous := Vector3.ZERO
	for s:float in [-1.,1.]:
		for j in 13:
			var u := float(j)/12.
			var flow := t*4.2-u*7.1+s
			var point := axes*Vector3(s*(1.+6.6*u)-4.3*u+u*2.4*cos(flow),-u*(14.2-wind*12.+3.*s)+1.9*u*sin(flow),-u*(20.+wind*14.-3.6*s))
			var cross := axes*Vector3(1.06,.73*cos(flow),-.46*s)*(1.-u*.88)
			if s>0 and j==0:
				ribbon.surface_add_vertex(previous)
				ribbon.surface_add_vertex(point-cross)
			ribbon.surface_set_normal(Vector3(.08,.74,.67))
			ribbon.surface_set_color(Color("#ff542a") if s<0 else Color("#f3341e"))
			ribbon.surface_add_vertex(point-cross)
			ribbon.surface_set_color(Color("#b11626"))
			previous = point+cross
			ribbon.surface_add_vertex(previous)
	ribbon.surface_end()
