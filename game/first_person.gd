extends "res://field_art.gd"

# Combat remains in map units. Project both the effect plane and the upright sprites
# with the same focal length so a ground marker stays under its target.
const FOCAL := 224.0
const CENTER := Vector2(240,135)
const RANGE := 630.0
const SCENERY := preload("res://art/sprites.png")
const Stage = preload("res://art/battle_stage.gd")
var stage := Stage.new()
const HAND := preload("res://art/poses.png")
const CRAGS := preload("res://art/cliffs.png")
var banks := PackedVector2Array()
var hand_swing := 0.0
var hand_lift := 0.0
var two_hands := false
var pose := 0
var forward := Vector2.RIGHT
var movement := Vector2.ZERO
var pitch := 0.0
var horizon := 135.0
var altitude := 16.0
var base_angle := 0.0
var walk_mix := 0.0
var landscape := ColorRect.new()
var surface := ShaderMaterial.new()
var ground := SubViewport.new()
var objects: Array[Dictionary] = []
var marked: Dictionary = {}
var fog := Color("#eac692")
var last_map := -1

func install(art:Node2D) -> void:
	add_child(stage)
	stage.setup(self)
	ground.size = Vector2i(480,270)
	ground.disable_3d = true
	ground.render_target_update_mode = SubViewport.UPDATE_DISABLED
	ground.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	add_child(ground)
	art.floor_pass = true
	ground.add_child(art)
	surface.shader = preload("res://art/horizon.gdshader")
	surface.set_shader_parameter("field",ground.get_texture())
	surface.set_shader_parameter("sky",preload("res://art/ring.png"))
	surface.set_shader_parameter("gravel",preload("res://art/gravel.png"))
	surface.set_shader_parameter("flat_scale",game.FLAT)
	surface.set_shader_parameter("map_size",game.MAP)
	surface.set_shader_parameter("focal",FOCAL)
	landscape.material = surface
	landscape.show_behind_parent = true
	landscape.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(landscape)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func orient(direction:Vector2) -> void:
	forward = direction
	base_angle = direction.angle()
	pitch = 0
	movement = Vector2.ZERO
	marked = {}
	walk_mix = 0
	hand_lift = 0
	two_hands = false

func turn(delta:Vector2) -> void:
	hand_swing = clampf(hand_swing-delta.x*25,-6,6)
	forward = Vector2.from_angle(forward.angle()+delta.x)
	pitch = clampf(pitch-delta.y,-0.64,0.48)

func relative_direction(axis:Vector2) -> Vector2:
	# Positive horizontal input must match project_eye() and the ground shader.
	var right:=Vector2(-forward.y,forward.x)
	return right*axis.x-forward*axis.y

func read_controls(dt:float) -> void:
	hand_swing *= exp(-dt*9)
	var charging:bool = game.charged_cast(game.armed_item)
	var performing:bool = game.gesture>0 or charging
	hand_lift = move_toward(hand_lift,1 if performing else 0,dt*(13 if performing else 6))
	if performing:
		two_hands = charging or game.gesture_kind in ["conduct","gather","fold","sweep","plant"]
		var phase := 1-clampf(game.gesture/maxf(.01,game.gesture_span),0,1)
		if charging:pose = 1 if game.focus_amount()<.6 else 3
		else:pose = 1 if phase<.2 else (3 if game.gesture_kind in ["conduct","fold"] else 2)
	elif hand_lift<.5:pose=0
	var old := movement
	movement = Vector2.ZERO
	if not game.inventory_open and not game.mix_panel.visible and not game.touch_controls and get_window().has_focus():
		movement = Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
				int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W))).limit_length()
		turn(Vector2(int(Input.is_key_pressed(KEY_RIGHT))-int(Input.is_key_pressed(KEY_LEFT)),
				int(Input.is_key_pressed(KEY_DOWN))-int(Input.is_key_pressed(KEY_UP))) * dt*1.9)
	if movement!=Vector2.ZERO:
		if game.extraction>0:game.cancel_extraction("主动移动")
		if not game.voyage.is_empty() and game.voyage.phase!="landing":game.cancel_voyage("主动移动")
	elif old!=Vector2.ZERO and not game.wing.has("line_end"):
		game.waypoints.clear()
	walk_mix = move_toward(walk_mix,float(game.walking),dt*6)

