extends "res://hud.gd"

const Roles = preload("res://role_slots.gd")
const SETUP := Rect2(416,14,50,23)
const ENTER := Rect2(346,226,114,28)
const LEAVE := Rect2(284,226,56,28)
const SCENE := Rect2(0,0,270,270)
const HILLS := preload("res://art/hillside.png")
const Preview = preload("res://art/portrait.gd")
var figure:Preview
var display_title := SystemFont.new()
var shade := GradientTexture2D.new()
var dragging_hero := false
var touch_id := -1
var last_x := 0.
var leaves := 0.
var selected := 0
var touch_controls := false
var cards := []
var entering := false
var notice := {}
var state := "roles"
var profile := {"data":{}}
var mix_panel := preload("res://sound_settings.gd").new()
var music := preload("res://music_director.gd").new()
var preview_sound := AudioStreamPlayer.new()

func _ready() -> void:
	if OS.has_feature("huangyuan_3d"):
		get_window().title="荒原 · 开发版"
		# Older launchers don't pass --screen. Only place the window on first entry.
		if not get_tree().has_meta("display_selected") and DisplayServer.get_name()!="headless":
			get_tree().set_meta("display_selected",true)
			var primary:=DisplayServer.get_primary_screen()
			if DisplayServer.get_screen_count()>1 and get_window().current_screen==primary:
				get_window().current_screen=1 if primary==0 else 0
	touch_controls = DisplayServer.is_touchscreen_available()
	super._ready()
	display_title.font_names=PackedStringArray(["KaiTi","STKaiti","SimSun","Microsoft YaHei"])
	if DisplayServer.get_name()!="headless":
		figure=Preview.new()
		add_child(figure)
		figure.mount()
	shade.fill=GradientTexture2D.FILL_RADIAL
	shade.fill_from=Vector2(.5,.5)
	shade.fill_to=Vector2(.5,1.)
	shade.gradient=Gradient.new()
	shade.gradient.colors=PackedColorArray([Color("#10211eda"),Color("#10211e00")])
	for i in Roles.PATHS.size():
		cards.append(Roles.summary(i,get_tree().get_meta("client_account",{}).get("name","")))
	selected = clampi(get_tree().get_meta("last_role",0),0,cards.size()-1)
	if get_tree().has_meta("role_notice"):
		notice = get_tree().get_meta("role_notice")
		get_tree().remove_meta("role_notice")
	add_child(music)
	add_child(preview_sound)
	preview_sound.bus = &"Effects"
	preview_sound.volume_db = -13
	mix_panel.game = self
	add_child(mix_panel)
	mix_panel.setup(Roles.SETTINGS)
	sync_mouse_mode()

func sync_mouse_mode() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func cue(_id: String) -> void:
	if preview_sound.stream==null:
		preview_sound.stream = preload("res://seal_audio.gd").voice("alarm_disc")
	preview_sound.play()

func row(i: int) -> Rect2:
	return Rect2(282,57+i*52,182,49)

func enter_area(i:int)->Rect2:
	var r:=row(i)
	return Rect2(r.end.x-40,r.position.y,40,r.size.y)

func enter_role() -> void:
	if entering:
		return
	if not cards[selected].valid or notice.get("slot",-1)==selected:
		cards[selected] = Roles.summary(selected,get_tree().get_meta("client_account",{}).get("name",""))
		if not cards[selected].valid:
			notice = {"slot":selected,"text":"读不到存档，请修复文件后重试。"}
			return
	entering = true
	get_tree().set_meta("selected_role",selected)
	get_tree().set_meta("last_role",selected)
	if get_tree().change_scene_to_file("res://main.tscn")!=OK:
		entering = false
		get_tree().remove_meta("selected_role")
		notice = {"slot":selected,"text":"无法进入仓库，请重启游戏再试。"}

func _input(e: InputEvent) -> void:
	if entering:return
	var p:=get_global_mouse_position()
	var down:=false
	var up:=false
	var motion:=false
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		touch_controls=true
		p=get_global_transform_with_canvas().affine_inverse()*e.position
		if e is InputEventScreenTouch and e.pressed and touch_id==-1:
			touch_id=e.index
			down=true
		elif e.index!=touch_id:return
		elif e is InputEventScreenDrag:
			motion=true
		else:
			touch_id=-1
			up=true
	elif e is InputEventMouse:
		if e.device==InputEvent.DEVICE_ID_EMULATION or touch_id!=-1:return
		p=get_global_transform_with_canvas().affine_inverse()*e.position
		motion=e is InputEventMouseMotion
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			down=e.pressed
			up=not down
	if up:dragging_hero=false
	if mix_panel.visible:
		dragging_hero=false
		if e is InputEventKey and e.pressed and not e.echo:
			mix_panel.keypress(e.physical_keycode)
		elif motion and mix_panel.dragging:
			mix_panel.slide(p.x)
		elif down or up:
			mix_panel.pointer(p,down)
		get_viewport().set_input_as_handled()
		return
	if motion and dragging_hero and figure:
		figure.turn(p.x-last_x)
		last_x=p.x
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE: mix_panel.open()
			KEY_UP, KEY_DOWN: selected = posmod(selected+(-1 if e.physical_keycode==KEY_UP else 1),cards.size())
			KEY_ENTER, KEY_KP_ENTER: enter_role()
			KEY_F11: mix_panel.controls[2] = not mix_panel.saved_controls[2]; mix_panel.close(true)
	elif down:
		if SCENE.has_point(p):
			dragging_hero=true
			last_x=p.x
		elif SETUP.has_point(p):
			mix_panel.open()
		elif LEAVE.has_point(p):
			get_tree().quit()
		elif ENTER.has_point(p):
			enter_role()
		else:
			for i in cards.size():
				if row(i).has_point(p):
					var enter_here:=selected==i and enter_area(i).has_point(p)
					selected = i
					if enter_here or (e is InputEventMouseButton and e.double_click):
						enter_role()
					break
	queue_redraw()

