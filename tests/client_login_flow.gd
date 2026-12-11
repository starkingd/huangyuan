extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func wait_for(check:Callable,label:String) -> bool:
	var start:=Time.get_ticks_msec()
	while not check.call():
		if Time.get_ticks_msec()-start>24000:
			printerr("Timed out: ",label)
			quit(1)
			return false
		await create_timer(0.08).timeout
	return true

func run() -> void:
	# Exercise the exported Windows scene, never the developer's personal saves.
	var sandbox:="ElementalClientQA-"+Crypto.new().generate_random_bytes(5).hex_encode()
	ProjectSettings.set_setting("application/config/use_custom_user_dir",true)
	ProjectSettings.set_setting("application/config/custom_user_dir_name",sandbox)
	if OS.has_feature("editor") or OS.get_user_data_dir().get_file()!=sandbox:
		printerr("An isolated exported Windows test is required")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(OS.get_user_data_dir())
	var gate=load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(gate)
	current_scene=gate
	gate.user.text="QA"+Crypto.new().generate_random_bytes(5).hex_encode()
	gate.key.text="0".repeat(64)
	gate.request("login")
	if not await wait_for(func():return gate.operation=="","rejected credentials"):return
	if current_scene!=gate or has_meta("client_account") or not gate.notice.text.contains("不正确"):
		printerr("Invalid credentials did not stay on login screen: ",gate.notice.text)
		quit(1)
		return
	gate.request("register")
	if not await wait_for(func():return gate.operation=="","register"):return
	if not gate.copy.visible or gate.key.text=="0".repeat(64):
		printerr("Registration failed: ",gate.notice.text)
		quit(1)
		return
	var username:String=gate.user.text
	gate.request("login")
	if not await wait_for(func():return current_scene!=null and current_scene.scene_file_path=="res://role_select.tscn","verified role entry"):return
	current_scene.selected=1
	current_scene.enter_role()
	if not await wait_for(func():return current_scene!=null and current_scene.scene_file_path=="res://main.tscn","warehouse"):return
	if current_scene.coop.account!=username or current_scene.coop.secret.length()!=64:
		printerr("Room session did not inherit the verified account")
		quit(1)
		return
	print("Exported client passed: login required, invalid login rejected, registered account admitted, warehouse and room share identity.")
	quit()