func target() -> Vector2:
	var length := clampf(altitude/maxf(.01,-pitch),12,420)
	var ray:Dictionary = game.trace_ray(game.player,forward,length,1)
	marked = {}
	if not ray.hits.is_empty():
		var foe:Dictionary = ray.hits[0].unit
		var distance:float = game.player.distance_to(foe.p)
		if altitude+pitch*distance <= (47 if foe.get("boss",false) else 30):
			marked = foe
			return foe.p
	if not ray.get("prop",{}).is_empty():return ray.prop.p
	if not ray.tile.is_empty():return ray.tile.box.get_center()
	return ray.end

func refresh() -> void:
	if not visible or game.terrain==null:return
	horizon = CENTER.y+pitch*FOCAL+sin(game.stride*0.5)*walk_mix
	altitude = 16.0+flight_height(game.wing_pose_time())
	ground.render_target_update_mode = SubViewport.UPDATE_ONCE
	if last_map!=game.active_map or surface.get_shader_parameter("terrain")!=game.terrain:
		last_map = game.active_map
		fog = [Color("#dec49f"),Color("#e4ad75"),Color("#a7c7cf")][last_map]
		surface.set_shader_parameter("terrain",game.terrain)
		surface.set_shader_parameter("haze",fog)
		banks.clear()
		# Decoration follows roads without changing map generation or combat RNG.
		for route in game.PATHS:
			for i in range(1,route.size()):
				var start:Vector2 = route[i-1]
				var end:Vector2 = route[i]
				var dir := start.direction_to(end)
				for j in range(0,int(start.distance_to(end)),21):
					var side := 1 if j%2 else -1
					banks.append(start+dir*j+dir.orthogonal()*side*(21+sin(start.x+j)*7))
	if landscape.size!=PhoneFrame.bounds.size or landscape.position!=PhoneFrame.bounds.position:
		landscape.position = PhoneFrame.bounds.position
		landscape.size = PhoneFrame.bounds.size
		surface.set_shader_parameter("corner",landscape.position)
		surface.set_shader_parameter("extent",landscape.size)
	surface.set_shader_parameter("origin",game.player)
	surface.set_shader_parameter("camera",game.camera.round())
	surface.set_shader_parameter("forward",forward)
	surface.set_shader_parameter("horizon",horizon)
	surface.set_shader_parameter("altitude",altitude)
	surface.set_shader_parameter("yaw",forward.angle()-base_angle)
	target()
	stage.refresh()
	queue_redraw()

func project_eye(world:Vector2, height:float) -> Vector2:
	var offset:Vector2 = world-game.player
	var depth := forward.dot(offset)
	if depth<2:return Vector2(-9999,-9999)
	return Vector2(CENTER.x,horizon)+Vector2(forward.cross(offset),altitude-height)*FOCAL/depth

func gather(kind:StringName, world:Vector2, data:Dictionary, radius:=20.0) -> void:
	var offset:Vector2 = world-game.player
	var depth := forward.dot(offset)
	if depth<2 or depth>RANGE:return
	var side := forward.cross(offset)
	if absf(side)>depth*PhoneFrame.bounds.size.x/(2*FOCAL)+radius:return
	objects.append({"kind":kind,"depth":depth,"side":side,"data":data})

