extends "res://hud.gd"

const BUSES := ["Score","Effects"]
const ROWS := [Rect2(214,167,102,15),Rect2(214,185,102,15)]
const SWITCHES := [Rect2(214,48,133,17),Rect2(214,91,133,17),Rect2(214,111,133,17),Rect2(214,144,133,18)]
const CAST_KEYS := [KEY_Q,KEY_W,KEY_E,KEY_R]
var slot_modes := [false,false,false,false]
var saved_modes := [false,false,false,false]
var phone_modes := [true,true,true,true]
var saved_phone_modes := [true,true,true,true]
const CHOICES := [["快捷释放","常规释放"],["自由鼠标","锁定鼠标"],["窗口","全屏"],["关闭","开启"]]
const SAMPLE := Rect2(112,214,50,20)
const EXIT := Rect2(165,214,56,20)
const STYLE := Rect2(167,21,100,20)
const ROLES := Rect2(282,21,78,20)
const STAY := Rect2(139,145,92,22)
const QUIT := Rect2(247,145,92,22)
var quit_prompt := false
const CANCEL := Rect2(224,214,55,20)
const SAVE := Rect2(285,214,65,20)
var committed := [100,100]
var levels := [100,100]
var selected := 0
var dragging := false
var error_note := false
var path := ""
var enabled := true
var saved_enabled := true
var detail_mode := true
var saved_detail := true
var _needs_detail_key := false
var controls := [false,true,true]
var saved_controls := [false,true,true]
var resume_raid := false

func setup(file: String) -> void:
	path = file
	committed = [100,100]
	saved_controls = [game.profile.data.get("normal_cast",false),game.profile.data.get("lock_mouse",true),true]
	saved_enabled = game.profile.data.get("music_enabled",true)
	saved_detail = true
	_needs_detail_key = false
	var loaded_modes: Variant = null
	saved_phone_modes = [true,true,true,true]
	var config := ConfigFile.new()
	if FileAccess.file_exists(path) and config.load(path)==OK:
		var detail: Variant = config.get_value("display","high_detail",true)
		_needs_detail_key = not config.has_section_key("display","high_detail") or not (detail is bool)
		if detail is bool:
			saved_detail = detail
		saved_enabled = config.get_value("mix","music_enabled",saved_enabled)==true
		for i in BUSES.size():
			var value: Variant = config.get_value("mix",BUSES[i],100)
			committed[i] = clampi(value,0,100) if value is int else 100
		for i in 3:
			var value: Variant = config.get_value("controls",["normal_cast","lock_mouse","fullscreen"][i],saved_controls[i])
			if value is bool:
				saved_controls[i] = value
		loaded_modes = config.get_value("controls","slot_modes",[])
		var phone: Variant = config.get_value("controls","phone_modes",[])
		if phone is Array and phone.size()==4 and phone.all(func(v): return v is bool):
			saved_phone_modes = phone.duplicate()
	saved_modes.fill(saved_controls[0])
	if loaded_modes is Array and loaded_modes.size()==4 and loaded_modes.all(func(v): return v is bool):
		saved_modes = loaded_modes.duplicate()
	restore()
	apply_controls()
	hide()

func restore() -> void:
	enabled = saved_enabled
	detail_mode = saved_detail
	controls = saved_controls.duplicate()
	slot_modes = saved_modes.duplicate()
	phone_modes = saved_phone_modes.duplicate()
	levels = committed.duplicate()
	for i in levels.size():
		apply_level(i)

func apply_level(i: int) -> void:
	var bus := AudioServer.get_bus_index(BUSES[i])
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(0.0001,levels[i]/100.0)))
	AudioServer.set_bus_mute(bus,levels[i]==0)
	queue_redraw()

func open() -> void:
	restore()
	quit_prompt = false
	resume_raid = game.state=="play"
	if resume_raid:
		game.state = "pause"
	selected = 2
	error_note = false
	dragging = false
	show()

func close(save: bool) -> void:
	dragging = false
	if save and (_needs_detail_key or levels!=committed or enabled!=saved_enabled or controls!=saved_controls or slot_modes!=saved_modes or phone_modes!=saved_phone_modes or detail_mode!=saved_detail):
		var config := ConfigFile.new()
		config.set_value("display","high_detail",detail_mode)
		config.set_value("mix","music_enabled",enabled)
		config.set_value("controls","slot_modes",slot_modes)
		config.set_value("controls","phone_modes",phone_modes)
		for i in levels.size():
			config.set_value("mix",BUSES[i],levels[i])
		for i in 3:
			config.set_value("controls",["normal_cast","lock_mouse","fullscreen"][i],controls[i])
		if config.save(path+".tmp")!=OK or DirAccess.rename_absolute(path+".tmp",path)!=OK:
			error_note = true
			queue_redraw()
			return
		committed = levels.duplicate()
		saved_enabled = enabled
		saved_detail = detail_mode
		_needs_detail_key = false
		saved_controls = controls.duplicate()
		saved_modes = slot_modes.duplicate()
		saved_phone_modes = phone_modes.duplicate()
		apply_controls()
	else:
		restore()
	hide()
	if resume_raid and game.state=="pause":
		game.state = "play"
	resume_raid = false

