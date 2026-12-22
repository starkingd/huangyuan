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
const ROLES := Rect2(235,21,67,20)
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
var controls := [false,true,true]
var saved_controls := [false,true,true]
var resume_raid := false

func setup(file: String) -> void:
	path = file
	committed = [100,100]
	saved_controls = [game.profile.data.get("normal_cast",false),game.profile.data.get("lock_mouse",true),true]
	saved_enabled = game.profile.data.get("music_enabled",true)
	var loaded_modes: Variant = null
	saved_phone_modes = [true,true,true,true]
	var config := ConfigFile.new()
	if FileAccess.file_exists(path) and config.load(path)==OK:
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
	if save and (levels!=committed or enabled!=saved_enabled or controls!=saved_controls or slot_modes!=saved_modes or phone_modes!=saved_phone_modes):
		var config := ConfigFile.new()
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
		KEY_TAB,KEY_UP,KEY_DOWN: selected = posmod(selected+(-1 if key==KEY_UP else 1),6)
		KEY_LEFT,KEY_RIGHT:
			if selected<2:
				levels[selected] = clampi(levels[selected]+(5 if key==KEY_RIGHT else -5),0,100)
				apply_level(selected)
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

func _draw() -> void:
	box(0,0,480,270,Color(INK,0.84))
	if quit_prompt:
		panel(112,86,256,98,EMBER)
		center("退出游戏？",240,110,16,WHITE)
		center("已入库物品保留，未保存的设置将舍弃。",240,131,9,SOFT)
		end_button(STAY,"返回设置",MINT)
		end_button(QUIT,"退出游戏",EMBER)
		return
	panel(101,13,278,236,GOLD)
	label("设置",120,36,15,GOLD)
	if game.state=="logistics" and game.profile.data.pending.is_empty() and not error_note:
		if not OS.has_feature("bili_toy"):
			end_button(ROLES,"切换角色",MINT)
		elif game.profile.cloud==null:
			label("本机存档",246,36,10,SOFT)
		else:
			var status:String=game.profile.cloud.status
			var failed:=status in ["同步失败","进度冲突","云空间不足"]
			end_button(ROLES,"重试同步" if status=="同步失败" else status,EMBER if failed else MINT)
	if game.touch_controls:
		label("常规：按住滑动瞄准，松手施放",120,105,10,WHITE)
		label("快捷：触碰时沿角色朝向施放",120,121,10,SOFT)
	var modes := phone_modes if game.touch_controls else slot_modes
	for i in 4:
		var rect := cast_button(i)
		panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,GOLD if modes[i] else MINT)
		center(("一二三封"[i] if game.touch_controls else "QWER"[i])+(" 常规" if modes[i] else " 快捷"),rect.get_center().x,rect.position.y+13,9)
	label("声音",120,138,8,SOFT)
	box(120,131,230,1,LINE)
	box(120,206,230,1,LINE)
	if error_note:
		label("保存失败，可重试",262,35,9,EMBER)
	for i in SWITCHES.size():
		if game.touch_controls and i not in [0,3]:
			continue
		var rect: Rect2 = SWITCHES[i]
		label("全部刻印槽" if game.touch_controls and i==0 else ["全部施法键","战局鼠标","显示模式","背景音乐"][i],120,rect.position.y+13,9,WHITE)
		var on: bool = enabled if i==3 else controls[i]
		for j in 2:
			var x := rect.position.x+j*67
			var active: bool = on==(j==1)
			if i==0:
				active = modes.count(j==1)==4
			panel(x,rect.position.y,66,18,(GOLD if selected==i+2 else MINT) if active else LINE)
			center(CHOICES[i][j],x+33,rect.position.y+13,9,MINT if active else SOFT)
	for i in 2:
		var rect: Rect2 = ROWS[i]
		var y := rect.get_center().y
		var x := rect.position.x
		var filled := roundf(rect.size.x*levels[i]/100.0)
		label("音乐音量" if i==0 else "音效音量",120,y+3,9,WHITE)
		box(x,y-2,rect.size.x,4,LINE)
		box(x,y-2,filled,4,MINT)
		box(x+filled-2,y-5,5,10,GOLD if selected==i else WHITE)
		label("%d%%"%levels[i],322,y+3,9,WHITE)
	for btn in [[SAMPLE,"试听"],[EXIT,"退出游戏"],[CANCEL,"取消"],[SAVE,"保存"]]:
		var rect: Rect2 = btn[0]
		panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,MINT if rect==SAVE else (EMBER if rect==EXIT else LINE))
		center(btn[1],rect.get_center().x,rect.position.y+13,9)
