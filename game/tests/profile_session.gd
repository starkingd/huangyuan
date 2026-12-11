extends SceneTree

# Exercise startup and crash recovery in separate OS processes, not two mock stores.
func _initialize() -> void:
	call_deferred("run")

func args(mode: String, name: String) -> PackedStringArray:
	var launch := PackedStringArray(["--headless"])
	if OS.has_feature("editor"):
		launch.append_array(["--path",ProjectSettings.globalize_path("res://")])
	var argv := OS.get_cmdline_args()
	var script: String = argv[argv.find("--script")+1] if "--script" in argv else get_script().resource_path
	launch.append_array(["--script",script,"--",mode,name])
	return launch

func run() -> void:
	var user := OS.get_cmdline_user_args()
	if user.size()==2:
		await child(user[0],user[1])
		return
	var name := "session-probe-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	var path := "user://"+name+".cfg"
	var exe := OS.get_executable_path()
	var pid := OS.create_process(exe,args("hold",name))
	if pid<0:
		quit(1)
		return
	var contender := OS.create_process(exe,args("hold",name))
	var start := Time.get_ticks_msec()
	while (not FileAccess.file_exists(path+".ready") or (OS.is_process_running(pid) and OS.is_process_running(contender))) and Time.get_ticks_msec()-start<15000:
		await create_timer(0.05).timeout
	var ok := contender>0 and FileAccess.file_exists(path+".ready") and OS.is_process_running(pid)!=OS.is_process_running(contender)
	print("Simultaneous starts admit exactly one owner: ",ok)
	if not OS.is_process_running(pid):
		pid = contender
	elif contender>0 and OS.is_process_running(contender):
		OS.kill(contender)
	if ok:
		var digest := FileAccess.get_sha256(path)
		var out := []
		var blocked := OS.execute(exe,args("blocked",name),out,true)
		ok = blocked==2 and FileAccess.get_sha256(path)==digest and OS.is_process_running(pid)
		if not ok:
			printerr("Second exit: ",blocked," unchanged: ",FileAccess.get_sha256(path)==digest," owner alive: ",OS.is_process_running(pid)," output: ",out)
		print("Concurrent startup refused without altering live raid: ",ok)
		ok = OS.execute(exe,args("independent",name+"-other"))==0 and ok
	if OS.is_process_running(pid):
		OS.kill(pid)
	start = Time.get_ticks_msec()
	while OS.is_process_running(pid) and Time.get_ticks_msec()-start<5000:
		await create_timer(0.05).timeout
	if ok:
		ok = OS.execute(exe,args("recover",name))==0 and not DirAccess.dir_exists_absolute(path+".session")
	if ok:
		ok = OS.execute(exe,args("reopen",name))==0
	for file in [path,path+".ready",path+".audio","user://"+name+"-other.cfg.audio"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	print("Profile session checks: ","passed" if ok else "failed")
	quit(0 if ok else 1)

func child(mode: String, name: String) -> void:
	var field = load("res://main.tscn").instantiate()
	var path := "user://"+name+".cfg"
	field.profile_path = path
	root.add_child(field)
	if field.profile==null:
		return # Startup itself already set the exit code.
	field.set_process(false)
	if mode=="hold":
		var item: Dictionary = field.seal(6)
		item.rank = 6
		item.uid = "session-test-legend"
		var setup: Dictionary = field.profile.data.duplicate(true)
		setup.vault.append(item)
		if field.profile.commit(setup)!=OK or field.profile.set_slot(3,item.uid)!=OK:
			quit(1)
			return
		field.deploy()
		if field.profile.data.pending.is_empty():
			quit(1)
			return
		var ready := FileAccess.open(path+".ready",FileAccess.WRITE)
		ready.close()
		await create_timer(30).timeout
		quit(1)
	elif mode in ["recover","reopen"]:
		var stock: Dictionary = field.profile.data
		var ok: bool = stock.pending.is_empty() and stock.last.get("outcome","")=="abandoned" and field.profile.find_item("session-test-legend").get("wear",0)==1
		quit(0 if ok else 1)
	else:
		quit(0 if mode=="independent" else 1)
