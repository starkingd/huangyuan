extends SceneTree

var deadline := 0

# Run this probe in a separate process: a successful test exits through the real UI.
func _initialize() -> void:
	call_deferred("run")

func _process(_delta: float) -> bool:
	if deadline>0 and Time.get_ticks_msec()>deadline:
		printerr("Quit command left game running")
		quit(1)
	return false

func expect(value: bool, note: String) -> bool:
	if not value:
		printerr(note)
		quit(1)
	return value

func run() -> void:
	var field = load("res://main.tscn").instantiate()
	var path := "user://quit-flow-%d.cfg"%OS.get_process_id()
	field.profile_path = path
	root.add_child(field)
	await process_frame
	field.set_process(false)
	var panel = field.mix_panel
	panel.open()
	panel.pointer(panel.EXIT.get_center(),true)
	panel.pointer(panel.EXIT.get_center(),false)
	if not expect(panel.quit_prompt and field.state=="logistics","Warehouse exit needs explicit confirmation"):
		return
	panel.pointer(panel.STAY.get_center(),true)
	if not expect(not panel.quit_prompt and panel.visible,"Cancel returns to settings"):
		return
	if "--warehouse" in OS.get_cmdline_user_args():
		panel.pointer(panel.EXIT.get_center(),true)
		print("Warehouse quit confirmed")
		panel.pointer(panel.QUIT.get_center(),true)
	else:
		panel.close(false)
		var item: Dictionary = field.seal(6)
		item.rank = 6
		var setup: Dictionary = field.profile.data.duplicate(true)
		setup.vault = [item]
		if not expect(field.profile.commit(setup)==OK and field.profile.set_slot(3,item.uid)==OK,"Seed protected legend"):
			return
		field.deploy()
		panel.open()
		panel.pointer(panel.EXIT.get_center(),true)
		if not expect(field.state=="abandon" and field.quit_after_settle and field.exit_review.worn==1,"Raid exit previews actual loss"):
			return
		field.handle_key(KEY_ESCAPE)
		if not expect(field.state=="play" and not field.quit_after_settle,"Cancel keeps the same raid live"):
			return
		panel.open()
		panel.pointer(panel.EXIT.get_center(),true)
		field.profile.path = "user://missing-quit-dir-%d/profile.cfg"%OS.get_process_id()
		field.handle_key(KEY_ENTER)
		if not expect(field.state=="settlement" and field.quit_after_settle and not field.profile.data.pending.is_empty(),"Failed save retains pending raid and never closes the game"):
			return
		field.profile.path = path
		field.handle_key(KEY_ENTER)
		var saved = field.profile.get_script().new(path,field.BLUEPRINTS.size())
		if not expect(saved.error==OK and saved.data.pending.is_empty() and saved.data.last.outcome=="abandoned" and saved.find_item(item.uid).wear==1,"Retry saves exactly one wear before quitting"):
			return
		print("Raid quit and disk reload passed")
		DirAccess.remove_absolute(path)
	deadline = Time.get_ticks_msec()+500
