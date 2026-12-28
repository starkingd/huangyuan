extends Node

# Run this scene windowed, off screen with Dummy audio. Use 844x390 and -- --phone
# for the Toy layout, 1280x720 for the desktop layout. No exported game required.
var g
var out := ""
var failures := 0
var phone := false

func check(ok: bool, reason: String) -> void:
	if not ok:
		failures += 1
		push_error(reason)

func sample(image: Image, x: float, y: float) -> Color:
	var scale := image.get_height()/270.0
	return image.get_pixel(roundi(image.get_width()*0.5+(x-240)*scale),roundi(y*scale))

func snap(still: String) -> void:
	for i in 3:
		g._process(0.0)
		await get_tree().process_frame
		RenderingServer.force_draw(false)
	var image := get_viewport().get_texture().get_image()
	check(image.get_size() == get_window().size, "Capture size mismatch: %s / %s" % [image.get_size(), get_window().size])
	if still == "raid":
		check(sample(image, 60, 31).r > 0.8 and sample(image, 60, 44).g > 0.8, "Missing resource fills")
	elif still == "warning":
		check(sample(image, 60, 31).r < 0.5 and sample(image, 60, 44).g < 0.5, "Resources still show full")
	elif still == "settings":
		check(sample(image, 292, 224).g > 0.8, "Primary save action not visible")
	check(image.save_png(out.path_join(still + ".png")) == OK, "Capture failed: " + still)
	print("Captured ", still, " ", image.get_size())

func click(x: int, y: int) -> void:
	for down in [true, false]:
		if phone:
			g.touch_pointer(Vector2(x, y), down)
		else:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.position = g.get_canvas_transform() * Vector2(x, y)
			event.pressed = down
			g._input(event)

func open_settings() -> void:
	click(360, 17)
	if phone:
		check(g.state == "pause" and not g.mix_panel.visible, "Touch must pause first")
		click(238, 153)
	check(g.mix_panel.visible and g.state == "pause", "Settings did not pause the raid")

func resume() -> void:
	if phone:
		click(183, 194)
	check(not g.mix_panel.visible and g.state == "play", "Could not resume")

func aim(slot: int, still: String) -> void:
	if phone:
		g.touch_point = g.hud.skill_rect(slot).get_center()
		g.touch_pointer(g.touch_point, true)
		g.touch_point += Vector2(-12, -16)
		check(g.touch_aim_drag, "Touch aim did not start")
	else:
		g.selected = slot
		g.select_cast(slot, Vector2(260, 135))
	check(not g.armed_item.is_empty(), "Expected an armed skill")
	await snap(still)
	if phone:
		g.touch_pointer(g.thumb_cancel_center(), false)
	else:
		var cancel := InputEventMouseButton.new()
		cancel.button_index = MOUSE_BUTTON_RIGHT
		cancel.pressed = true
		g._input(cancel)
	check(g.armed_item.is_empty() and not g.touch_aim_drag, "Skill did not cancel")

func test_settings() -> void:
	var menu = g.mix_panel
	var original := FileAccess.get_file_as_bytes(menu.path)
	open_settings()
	await snap("settings")
	click(192, 30)
	click(145, 78)
	click(214, 174)
	check(menu.levels[0] == 0 and not menu.detail_mode, "Slider or low detail choice missed")
	check((menu.phone_modes if phone else menu.slot_modes).count(true) == (3 if phone else 1), "Wrong slot toggled")
	await snap("mixed")
	click(251, 224)
	resume()
	check(menu.detail_mode and menu.levels[0] == 100, "Cancel must restore preferences")
	open_settings()
	menu.keypress(KEY_UP)
	menu.keypress(KEY_UP)
	menu.keypress(KEY_UP)
	menu.keypress(KEY_LEFT)
	check(menu.selected == 6 and not menu.detail_mode, "Keyboard quality focus or selection changed")
	menu.keypress(KEY_RIGHT)
	check(menu.detail_mode, "Keyboard high detail missed")
	menu.keypress(KEY_ESCAPE)
	resume()
	check(FileAccess.get_file_as_bytes(menu.path) == original, "Cancel wrote preferences")
	open_settings()
	click(318, 224)
	resume()
	var migrated := ConfigFile.new()
	check(migrated.load(menu.path) == OK and migrated.get_value("display", "high_detail", false), "Save did not persist default high detail")
	check(not migrated.has_section_key("display", "paper"), "Save retained legacy style")
	# Match tests/toy.cjs for both quality choices, including touch pause/resume.
	for high in [false, true]:
		open_settings()
		click(242 if high else 192, 30)
		click(318, 224)
		resume()
		await snap("high" if high else "low")
		check(menu.saved_detail == high and menu.detail_mode == high, "Quality choice not applied")
		check(g.art.stage.paper != null and g.art.stage.high_detail == high, "Expected paper at the chosen quality")
		var config := ConfigFile.new()
		check(config.load(menu.path) == OK and config.get_value("display", "high_detail") == high, "Quality was not saved")
		check(not config.has_section_key("display", "paper"), "Legacy key written")
		check(not menu.saved_controls[2] and not menu.saved_controls[1], "Window or mouse settings changed")
		menu.setup(menu.path)
		check(menu.saved_detail == high and menu.detail_mode == high, "Quality did not reload")

