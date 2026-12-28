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
	var capture:="--paper-capture" in OS.get_cmdline_user_args()
	if capture and OS.get_user_data_dir().contains("elemental-role-qa-"):
		var temporary:=ConfigFile.new()
		temporary.set_value("controls","fullscreen",false)
		temporary.set_value("controls","lock_mouse",false)
		temporary.set_value("mix","music_enabled",false)
		temporary.set_value("display","paper",false)
		if temporary.save("user://logistics.cfg.audio")!=OK:
			quit(11)
			return
	var roles=load(entry).instantiate()
	root.add_child(roles)
	await process_frame
	for name in ["home","study","moss","dune","frost","siege","lord","flight"]:
		var music=load("res://music/ink/%s.ogg"%name)
		if not music is AudioStreamOggVorbis or not music.loop or music.get_length()<32:
			push_error("Missing score: "+name)
			quit(9)
			return
	print("Verified 8 looping Oggs in the export")
	if capture:
		for i in 8:await RenderingServer.frame_post_draw
		var pic:Image=root.get_texture().get_image()
		if roles.figure==null or not roles.figure.cache.has("visage") or pic.save_png(OS.get_executable_path().get_base_dir().path_join("roles-packaged.png"))!=OK:
			quit(10)
			return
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
	if capture:
		var cfg:=ConfigFile.new()
		cfg.set_value("controls","fullscreen",false)
		cfg.set_value("controls","lock_mouse",false)
		cfg.set_value("mix","music_enabled",false)
		if cfg.save(temp+".audio")!=OK:
			quit(7)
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
	if capture and ok:
		for i in 70:await RenderingServer.frame_post_draw
		var stage=g.art.stage
		if stage==null or stage.paper==null or not stage.cache.has("foldgate") or not stage.cache.has("longhair") or not stage.cache.has("wickstand"):
			ok=false
		else:
			var card:Image=stage.get_texture().get_image()
			var silhouettes:Image=stage.paper.shadows.get_texture().get_image()
			var frame:Image=root.get_texture().get_image()
			var file:=OS.get_executable_path().get_base_dir().path_join("paper-release.png")
			ok=card.get_used_rect().has_area() and (not stage.high_detail or silhouettes.get_used_rect().has_area()) and frame.save_png(file)==OK
			print("Packaged paper stage: ",card.get_size()," shadows: ",silhouettes.get_size()," rendered: ",ok)
	g.queue_free()
	# Let the audio mixer release the final playback after the scene is freed.
	await create_timer(.2).timeout
	for suffix in ["",".audio"]:
		if FileAccess.file_exists(temp+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(temp+suffix))
	if ok:print("Verified overhead client: 3 roles, ",items," seals, local deployment and save")
	else:push_error("Offline deployment failed")
	quit(0 if ok else 6)
