extends RefCounted

const CUTS := preload("res://paper/cutouts.glb")
const HINGES := preload("res://paper/hinges.gd")
const INK := preload("res://paper/ink.gdshader")
const SUN := Vector3(-.66,1.,.48)
const TREES := [["pine","maple","pine","elm"],["gold","maple","gold","elm"],["frost","frost","frost","gold"]]
const STONES := ["rock","mesa","berg"]
const GROUNDCOVER := [
	["fern","rose","poppy","sprig","bracken","sumac"],
	["yucca","grain","poppy","sprig","aloe","sumac"],
	["iceleaf","iceleaf","grain","snowchip","juniper","aloe"]
]
const CELL := 112
var stage
var game
var stock:ImageTexture
var shadows := SubViewport.new()
var directional := true
var lamp := Camera3D.new()
var region := -1
var clusters := {}
var age := 0.
var center:Vector2
var masks:Array[Vector2] = []
var contact := GradientTexture2D.new()
var feet := PackedVector3Array()

static func make_stock() -> ImageTexture:
	var fibre := FastNoiseLite.new()
	fibre.seed = 3793
	fibre.frequency = .38
	fibre.fractal_octaves = 3
	var paper := fibre.get_seamless_image(256,256,false,false,.12)
	paper.generate_mipmaps()
	return ImageTexture.create_from_image(paper)

func setup(owner) -> void:
	stage = owner
	game = stage.g
	var pieces := CUTS.instantiate()
	for piece in pieces.find_children("*","MeshInstance3D",true,false):
		stage.cache[String(piece.name)] = piece.mesh
	pieces.free()
	stock = make_stock()
	contact.fill = GradientTexture2D.FILL_RADIAL
	contact.fill_from = Vector2(.5,.5)
	contact.fill_to = Vector2(.5,1.)
	contact.gradient = Gradient.new()
	contact.gradient.offsets = PackedFloat32Array([0.,.38,1.])
	contact.gradient.colors = PackedColorArray([Color("#211d22a8"),Color("#211d2248"),Color("#211d2200")])
	var floor_mat:ShaderMaterial = stage.view.floor_material
	floor_mat.set_shader_parameter("stock",stock)
	# A small orthographic silhouette pass uses the very same rig transforms as the main eye.
	shadows.transparent_bg = true
	shadows.render_target_update_mode = SubViewport.UPDATE_DISABLED
	shadows.size = Vector2i.ONE*384
	stage.add_child(shadows)
	shadows.world_3d = stage.world_3d
	shadows.add_child(lamp)
	lamp.environment = stage.eye.environment
	lamp.current = true
	lamp.cull_mask = 1
	lamp.basis = Basis.looking_at(-SUN.normalized(),Vector3.UP)
	floor_mat.set_shader_parameter("silhouettes",shadows.get_texture())

func frame(area:Rect2) -> void:
	center = game.unproject(game.camera.round()+area.get_center())
	age = game.clock-stage.view.round_started
	if directional:
		var span:float = (area.size/game.FLAT).length()+42.
		lamp.position = stage.to_world(center)+lamp.basis.z*660.
		lamp.set_orthogonal(span,.5,1500.)
		var mat:ShaderMaterial = stage.view.floor_material
		mat.set_shader_parameter("shadow_x",Vector2(lamp.basis.x.x,lamp.basis.x.z)/span)
		mat.set_shader_parameter("shadow_y",-Vector2(lamp.basis.y.x,lamp.basis.y.z)/span)
		shadows.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		shadows.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if region!=game.active_map:
		region = game.active_map
		compose()
	masks.clear()
	feet.clear()
	if game.guise.is_empty():foot(game.player,15)
	masks.append(game.player)
	for e in game.enemies:
		if e.hp>0 and stage.on_stage(e.p,45):
			masks.append(e.p)
			foot(e.p,20 if e.get("boss",false) else 12)
	for p in game.coop.teammates.values():
		masks.append(p)
		foot(p,11)
	for item in game.chests:
		if stage.on_stage(item.p):
			masks.append(item.p)
			foot(item.p,17)
	for tree in game.forest.walkers:foot(tree.p,12)
	for item in game.drops:
		if stage.on_stage(item.p):masks.append(item.p)

func foot(p:Vector2,r:float) -> void:
	var pos:Vector2 = game.screen_point(p)
	feet.append(Vector3(pos.x,pos.y,r))

func contacts() -> void:
	for item in feet:
		var extent := Vector2(item.z,item.z*.46)
		stage.view.draw_texture_rect(contact,Rect2(Vector2(item.x,item.y)-extent,extent*2.),false)