func apply_controls() -> void:
	if DisplayServer.get_name()!="headless" and not game.touch_controls:
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if saved_controls[2] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode()!=mode:
			DisplayServer.window_set_mode(mode)
	game.sync_mouse_mode()

func quick_toggle() -> String:
	enabled = not enabled
	error_note = false
	close(true)
	if error_note:
		restore()
		return "音乐设置未能保存"
	return "背景音乐已开启" if enabled else "背景音乐已关闭"

func cast_button(i: int) -> Rect2:
	return Rect2(118+59*i,68,56,19)

func set_all_modes(normal: bool) -> void:
	controls[0] = normal
	slot_modes.fill(normal)

func keypress(key: Key) -> void:
	if quit_prompt:
		if key==KEY_ESCAPE:
			quit_prompt = false
		elif key in [KEY_ENTER,KEY_KP_ENTER]:
			get_tree().quit()
		queue_redraw()
		return
	if key in CAST_KEYS:
		var slot := CAST_KEYS.find(key)
		slot_modes[slot] = not slot_modes[slot]
		queue_redraw()
		return
	match key:
		KEY_M: enabled = not enabled
		KEY_ESCAPE: close(false)
		KEY_ENTER,KEY_KP_ENTER: close(true)
		KEY_F11: controls[2] = not controls[2]
		KEY_TAB,KEY_UP,KEY_DOWN: selected = posmod(selected+(-1 if key==KEY_UP else 1),7)
		KEY_LEFT,KEY_RIGHT:
			if selected<2:
				levels[selected] = clampi(levels[selected]+(5 if key==KEY_RIGHT else -5),0,100)
				apply_level(selected)
			elif selected==6:
				detail_mode = key==KEY_RIGHT
			elif selected==5:
				enabled = key==KEY_RIGHT
			elif selected==2:
				set_all_modes(key==KEY_RIGHT)
			else:
				controls[selected-2] = key==KEY_RIGHT
	queue_redraw()

func slide(x: float) -> void:
	var bar: Rect2 = ROWS[selected]
	levels[selected] = clampi(roundi((x-bar.position.x)/bar.size.x*100),0,100)
	apply_level(selected)

func pointer(p: Vector2, down: bool) -> void:
	if quit_prompt:
		if down and STAY.has_point(p):
			quit_prompt = false
		elif down and QUIT.has_point(p):
			get_tree().quit()
		queue_redraw()
		return
	if not down:
		if dragging:
			slide(p.x)
			dragging = false
		return
	if STYLE.has_point(p):
		selected = 6
		detail_mode = p.x>=STYLE.get_center().x
		queue_redraw()
		return
	for i in 4:
		if cast_button(i).has_point(p):
			if game.touch_controls:
				phone_modes[i] = not phone_modes[i]
			else:
				slot_modes[i] = not slot_modes[i]
			queue_redraw()
			return
	for i in ROWS.size():
		if ROWS[i].grow(3).has_point(p):
			selected = i
			dragging = true
			slide(p.x)
			return
	for i in SWITCHES.size():
		var rect: Rect2 = SWITCHES[i]
		if rect.has_point(p) and (not game.touch_controls or i in [0,3]):
			selected = i+2
			if i==3:
				enabled = p.x>=rect.get_center().x
			elif i==0:
				if game.touch_controls:
					phone_modes.fill(p.x>=rect.get_center().x)
				else:
					set_all_modes(p.x>=rect.get_center().x)
			else:
				controls[i] = p.x>=rect.get_center().x
			queue_redraw()
			return
	if SAVE.has_point(p):
		close(true)
	elif CANCEL.has_point(p):
		close(false)
	elif SAMPLE.has_point(p):
		game.cue("alarm_disc")
	elif ROLES.has_point(p) and game.state=="logistics" and game.profile.data.pending.is_empty():
		if OS.has_feature("bili_toy"):
			if game.profile.cloud!=null:game.profile.cloud.retry()
		else:
			close(false)
			get_tree().change_scene_to_file.call_deferred("res://role_select.tscn")
	elif EXIT.has_point(p):
		dragging = false
		if game.state=="pause" and not game.profile.data.pending.is_empty():
			close(false)
			game.state = "pause"
			game.review_exit(true)
		else:
			quit_prompt = true
		queue_redraw()