func _process(dt: float) -> void:
	if DisplayServer.get_name()!="headless":
		music.update_music(dt,state,Vector2.ZERO,[],mix_panel.enabled)
	if figure and not mix_panel.visible:
		leaves+=dt
		figure.animate(dt,selected,mix_panel.saved_detail)
	queue_redraw()

func floating_leaves() -> void:
	for i in 8:
		var progress:=fposmod(leaves*(.096+i*.006)+.38*i,1.)
		var angle:=i*2.62+progress*10.
		var x:=48.+fmod(i*57.,162.)+26.*sin(angle*.66)-31.*progress
		var p:=Vector2(x,-8+progress*268.+11.*cos(angle))
		var vein:=Vector2.from_angle(angle*.52+1.3)*(3.7+i%3)
		var fold:=vein.orthogonal()*.55*cos(angle)
		var alpha:=smoothstep(0.,.14,progress)*(1.-smoothstep(.74,.88,progress))
		draw_colored_polygon(PackedVector2Array([p-vein,p+fold,p+vein]),Color("#b73720",alpha))
		draw_colored_polygon(PackedVector2Array([p-vein,p-fold*.7,p+vein]),Color("#ff8241",alpha))

func _draw() -> void:
	var bg:=Color("#10231f")
	var cursor:=get_global_mouse_position()
	box(0,0,480,270,bg)
	draw_texture_rect(HILLS,SCENE,false)
	floating_leaves()
	if figure:
		draw_texture_rect(shade,Rect2(52,208,114,22),false,Color(1,1,1,.65))
		draw_texture_rect(shade,Rect2(84,211,68,16),false)
		draw_texture_rect(figure.get_texture(),SCENE,false)
	draw_line(Vector2(270,0),Vector2(270,270),Color("#b8995b"),.7,true)
	draw_string(display_title,Vector2(286,37),"荒原",HORIZONTAL_ALIGNMENT_LEFT,-1,27,Color("#ffe1a4"))
	draw_line(Vector2(286,48),Vector2(461,48),LINE,.45,true)
	var settings_hover:=SETUP.has_point(cursor)
	var knob:=SETUP.get_center()-Vector2(13,0)
	for i in 3:
		var axis:=knob+Vector2(0,(i-1)*3.8)
		var c:=MINT if settings_hover else SOFT
		draw_line(axis-Vector2(5,0),axis+Vector2(5,0),c,.78,true)
		draw_circle(axis+Vector2(2 if i==1 else -2,0),1.31,c,true,-1,true)
	center("设置",SETUP.get_center().x+6,29,10,MINT if settings_hover else SOFT)
	for i in cards.size():
		var r:=row(i)
		var slot:Dictionary=cards[i]
		var y:=r.position.y
		var active:=selected==i
		var failed:bool=notice.get("slot",-1)==i
		var accent:=GOLD if i==Roles.SHOWCASE else MINT
		if not slot.valid or failed:accent=EMBER
		if active or r.has_point(cursor):
			draw_rect(r,Color(accent,.105 if active else .047))
		if active:
			draw_line(r.position+Vector2(0,3),r.position+Vector2(0,46),accent,1.65,true)
			var middle:=enter_area(i).get_center()+Vector2(6,0)
			draw_polyline(PackedVector2Array([middle+Vector2(-2,-4),middle+Vector2(2,0),middle+Vector2(-2,4)]),accent,1.35,true)
		if i<cards.size()-1:
			draw_line(Vector2(290,y+50.4),Vector2(457,y+50.4),Color(LINE,.51),.39,true)
		label(Roles.NAMES[i],295,y+20,13,accent if active or i==Roles.SHOWCASE else WHITE)
		var detail:="新角色，从基础刻印开始"
		if i==Roles.SHOWCASE:
			detail="刻印自动补齐，保留功法进度"
		elif slot.valid and slot.exists:
			detail="%d 枚刻印   ·   %d 部功法"%[slot.items,slot.books]
		if not slot.valid:detail="读不到存档，原文件未修改"
		if failed:detail=notice.text
		if failed and type.get_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x>155.:
			var lines:=type.get_multiline_string_size(detail,HORIZONTAL_ALIGNMENT_LEFT,155.,8)
			draw_multiline_string(type,Vector2(295,y+31),detail,HORIZONTAL_ALIGNMENT_LEFT,155.,8 if lines.y<24 else 7,2,EMBER)
		else:
			bounded_label(detail,295,y+36,155,9,SOFT if slot.valid and not failed else EMBER)
	var action:="进入仓库" if cards[selected].exists else ("开始试玩" if selected==Roles.SHOWCASE else "创建角色")
	if not cards[selected].valid or notice.get("slot",-1)==selected:action="重试"
	var color:=GOLD if selected==Roles.SHOWCASE else MINT
	draw_rect(ENTER,color.lightened(.18) if ENTER.has_point(cursor) else color)
	center(action,ENTER.get_center().x,ENTER.get_center().y+4,11,INK)
	center("退出",LEAVE.get_center().x,LEAVE.get_center().y+4,10,WHITE if LEAVE.has_point(cursor) else SOFT)