func _ready() -> void:
	var window := get_window()
	if DisplayServer.get_name() == "headless" or OS.has_feature("bili_toy") or get_tree().has_meta("selected_role"):
		get_tree().quit(2)
		return
	window.mode = Window.MODE_WINDOWED
	window.position = Vector2i(-4000, -4000)
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED or window.position.x > -3000 or window.position.y > -3000:
		printerr("Expected an off-screen desktop window, got ", window.mode, " at ", window.position)
		get_tree().quit(2)
		return
	phone = "--phone" in OS.get_cmdline_user_args()
	window.size = Vector2i(844, 390) if phone else Vector2i(1280, 720)
	await get_tree().process_frame
	out = OS.get_environment("TEMP").replace("\\", "/").path_join("hud_design-%s-%d" % ["phone" if phone else "pc", OS.get_process_id()])
	if not out.is_absolute_path() or DirAccess.make_dir_absolute(out) != OK:
		printerr("Could not create isolated directory: ", out)
		get_tree().quit(2)
		return
	print("HUD captures: ", out)
	var cfg := ConfigFile.new()
	cfg.set_value("controls", "fullscreen", false)
	cfg.set_value("controls", "lock_mouse", false)
	cfg.set_value("mix", "music_enabled", false)
	cfg.set_value("display", "paper", false)
	var profile := out.path_join("isolated.cfg")
	if cfg.save(profile + ".audio") != OK:
		get_tree().quit(2)
		return
	g = preload("res://game.gd").new()
	g.profile_path = profile
	add_child(g)
	check(g.mix_panel.saved_detail and g.mix_panel.detail_mode, "Legacy style must default to high detail")
	g.set_process(false)
	g.set_process_input(false)
	g.rng.seed = 5031
	g.touch_controls = phone
	if phone:
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		var screen := Rect2(Vector2.ZERO, window.get_visible_rect().size)
		window.canvas_transform = PhoneFrame.fit_frame(screen.size, screen, false)
		PhoneFrame.active = true
		PhoneFrame.bounds = window.canvas_transform.affine_inverse() * screen
		PhoneFrame.safe_bounds = PhoneFrame.bounds
		g.hud.type = preload("res://fonts/game-ui.ttf")
		g.mix_panel.type = g.hud.type
		# Desktop lacks the bili_toy feature flag which normally draws this control.
		g.hud.draw.connect(g.hud.draw_thumb_basic)
	var kit: Array[Dictionary] = [g.seal(0), g.seal(1), g.seal(2)]
	g.start_round(kit, {}, {})
	g.art.round_started -= 2.0
	g.notice_time = 0.0
	for i in 4:
		var point: Vector2 = g.hud.skill_rect(i).get_center()
		check(g.hud.skill_at(point) == i, "Skill hit area changed")
	for i in 3:
		check(g.hud.bag_at(Vector2((26 if phone else 374) + 38 * i, 248)) == i, "Bag hit area changed")
	check(g.hud.gate_at(g.hud.map_point(g.GATES[0])) == 0, "Gate hit area changed")
	await snap("raid")
	await test_settings()
	open_settings()
	click(312, 56)
	click(318, 224)
	resume()
	check((g.mix_panel.saved_phone_modes if phone else g.mix_panel.saved_modes).count(true) == 4, "Normal cast setting missed")
	g.health = 19.1
	g.energy = 6.5
	g.casts[1] = 2.6
	g.remaining = 24.25
	g.basic.remaining = 0.22
	g.blood_shield = 12.5
	g.pinned_gate = 1
	g.bag[0] = g.seal(4)
	await snap("warning")
	g.player = g.GATES[1]
	g.camera = g.clamp_camera(g.player)
	g.update_interact()
	g.do_interact()
	check(g.extraction > 0 and g.extract_gate == 1, "Did not start extraction")
	g.extraction *= 0.5
	await snap("extract")
	check(g.extraction > 0 and g.extract_gate == 1, "Extraction interrupted")
	kit = [g.Catalog.node_item(6, 9, 1), g.Catalog.node_item(6, 9, 0), g.Catalog.node_item(8, 4, 0)]
	var stance: Dictionary = g.seal(18)
	stance.rank = 9
	var passive: Dictionary = g.seal(19)
	passive.rank = 9
	g.start_round(kit, stance, passive)
	g.basic.remaining = 0
	g.art.round_started -= 2.0
	await snap("equipped")
	await aim(1, "charge")
	g.notice_time = 0
	g.energy = 41
	g.health -= 42
	g.afterlight.record(g, 33, 0, g.player)
	g.borrowed_time[g.slots[0].get("uid", g.slots[0].id)] = 4.5
	await aim(0, "preview")
	await snap("cancelled")
	g.state = "pause"
	await snap("pause")
	g.mix_panel.open()
	g.mix_panel.error_note = true
	await snap("retry")
	g.mix_panel.close(false)
	g.state = "logistics"
	g.mix_panel.open()
	await snap("base-settings")
	click(195, 222)
	check(g.mix_panel.quit_prompt, "Exit confirmation missing")
	await snap("quit")
	click(179, 154)
	check(not g.mix_panel.quit_prompt and g.mix_panel.visible, "Could not return to settings")
	print("HUD checks: ", failures, " failures")
	get_tree().quit(1 if failures else 0)
