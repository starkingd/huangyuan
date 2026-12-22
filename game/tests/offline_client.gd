extends SceneTree

# Run with the client engine --main-pack <pack> --headless --script <absolute path>.
func _initialize() -> void:
	check_client.call_deferred()

func check_client() -> void:
	var entry:String=ProjectSettings.get_setting_with_override("application/run/main_scene")
	if not OS.has_feature("huangyuan_3d") or entry!="res://role_select.tscn" or OS.get_user_data_dir().get_file()!="Huangyuan 3D":
		push_error("Unexpected offline entry or save directory")
		quit(1)
		return
	var roles=load(entry).instantiate()
	root.add_child(roles)
	await process_frame
	if DisplayServer.get_name()!="headless" and DisplayServer.get_screen_count()>1:
		print("Game display: ",root.current_screen," ",DisplayServer.screen_get_size(root.current_screen))
		if root.current_screen==DisplayServer.get_primary_screen():
			push_error("Development client opened on primary display")
			quit(8)
			return
	if roles.cards.size()!=3 or has_meta("client_account"):
		quit(2)
		return
	roles.queue_free()
	await process_frame
	var g=load("res://main.tscn").instantiate()
	var temp:="user://offline-test-%d.cfg"%OS.get_process_id()
	if FileAccess.file_exists(temp):
		quit(3)
		return
	g.profile_path=temp
	root.add_child(g)
	await process_frame
	var slots=load("res://role_slots.gd")
	if g.coop.is_processing() or g.coop.account!="" or slots.initialize(slots.SHOWCASE,g.profile)!=OK or g.profile.data.vault.is_empty():
		quit(4)
		return
	var items:int=g.profile.data.vault.size()
	var chart=g.logistics.chart
	chart.open(true)
	chart.click(chart.PARTY.get_center(),MOUSE_BUTTON_LEFT)
	if not chart.visible or g.coop.box.visible:
		quit(5)
		return
	chart.keypress(KEY_ENTER)
	await process_frame
	await process_frame
	await process_frame
	var saved:=ConfigFile.new()
	var overhead:bool=g.art.visible and g.art.get_parent()==g
	var launched:bool=g.state=="play" and not g.coop.active
	var reserved:bool=saved.load(temp)==OK and not saved.get_value("logistics","state",{}).get("pending",{}).is_empty()
	print("Battle: ",launched," direct map: ",overhead," local save: ",reserved," FPS compiled: ",FileAccess.file_exists("res://first_person.gdc"))
	var ok:bool=launched and overhead and reserved and not FileAccess.file_exists("res://first_person.gdc")
	g.queue_free()
	# Let the audio mixer release the final playback after the scene is freed.
	await create_timer(.2).timeout
	for suffix in ["",".audio"]:
		if FileAccess.file_exists(temp+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(temp+suffix))
	if ok:print("Verified overhead client: 3 roles, ",items," seals, local deployment and save")
	else:push_error("Offline deployment failed")
	quit(0 if ok else 6)
