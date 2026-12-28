extends Node

var selector
var failures:=0

func check(ok:bool,reason:String) -> void:
	if not ok:
		failures+=1
		push_error(reason)

func _ready() -> void:
	if not OS.get_user_data_dir().contains("elemental-role-qa-") or DisplayServer.get_name()=="headless":
		push_error("Only use temporary role settings for preview")
		get_tree().quit(2)
		return
	var settings:=ConfigFile.new()
	settings.set_value("controls","fullscreen",false)
	settings.set_value("controls","lock_mouse",false)
	settings.set_value("mix","music_enabled",false)
	settings.set_value("display","paper",false)
	check(settings.save(preload("res://role_slots.gd").SETTINGS)==OK,"No settings for test")
	get_window().mode=Window.MODE_WINDOWED
	get_window().size=Vector2i(1366,768)
	selector=preload("res://role_select.tscn").instantiate()
	add_child(selector)
	if "--movie" in OS.get_cmdline_user_args():await record()
	selector.cards[0]={"exists":true,"valid":true,"items":42,"books":6}
	selector.cards[1]={"exists":false,"valid":true}
	selector.cards[2]={"exists":false,"valid":true}
	await snap("start")
	turn_check()
	check(selector.mix_panel.saved_detail,"Legacy settings should default to the current renderer")
	var key:=InputEventKey.new()
	key.pressed=true
	key.physical_keycode=KEY_UP
	selector._input(key)
	check(selector.selected==2,"Selection must wrap")
	selector.touch_controls=true
	await snap("free")
	key.physical_keycode=KEY_ESCAPE
	selector._input(key)
	await snap("settings")
	check(selector.mix_panel.visible,"Cannot access sound settings")
	selector.mix_panel.close(false)
	selector.selected=1
	selector.cards[1]={"exists":true,"valid":false}
	selector.notice={"slot":1,"text":"另一窗口正在使用这个存档。关闭后再试。"}
	get_window().size=Vector2i(960,540)
	await snap("error")
	selector.queue_free()
	await get_tree().process_frame
	print("Role screen checks: %d failures"%failures)
	get_tree().quit(1 if failures else 0)

func snap(tag:String) -> void:
	for i in 5:await RenderingServer.frame_post_draw
	var prefix:="old-" if "--before" in OS.get_cmdline_user_args() else ""
	var pic:=get_viewport().get_texture().get_image()
	check(pic.save_png("res://build/roles-"+prefix+tag+".png")==OK,"Can't write "+tag)

func point(local:Vector2) -> Vector2:
	return selector.get_global_transform_with_canvas()*local

func touch(index:int,local:Vector2,down:bool) -> void:
	var event:=InputEventScreenTouch.new()
	event.index=index
	event.position=point(local)
	event.pressed=down
	selector._input(event)

func turn_check() -> void:
	var yaw:float=selector.figure.target
	touch(4,Vector2(116,121),true)
	var move:=InputEventScreenDrag.new()
	move.index=4
	move.position=point(Vector2(213,116))
	selector._input(move)
	touch(4,Vector2(280,115),false)
	check(absf(angle_difference(yaw,selector.figure.target))>1.5,"Drag did not rotate the rig")
	check(not selector.dragging_hero and selector.selected==0,"Drag leaked to a control")
	var dest:Vector2=selector.row(2).get_center()
	touch(6,dest,true)
	touch(6,dest,false)
	check(selector.selected==2 and not selector.entering,"First tap must select only")
	touch(9,selector.SETUP.get_center(),true)
	touch(9,selector.SETUP.get_center(),false)
	check(selector.mix_panel.visible,"Cannot open settings via touch")
	selector.mix_panel.close(false)
	selector.touch_controls=false
	selector.selected=0
	selector.figure.target=yaw
	var press:=InputEventMouseButton.new()
	press.button_index=MOUSE_BUTTON_LEFT
	press.pressed=true
	press.position=point(Vector2(88,146))
	selector._input(press)
	var drag:=InputEventMouseMotion.new()
	drag.position=point(Vector2(141,146))
	selector._input(drag)
	press.pressed=false
	selector._input(press)
	check(not selector.dragging_hero and absf(angle_difference(yaw,selector.figure.target))>.9,"Mouse drag failed")

func record() -> void:
	var out:="res://build/picker-frames"
	check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))==OK,"Cannot make frame directory")
	get_window().size=Vector2i(1280,720)
	selector.set_process(false)
	for i in 300:
		selector.figure.target=.49+TAU*smoothstep(16.,263.,i)
		selector._process(1./60.)
		await RenderingServer.frame_post_draw
		var pic:=get_viewport().get_texture().get_image()
		check(pic.save_jpg(out+"/%04d.jpg"%i,.97)==OK,"Frame write failed")
	print("Recorded 300 picker frames")
