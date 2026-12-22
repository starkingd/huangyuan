extends RefCounted

const PATHS := ["user://logistics.cfg","user://traveler.cfg","user://showcase.cfg"]
const NAMES := ["初行者","远行者","万象行者"]
const SHOWCASE := 2
const TEMPLATE := "res://demo/full_unlock.cfg"
const SETTINGS := "user://logistics.cfg.audio"
const BINDING := "user://client-login.cfg"

static func bind_account(account:String) -> Error:
	var cfg:=ConfigFile.new()
	if FileAccess.file_exists(BINDING) and cfg.load(BINDING)!=OK:return ERR_FILE_CORRUPT
	if not cfg.has_section_key("client","legacy"):
		cfg.set_value("client","legacy",account)
	cfg.set_value("client","last",account)
	var err:=DirAccess.make_dir_recursive_absolute("user://accounts/"+account.sha256_text())
	if err!=OK:return err
	return cfg.save(BINDING)

static func path_for(slot:int,account:String) -> String:
	var path:String=PATHS[slot]
	if account.is_empty():return path
	var cfg:=ConfigFile.new()
	if cfg.load(path+".coop")==OK and cfg.get_value("account","name","")!="":
		if cfg.get_value("account","name","")==account:return path
	elif cfg.load(BINDING)==OK and cfg.get_value("client","legacy","")==account:return path
	return "user://accounts/"+account.sha256_text()+"/"+path.get_file()

static func summary(slot: int, account := "") -> Dictionary:
	var path: String = path_for(slot,account)
	if not FileAccess.file_exists(path):
		return {"exists":false,"valid":true}
	var config := ConfigFile.new()
	if config.load(path)==OK:
		var saved = config.get_value("logistics","state",null)
		if saved is Dictionary and saved.get("vault") is Array and saved.get("manuals",{}) is Dictionary:
			return {"exists":true,"valid":true,"items":saved.vault.size(),"books":saved.get("manuals",{}).size()}
	return {"exists":true,"valid":false}

# Only called while the destination's game session owns its save lock.
static func initialize(slot: int, store) -> Error:
	if OS.has_feature("bili_toy") and slot!=0:return ERR_UNAVAILABLE
	if store.error!=OK:return store.error
	if slot!=SHOWCASE:
		return OK if FileAccess.file_exists(store.path) else store.commit(store.data.duplicate(true))
	var src := ConfigFile.new()
	var result := src.load(TEMPLATE)
	if result!=OK:
		return result
	var state = src.get_value("logistics","state",null)
	if not store.valid(state):
		return ERR_FILE_CORRUPT
	store.showcase_stock=state.vault
	store.showcase_pages=state.known
	if not FileAccess.file_exists(store.path):return store.commit(state)
	var next:Dictionary=store.data.duplicate(true)
	return store.commit(next) if store.refill_showcase(next) else OK