func _setting_pair(rect: Rect2, choices: Array, active: int, focus: bool) -> void:
	_matte(rect,Color("#152c27"))
	var half := rect.size.x/2
	for i in 2:
		var option := Rect2(rect.position+Vector2(i*half,0),Vector2(half,rect.size.y))
		var mid := option.get_center()
		if i==active:
			_matte(option.grow(-0.8),_SELECTED,2)
			var tick := Vector2(option.position.x+9,mid.y)
			_stroke([tick+Vector2(-2.5,0),tick+Vector2(-0.8,1.8),tick+Vector2(2.8,-2.2)],MINT,1.15)
		_hud_center(choices[i],mid.x+(4 if i==active else 0),roundf(mid.y+3.5),9,MINT if i==active else SOFT)
	if focus and not game.touch_controls:
		var edge := rect.position+Vector2(-3,rect.size.y/2)
		_stroke([edge-Vector2(0,4),edge+Vector2(0,4)],MINT,1.1)

func _input(event: InputEvent) -> void:
	if visible and not game.touch_controls and event is InputEventMouseMotion:
		queue_redraw()

func _draw() -> void:
	_prepare_hud_text()
	box(0,0,480,270,Color("#04110fb3"))
	if quit_prompt:
		_matte(Rect2(112,86,256,98),Color("#0d211d"))
		_hud_center("退出游戏？",240,110,16,WHITE)
		_hud_center("已入库的物品会保留，未保存的设置会丢失。",240,131,9,SOFT)
		_hud_action(STAY,"返回设置",WHITE,true)
		_hud_action(QUIT,"退出游戏",EMBER)
		return
	_matte(Rect2(101,10,268,234),Color("#0d211d"))
	_hud_label("设置",111,36,13,WHITE)
	_hud_label("画质",144,35,9,SOFT)
	_setting_pair(STYLE,["流畅","高清"],int(detail_mode),selected==6)
	if game.state=="logistics" and game.profile.data.pending.is_empty() and not error_note:
		if not OS.has_feature("bili_toy"):
			_hud_action(ROLES,"切换角色",MINT)
		elif game.profile.cloud==null:
			_hud_center("本机存档",ROLES.get_center().x,36,10,SOFT)
		else:
			var status:String=game.profile.cloud.status
			var failed:=status in ["同步失败","进度冲突","云空间不足"]
			_hud_action(ROLES,"重试同步" if status=="同步失败" else status,EMBER if failed else MINT)
	if game.touch_controls:
		_hud_label("快捷",118,104,9,SOFT)
		_hud_label("点按向前施放，蓄力技能仍需按住",150,104,9,WHITE)
		_hud_label("常规",118,121,9,SOFT)
		_hud_label("按住滑动瞄准，松手施放",150,121,9,WHITE)
	var modes := phone_modes if game.touch_controls else slot_modes
	for i in 4:
		var rect := cast_button(i)
		_matte(rect,_CONTROL)
		_hud_center("一二三封"[i] if game.touch_controls else "QWER"[i],rect.position.x+12,81,9,MINT)
		_hud_center("常规" if modes[i] else "快捷",rect.position.x+36,81,9,WHITE)
	for y in [136,206]:
		draw_line(Vector2(118,y),Vector2(350,y),Color(LINE,0.7),0.6,true)
	if error_note:
		_hud_label("保存失败，请重试",281,35,9,EMBER)
	for i in SWITCHES.size():
		if game.touch_controls and i not in [0,3]:
			continue
		var rect: Rect2 = SWITCHES[i]
		var caption: String = ["全部技能槽" if game.touch_controls else "全部施法键","战局鼠标","显示模式","背景音乐"][i]
		var active := int(enabled if i==3 else controls[i])
		if i==0:
			active = int(modes[0]) if modes.count(modes[0])==4 else -1
			if active<0:
				_hud_label("自定义",171,60,8,SOFT)
		_hud_label(caption,118,rect.position.y+12,9,WHITE)
		_setting_pair(rect,CHOICES[i],active,selected==i+2)
	for i in 2:
		var rect: Rect2 = ROWS[i]
		var y := rect.get_center().y
		var x := rect.position.x
		var ratio: float = levels[i]/100.0
		var thumb := Vector2(x+rect.size.x*ratio,y)
		_hud_label("音乐音量" if i==0 else "音效音量",118,y+3.5,9,WHITE)
		_track(Rect2(x,y-1.5,rect.size.x,3),ratio,MINT)
		if selected==i:
			_ring(thumb,5.6,MINT,0.8)
		_disc(thumb,3.6,WHITE)
		_right_text("%d%%"%levels[i],347,y+3.5,9,WHITE)
	_hud_action(SAMPLE,"试听音效")
	_hud_action(EXIT,"退出游戏",EMBER)
	_hud_action(CANCEL,"取消")
	_hud_action(SAVE,"保存",WHITE,true)
