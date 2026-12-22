extends "res://hud.gd"

const Roles = preload("res://role_slots.gd")
const SETUP := Rect2(397,15,63,21)
const ENTER := Rect2(350,231,110,24)
const LEAVE := Rect2(20,231,64,24)
const PALETTES := [Color("#82cec4"),Color("#a7c779"),Color("#f1c46f")]
const FIGURE := ["   oooo   ","  obbbbo  ","  odssdo  ","   sasa   ","   oss    ","  otttto  "," ottettto "," osstttso ","   obbo   ","  ob  bo  "]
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
	return Rect2(20,67+i*49,440,44)

func enter_area(i:int)->Rect2:
	var r:=row(i)
	return Rect2(r.end.x-40,r.position.y,40,r.size.y)

func enter_role() -> void:
	if entering:
		return
	if not cards[selected].valid or notice.get("slot",-1)==selected:
		cards[selected] = Roles.summary(selected,get_tree().get_meta("client_account",{}).get("name",""))
		if not cards[selected].valid:
			notice = {"slot":selected,"text":"存档仍无法读取。修复原文件后可重试。"}
			return
	entering = true
	get_tree().set_meta("selected_role",selected)
	get_tree().set_meta("last_role",selected)
	if get_tree().change_scene_to_file("res://main.tscn")!=OK:
		entering = false
		get_tree().remove_meta("selected_role")
		notice = {"slot":selected,"text":"无法载入游戏，请重新安装试玩版。"}

func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		touch_controls = true
	if entering:
		return
	var p := get_global_mouse_position()
	if mix_panel.visible:
		if e is InputEventKey and e.pressed and not e.echo:
			mix_panel.keypress(e.physical_keycode)
		elif e is InputEventMouseMotion and mix_panel.dragging:
			mix_panel.slide(p.x)
		elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			mix_panel.pointer(p,e.pressed)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_ESCAPE: mix_panel.open()
			KEY_UP, KEY_DOWN: selected = posmod(selected+(-1 if e.physical_keycode==KEY_UP else 1),cards.size())
			KEY_ENTER, KEY_KP_ENTER: enter_role()
			KEY_F11: mix_panel.controls[2] = not mix_panel.saved_controls[2]; mix_panel.close(true)
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		if SETUP.has_point(p):
			mix_panel.open()
		elif LEAVE.has_point(p):
			get_tree().quit()
		elif ENTER.has_point(p):
			enter_role()
		else:
			for i in cards.size():
				if row(i).has_point(p):
					var enter_here:=touch_controls and selected==i and enter_area(i).has_point(p)
					selected = i
					if enter_here or e.double_click:
						enter_role()
					break
	queue_redraw()

func _process(dt: float) -> void:
	if DisplayServer.get_name()!="headless":
		music.update_music(dt,state,Vector2.ZERO,[],mix_panel.enabled)
	queue_redraw()

func portrait(x: int, y: int, role: int) -> void:
	var accent: Color = PALETTES[role]
	var colors := {"o":INK,"b":Color("#42404b"),"d":Color("#b6c2bc"),"s":Color("#d7a47c"),"a":INK,"t":accent.darkened(0.28),"e":accent}
	box(x+5,y+30,24,2,INK)
	for j in FIGURE.size():
		for i in FIGURE[j].length():
			var pixel: String = FIGURE[j][i]
			if colors.has(pixel):
				box(x+i*3,y+j*3,3,3,colors[pixel])
	if role==1:
		box(x+4,y+4,22,3,accent)
	elif role==2:
		box(x+6,y+2,19,3,accent)
		for i in 3:
			box(x+6+i*8,y-1,3,4,accent)

func _draw() -> void:
	box(0,0,480,270,Color("#122420"))
	box(0,0,480,46,Color("#182d29"))
	box(20,45,440,1,LINE)
	label("荒原" if OS.has_feature("huangyuan_3d") else "五行边境",20,32,22,GOLD)
	label("开发版" if OS.has_feature("huangyuan_3d") else "试玩版",76 if OS.has_feature("huangyuan_3d") else 124,31,10,SOFT)
	settings_button(SETUP)
	label("选择角色",21,61,10,WHITE)
	label("本地存档",419,61,9,SOFT)
	for i in cards.size():
		var r := row(i)
		var accent: Color = PALETTES[i]
		var slot: Dictionary = cards[i]
		draw_rect(r,Color("#2c4039") if i==selected else Color("#1b302e"))
		if selected==i or r.has_point(get_global_mouse_position()):
			draw_rect(r,accent if i==selected else LINE,false,1)
		box(20,r.position.y,3,r.size.y,accent)
		portrait(31,int(r.position.y)+8,i)
		label(Roles.NAMES[i],75,r.position.y+19,14,WHITE)
		var detail := "从基础刻印开始" if i!=Roles.SHOWCASE else "全图谱刻印、配方与九转功法"
		if not slot.valid:
			detail = "存档无法读取，原文件未修改"
		elif slot.exists:
			detail = "仓库 %d 枚刻印   ·   已习得 %d 部功法"%[slot.items,slot.books]
		var failed: bool = notice.get("slot",-1)==i
		if failed:
			detail = notice.text
		bounded_label(detail,76,r.position.y+34,301,9,SOFT if slot.valid and not failed else EMBER)
		var direct:=touch_controls and i==selected
		label("全解锁试玩" if i==Roles.SHOWCASE else ("已有角色" if slot.exists else "新角色"),358 if direct else 385,r.position.y+25,10,accent)
		if direct:
			var a:=enter_area(i)
			draw_rect(a,Color(accent,.12))
			var p:=a.get_center()
			draw_polyline(PackedVector2Array([p+Vector2(-3,-5),p+Vector2(2,0),p+Vector2(-3,5)]),accent,2)
	box(20,221,440,1,LINE)
	end_button(LEAVE,"退出",SOFT)
	var action := "进入仓库" if cards[selected].exists else ("开始试玩" if selected==Roles.SHOWCASE else "创建角色")
	end_button(ENTER,"重新尝试" if not cards[selected].valid or notice.get("slot",-1)==selected else action,PALETTES[selected])