func _draw() -> void:
	if game==null or game.terrain==null or game.state=="logistics":return
	objects.clear()
	for tuft in banks:
		if game.player.distance_squared_to(tuft)<33000:gather(&"reed",tuft,{"seed":tuft.x},10)
	for i in game.CAMPS.size():
		if i%3==0:gather(&"arch",game.CAMPS[i]+Vector2(45,-64),{},84)
		else:gather(&"rocks",game.CAMPS[i]+Vector2(-38,64),{},48)
	for prop in game.props:
		if prop.kind<2:gather(&"prop",prop.p,prop,50)
		elif game.player.distance_squared_to(prop.p)<34000:gather(&"herb",prop.p,prop,6)
	objects.sort_custom(func(a,b):return a.depth>b.depth)
	for entry in objects:paint(entry)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	draw_texture_rect(stage.get_texture(),PhoneFrame.bounds,false)
	draw_health()
	air()
	if game.state=="play" and not game.inventory_open:cast_view()

func bar(p:Vector2,unit:Dictionary,width:float,color:Color) -> void:
	var fraction := clampf(unit.hp/maxf(1,unit.max_hp),0,1)
	draw_rect(Rect2(p-Vector2(width/2,1),Vector2(width,2)),INK)
	draw_rect(Rect2(p-Vector2(width/2-.4,.55),Vector2((width-.8)*fraction,1.1)),color)

func paint(entry:Dictionary) -> void:
	var data:Dictionary = entry.data
	var z:float = entry.depth
	var k := FOCAL/z
	var foot := Vector2(CENTER.x+entry.side*k,horizon+altitude*k)
	var tone := Color.WHITE.lerp(fog,smoothstep(80,590,z)*.50)
	tone.a = 1-smoothstep(110,460,z)
	if entry.kind==&"arch":tone.a=1-smoothstep(190,RANGE,z)
	if tone.a<=0:return
	draw_set_transform(foot,0,Vector2.ONE*k)
	var t:float = game.clock
	match entry.kind:
		&"rocks":
			if z>45:
				tone.a*=smoothstep(45,105,z)
				draw_texture_rect_region(CRAGS,Rect2(-48,-52,96,55),Rect2(0,98,624,432),tone)
		&"arch":
			if z>66:
				tone.a*=smoothstep(66,123,z)
				draw_texture_rect_region(CRAGS,Rect2(-65,-130,130,132),Rect2(0,589,626,635),tone)
		&"reed":
			var h := 5+2.6*sin(data.seed)
			tone *= Color("#c7c799")
			draw_texture_rect_region(CRAGS,Rect2(-h+sin(t*2.2+data.seed)*.45,-h,2*h,h+1),Rect2(634,119,614,410),tone)
		&"prop":
			var tree:bool = data.kind==0
			var h:float = 68+data.v*7 if tree else 28+data.v*3
			oval(Vector2(-4,0),18 if tree else 12,4,Color(INK,.36*tone.a))
		&"herb":
			for j in 5:
				var dx := j-2
				var top := Vector2(dx*1.7+sin(t+data.p.x)*.5,-2-absf(sin(j*7.0))*3)
				draw_line(Vector2(dx,0),top,Color("#a09a59") if j%2 else Color("#526044"),.6)

func draw_health() -> void:
	for label in game.coop.teammates:
		var world:Vector2=game.coop.teammates[label]
		if stage.on_stage(world):draw_string(game.hud.type,project_eye(world,30)-Vector2(30,0),label,HORIZONTAL_ALIGNMENT_CENTER,60,7,TEAL)
	for prop in game.props:
		if prop.has("hp") and prop.hp<prop.max_hp and stage.on_stage(prop.p):
			bar(project_eye(prop.p,26),prop,18,GOLD)
	for e in game.enemies:
		if e.hp<=0 or not stage.on_stage(e.p):continue
		var boss:bool=e.get("boss",false)
		if e.p.distance_to(game.player)>145 and not boss and not is_same(e,marked):continue
		var head := project_eye(e.p,57 if boss else 38)
		if head.x<0 or head.x>480:continue
		head.y=maxf(32,head.y)
		bar(head,e,43 if boss else 23,Color("#ff7549"))
		if e.has("swing") or e.get("charge",0)>0:
			draw_arc(head+Vector2(0,7),4,PI,TAU,12,Color("#ffcc67"),1)
	for wall in game.walls:
		var p:Vector2=wall.box.get_center()
		if wall.hp>0 and stage.on_stage(p):bar(project_eye(p,24),wall,15,GOLD)