static func lift(seconds:float,large:=false) -> float:
	var curve:Array = HINGES.TREE if large else HINGES.SMALL
	var f := maxf(0.,seconds*60.)
	var i := int(f)
	if i>=curve.size()-1:return 1.
	return lerpf(curve[i],curve[i+1],f-i)

func unfold(p:Vector2,large:=false) -> float:
	if age>1.8:return 1.
	return lift(age-minf(p.distance_to(game.SPAWN)*.00132,.6),large)

func add_cut(p:Vector2,variant:int,scale:float,yaw:float) -> void:
	var key := Vector2i(p/CELL)
	if not clusters.has(key):clusters[key] = []
	clusters[key].append([p,GROUNDCOVER[region][variant],scale,yaw])

func compose() -> void:
	# This stream belongs to the illustration, never to encounters or loot.
	clusters.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 78903+region
	var clearings:Array = game.CAMPS+game.GATES+game.POOLS+[game.SPAWN]
	for route in game.PATHS:
		for i in range(1,route.size()):
			var start:Vector2 = route[i-1]
			var dir := start.direction_to(route[i])
			for j in range(0,int(start.distance_to(route[i])),39):
				var side := -1 if rng.randf()>.5 else 1
				var anchor := start+dir*(j+rng.randf_range(-7,7))+dir.orthogonal()*rng.randf_range(18,34)*side
				if game.road_distance(anchor)<16. or clearings.any(func(p):return anchor.distance_squared_to(p)<47.*47.):continue
				add_cut(anchor,rng.randi_range(0,2),rng.randf_range(.48,.86),rng.randf_range(-.65,.65))
				add_cut(anchor+dir*7,3,rng.randf_range(.43,.75),-.27)
	for y in range(32,int(game.MAP.y),74):
		for x in range(25,int(game.MAP.x),81):
			var point := Vector2(x+rng.randf_range(-24,24),y+rng.randf_range(-24,24))
			if game.road_distance(point)<38.:continue
			if clearings.any(func(p):return point.distance_squared_to(p)<78.*78.):continue
			if game.props.any(func(o):return o.kind<2 and point.distance_squared_to(o.p)<38.*38.):continue
			var scale := rng.randf_range(.69,1.10)
			var bias := rng.randf_range(-.46,.5)
			add_cut(point,4 if rng.randf()<.66 else 5,scale,bias)
			if rng.randf()<.5:add_cut(point+Vector2(18,5),1,scale*.75,bias)
			add_cut(point+Vector2(-16,7),rng.randi_range(0,3),scale*.84,bias)
	for p in clearings:
		for i in 4:
			var angle := i*1.4+.7
			var pos:Vector2 = p+Vector2.from_angle(angle)*rng.randf_range(39.,57.)
			if game.road_distance(pos)>20.:
				add_cut(pos,i%3,rng.randf_range(.78,1.14),.24)

func clearance(p:Vector2,scale:float) -> float:
	var fraction := 1.
	for entity in masks:
		var delta := p-entity
		if absf(delta.x)>48. or delta.y< -31. or delta.y>80.:continue
		var edge := maxf(absf(delta.x)-19.*scale,absf(delta.y-21.*scale)-29.*scale)
		fraction = minf(fraction,smoothstep(-2.,19.,edge))
	return fraction

func place(p:Vector2,kind:String,scale:float,yaw:float,copy:=false) -> void:
	var tall:bool=kind in TREES[region]
	var solid:bool=tall or kind==STONES[region]
	var f := unfold(p,tall)
	var sway:float = sin(game.clock*1.71+p.x*.067+p.y*.031)+.34*sin(game.clock*2.59+p.y)
	var pitch:float=(f-1.)*1.47
	if tall:
		var visible := 1. if copy else clearance(p,scale)
		pitch+=.66*(1.-visible)
		sway *= .038
	elif solid:
		sway = 0.
	else:
		sway *= .095
		if not copy:scale*=lerpf(.42,1.,smoothstep(6.,24.,p.distance_to(game.player)))
	var axis := Basis(Vector3.UP,yaw)*Basis(Vector3.BACK,sway)*Basis(Vector3.RIGHT,pitch)
	stage.instance(kind,Color.WHITE,stage.to_world(p),axis*scale)
	if solid:
		var marker:Vector3=stage.to_world(p)+axis*Vector3(0,14,2)*scale
		stage.instance("talisman",Color.WHITE,marker,axis*.82)
	foot(p,(19. if solid else 11.)*scale)

func prop_model(p:Vector2,kind:int,v:int,copy:=false) -> void:
	var yaw:float = sin(p.y)*.34
	match kind:
		0:place(p,TREES[region][v],1.05+.073*v,yaw,copy)
		1:place(p,STONES[region],.91+.066*v,yaw,copy)
		_:place(p,GROUNDCOVER[region][v],.66+.10*v,yaw,copy)

