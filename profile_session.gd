extends RefCounted

var directory := ""
var marker := ""
var lease: TCPServer

func acquire(profile_path: String) -> Error:
	if directory!="":
		return ERR_ALREADY_IN_USE
	if OS.has_feature("web"):
		# The web shell holds an origin-wide lock before Godot loads IndexedDB.
		if not JavaScriptBridge.eval("window.elementalStorageLocked === true"):
			return ERR_ALREADY_IN_USE
		if not OS.is_userfs_persistent():
			return ERR_UNAVAILABLE
		directory = profile_path
		return OK
	lease = TCPServer.new()
	var target := ProjectSettings.globalize_path(profile_path)+".session"
	var result := lease.listen(0,"127.0.0.1")
	if result!=OK:
		return result
	var label := "%d-%s"%[lease.get_local_port(),Crypto.new().generate_random_bytes(12).hex_encode()]
	var staging := target+"."+label
	# Publish a nonempty directory so another opener never sees a half-written owner.
	result = DirAccess.make_dir_absolute(staging)
	if result!=OK:
		lease.stop()
		return result
	result = DirAccess.make_dir_absolute(staging.path_join(label))
	if result==OK:
		for attempt in 3:
			if DirAccess.dir_exists_absolute(target):
				result = clear_dead_session(target)
				if result!=OK:
					break
			result = DirAccess.rename_absolute(staging,target)
			if result==OK:
				directory = target
				marker = label
				return OK
			if not DirAccess.dir_exists_absolute(target):
				break
	if DirAccess.dir_exists_absolute(staging.path_join(label)):
		DirAccess.remove_absolute(staging.path_join(label))
	DirAccess.remove_absolute(staging)
	lease.stop()
	return result

func clear_dead_session(target: String) -> Error:
	var dir := DirAccess.open(target)
	if dir==null:
		return OK if not DirAccess.dir_exists_absolute(target) else ERR_CANT_OPEN
	var owners := dir.get_directories()
	if not dir.get_files().is_empty() or owners.size()>1:
		return ERR_INVALID_DATA
	if owners.size()==1:
		var owner := owners[0]
		var fields := owner.split("-")
		if fields.size()!=2 or not fields[0].is_valid_int() or fields[0].to_int()<=0 or fields[0].to_int()>65535 or fields[1].length()!=24 or not fields[1].is_valid_hex_number(false):
			return ERR_INVALID_DATA
		var port := fields[0].to_int()
		# Our new socket may itself have been assigned the old, now free port.
		if port!=lease.get_local_port():
			var probe := TCPServer.new()
			if probe.listen(port,"127.0.0.1")!=OK:
				return ERR_ALREADY_IN_USE
			probe.stop()
		DirAccess.remove_absolute(target.path_join(owner))
	# Never remove a replacement owner's marker, including during concurrent recovery.
	DirAccess.remove_absolute(target)
	return OK if not DirAccess.dir_exists_absolute(target) else ERR_ALREADY_IN_USE

func release() -> void:
	if directory=="":
		return
	if OS.has_feature("web"):
		directory = ""
		return
	if DirAccess.remove_absolute(directory.path_join(marker))==OK:
		DirAccess.remove_absolute(directory)
	directory = ""
	marker = ""
	lease.stop()