func air() -> void:
	var t:float = game.clock
	for i in 44:
		var u := fposmod(i*.618+t*(.012+i%4*.004)-forward.angle()/TAU,1)
		var v := fposmod(i*.347+t*(.043+i%3*.018),1)
		var pos := Vector2(CENTER.x+(u-.5)*1550+sin(v*10)*9,horizon+v*310-170)
		if PhoneFrame.bounds.has_point(pos):
			var d := Vector2(cos(t*2+i)*2,sin(t*3+i))
			draw_line(pos-d,pos+d,Color("#e47437d0") if i%4==0 else Color("#ffe1a38a"),1)
	for hit in game.hit_labels:
		var point := project_eye(hit.p,24)-Vector2(0,hit.age*21)
		if PhoneFrame.bounds.has_point(point):
			var value := str(hit.prefix)+str(roundi(hit.amount))
			draw_string_outline(game.hud.type,point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,10,3,INK)
			draw_string(game.hud.type,point,value,HORIZONTAL_ALIGNMENT_LEFT,-1,10,hit.color)

func draw_hand(left:bool) -> void:
	var t:float = game.clock
	var force := sin(PI*clampf(game.gesture/maxf(.01,game.gesture_span),0,1))
	var focus:float = game.focus_amount()
	var cycle:float = game.stride*.29
	var sway := Vector2(sin(cycle)*6,cos(cycle*2)*5)*walk_mix
	var frame := (0 if pose==3 else 3) if left else pose
	var sign_x := -1.0 if left else 1.0
	var angle := .045*sin(t*2.3)+.07*walk_mix*sin(cycle)+.018*hand_swing+.19*force-.14*focus
	var corner := PhoneFrame.bounds.end
	if left:corner.x=PhoneFrame.bounds.position.x
	var rise := smoothstep(0,1,hand_lift)
	corner += Vector2(5*sign_x+hand_swing,26+sin(t*2.5)*3+140*(1-rise))+sway
	var span := (94.0 if left else 107.0)+force*31+focus*21
	draw_set_transform(corner,angle*sign_x,Vector2(sign_x,1))
	var sheet := HAND.get_size()/2
	var source := Rect2(Vector2(frame%2,frame>>1)*sheet+Vector2(2,2),sheet-Vector2(4,4))
	draw_texture_rect_region(HAND,Rect2(-span,-span,span,span),source)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if left:return
	var rune := corner+Vector2(-.68,-.88).rotated(angle)*span
	if force>.05 or focus>0 or pose==3:
		var ink:Color = game.gesture_color if force>.05 else GOLD
		var r := 4+focus*11+force*9
		for i in 8:
			var a := t*3+i*TAU/8
			draw_arc(rune,r,a,a+.49,6,ink,.9)
			draw_line(rune+Vector2.from_angle(a)*r,rune+Vector2.from_angle(a)*(r+force*9),ink,.8)

func cast_view() -> void:
	if hand_lift>0:
		draw_hand(false)
		if two_hands:draw_hand(true)
	var color := Color("#ff8660") if not marked.is_empty() else Color("#fff8e0")
	for i in 4:
		var ray := Vector2.from_angle(PI*.5*i)
		draw_line(CENTER+ray*3,CENTER+ray*7,INK,2)
		draw_line(CENTER+ray*3,CENTER+ray*7,color,1)
	draw_circle(CENTER,1,color)
	if game.hurt>0:
		var incoming:Vector2 = -game.impact_dir
		var bearing := atan2(-forward.dot(incoming),forward.cross(incoming))
		draw_arc(CENTER,52,bearing-.46,bearing+.46,18,Color(1,.25,.13,clampf(game.hurt*5,0,1)),3)