func scenery() -> void:
	var frustum:Rect2 = Rect2(center-PhoneFrame.bounds.size/game.FLAT*.5,PhoneFrame.bounds.size/game.FLAT)
	var rect := frustum.grow_individual(66,35,48,95)
	var small := frustum.grow(26)
	var lo := Vector2i(small.position/CELL)
	var hi := Vector2i(small.end/CELL)
	for y in range(lo.y,hi.y+1):
		for x in range(lo.x,hi.x+1):
			for spec in clusters.get(Vector2i(x,y),[]):
				if small.has_point(spec[0]) and (directional or spec[2]>=.71):
					place(spec[0],spec[1],spec[2],spec[3])
	for prop in game.props:
		if not (rect if prop.kind==0 else small).has_point(prop.p):continue
		if prop.has("plant_rank"):
			stage.spirit(prop,false)
			foot(prop.p,14.)
			continue
		prop_model(prop.p,prop.kind,prop.v)
	var stone:Vector2 = game.SPAWN+Vector2(-30,-19)
	if stage.on_stage(stone,44):
		waystone(stone)
	for pool in game.POOLS:
		if stage.on_stage(pool,48):spring(pool)
	trail()
	weather()

func waystone(stone:Vector2) -> void:
	var hinge := Basis(Vector3.UP,.24)*Basis(Vector3.RIGHT,(unfold(stone,true)-1.)*1.42)
	var base:Vector3=stage.to_world(stone)
	stage.instance("beacon",Color.WHITE,base,hinge)
	foot(stone,14)
	for side in [-1,1]:
		var pos := base+hinge*Vector3(side*10,25,1)
		var swing := hinge*Basis(Vector3.BACK,.18*sin(game.clock*2.7+side*.44))
		stage.instance("lantern",Color.WHITE,pos,swing*.61)

# Use the same parts and hinge locations for a disguise as for its target.
# Negative rig IDs are isolated from simulation entities.
func mimic(skin:Dictionary,p:Vector2,rig:int) -> void:
	var base:Vector3=stage.to_world(p)
	var axes:=Basis(Vector3.UP,atan2(game.SPAWN.x-p.x,game.SPAWN.y-p.y))
	var now:float=game.clock
	match skin.get("aspect","foe"):
		"prop":prop_model(p,int(skin.kind),clampi(int(skin.v),0,3),true)
		"gate":portal(-1,p)
		"stone":waystone(p)
		"pool":spring(p)
		"chest":
			foot(p,17.)
			stage.paint_site(skin,base,axes,1. if skin.open else 0.,now)
		"wall":
			var k:float=game.WALL_CELL/14.
			stage.instance("goldfold" if skin.get("metal",false) else "stonefold",Color.WHITE,base,Basis.from_scale(Vector3(k,.88,k)))
		"sword":
			var axis:=Vector3(.05,-1.,.05).normalized()
			stage.instance("whiteblade",Color.WHITE,base-axis*8.4,stage.blade_frame(axis,.1))
		"drop":
			stage.instance("seal",game.BLUEPRINTS[int(skin.id)].color,base+Vector3.UP*(7.+2.*sin(now*4)),Basis(Vector3.UP,now*2.),true)
		"mote":
			stage.paint_mote(base+Vector3.UP*5.,skin.tag,now)
		"ally":
			var heading:float=game.facing*.96
			stage.actor.pose(base,now,heading,float(game.walking),game.stride,heading,-1,0.,0.,"",0.,0.,0.,1.,true)
		"device":
			var copy:={"deployable":skin.device,"p":p,"ttl":3.0}
			match skin.device:
				"beacon":copy.merge({"timer":0.0,"charges":game.Details.BEACON.charges})
				"budlamp":copy.picked=0
				"shield":copy.merge({"r":game.Catalog.Program.STONE_SHIELD.radius,"stone_hp":game.Catalog.Program.STONE_SHIELD.capacity})
			stage.Devices.submit(stage,copy,now)
		"foe":
			var enemy:Dictionary=skin.duplicate()
			enemy.merge({"id":rig,"p":p,"phase":0.,"flash":0.,"charge":0.,"face":game.facing,"attack":0.},true)
			foot(p,20 if skin.get("boss",false) else 12)
			stage.sync_guard(enemy,stage.frame_dt)

