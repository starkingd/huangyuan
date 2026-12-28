extends SceneTree

const Roles = preload("res://role_slots.gd")
const C = preload("res://seal_catalog.gd")
const M = preload("res://cultivation.gd")
const Craft = preload("res://crafting.gd")
var errors := 0

func _initialize() -> void:
	call_deferred("run")

func verify(condition: bool, message: String) -> void:
	if not condition:
		errors += 1
		printerr("FAILED: ",message)

func settled_scene() -> void:
	for i in 5:
		await process_frame

func run() -> void:
	# Never use this release probe against an existing player's save files.
	if OS.get_environment("ELEMENTAL_ROLE_QA")!="isolated" or not OS.get_user_data_dir().contains("elemental-role-qa-"):
		printerr("Requires isolated test APPDATA")
		quit(2)
		return
	for path in Roles.PATHS:
		if FileAccess.file_exists(path):
			quit(2)
			return
	var cfg := ConfigFile.new()
	cfg.set_value("controls","fullscreen",false)
	cfg.set_value("controls","lock_mouse",false)
	cfg.set_value("mix","music_enabled",false)
	cfg.save(Roles.SETTINGS)
	# Simulate a player who already owns a first-slot save from an older build.
	var old = preload("res://logistics_save.gd").new(Roles.PATHS[0],C.ITEMS.size())
	var stock: Dictionary = old.data.duplicate(true)
	stock.vault.append({"uid":"old-character-only","id":6,"rank":1})
	verify(old.commit(stock)==OK,"Existing character fixture")
	var original := FileAccess.get_sha256(Roles.PATHS[0])
	verify(Roles.initialize(0,old)==OK and FileAccess.get_sha256(Roles.PATHS[0])==original,"Forest update never grants or edits an ordinary role")
	var previous_demo=preload("res://logistics_save.gd").new("user://older-showcase.cfg",C.ITEMS.size())
	var old_show:Dictionary=previous_demo.data.duplicate(true)
	old_show.vault.append({"id":6,"rank":9,"wear":2,"uid":"older-injured-sword"})
	old_show.manuals={"sword":0}
	old_show.manual="sword"
	verify(previous_demo.commit(old_show)==OK and Roles.initialize(Roles.SHOWCASE,previous_demo)==OK,"Restock an existing showcase")
	var full:int=previous_demo.showcase_stock.size()
	verify(previous_demo.find_item("older-injured-sword").wear==0 and previous_demo.data.vault.size()==full and previous_demo.data.known==previous_demo.showcase_pages,"All forms and recipes available, old sword repaired in place")
	verify(previous_demo.data.manual=="sword" and previous_demo.data.manuals=={"sword":0},"Refreshing an old showcase never seeds or levels its books")
	old_show=previous_demo.data.duplicate(true)
	old_show.vault.remove_at(old_show.vault.size()-1)
	verify(previous_demo.commit(old_show)==OK and Roles.initialize(Roles.SHOWCASE,previous_demo)==OK and previous_demo.data.vault.size()==full,"Lost forms return; refreshing twice does not grant duplicates")
	if "--stock-only" in OS.get_cmdline_user_args():
		var fresh=preload("res://logistics_save.gd").new("user://fresh-stock.cfg",C.ITEMS.size())
		verify(Roles.initialize(Roles.SHOWCASE,fresh)==OK and fresh.assign_points("sword",[0,0,2,0,0])==OK and fresh.equip_manual("sword")==OK,"Seed a configurable showcase")
		var equipped:String=fresh.data.plan[0]
		verify(fresh.deploy()==OK and fresh.find_item(equipped).is_empty(),"Do not restock gear still reserved in a raid")
		verify(fresh.settle("abandoned",fresh.data.pending.carried,0,1)==OK and fresh.data.vault.size()==full and fresh.find_item(equipped).get("wear",0)==0,"Defeat restocks immediately, keeping the report separate")
		verify(fresh.data.manual=="sword" and fresh.free_points("sword")==43,"Death and refill preserve cultivation choices")
		print("Showcase refill: ","passed" if errors==0 else "failed")
		quit(int(errors>0))
		return
	var entry := str(ProjectSettings.get_setting_with_override("application/run/main_scene"))
	change_scene_to_file(entry)
	await settled_scene()
	var home = current_scene
	if not home.has_method("enter_role"):
		printerr("Installed build bypasses character selection")
		quit(1)
		return
	verify(home.cards[0].exists and home.cards[0].items==1 and not home.cards[2].exists,"Picker reads the existing character without seeding others")
	var other = preload("res://profile_session.gd").new()
	verify(other.acquire(Roles.PATHS[0])==OK,"Another game session owns the old character")
	home.selected = 0
	home.enter_role()
	await settled_scene()
	home = current_scene
	verify(home.has_method("enter_role") and home.notice.get("slot",-1)==0 and home.notice.text.contains("另一窗口"),"Busy character returns to selection, not desktop or a fake empty warehouse")
	verify(FileAccess.get_sha256(Roles.PATHS[0])==original,"Busy character is not rewritten")
	other.release()
	home.enter_role()
	await settled_scene()
	verify(current_scene.profile.find_item("old-character-only").id==6,"Retry after the owner exits loads the actual old inventory")
	current_scene.mix_panel.open()
	current_scene.mix_panel.pointer(current_scene.mix_panel.ROLES.get_center(),true)
	await settled_scene()
	var broken := ConfigFile.new()
	broken.set_value("logistics","state",{"vault":[],"manuals":{},"plan":[0]})
	verify(broken.save(Roles.PATHS[1])==OK,"Prepare corrupt character in isolated QA storage")
	var bad_digest := FileAccess.get_sha256(Roles.PATHS[1])
	home = current_scene
	home.selected = 1
	home.enter_role()
	await settled_scene()
	home = current_scene
	verify(home.has_method("enter_role") and home.notice.get("slot",-1)==1 and home.notice.text.contains("未修改"),"Malformed inventory returns to the same role with a readable warning")
	verify(FileAccess.get_sha256(Roles.PATHS[1])==bad_digest,"Invalid character survives a rejected open byte-for-byte")
	DirAccess.remove_absolute(Roles.PATHS[1])
	home.cards[1] = Roles.summary(1)
	if DisplayServer.get_name()!="headless":
		home.notice.clear()
		home.selected = 2
		home.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_environment("ELEMENTAL_ROLE_IMAGE"))
	home.selected = 2
	home.enter_role()
	await settled_scene()
	var field = current_scene
	var demo = field.profile
	verify(demo.error==OK and demo.path==Roles.PATHS[2],"Showcase loads into its own valid save")
	var expected := {}
	var recipes := {}
	for family in range(3,C.ITEMS.size()):
		for rank in range(1,10):
			for branch in C.width_at(rank):
				expected[Vector3i(family,rank,branch)] = true
				for key in Craft.recipe_keys(family,rank,branch):
					recipes[key] = true
	for item in demo.data.vault:
		verify(expected.erase(Vector3i(item.root,item.rank,item.node)),"No duplicated or foreign showcase form")
	for key in demo.data.known:
		verify(recipes.erase(key),"No duplicated or foreign showcase recipe")
	verify(expected.is_empty() and recipes.is_empty(),"No missing seal or recipe branch")
	for key in M.ALL_IDS:
		verify(demo.data.manuals.get(key,-1)==M.MAX_XP and demo.manual_choices(key)==["","",""] and demo.free_points(key)==45,"Fully unlocked manual with all choices unspent")
	for tag in C.ELEMENTS:
		verify(demo.data.shards.get(tag,0)==999,"All shard balances seeded")
	verify(demo.assign_points("sword",[0,0,2,0,0])==OK and demo.equip_manual("sword")==OK,"Showcase is playable and editable")
	field.deploy()
	verify(field.state=="play" and field.slots[0].rank==9 and field.sealed.rank==9 and C.describe(field.sealed).type=="passive","Bundled loadout starts a legal raid with active and passive legends")
	verify(field.cast(0,field.player+Vector2.RIGHT*80),"Bundled ninth-rank skill can be cast")
	field.finish("escaped")
	verify(field.state=="logistics" and demo.data.pending.is_empty(),"Showcase can save a completed raid")
	field.mix_panel.open()
	field.mix_panel.pointer(field.mix_panel.ROLES.get_center(),true)
	await settled_scene()
	home = current_scene
	verify(home.has_method("enter_role") and home.cards[2].exists,"Warehouse settings return to the picker")
	home.selected = 1
	home.enter_role()
	await settled_scene()
	field = current_scene
	verify(field.profile.path==Roles.PATHS[1] and field.profile.data.vault.is_empty() and field.profile.data.known.is_empty(),"Creating a normal character does not grant showcase unlocks")
	field.mix_panel.open()
	field.mix_panel.pointer(field.mix_panel.ROLES.get_center(),true)
	await settled_scene()
	current_scene.selected = 2
	current_scene.enter_role()
	await settled_scene()
	field = current_scene
	verify(field.profile.data.manual=="sword" and field.profile.free_points("sword")==43,"Reopening does not overwrite a modified showcase")
	verify(FileAccess.get_sha256(Roles.PATHS[0])==original,"Original character stays byte-for-byte intact")
	print("Installed role checks: ","passed" if errors==0 else "failed")
	quit(0 if errors==0 else 1)
