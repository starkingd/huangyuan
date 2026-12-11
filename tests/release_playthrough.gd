extends SceneTree

# Run externally against the Windows export; the probe itself is not shipped.
var failed := false

func _initialize() -> void:
	call_deferred("run")

func verify(ok: bool, message: String) -> void:
	if not ok:
		failed = true
		printerr(message)

func capture(field: Node, stage: String) -> void:
	field._process(0)
	await process_frame
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame==null or frame.is_empty():
		verify(false,stage+" has no framebuffer")
		return
	var tiny := frame.duplicate() as Image
	tiny.resize(64,36,Image.INTERPOLATE_NEAREST)
	var colors := {}
	for y in tiny.get_height():
		for x in tiny.get_width():
			colors[tiny.get_pixel(x,y).to_rgba32()] = true
	verify(colors.size()>16 and frame.save_png("user://release-"+stage+".png")==OK,stage+" must render a populated frame")

func run() -> void:
	verify(not ResourceLoader.exists("res://tests/smoke.gd"),"Expected the exported package, not the source tree")
	var field = load("res://main.tscn").instantiate()
	field.profile_path = "user://release-check-%d.cfg"%OS.get_process_id()
	root.add_child(field)
	await process_frame
	field.set_process(false)
	verify(field.profile.error==OK and field.state=="logistics","Fresh profile opens at the warehouse")
	await capture(field,"warehouse")
	field.handle_key(KEY_ENTER)
	verify(field.logistics.chart.visible and field.state=="logistics","Depart opens the battlefield chooser without starting combat")
	field.handle_key(KEY_ENTER)
	var kinds := {}
	for foe in field.enemies:
		if not foe.get("boss",false):
			kinds[foe.kind] = true
	verify(kinds.size()==14 and field.enemies.back().get("boss",false),"All ordinary monster kinds and the lord spawn in a real raid")
	var site: Dictionary = field.chests[0]
	field.player = site.p
	field.camera = field.clamp_camera(field.player)
	field.update_interact()
	field.handle_key(KEY_F)
	verify(site.open and field.bag_count()==1,"The relic is looted via the interaction command")
	var uid: String = site.item.uid
	await capture(field,"raid")
	field.mix_panel.open()
	var clock_before: float = field.remaining
	field._process(0.5)
	verify(field.state=="pause" and field.remaining==clock_before,"Settings suspend the live match")
	await capture(field,"settings")
	field.mix_panel.keypress(KEY_ESCAPE)
	field.player = field.GATES[0]
	field.update_interact()
	field.handle_key(KEY_F)
	for i in 60:
		if field.state!="play":
			break
		field.simulate(0.05)
	verify(field.state=="logistics" and field.logistics.report_open and field.profile.data.last.outcome=="escaped","Channeling the gate settles the match and opens the report")
	await capture(field,"report")
	var loaded = field.profile.get_script().new(field.profile_path,field.BLUEPRINTS.size())
	verify(loaded.error==OK and not loaded.find_item(uid).is_empty() and loaded.data.pending.is_empty(),"The same looted instance survives disk reload")
	print("Release round trip: ", "failed" if failed else "passed", " | captures: ",ProjectSettings.globalize_path("user://"))
	quit(1 if failed else 0)