func water(point:Vector2) -> void:
	var view = stage.view
	view.draw_set_transform(point,0,game.FLAT)
	var palette := [Color("#153a4b"),Color("#1a6576"),Color("#2b899b"),Color("#40a9a8")]
	for i in 4:
		view.draw_circle(Vector2.ZERO,34.-i*5.+cos(game.clock*1.73+i),palette[i],true,-1.,true)
	view.draw_set_transform(Vector2.ZERO)
	view.draw_line(point-Vector2(4,0),point+Vector2(4,0),Color("#d3ffe4"),2.5,true)
	view.draw_line(point-Vector2(0,4),point+Vector2(0,4),Color("#d3ffe4"),2.5,true)

func spring(pool:Vector2) -> void:
	var now:float=game.clock
	stage.instance("well",Color.WHITE,stage.to_world(pool),Basis.IDENTITY)
	for j in 3:
		var bud:Vector2=pool+Vector2.from_angle(1.+j*2.2)*25.
		var tilt:=Basis(Vector3.BACK,.12*sin(now*2.+j))*Basis(Vector3.RIGHT,(unfold(pool)-1.)*1.37)
		stage.instance("lotus",Color.WHITE,stage.to_world(bud,.94+.46*sin(now*2.6+j)),tilt*(.75+.13*j))
	for j in 6:
		var p:=pool+Vector2.from_angle(j*1.046+now*.07)*18.
		var axis:=Basis(Vector3.RIGHT,-PI*.5)*(.57+.26*sin(now*2.+j))
		stage.instance("ripple",Color.WHITE,stage.to_world(p,.5),axis)

func trail() -> void:
	if game.order_flash<=0 or game.waypoint>=game.waypoints.size():return
	var distance:float=10.+(game.ORDER_PULSE-game.order_flash)*66.
	var start:Vector2=game.player
	for i in range(game.waypoint,game.waypoints.size()):
		var end:Vector2=game.waypoints[i]
		var length:=start.distance_to(end)
		var dir:=start.direction_to(end)
		var axes:=Basis(Vector3.UP,atan2(dir.x,dir.y))*Basis(Vector3.RIGHT,PI*.5)
		while distance<length:
			var p:=start+dir*distance
			if stage.on_stage(p):
				var scale:float=.61*smoothstep(.0,.144,game.order_flash)
				stage.instance("sunpath",Color.WHITE,stage.to_world(p,1.1),axes*scale)
			distance+=19.
		distance-=length
		start=end

func weather() -> void:
	var now:float=game.clock
	for i in (26 if directional else 13):
		var seed := i*.618034
		var fall := fposmod(now*.18+seed,1.)
		var p := Vector2(i*182.8+now*11.+cos(i+now*1.24)*7.,i*93.29+now*4.7)
		p = center+(p-center+Vector2(350,290)).posmodv(Vector2(700,580))-Vector2(350,290)
		var size := (.52+.29*absf(cos(seed*5)))*sin(fall*PI)
		if size<.07:continue
		var axis:=Basis(Vector3.UP,i+now*2.4)*Basis(Vector3.BACK,seed+now*1.1)
		stage.instance("snowchip" if region==2 else "petal",Color.WHITE,stage.to_world(p,72*(1-fall)),axis*size)

func portal(index:int,gate:Vector2=Vector2.ZERO) -> void:
	if index>=0:gate=game.GATES[index]
	var f:=unfold(gate,true)
	var foot:Vector3=stage.to_world(gate)
	var t:float=game.clock
	var progress:float=1.-game.extraction/game.EXTRACT_TIME if game.extract_gate==index and game.extraction>0 else 0.
	var axes:=Basis(Vector3.UP,.12*sin(gate.x))*Basis(Vector3.RIGHT,(f-1.)*1.43)
	stage.instance("foldgate",Color.WHITE,foot,axes)
	for s in [-1,1]:
		self.foot(gate+Vector2(s*25,0),12)
		var swing:float=.14*sin(t*2.65+s*.57)+progress*.36*s
		stage.instance("lantern",Color.WHITE,foot+axes*Vector3(s*34,47,2),axes*Basis(Vector3.BACK,swing))
		stage.instance("talisman",Color.WHITE,foot+axes*Vector3(s*14,42,2),axes*Basis(Vector3.BACK,swing*1.43)*.74)
	var pivot:=foot+axes.y*20.
	for i in 2:
		var spin:=axes*Basis(Vector3.BACK,(t*.37+progress*TAU)*(1. if i else -1.))*Basis(Vector3.RIGHT,PI*.5)
		var r:float=12.+i*4.-progress*5.
		stage.instance("ring",Color("#7cf6d8") if i else Color("#ffe396"),pivot,spin*r,true)
		for j in 4:
			var a:=spin*Basis(Vector3.UP,j*PI*.5)
			stage.instance("seal",Color("#9dfecf"),pivot+a.x*r,a*Basis(Vector3.RIGHT,-PI*.5)*.31,true)
