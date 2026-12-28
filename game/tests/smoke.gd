extends SceneTree

var failures := 0
const Save = preload("res://logistics_save.gd")
const Craft = preload("res://crafting.gd")

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		printerr(message)

func run() -> void:
	var field = load("res://main.tscn").instantiate()
	var save_path := "user://smoke-logistics-%d.cfg" % OS.get_process_id()
	field.profile_path = save_path
	if "--sword-preview" in OS.get_cmdline_user_args():
		var cfg:=ConfigFile.new()
		cfg.set_value("controls","fullscreen",false)
		cfg.set_value("controls","lock_mouse",false)
		cfg.set_value("mix","music_enabled",false)
		if cfg.save(save_path+".audio")!=OK:
			quit(2)
			return
	root.add_child(field)
	await process_frame
	field.set_process(false)
	if "--guise-preview" in OS.get_cmdline_user_args():
		await capture_guise_forms(field)
		field.free()
		DirAccess.remove_absolute(save_path)
		quit(int(failures>0))
		return
	if "--sword-preview" in OS.get_cmdline_user_args():
		await capture_swords(field)
		field.free()
		await create_timer(.2).timeout
		DirAccess.remove_absolute(save_path+".audio")
		DirAccess.remove_absolute(save_path)
		quit(int(failures>0))
		return
	check_seal_audio(field)
	field.audio_players.clear()
	check_music(field)
	check(field.state == "logistics" and field.profile.data.vault.is_empty(), "Start at the logistics screen with base gear")
	field.handle_key(KEY_ENTER)
	check(field.logistics.chart.visible and field.profile.data.pending.is_empty(),"Depart opens map and difficulty selection before reserving gear")
	field.handle_key(KEY_ENTER)
	check(field.state == "play" and field.chests.size() == 10 and field.enemies.size() == 26 and field.enemies.back().get("boss", false), "Expanded world has ten staffed caches and a boss")
	check_camera(field)
	await check_command_input(field,"--preview" in OS.get_cmdline_user_args())
	await check_cast_feedback(field,"--preview" in OS.get_cmdline_user_args())
	await check_defeats(field,"--preview" in OS.get_cmdline_user_args())
	check_aim(field)
	await check_shot_contacts(field,"--preview" in OS.get_cmdline_user_args())
	check_lance_and_cast_buffer(field)
	check_melee_feedback(field)
	var landing: float = field.art.flight_height(0.1)
	check(field.art.flight_height(field.FLIGHT_TIME) == 0 and field.art.flight_height(0) == 0 and field.art.flight_height(0.8) == 10 and landing > 0 and landing < 10,"Visual flight lifts and lands smoothly without changing the movement window")
	check_siphoner(field)
	await check_rifter(field,"--preview" in OS.get_cmdline_user_args())
	await check_prism(field,"--preview" in OS.get_cmdline_user_args())
	await check_weaver(field,"--preview" in OS.get_cmdline_user_args())
	await check_support_camp(field,"--preview" in OS.get_cmdline_user_args())
	await check_zone_art(field,"--preview" in OS.get_cmdline_user_args())
	await check_lord_ring(field,"--preview" in OS.get_cmdline_user_args())
	if "--preview" in OS.get_cmdline_user_args():
		await capture_contact(field)
		await capture_cast_poses(field)
	check(field.max_energy() == 100 + 4 * field.attributes[3] and field.energy == field.max_energy(), "Deploy with a full wisdom-sized pool")
	check(is_equal_approx(field.base_regen([0,0,0,10,0], {}), 2.5), "Ten wisdom raises natural regeneration by only half a point")
	var saved_position: Vector2 = field.player
	var field_rate: float = field.regen_rate()
	field.player = field.POOLS[0]
	check(is_equal_approx(field.regen_rate(), field_rate + 4.0), "Springs provide a modest local bonus")
	field.player = saved_position
	field.energy = 25
	field.refresh_traits()
	check(field.energy == 25, "Recalculating equipment never refills mana")
	field.restore_energy(1000)
	check(field.energy == field.max_energy(), "Restoration respects wisdom cap")
	var target := Vector2(390, 521)
	check(field.cast(1, target), "Place wall in the spawn clearing")
	check(field.gesture_kind == "plant" and field.gesture_origin == field.player,"Terrain uses a planted pose without relocating its caster")
	check(field.walls.size() == 5 and field.collision(target, 1.0), "Wall places five collision tiles")
	check(not field.cast(1, target), "Wall cooldown prevents a double cast")
	check(field.cast(0, field.player + Vector2(150, 0)), "Cast a fire projectile")
	check(field.gesture_kind == "shot" and field.gesture_face == 1,"Projectile replaces the previous pose on the same frame")
	check(not field.cast(0,field.player-Vector2(80,0)) and field.gesture_face == 1 and field.facing == 1,"Rejected input does not turn the character or restart the action")
	for i in 20:
		field.tick_effects(0.02)
	check(field.shots.is_empty(), "Fire projectile stops at a wall")
	field.tick_effects(12.0)
	check(field.collision(target, 1.0), "Undestroyed earth still blocks after the former eleven-second deadline")
	var enemy: Dictionary = field.enemies[0]
	field.player = Vector2(enemy.p) - Vector2(90, 0)
	check(field.cast(2, enemy.p), "Cast a water field")
	check(field.gesture_kind == "sweep","Water field uses the sweeping motion")
	check(field.floods.size() == 1 and enemy.hp < 42, "Water damages nearby enemies")
	var enemy_origin := Vector2(enemy.p)
	field.tick_enemies(0.05)
	check(Vector2(enemy.p).distance_to(enemy_origin) < 3.0, "Water slows enemy movement")

	field.player = field.CAMPS[0]
	field.chests[0].item = field.seal(3)
	field.chests[0].recipe = "6:6"
	field.update_interact()
	field.handle_key(KEY_F)
	check(field.bag_count() == 1 and field.chests[0].open, "Interact to loot a chest")
	field.handle_key(KEY_TAB)
	check(field.inventory_open, "Tab opens the live inventory")
	var before: float = field.remaining
	field.simulate(0.05)
	check(field.remaining < before, "Inventory keeps the round clock running")
	drag(field, 3, 6)
	check(field.sealed.is_empty() and field.bag_count() == 1 and not field.inventory.feedback.is_empty(), "New loot cannot enter the sealed slot")
	drag(field, 3, 5)
	check(field.bag[0].is_empty() and field.bag[2].id == 3, "Dragging moves loot into the exact backpack slot")
	drag(field, 5, 0)
	check(field.slots[0].id == 3 and field.bag_count() == 0, "Drag to equip a looted seal")
	drag(field, 0, 4)
	check(field.slots[0].id == 3 and field.bag_count() == 0, "Drag cannot bypass the equipment cooldown")
	field.handle_key(KEY_TAB)
	await check_gate_guidance(field,"--preview" in OS.get_cmdline_user_args())
	field.handle_key(KEY_F)
	field.profile.path = "user://missing-%d/warehouse.cfg" % OS.get_process_id()
	for step in 54:
		field.simulate(0.05)
	check(field.state == "settlement" and field.profile.data.vault.is_empty(), "Failed settlement leaves loot available for retry")
	field.profile.path = save_path
	field.handle_key(KEY_ENTER)
	check(field.state == "logistics" and field.profile.data.vault.size() == 1, "Extraction deposits equipped loot")
	check(field.profile.data.last.fresh.size() == 1, "Report distinguishes fresh loot")
	check(field.profile.data.known.has("6:6") and field.profile.data.last.recipes.has("6:6"), "A high-tier chest fragment unlocks only on successful extraction")
	await check_report_shards(field,save_path+".report","--preview" in OS.get_cmdline_user_args())
	check_report_shortcuts(field)
	var looted: Dictionary = field.profile.data.vault[0]
	var other: Dictionary = field.seal(5)
	var next: Dictionary = field.profile.data.duplicate(true)
	next.vault.append(other)
	check(field.profile.commit(next) == OK, "Set up a second item for customization tests")
	field.handle_key(KEY_ENTER)
	var ui = field.logistics
	ui.search.grab_focus()
	ui.search.insert_text_at_caret("水 主动 1转")
	check(ui.visible_items() == [other], "Search combines element, type and rank")
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	check(field.state == "logistics" and not ui.search.has_focus(), "Enter submits the focused search without deploying")
	ui.element_filter = ui.filters.find("火")
	check(ui.visible_items().is_empty(), "Search intersects the element filter")
	ui.element_filter = 0
	ui.search.clear()
	ui.set_mode(1)
	ui.search.insert_text_at_caret("深潮")
	check(ui.visible_items() == [other], "Craft warehouse accepts partial or full names")
	ui.search.clear()
	ui.search.release_focus()
	ui.set_mode(0)
	field.logistics.handle_click(Vector2(220, 92), MOUSE_BUTTON_LEFT)
	field.logistics.handle_click(Vector2(100, 184), MOUSE_BUTTON_LEFT)
	check(field.profile.data.plan[3] == other.uid, "Click an item and the protected slot to assign it")
	check(field.profile.set_slot(0, looted.uid) == OK, "Assign risky gear")
	check(field.profile.set_slot(1, looted.uid) == OK and field.profile.data.plan[0].is_empty(), "Moving gear clears its old slot")
	var reloaded := Save.new(save_path, field.BLUEPRINTS.size())
	check(reloaded.error == OK and reloaded.data.plan[1] == looted.uid and reloaded.data.plan[3] == other.uid, "Warehouse and slots reload from disk")
	field.profile.path = "user://missing-%d/warehouse.cfg" % OS.get_process_id()
	check(field.profile.set_slot(2, looted.uid) != OK and field.profile.data.plan[1] == looted.uid, "A failed save preserves the previous plan")
	field.profile.path = save_path
	field.handle_key(KEY_ENTER)
	field.handle_key(KEY_ENTER)
	check(field.sealed.uid == other.uid and field.slots[1].uid == looted.uid and field.profile.data.vault.size() == 1, "Deploy removes risk gear and keeps protected seal inactive")
	field.handle_key(KEY_TAB)
	drag(field, 1, 6)
	check(field.sealed.uid == other.uid and field.slots[1].uid == looted.uid, "Dragging cannot change the sealed slot")
	drag(field, 6, 5)
	check(field.sealed.uid == other.uid and field.bag[2].is_empty(), "Dragging cannot take gear out of the sealed slot")
	reloaded = Save.new(save_path, field.BLUEPRINTS.size())
	check(reloaded.error == OK and reloaded.data.plan[3] == other.uid and reloaded.is_carried(looted.uid), "Saved raid separates protected gear from carried gear")
	field.handle_key(KEY_ESCAPE)
	field.handle_key(KEY_R,false,false,Vector2(310,140))
	check(field.casts[3] > 0.0 and field.floods.size() == 1 and field.energy < field.max_energy(), "R casts the protected seal using shared energy")
	field.player = field.CAMPS[1]
	field.chests[1].recipe = "9:7"
	field.update_interact()
	field.handle_key(KEY_F)
	field.health = 0.0
	field.raid_shards["火"] = 2
	field.simulate(0.01)
	check(field.profile.data.shards.get("火",0) == 0 and field.profile.data.last.shards.get("火",0) == 2,"Lost field shards never enter the warehouse")
	check(field.state == "logistics" and field.profile.data.vault.size() == 1 and field.drops.size() == 2, "Risk gear and fresh loot drop while protected gear survives")
	check(field.profile.data.last.lost.size() == 2 and field.profile.data.last.outcome == "dead", "Death report records both kinds of loss")
	check(not field.profile.data.known.has("9:7"), "Failed extraction cannot unlock a carried recipe fragment")
	field.handle_key(KEY_ENTER)
	check(field.profile.set_slot(2, other.uid) == OK and field.profile.data.plan[3].is_empty(), "Move a protected item to a skill slot in logistics")
	field.handle_key(KEY_ENTER)
	field.handle_key(KEY_ENTER)
	field.player = field.GATES[0]
	check(field.raid_shards.is_empty(),"New deployment empties field shard pouch")
	field.raid_shards["水"] = 3
	field.update_interact()
	field.handle_key(KEY_F)
	for i in 54:
		field.simulate(0.05)
	check(field.profile.data.last.returned.size() == 1 and field.profile.data.last.fresh.is_empty() and field.profile.data.plan[2] == other.uid, "Recovered gear returns to stock and stays prepared")
	check(field.profile.data.shards.get("水",0) == 3 and field.profile.data.last.shards.get("水",0) == 3,"Extracted field shards enter the matching element balance once")
	field.handle_key(KEY_ENTER)
	field.handle_key(KEY_ENTER)
	field.handle_key(KEY_ENTER)
	var reopened := Save.new(save_path, field.BLUEPRINTS.size())
	check(reopened.error == OK and reopened.data.pending.carried.size() == 1 and reopened.data.vault.is_empty(), "In-progress gear stays checked out on disk")
	field.profile = reopened
	check(field.recover_interrupted(), "Interrupted raid can be settled after reopening")
	check(field.profile.data.last.outcome == "abandoned" and field.profile.data.last.lost.size() == 1, "Interrupted raid cannot duplicate checked-out gear")

	check_passive(field, save_path + ".passive")
	check_variants(field)
	check_new_elements(field)
	await check_wall_tiles(field)
	if "--preview" in OS.get_cmdline_user_args():
		field.camera = field.clamp_camera(field.player)
		field.notice_time = 0.0
		field._process(0.0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/wall-tiles.png") == OK, "Capture independent wall tile health bars")
		var boss: Dictionary = field.enemies.back()
		var old_camera: Vector2 = field.camera
		field.camera = field.clamp_camera(boss.p)
		boss.charge = 0.55
		field.art.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/relic-lord.png") == OK, "Render boss telegraph in the southeast camp")
		boss.charge = 0.0
		field.camera = old_camera
	check_full_backpack(field)
	await check_ground_pile(field,"--preview" in OS.get_cmdline_user_args())
	await check_crafting(field, save_path + ".craft")
	await check_atlas(field, save_path + ".atlas")
	await check_shards(field, save_path + ".shards","--preview" in OS.get_cmdline_user_args())
	await check_motes(field,"--preview" in OS.get_cmdline_user_args())
	check_sorting(field,save_path+".sorting")
	await check_search_roles(field,save_path+".search","--preview" in OS.get_cmdline_user_args())
	await check_loadout_preview(field,save_path+".fitting","--preview" in OS.get_cmdline_user_args())
	await check_presets(field,save_path+".presets","--preview" in OS.get_cmdline_user_args())
	check_legendary(field, save_path + ".legend")
	if "--preview" in OS.get_cmdline_user_args():
		field.player = field.CAMPS[0] + Vector2(-18, 18)
		field.camera = field.clamp_camera(field.player)
		field.notice_time = 0.0
		var previous_mouse := root.get_mouse_position()
		check(root.mode == Window.MODE_FULLSCREEN and root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS,"Auto fullscreen and native-resolution UI")
		field.handle_key(KEY_F11)
		await process_frame
		check(root.mode == Window.MODE_WINDOWED,"F11 leaves fullscreen")
		field.handle_key(KEY_F11)
		await process_frame
		check(root.mode == Window.MODE_FULLSCREEN,"F11 restores fullscreen")
		var old_slot: Dictionary = field.slots[0]
		var old_selection: int = field.selected
		field.selected = 0
		var original_targets: Array[Dictionary] = field.enemies.duplicate(true)
		for i in 3:
			field.enemies[i].p = field.player + Vector2(35 + 33*i, -29 + (i%2)*28)
			field.enemies[i].hp = 30
		field._process(0.0)
		root.warp_mouse(field.screen_point(field.enemies[0].p))
		await process_frame
		for id in field.BLUEPRINTS.size():
			field.slots[0] = field.seal(id)
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			if id == 9:
				check(root.get_texture().get_image().save_png("res://build/aim-chain.png") == OK, "Capture live chain indicator")
		field.slots[0] = old_slot
		field.selected = old_selection
		field.enemies.assign(original_targets)
		field._process(0.0)
		root.warp_mouse(field.hud.ground_rect().position + Vector2(8, 6))
		var tooltip_rendered := false
		field._process(0.0)
		for i in 20:
			root.warp_mouse(field.hud.ground_rect().position + Vector2(8, 6))
			await create_timer(0.025).timeout
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var sample := Vector2i(Vector2(230,102.5)*Vector2(image.get_size())/field.SIZE)
			var drops: Array = field.nearby_drops()
			if not drops.is_empty() and image.get_pixelv(sample).to_html(false) == field.Catalog.describe(drops[0].item).color.to_html(false):
				tooltip_rendered = true
				break
		check(tooltip_rendered, "Ground tooltip paints its item-colored panel at native resolution")
		check(root.get_texture().get_image().save_png("res://build/ground-tooltip.png") == OK, "Save the ground loot tooltip")
		field.handle_key(KEY_TAB)
		field.inventory.inspect(3)
		root.warp_mouse(previous_mouse)
		field._process(0.0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/raid-inventory.png") == OK, "Save the inventory preview")
		field.finish("escaped")
		field.logistics.handle_key(KEY_ENTER)
		field.profile.set_slot(0, field.profile.data.vault[0].uid)
		field.profile.set_slot(3, field.profile.data.vault[2].uid)
		field.logistics.selected_uid = field.profile.data.vault[1].uid
		field.logistics.sort_by = 5
		field._process(0.0)
		await RenderingServer.frame_post_draw
		var result := root.get_texture().get_image().save_png("res://build/logistics.png")
		check(result == OK, "Save the rendered logistics preview")
		field.logistics.sort_by = 0
		root.warp_mouse(Vector2(410, 96))
		await process_frame
		var key_shift := InputEventKey.new()
		key_shift.keycode = KEY_SHIFT
		key_shift.physical_keycode = KEY_SHIFT
		key_shift.pressed = true
		Input.parse_input_event(key_shift)
		for i in 4:
			field.logistics.queue_redraw()
			await RenderingServer.frame_post_draw
		check(not field.logistics.details.item.is_empty() and field.logistics.search.visible and field.logistics.details.z_index > field.logistics.search.z_index, "Warehouse details render above the live search field")
		check(root.get_texture().get_image().save_png("res://build/warehouse-detail.png") == OK, "Capture warehouse tooltip over search box")
		key_shift.pressed = false
		Input.parse_input_event(key_shift)
		await process_frame
		field.logistics.open_report()
		field._process(0.0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/report.png") == OK, "Save the rendered report preview")
		field.logistics.handle_key(KEY_ENTER)
		field.logistics.set_mode(1)
		for item in field.profile.data.vault:
			if not field.profile.data.plan.has(item.uid):
				field.logistics.place(0, item.uid)
				break
		field._process(0.0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/crafting.png") == OK, "Capture the crafting workbench")
		field.logistics.set_mode(2)
		var fork_node: Dictionary = field.logistics.book_nodes(3).filter(func(n): return n.key == "3:2@0.1").front()
		root.warp_mouse(fork_node.rect.get_center())
		await process_frame
		field._process(0.0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/recipes.png") == OK, "Capture discovered recipes")
		var shift := InputEventKey.new()
		shift.keycode = KEY_SHIFT
		shift.physical_keycode = KEY_SHIFT
		shift.pressed = true
		Input.parse_input_event(shift)
		await process_frame
		field.logistics.queue_redraw()
		await RenderingServer.frame_post_draw
		check(Input.is_key_pressed(KEY_SHIFT) and root.get_texture().get_image().save_png("res://build/seal-shift.png") == OK, "Capture held Shift tooltip")
		shift.pressed = false
		Input.parse_input_event(shift)
		root.warp_mouse(previous_mouse)
		field.logistics.set_mode(3)
		field._process(0.0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/shards.png") == OK, "Capture shard foundry")
	await check_hero_response(field,save_path+".reactions","--preview" in OS.get_cmdline_user_args())
	await check_control_fields(field,"--preview" in OS.get_cmdline_user_args())
	await check_mobility_landings(field,save_path+".landings","--preview" in OS.get_cmdline_user_args())
	await check_cast_modes(field,save_path+".castmode","--preview" in OS.get_cmdline_user_args())
	await check_shift_aim(field,save_path+".shiftaim","--preview" in OS.get_cmdline_user_args())
	await check_swing_cover(field,save_path+".cover","--preview" in OS.get_cmdline_user_args())
	await check_chest_feedback(field,save_path+".relic","--preview" in OS.get_cmdline_user_args())
	check_supply_sites(field,save_path+".supply")
	await check_page_pouch(field,save_path+".pages","--preview" in OS.get_cmdline_user_args())
	await check_shield_casts(field,save_path+".shields","--preview" in OS.get_cmdline_user_args())
	await check_ember_lob(field,save_path+".ember","--preview" in OS.get_cmdline_user_args())
	await check_gleaner(field,save_path+".glean","--preview" in OS.get_cmdline_user_args())
	await check_wave_cover(field,save_path+".wave","--preview" in OS.get_cmdline_user_args())
	await check_projected_skill(field,save_path+".timing","--preview" in OS.get_cmdline_user_args())
	await check_chain_release(field,save_path+".lightning","--preview" in OS.get_cmdline_user_args())
	await check_elemental_mines(field,save_path+".mines","--preview" in OS.get_cmdline_user_args())
	await check_disc_camp(field,save_path+".discs","--preview" in OS.get_cmdline_user_args())
	await check_ready_book(field,save_path+".readybook","--preview" in OS.get_cmdline_user_args())
	await check_damage_recap(field,save_path+".recap","--preview" in OS.get_cmdline_user_args())
	await check_bud_lamp(field,save_path+".buds","--preview" in OS.get_cmdline_user_args())
	await check_veil(field,save_path+".veil","--preview" in OS.get_cmdline_user_args())
	await check_lure(field,save_path+".lure","--preview" in OS.get_cmdline_user_args())
	await check_beacon(field,save_path+".beacon","--preview" in OS.get_cmdline_user_args())
	await check_breaker(field,save_path+".breaker","--preview" in OS.get_cmdline_user_args())
	await check_contract(field,save_path+".contract","--preview" in OS.get_cmdline_user_args())
	await check_siphon_pulses(field,save_path+".siphon","--preview" in OS.get_cmdline_user_args())
	await check_site_hands(field,save_path+".gather","--preview" in OS.get_cmdline_user_args())
	await check_forge_result(field,save_path+".forge-result","--preview" in OS.get_cmdline_user_args())
	await check_spare_picker(field,save_path+".spares","--preview" in OS.get_cmdline_user_args())
	await check_exit_review(field,save_path+".exit","--preview" in OS.get_cmdline_user_args())
	await check_wall_forge(field,save_path+".walls","--preview" in OS.get_cmdline_user_args())
	check_wind_runup(field,save_path+".runup")
	check_fold_route(field,save_path+".folds")
	check_spark_route(field,save_path+".sparks")
	check_dragon_muster(field,save_path+".muster")
	check_fire_loadout(field,save_path+".fire")
	check_banks_and_guise(field,save_path+".banks")
	await check_bash_guard(field,save_path+".guard","--preview" in OS.get_cmdline_user_args())
	await check_audio_panel(field,save_path+".mix","--preview" in OS.get_cmdline_user_args())
	DirAccess.remove_absolute(save_path)
	DirAccess.remove_absolute(save_path+".audio")
	var retiring := []
	for voice in field.music.voices.values():
		if voice.playing:
			retiring.append(weakref(voice.get_stream_playback()))
			voice.stop()
	await check_biomes(field,save_path+".maps","--preview" in OS.get_cmdline_user_args())
	await check_cultivation(field,save_path+".training","--preview" in OS.get_cmdline_user_args())
	check_skill_language(field)
	field.queue_free()
	await process_frame
	await process_frame
	# Audio callbacks retire stopped playbacks on their own clock, not the scene frame.
	for i in 30:
		if retiring.all(func(ref): return ref.get_ref()==null):
			break
		await create_timer(0.02,true,false,true).timeout
	print("Smoke checks: ", "passed" if failures == 0 else "failed")
	quit(failures)

func check_wave_cover(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var template: Dictionary = field.enemies[0].duplicate(true)
	field.enemies.clear()
	field.props.clear()
	field.slots[0] = field.seal(5)
	var home: Vector2 = field.player
	var reach: float = field.WAVE_TIME*field.WAVE_SPEED
	var offsets := [Vector2(34,0),Vector2(82,0),Vector2(86,18),Vector2(115,-15),Vector2(reach-0.3,18),Vector2(reach+0.4,18),Vector2(86,21.3)]
	for i in offsets.size():
		var unit := template.duplicate(true)
		unit.merge({"p":home+offsets[i],"home":home+offsets[i],"id":i},true)
		field.enemies.append(unit)
	var tile := {"p":home+Vector2(54,0),"hp":24.0,"max_hp":24.0,"ttl":15.0,"color":Color("#ba9c82"),"box":Rect2(home+Vector2(48,-6),Vector2(12,12))}
	field.walls.append(tile)
	for fine in [true,false]:
		for e in field.enemies:
			e.hp = 100.0
			e.erase("wave_slow")
		field.casts[0] = 0
		field.energy = field.max_energy()
		check(field.cast(0,home+Vector2.RIGHT*150),"Launch deep tide on an unobstructed origin")
		for i in (93 if fine else 1):
			field.tick_effects(0.01 if fine else 1.3)
		for i in offsets.size():
			var hit := i in [0,2,3,4]
			var foe: Dictionary = field.enemies[i]
			check(is_equal_approx(foe.hp,100-19*field.attack_power() if hit else 100) and foe.has("wave_slow")==hit,"Split wave: full damage exactly once for exposed lanes only, independent of step size (target %d)"%i)
		check(field.floods.is_empty() and tile.hp==24,"Wave ends at its range and cannot erode the cover it hits")
	field.spawn_wave(home+Vector2(90,0),Vector2.LEFT,19,10)
	field.tick_effects(0.30)
	check(field.floods.size()==1 and int(field.floods[0].lanes)!=127,"Reverse wave also splits on a narrow wall")
	field.floods.clear()
	field.walls.append({"box":Rect2(home+Vector2(44,-36),Vector2(4,72)),"hp":24.0,"max_hp":24.0,"ttl":10.0,"color":Color.WHITE})
	field.spawn_wave(home,Vector2.RIGHT,21,19)
	field.tick_effects(0.4)
	check(field.floods.is_empty(),"Wide cover extinguishes every lane in one long frame")
	field.walls.pop_back()
	var shoulder := {"box":Rect2(home+Vector2(-4,7),Vector2(8,3)),"hp":24.0}
	field.walls.append(shoulder)
	check(field.wave_open(home,Vector2.RIGHT,21)!=127,"Wave cannot originate across a wall brushing the caster's shoulder")
	field.walls.pop_back()
	field.walls.clear()
	field.spawn_wave(home,Vector2.RIGHT,21,19)
	field.tick_effects(0.1)
	field.walls.append(tile)
	field.tick_effects(0.20)
	var survivors: int = field.floods[0].lanes
	field.walls.clear()
	field.tick_effects(0.15)
	check(survivors!=127 and survivors==field.floods[0].lanes,"A newly erected wall cuts the live wave; destroyed lanes cannot reappear after the wall falls")
	field.floods.clear()
	field.walls.append(tile)
	if capture:
		field.enemies.resize(3)
		for e in field.enemies:
			e.hp = e.max_hp
		field.particles.clear()
		field.hit_labels.clear()
		var old_mouse: Vector2 = field.get_global_mouse_position()
		field.camera = field.clamp_camera(home+Vector2(60,0))
		root.warp_mouse(field.screen_point(home+Vector2(145,0)))
		await process_frame
		field.selected = 0
		field.casts[0] = 0
		field.notice_time = 0
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/wave-cover-aim.png")==OK,"Render per-lane reach behind partial cover")
		check(field.cast(0,home+Vector2.RIGHT*145),"Fire the previewed wave")
		root.warp_mouse(Vector2(410,30))
		await process_frame
		for i in 60:
			field.tick_effects(0.01)
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/wave-cover-hit.png")==OK,"Render the gap in the advancing crest behind cover")
		root.warp_mouse(old_mouse)
	DirAccess.remove_absolute(path)

func check_ember_lob(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var units: Array = field.enemies.filter(func(e): return e.kind==2 and not e.get("boss",false))
	check(not units.is_empty(),"Fire caster comes from the live encounter roster")
	if units.is_empty():
		return
	var mage: Dictionary = units[0]
	var start: Vector2 = field.SPAWN
	var target := start+Vector2(80,0)
	var max_hp: float = field.max_health()
	var reset := func():
		field.enemies.assign([mage])
		mage.merge({"p":start,"home":start,"hp":mage.max_hp,"attack":0.0},true)
		mage.erase("lob")
		field.player = target
		field.floods.clear()
		field.health = max_hp
		field.hurt = 0
	var advance := func(dt: float):
		field.tick_enemies(dt)
		field.tick_effects(dt)
	reset.call()
	advance.call(0.18)
	check(mage.has("lob") and mage.lob.target==target and not field.hud.foe_windup(mage).is_empty() and field.floods.is_empty(),"Raised staff has a target and a readable cast bar but no independent projectile yet")
	field.floods.append({"p":start,"ttl":0.6,"r":16.0,"hold_attack":true,"slow":1.0})
	advance.call(0.5)
	check(not mage.has("lob") and not field.floods.any(func(f): return f.get("hostile",false)) and field.health==max_hp,"Interrupt before release cancels the explosion")
	reset.call()
	field.floods.append({"p":start,"ttl":1.5,"r":16.0,"stasis":true,"slow":1.0})
	advance.call(0.5)
	check(mage.has("lob") and is_equal_approx(mage.lob.left,field.EMBER_WIND-0.19),"Time field slows the cast before release")
	reset.call()
	var shot_frames := []
	var old_mouse: Vector2 = field.get_global_mouse_position()
	field.camera = field.clamp_camera(start.lerp(target,0.5))
	advance.call(0.26)
	if capture:
		root.warp_mouse(Vector2(410,32))
		await process_frame
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		shot_frames.append(root.get_texture().get_image())
	field.player += Vector2(field.EMBER_RADIUS+17,9)
	advance.call(0.32)
	check(not mage.has("lob") and field.floods.size()==1 and field.floods[0].p==target and is_equal_approx(field.floods[0].ttl,0.27),"Release locks the old position and preserves the exact unspent flight time")
	if capture:
		field.art.queue_redraw()
		await RenderingServer.frame_post_draw
		shot_frames.append(root.get_texture().get_image())
	mage.hp = 0
	advance.call(0.33)
	check(field.enemies.is_empty() and field.health==max_hp and field.floods.size()==1 and field.floods[0].get("blast",false),"A released shell lands after caster death and misses outside its circle")
	if capture:
		field.art.queue_redraw()
		await RenderingServer.frame_post_draw
		shot_frames.append(root.get_texture().get_image())
		var sheet := Image.create(188,3*100,false,Image.FORMAT_RGB8)
		var area := Rect2i(Vector2i(field.screen_point(start))-Vector2i(43,65),Vector2i(188,98))
		for i in shot_frames.size():
			var shot: Image = shot_frames[i]
			shot.resize(480,270,Image.INTERPOLATE_NEAREST)
			shot.convert(sheet.get_format())
			sheet.blit_rect(shot,area,Vector2i(0,i*100))
		sheet.resize(752,1200,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/ember-barrage.png")==OK,"Capture windup, ballistic flight and harmless impact afterglow")
		root.warp_mouse(old_mouse)
	field.player = target
	advance.call(0.08)
	check(field.health==max_hp,"Stepping back into the dissipating flash never triggers damage")
	for fine in [false,true]:
		reset.call()
		for j in (84 if fine else 1):
			advance.call(0.01 if fine else 0.84)
		check(field.health==max_hp,"The landing never hits early on large or small frames")
		field.player = target+Vector2(field.EMBER_RADIUS,0)
		advance.call(0.011)
		check(is_equal_approx(max_hp-field.health,15),"Landing hits the advertised radius once at the same time for either step size")
		field.hurt = 0
		advance.call(0.25)
		check(field.floods.is_empty() and is_equal_approx(max_hp-field.health,15),"Blast clears without a second hit")
	DirAccess.remove_absolute(path)

func check_shield_casts(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var template: Dictionary = field.enemies[0].duplicate(true)
	field.enemies.clear()
	field.props.clear()
	field.floods.clear()
	field.set_normal_cast(true)
	for op in ["bulwark","sacrifice"]:
		var id: int = field.Catalog.ITEMS.find_custom(func(s): return s.type==op)
		field.slots[0 if op=="bulwark" else 1] = field.seal(id)
	var origin: Vector2 = field.player
	var site := origin+Vector2(44,0)
	var pointer: Vector2 = field.screen_point(site)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = pointer
	var tint: Color = field.Catalog.describe(field.slots[0]).color
	field.place_stone(site,tint)
	var stone: Dictionary = field.floods[0]
	stone.stone_hp = 4
	stone.ttl = 1.25
	var mana: float = field.energy
	field.handle_key(KEY_Q,false,false,pointer)
	field._input(click)
	check(field.energy==mana and field.casts[0]==0 and field.floods.size()==1 and stone.stone_hp==4 and stone.ttl==1.25 and field.armed_item==field.slots[0],"Occupied stone placement neither spends nor refreshes and keeps normal aiming")
	if capture:
		root.warp_mouse(pointer)
		await process_frame
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/stone-shield-aim.png")==OK,"Render invalid site and placement feedback")
	click.position = field.screen_point(origin)
	field._input(click)
	check(field.floods.size()==2 and field.casts[0]>0 and field.energy<mana and field.covering_stone().stone_hp==34,"Retargeting places an independent pool which actually covers the caster")
	field.health = 10
	mana = field.energy
	field.handle_key(KEY_W,false,false,pointer)
	field._input(click)
	check(field.health==10 and field.energy==mana and field.armed_item==field.slots[1] and field.casts[1]==0,"Sacrifice cannot spend the final ten HP")
	field.health = 42
	field.blood_shield = 21.5
	field.handle_key(KEY_W,false,false,pointer)
	if capture:
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/blood-shield-aim.png")==OK,"Render the real HP trade and fractional remaining capacity")
	field.hit_labels.clear()
	field._input(click)
	check(field.health==32 and field.blood_shield==24 and field.blood_grace==2 and field.hit_labels.any(func(line): return line.key=="sacrifice_shield" and line.amount==2.5),"Confirmed sacrifice pays once and reports only the actual shield gain")
	field.tick_links(1.8)
	var grace: float = field.blood_grace
	var ally := template.duplicate(true)
	ally.p = origin+Vector2(20,0)
	var caster := template.duplicate(true)
	caster.p = origin+Vector2(74,0)
	caster.weave = {"ally":ally,"armor":18.0,"t":1.0}
	field.enemies.assign([caster,ally])
	field.blood_link = {"unit":ally,"time":2.0,"delay":0.0}
	field.tick_links(0)
	check(caster.weave.armor==14 and field.blood_shield==24 and field.blood_grace==grace,"Absorption by a living weaver cannot extend the player's grace")
	field.blood_link.clear()
	field.tick_links(0.45)
	check(is_equal_approx(field.blood_shield,23.0),"Crossing the grace boundary only decays for the unprotected quarter second")
	field.blood_shield = 24
	field.blood_grace = 0.2
	for i in 9:
		field.tick_links(0.05)
	check(is_equal_approx(field.blood_shield,23.0),"Coarse and subdivided shield decay agree")
	field.blood_shield = 24
	field.casts[1] = 0
	field.hit_labels.clear()
	field.handle_key(KEY_W,false,false,pointer)
	field._input(click)
	check(field.health==22 and field.blood_shield==24 and field.blood_grace==2 and field.hit_labels.size()==1 and field.hit_labels[0].key=="sacrifice_cost","Paying at cap renews grace without claiming a nonexistent shield gain")
	check(field.hud.shield_amount(21.5)=="21.5" and field.hud.shield_amount(0.01)=="<0.1" and field.hud.shield_amount(24)=="24","Shield display precision is consistent for caps, partial and sub-tenth charges")
	check_blood_route(field)
	DirAccess.remove_absolute(path)

func check_blood_route(field:Node) -> void:
	field.selected=1
	var item:Dictionary=field.slots[1]
	var home:Vector2=field.player
	var half:float=field.max_health()/2
	var font:Font=load("res://fonts/game-ui.ttf")
	# rank, health, existing shield, expected health, expected shield, grace.
	var cases:=[[1,40,0,30,14,2],[2,40,23.5,39,24,2],[3,40,0,33,14,2],
		[4,40,0,35,8,7],[4,40,17,37,17,7],[5,half+4,0,half,8,2],[6,17,0,1,40,2],
		[7,40,0,32,12,2],[7,40,17,44,0,0],[8,40,0,32,12,3.5],[8,40,24,28,48,3.5],
		[8,40,58.5,39,60,3.5],[9,40,0,10,60,2]]
	for row in cases:
		item.rank=row[0]
		field.health=row[1]
		field.blood_shield=row[2]
		field.blood_grace=0
		field.energy=field.max_energy()
		field.casts[1]=0
		field.recent_hits.assign([{"lost":7.0}])
		field.heal_wait=4
		var spec:Dictionary=field.Catalog.describe(item)
		var offer:Dictionary=field.blood_offer(spec.program,home+Vector2.RIGHT*200)
		check(offer.error=="" and is_equal_approx(field.health+offer.heal-offer.pay,row[3]) and is_equal_approx(field.blood_shield+offer.shield,row[4]),"Blood trade preview matches authored rank %d"%int(row[0]))
		check(field.cast(1,home+Vector2.RIGHT*200) and field.health==row[3] and field.blood_shield==row[4] and field.blood_grace==row[5],"Confirmed rank %d spends actual life and settles shield once"%int(row[0]))
		check(spec.program.signature=="" and spec.program.shape=="" and spec.program.weave.is_empty(),"No inherited attack or healing field")
		for ch in spec.name+spec.hint:check(font.has_char(ch.unicode_at(0)),"Blood skill has local glyph "+ch)
	var preserved:float=field.blood_shield
	field.blood_grace=6
	check(field.fund_blood(10)==0 and field.blood_shield==preserved and field.blood_grace==6,"Normal 24-cap siphon cannot trim a legendary shield or shorten its grace")
	field.blood_grace=0.2
	check(field.fund_blood(10)==0 and field.blood_grace==0.2,"Minor siphons cannot maintain an oversized shield beyond its purchased window")
	field.aim_origin=Vector2(320,230)
	var quick:Vector2=field.thumb_target(field.aim_origin)
	var far:Vector2=field.thumb_target(field.aim_origin+Vector2.RIGHT*field.THUMB_RANGE)
	field.blood_shield=0
	check(quick==home and field.blood_offer(field.Catalog.describe(item).program,quick).pay==4 and field.blood_offer(field.Catalog.describe(item).program,far).pay==30,"Phone tap is the minimum, while full drag buys the maximum")
	for row in [[2,40,24],[3,40,0],[5,half,0],[6,26,0],[6,1,0],[7,field.max_health(),16],[7,40,2],[8,40,60],[9,30,0],[9,99,12]]:
		item.rank=row[0]
		field.health=row[1]
		field.blood_shield=row[2]
		field.casts[1]=0
		field.energy=field.max_energy()
		field.heal_wait=1
		check(not field.cast(1,far) and field.health==row[1] and field.blood_shield==row[2] and field.casts[1]==0 and field.energy==field.max_energy(),"Rejected rank %d trade leaves payment, shield, mana and cooldown untouched"%int(row[0]))
	item.rank=3
	field.recent_hits.assign([{"lost":0}])
	field.heal_wait=5
	check(not field.cast(1,home),"A fully blocked recent hit cannot fund red stitch")
	item.rank=9
	field.floods.clear()
	for heavy in [false,true]:
		field.health=40
		field.blood_shield=0
		field.blood_grace=0
		field.casts[1]=0
		field.energy=field.max_energy()
		check(field.cast(1,far if heavy else quick),"Settle the selected stake before incoming damage")
		field.hit_player(45.0/field.Maps.DIFFICULTIES[field.raid_difficulty].damage,home)
		check(field.health==(10.0 if heavy else 0.0) and field.blood_shield==(15.0 if heavy else 0.0),"A single hit distinguishes the heavy stake from a fatal underbid")
	field.tick_links(20)
	check(field.health==10 and field.blood_shield==0,"Unused shield decays without refunding prepaid health")
	var was_touch:bool=field.touch_controls
	var old_mode:bool=field.mix_panel.saved_phone_modes[1]
	field.touch_controls=true
	var button:Vector2=field.hud.skill_rect(1).get_center()
	for mode in ["tap","cancel","drag"]:
		field.mix_panel.saved_phone_modes[1]=mode!="tap"
		field.health=40
		field.blood_shield=0
		field.energy=field.max_energy()
		field.casts[1]=0
		check(field.touch_field_input(button,true),"Touch skill button accepts "+mode)
		if mode=="tap":
			check(field.health==36 and field.blood_shield==8,"Quick mobile cast pays only the minimum")
		else:
			check(field.health==40 and field.touch_aim_drag,"Holding selects a price without paying it")
			field.touch_field_input(field.thumb_cancel_center() if mode=="cancel" else button+Vector2.RIGHT*field.THUMB_RANGE,false)
			check(field.health==(40.0 if mode=="cancel" else 10.0) and field.blood_shield==(0.0 if mode=="cancel" else 60.0),"Releasing on cancel never pays; full drag pays exactly 30")
	field.mix_panel.saved_phone_modes[1]=old_mode
	field.touch_controls=was_touch

func check_supply_sites(field: Node, path: String) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var state_before: int = field.rng.state
	field.rng.seed = 71624
	var pools: Array = field.unknown_page_pools(["3:1"])
	check(not pools[0].has("3:1") and pools[-1].size()>pools[0].size(),"Known pages excluded even though upper tiers contain more branches")
	var counts := [0,0,0,0,0,0,0,0]
	for trial in 12000:
		var key: String = field.draw_page(pools)
		var tier := int(key.get_slice("@",0).get_slice(":",1))-1
		counts[tier] += 1
		pools[tier].append(key)
	for i in range(1,counts.size()):
		check(counts[i]<counts[i-1] and counts[i]>0,"Observed page odds descend strictly by result tier")
	for pool in pools:
		pool.clear()
	pools[-1].append("3:8")
	check(field.draw_page(pools)=="3:8" and field.draw_page(pools)=="","Exhausted tiers redistribute without duplicates or invalid rolls")
	var kinds := {}
	var pages := []
	for i in 3:
		field.bag[i] = field.seal(3+i)
	for site in field.chests:
		kinds[site.kind] = kinds.get(site.kind,0)+1
		if site.recipe!="":
			check(not pages.has(site.recipe),"Unique pages across all site types in a raid")
			pages.append(site.recipe)
		if site.kind=="relic":
			check(not site.item.is_empty() and not Craft.legendary(site.item),"Relic site keeps its nonlegendary seal")
			continue
		field.player = site.p
		field.update_interact()
		var prior: int = field.raid_shards.get(site.tag,0)
		field.do_interact()
		field.do_interact()
		check(site.open and field.bag_count()==3 and field.drops.is_empty(),"Specialized site works once without a seal slot")
		if site.kind=="archive":
			check(site.recipe!="" and field.recipe_notes.count(site.recipe)==1,"Archive yields a single carried formula")
		else:
			check(site.shards>=2 and site.shards<=4 and field.raid_shards[site.tag]==prior+site.shards,"Vein awards only its elemental shard yield")
	check(kinds=={"relic":4,"archive":3,"crystal":3},"Three distinct resource destinations in ten camps")
	var fallback: Dictionary = field.make_site(field.CAMP_SITES.find("archive"),pools)
	check(fallback.recipe=="" and fallback.shards==2 and fallback.tag in field.Catalog.ELEMENTS,"Fully exhausted archive supplies shards")
	field.rng.state = state_before
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_page_pouch(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var keys := []
	for i in 7:
		var key: String = Craft.recipe_keys(3+i,8,i)[i%3]
		keys.append(key)
		var chest: Dictionary = field.chests[i]
		chest.recipe = key
		field.player = chest.p
		field.update_interact()
		field.handle_key(KEY_F)
	check(field.recipe_notes==keys and field.profile.data.known.is_empty(),"Finding seven real pages cannot unlock any recipe before extraction")
	check(Craft.page_title(keys[-1]).ends_with("支线 "+Craft.branch_path(Craft.recipe(keys[-1]).child)) and field.chest_receipt.page==Craft.page_title(keys[-1],true),"Notice names the resulting form; full receipt identifies its lane")
	var inv = field.inventory
	var click := func(pos: Vector2, button := MOUSE_BUTTON_LEFT):
		var ev := InputEventMouseButton.new()
		ev.button_index = button
		ev.pressed = true
		ev.position = pos
		field._input(ev)
	field.handle_key(KEY_TAB)
	click.call(inv.NOTES.get_center())
	check(inv.notes_open and inv.note_titles[0]==Craft.page_title(keys.back()) and inv.note_titles.size()==7,"Tab opens a newest-first page pouch without exposing materials")
	click.call(inv.NOTE_NEXT.get_center())
	check(inv.note_offset==2,"Last page reaches the oldest receipt without a blank row")
	click.call(inv.NOTE_BOX.get_center(),MOUSE_BUTTON_WHEEL_UP)
	check(inv.note_offset==1 and field.inventory_open and field.pickup_drag.is_empty(),"Scrolling the pouch never scrolls or grabs underlying ground loot")
	if capture:
		inv.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/recipe-page-pouch.png")==OK,"Render the carried recipe list with exact branch labels")
	field.handle_key(KEY_ESCAPE)
	check(not inv.notes_open and field.inventory_open,"Escape returns to the same inventory without pausing")
	field.handle_key(KEY_TAB)
	field.finish("dead")
	var store = field.profile
	var ui = field.logistics
	ui.handle_click(ui.RPT_TYPE.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.RPT_ROWS.get_center(),MOUSE_BUTTON_WHEEL_DOWN)
	ui.handle_click(ui.RPT_ROWS.position+Vector2(8,6),MOUSE_BUTTON_LEFT)
	check(ui.report_open and ui.report_page==ui.ReportPage.RECIPES and store.data.last.lost_recipes==keys and store.data.last.recipes.is_empty() and store.data.known.is_empty(),"Lost pages remain inspectable but cannot unlock recipes or open the atlas")
	check(Save.new(path,field.BLUEPRINTS.size()).data.last.lost_recipes==keys,"Read-only lost-page report survives restart")
	var legacy: Dictionary = store.data.duplicate(true)
	legacy.last.erase("lost_recipes")
	check(store.valid(legacy),"Reports from before the lost-page ledger are valid")
	legacy.last.lost_recipes = ["unknown"]
	check(not store.valid(legacy),"Invalid lost recipe keys cannot enter a persisted report")
	ui.report_open = false
	field.deploy()
	var chest: Dictionary = field.chests[0]
	chest.recipe = keys.back()
	field.player = chest.p
	field.update_interact()
	field.handle_key(KEY_F)
	field.finish("escaped")
	ui.handle_click(ui.RPT_TYPE.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.RPT_ROWS.position+Vector2(8,6),MOUSE_BUTTON_LEFT)
	check(store.data.known==[keys.back()] and store.data.last.lost_recipes.is_empty() and not ui.report_open and ui.pinned_key==keys.back(),"Extracting that page later opens exactly the recovered atlas node")
	DirAccess.remove_absolute(path)

func check_chest_feedback(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.enemies.clear()
	field.bag[0] = field.seal(3)
	for i in 2:
		var chest: Dictionary = field.chests[i]
		chest.item = field.seal(6)
		chest.recipe = "6:6" if i==0 else "8:7"
		field.player = chest.p-Vector2(24,0)
		field.camera = field.clamp_camera(field.player)
		field.update_interact()
		var pending: Dictionary = field.interact
		field.player += Vector2(0,100)
		field.do_interact()
		check(not chest.open and field.recipe_notes.size()==i,"An obsolete pre-blink interaction cannot remotely open a chest")
		field.player = chest.p-Vector2(24,0)
		if i==1:
			field.bag[2] = field.seal(3)
			for k in 9:
				field.drops.append({"p":chest.p,"item":field.seal(6)})
		field.interact = pending
		field.handle_key(KEY_F)
		var overflow := i==1
		check(chest.open and field.chest_receipt.slot==(-1 if overflow else 1) and field.recent_chest_item(chest.item) and field.recipe_notes.size()==i+1,"Opening commits seal destination and recipe immediately, before animation")
		if overflow:
			var last_row: Vector2 = field.hud.ground_rect().position+Vector2(4,100)
			check(field.ground_offset==3 and field.nearby_at(last_row).item.uid==chest.item.uid and not field.recent_chest_item(field.drops[0].item),"Full bag reveals the new physical seal on page two, not an identical older drop")
		else:
			check(field.bag[1].uid==chest.item.uid and field.drops.is_empty(),"A free slot takes the actual relic without creating a ground copy")
		field.interact = pending
		field.do_interact()
		check(field.recipe_notes.size()==i+1 and field.drops.size()==(10 if overflow else 0),"Replaying the same chest prompt never duplicates either reward")
		field.simulate(0.15)
		check("箱边" in field.notice if overflow else "背包 2" in field.notice,"Recipe discovery never overwrites the destination notice")
		if capture:
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			var file := "chest-overflow" if overflow else "chest-collect"
			check(root.get_texture().get_image().save_png("res://build/"+file+".png")==OK,"Render lid, flying loot and both reward destinations")
		if overflow:
			var drop: Dictionary = field.drops.back()
			field.set_inventory(true)
			check(field.nearby_at(field.inventory.ground_rect().position+Vector2(4,20))==drop,"Opening Tab retains the highlighted drop in the smaller two-row list")
			field.set_inventory(false)
			field.ground_offset = 0
			field.set_inventory(true)
			check(field.ground_offset==0,"Tab does not override a player who already browsed away from the new drop")
			field.set_inventory(false)
			field.swap_ground_item(drop,0)
			check(field.recent_chest_item(field.bag[0]) and not field.recent_chest_item(field.drops.back().item),"The receipt follows only the acquired UID after a live swap")
	field.simulate(field.CHEST_NOTICE)
	check(not field.recent_chest_item(field.bag[0]) and field.bag_count()==3 and field.recipe_notes.size()==2,"Expiring presentation cannot lose loot or recipes")
	DirAccess.remove_absolute(path)

func check_swing_cover(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.props.clear()
	var guard: Dictionary = field.enemies[0].duplicate(true)
	var source: Vector2 = field.player+Vector2(36,0)
	guard.merge({"p":source,"home":source,"kind":4,"attack":3.0},true)
	field.enemies.assign([guard])
	var tile := {"box":Rect2(source+Vector2(15,-11),Vector2(12,12)),"hp":24.0,"max_hp":24.0,"ttl":8.0,"color":Color.GOLD}
	var open_rim: PackedVector2Array
	var health: float = field.health
	for role in [0,1,4]:
		guard.kind = role
		field.player = source+Vector2(29,0)
		field.start_swing(guard)
		open_rim = field.swing_rim(guard)
		var middle := floori(open_rim.size()/2.0)
		var reach: float = guard.swing.rule.reach
		check(open_rim[middle].is_equal_approx(source+Vector2.RIGHT*reach),"Unlocked center spoke reaches the actual swing distance")
		field.walls.assign([tile])
		var clipped: PackedVector2Array = field.swing_rim(guard)
		check(clipped[middle]==source+Vector2(15,0) and clipped[-1].is_equal_approx(open_rim[-1]),"An inserted tile clips only its own angular shadow during the locked windup")
		if capture and role==4:
			field.player = source-Vector2(40,0)
			field.notice_time = 0
			guard.swing.left *= 0.4
			field.hud.queue_redraw()
			field.art.queue_redraw()
			await RenderingServer.frame_post_draw
			var warned := root.get_texture().get_image()
			check(warned.save_png("res://build/melee-cover.png")==OK,"Capture the clipped sector and still-open flank")
			var swing: Dictionary = guard.swing
			guard.erase("swing")
			field.art.queue_redraw()
			await RenderingServer.frame_post_draw
			var clean := root.get_texture().get_image()
			for im in [clean,warned]:
				im.resize(480,270,Image.INTERPOLATE_NEAREST)
			for d in [Vector2(31,-8),Vector2(27,14)]:
				var px := Vector2i(field.screen_point(source+d))
				check((warned.get_pixelv(px)!=clean.get_pixelv(px))==(d.y>0),"Rendered fan excludes wall shadow but retains exposed ground")
			guard.swing = swing
			field.walls.clear()
			field.art.queue_redraw()
			await RenderingServer.frame_post_draw
			var exposed := root.get_texture().get_image()
			exposed.resize(480,270,Image.INTERPOLATE_NEAREST)
			var crop := Rect2i(Vector2i(field.screen_point(source))-Vector2i(25,45),Vector2i(83,74))
			var pair := Image.create(167,74,false,Image.FORMAT_RGB8)
			for im in [exposed,warned]:
				im.convert(pair.get_format())
			pair.blit_rect(exposed,crop,Vector2i.ZERO)
			pair.blit_rect(warned,crop,Vector2i(84,0))
			pair.resize(668,296,Image.INTERPOLATE_NEAREST)
			check(pair.save_png("res://build/melee-cover-compare.png")==OK,"Compare identical shield-bash windup before and after placing cover")
			field.walls.assign([tile])
		field.player = source+Vector2(29,0)
		field.shot_marks.clear()
		field.tick_swing(guard,guard.swing.left)
		check(field.health==health and field.shot_marks.size()==1 and field.shot_marks[0].p==clipped[middle] and tile.hp==24,"Blocked strike sparks once at contact, without hitting the player or consuming wall health")
		field.tick_swing(guard,0.15)
		check(field.shot_marks.size()==1,"Recovery cannot repeat the cover contact")
		field.walls.clear()
	field.start_swing(guard)
	field.props.append({"p":source+Vector2(15,0),"r":5.0})
	var rim: PackedVector2Array = field.swing_rim(guard)
	check(rim[floori(rim.size()/2.0)].is_equal_approx(source+Vector2(10,0)),"Solid scenery uses the near curved edge, not its bounding square")
	field.props.clear()
	field.walls.assign([tile])
	tile.hp = 0
	check(field.swing_rim(guard)==open_rim,"Destroyed cover reopens the fan without waiting for the next windup")
	field.tick_swing(guard,guard.swing.rule.wind)
	check(field.health<health,"The reopened lane actually hits")
	DirAccess.remove_absolute(path)

func check_shift_aim(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.props.clear()
	field.walls.clear()
	field.set_normal_cast(true)
	field.player = Vector2(350,525)
	field.camera = field.clamp_camera(field.player)
	var center: Vector2 = field.player+Vector2(68,0)
	var pointer: Vector2 = field.screen_point(center)
	var template: Dictionary = field.enemies[0].duplicate(true)
	var units := []
	for i in 4:
		var unit := template.duplicate(true)
		unit.merge({"p":center,"home":center,"id":970+i,"attack":5},true)
		units.append(unit)
	field.enemies.assign(units)
	for op in ["surge","pull","phasepush"]:
		var radius: float = field.AREAS[op]
		var spots := [center+Vector2(16,0),center+Vector2(0,radius),center+Vector2(0,radius+1),center+Vector2(0,8)]
		field.walls.clear()
		if op=="surge":
			field.walls.append({"box":Rect2(center+Vector2(35,-8),Vector2(12,16)),"ttl":8.0,"hp":24.0,"max_hp":24.0,"color":Color.GOLD})
		elif op=="phasepush":
			spots[0] = center+Vector2(12,0)
			spots[1] = center-Vector2(20,0)
			field.walls.append({"box":Rect2(center+Vector2(24,-5),Vector2(5,10)),"ttl":8.0,"hp":24.0,"max_hp":24.0,"color":Color.GOLD})
		for i in units.size():
			units[i].p = spots[i]
			units[i].hp = 0 if i==3 else 40
		var plan: Array = field.displacement_plan(op,center,Vector2.RIGHT,radius)
		check(units.map(func(e): return e.p)==spots and plan.size()==2,"Preview never moves enemies and only includes living targets in range")
		if op=="surge":
			check(plan[0].blocked and plan[0].path[-1]==spots[0]+Vector2(6,0) and plan[1].path[-1]==spots[1]+Vector2(0,36),"Surge marks the first wall stop and the full push on the exact radius")
		elif op=="pull":
			check(plan[0].path[-1]==center and plan[1].path[-1]==spots[1]-Vector2(0,30),"Pull stops at the magnet rather than overshooting nearby targets")
		else:
			check(not plan[0].blocked and plan[0].path[-1]==spots[0]+Vector2(32,0) and plan[1].path[-1]==spots[0],"Space crosses intervening walls and correctly reserves vacated landing points")
			field.enemies.assign([units[1],units[0],units[2],units[3]])
			var reversed: Array = field.displacement_plan(op,center,Vector2.RIGHT,radius)
			check(reversed[0].blocked and reversed[0].path[-1]==spots[1] and reversed[0].goal==spots[0],"A still-occupied exit is marked invalid without moving the target even partway")
			field.enemies.assign(units)
		var id: int = field.Catalog.ITEMS.find_custom(func(spec): return spec.type==op)
		field.slots[0] = field.seal(id)
		field.casts[0] = 0
		field.energy = field.max_energy()
		field.handle_key(KEY_Q,false,false,pointer)
		if capture and op=="surge":
			field.notice_time = 0
			root.warp_mouse(pointer)
			await process_frame
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://build/displacement-aim.png")==OK,"Render blocked and clear paths on the same cast")
		var click := InputEventMouseButton.new()
		click.position = pointer
		click.pressed = true
		click.button_index = MOUSE_BUTTON_LEFT
		field._input(click)
		check(units[0].p.is_equal_approx(plan[0].path[-1]) and units[1].p.is_equal_approx(plan[1].path[-1]) and units[2].p==spots[2] and units[3].p==spots[3],"Normal-cast confirmation resolves exactly the projected positions for "+op)
	DirAccess.remove_absolute(path)

func check_cast_modes(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	var ui = field.logistics
	ui.set_mode(0)
	var options = field.mix_panel
	options.setup(path+".audio")
	check(not field.normal_cast(),"Legacy saves and fresh profiles keep one-press casting")
	options.open()
	options.pointer(options.SWITCHES[0].end-Vector2(4,4),true)
	options.close(true)
	options.setup(path+".audio")
	check(field.normal_cast(),"Warehouse cast-mode selection persists before deployment")
	field.deploy()
	field.enemies.clear()
	field.props.clear()
	field.walls.clear()
	var press := func(pos: Vector2, button: int):
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = true
		event.position = pos
		field._input(event)
	var start: Vector2 = field.player
	var key_at: Vector2 = field.screen_point(start+Vector2(58,30))
	var click_at: Vector2 = field.screen_point(start+Vector2(72,0))
	var mana: float = field.energy
	field.handle_key(KEY_Q,false,false,key_at)
	field.handle_key(KEY_W,false,false,key_at)
	check(field.armed_item==field.slots[1] and field.energy==mana and field.walls.is_empty() and field.shots.is_empty(),"Normal hotkeys only arm; another hotkey replaces the previous preview")
	press.call(field.screen_point(start),MOUSE_BUTTON_LEFT)
	check(not field.armed_item.is_empty() and field.energy==mana and field.casts[1]==0,"Invalid terrain confirmation spends nothing and keeps the reticle")
	if capture:
		root.warp_mouse(click_at)
		await process_frame
		field.handle_key(KEY_W,false,false,key_at)
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/normal-cast-aim.png")==OK,"Capture a pending W and its left-click confirmation prompt")
	var tiles: Array = field.wall_footprints(field.unproject(click_at+field.camera.round()),false)
	press.call(click_at,MOUSE_BUTTON_LEFT)
	check(field.armed_item.is_empty() and field.walls.size()==tiles.size() and field.walls[0].box==tiles[0] and field.casts[1]>0 and field.energy<mana,"Confirmation uses the click location rather than the hotkey location")
	field.walls.clear()
	field.handle_key(KEY_Q,false,false,key_at)
	press.call(Vector2(407,248),MOUSE_BUTTON_LEFT)
	check(field.armed_item.is_empty() and field.shots.is_empty() and not field.inventory_open,"A HUD confirmation neither casts into the world nor opens a bag")
	field.handle_key(KEY_Q,false,false,key_at)
	field.handle_key(KEY_ESCAPE)
	check(field.armed_item.is_empty() and field.state=="play","First Escape cancels aim without pausing")
	field.handle_key(KEY_Q,false,false,key_at)
	press.call(key_at,MOUSE_BUTTON_RIGHT)
	check(field.armed_item.is_empty() and field.steering and field.shots.is_empty(),"Right click cancels normal aim and still orders movement")
	field.handle_key(KEY_Q,false,false,key_at)
	field.handle_key(KEY_TAB)
	field.handle_key(KEY_TAB)
	check(field.armed_item.is_empty(),"Tab discards the pending hotkey")
	field.casts[0] = 0.06
	field.handle_key(KEY_Q,false,false,key_at)
	check(field.queued_cast.is_empty(),"Arming within the buffer never schedules an unconfirmed shot")
	press.call(click_at,MOUSE_BUTTON_LEFT)
	check(field.armed_item.is_empty() and field.queued_cast.slot==0,"Only a confirmed near-ready shot enters the buffer")
	field.cancel_pending_input()
	field.sealed = field.seal(13)
	field.sealed.rank = 2
	field.handle_key(KEY_R,false,false,key_at)
	check(field.player==start and field.anchors.is_empty(),"Normal R blinks only after confirmation")
	press.call(click_at,MOUSE_BUTTON_LEFT)
	var remote: Vector2 = field.player
	mana = field.energy
	field.handle_key(KEY_R,false,false,key_at)
	check(remote!=start and field.player==remote and field.anchors.has(3),"Second R arms without prematurely returning")
	press.call(key_at,MOUSE_BUTTON_LEFT)
	check(field.player==start and field.energy==mana and field.anchors.is_empty(),"Return confirms once and costs no extra mana")
	field.handle_key(KEY_ESCAPE)
	press.call(field.hud.PAUSE_SETTINGS.get_center(),MOUSE_BUTTON_LEFT)
	press.call(options.SWITCHES[0].position+Vector2(8,8),MOUSE_BUTTON_LEFT)
	press.call(options.SAVE.get_center(),MOUSE_BUTTON_LEFT)
	options.setup(path+".audio")
	check(not field.normal_cast() and field.state=="pause","Pause menu can switch back to quick cast and persist it")
	field.handle_key(KEY_ESCAPE)
	field.casts[0] = 0
	field.handle_key(KEY_Q,false,false,key_at)
	check(not field.shots.is_empty() and field.armed_item.is_empty(),"Quick mode fires the same hotkey without a click")
	field.touch_controls = true
	var tap := func(point: Vector2, down: bool):
		var e := InputEventScreenTouch.new()
		e.index = 1
		e.position = point
		e.pressed = down
		field._input(e)
	field.casts[0] = 0
	mana = field.energy
	var skill: Vector2 = field.hud.skill_rect(0).get_center()
	tap.call(skill,true)
	check(not field.armed_item.is_empty() and field.energy==mana,"Holding a skill aims without spending mana")
	tap.call(field.thumb_cancel_center(),false)
	check(field.armed_item.is_empty() and field.energy==mana and field.casts[0]==0,"Sliding into cancel consumes neither mana nor cooldown")
	field.casts[0] = 0
	mana = field.energy
	tap.call(skill,true)
	tap.call(skill+Vector2(-14,0),false)
	check(not field.touch_aim_drag and field.energy<mana and field.gesture_dir.x<0,"Small leftward swipe over the skill bar fires left from the hero")
	field.casts[0] = 0
	options.open()
	options.pointer(options.cast_button(0).get_center(),true)
	options.close(true)
	options.setup(path+".audio")
	check(options.saved_phone_modes==[false,true,true,true] and options.saved_modes==[false,false,false,false],"Touch slot modes persist independently from keyboard modes")
	mana = field.energy
	tap.call(skill,true)
	check(field.armed_item.is_empty() and field.energy<mana,"Mobile quick cast spends mana on press without starting an aim pad")
	var after_quick: float = field.energy
	tap.call(skill,false)
	check(field.energy==after_quick,"Quick release does not cast twice")
	options.open()
	options.pointer(options.cast_button(0).get_center(),true)
	options.close(true)
	field.energy = field.max_energy()
	var stick := InputEventScreenTouch.new()
	stick.index = -1870012345
	stick.position = Vector2(141,143)
	stick.pressed = true
	field._input(stick)
	var before_stick: Vector2 = field.player
	field.advance_movement(.05)
	check(field.stick_origin==stick.position and field.stick_axis==Vector2.ZERO and field.player==before_stick,"Floating stick starts exactly at touch-down without moving")
	var motion:=InputEventScreenDrag.new()
	motion.index=stick.index
	motion.position=stick.position+Vector2(18,0)
	field._input(motion)
	field.advance_movement(0.05)
	check(field.player.x>before_stick.x and field.stick_finger==field.contact_id(stick),"Thumbstick moves through the collision path even with a signed browser ID")
	field.casts[0] = 0
	mana = field.energy
	tap.call(skill,true)
	tap.call(key_at,false)
	check(field.energy<mana and field.stick_finger==field.contact_id(stick),"A second finger casts without releasing the joystick")
	stick.pressed = false
	field._input(stick)
	check(field.stick_finger==-1 and field.waypoints.is_empty(),"Lifting movement finger stops movement")
	var stopped:Vector2=field.player
	tap.call(click_at,true)
	tap.call(click_at,false)
	field.advance_movement(.2)
	check(field.player==stopped and field.waypoints.is_empty() and not field.steering,"Tapping the battlefield never creates a walking order")
	stick.pressed=true
	stick.position=Vector2(72,202)
	field._input(stick)
	check(field.stick_origin==stick.position and field.stick_axis==Vector2.ZERO,"A second press gets a fresh joystick center")
	check(not field.stick_surface(field.hud.TOUCH_BAG.get_center()) and not field.stick_surface(Vector2(241,140)),"Bag and the right half cannot capture a movement finger")
	motion.position=stick.position+Vector2(-70,0)
	field._input(motion)
	check(field.stick_axis==Vector2.LEFT,"Joystick tracks the same thumb even outside its circle")
	stick.canceled=true
	stick.pressed=false
	field._input(stick)
	field.advance_movement(.2)
	check(field.player==stopped and field.stick_axis==Vector2.ZERO and field.stick_finger==-1,"Interrupted touch releases the joystick without walking")
	tap.call(field.hud.TOUCH_BAG.get_center(),true)
	check(field.inventory_open,"Touch status opens the live inventory")
	tap.call(field.hud.TOUCH_BAG.get_center(),false)
	field.set_inventory(false)
	for i in 4:
		var button:Rect2=field.hud.skill_rect(i)
		check(field.hud.skill_at(button.get_center())==i and field.hud.skill_at(button.position)==-1,"Thumb buttons use circular hit targets")
		check(not button.intersects(field.hud.ground_rect()) and not button.intersects(field.hud.action_rect()),"Loot rows and context actions stay outside skill buttons")
	var old_bag:Array=field.bag.duplicate()
	var old_drops:Array=field.drops.duplicate()
	var away:=Vector2(840,700)
	var player_before:Vector2=field.player
	field.player=away
	field.bag.assign([field.seal(3),field.seal(4),field.seal(5)])
	var before_swap:Array=field.bag.duplicate()
	var prize:Dictionary=field.seal(8)
	var ground_drop:={"p":away,"item":prize}
	field.drops.assign([ground_drop])
	field.update_interact()
	var action:Vector2=field.hud.action_rect().get_center()
	for n in 2:
		tap.call(action,true)
		tap.call(action,false)
		check(field.bag==before_swap and field.touch_replace.is_empty()==(n==1),"Full-bag pickup selects or cancels without replacing anything")
	tap.call(action,true)
	tap.call(action,false)
	var bag_point:=Vector2(63,247)
	tap.call(bag_point,true)
	tap.call(bag_point,false)
	check(field.touch_replace.is_empty() and field.bag==[before_swap[0],prize,before_swap[2]] and field.drops[0].item==before_swap[1],"Choosing a bag cell exchanges exactly that item and leaves it on the ground")
	field.update_interact()
	tap.call(action,true)
	tap.call(action,false)
	field.drops.clear()
	field.update_interact()
	check(field.touch_replace.is_empty() and field.bag[1]==prize,"Vanished shared loot cancels a pending replacement")
	field.player=player_before
	field.drops.assign(old_drops)
	field.bag.assign(old_bag)
	field.update_interact()
	field.touch_controls = false
	options.open()
	options.pointer(options.cast_button(1).get_center(),true)
	options.keypress(KEY_R)
	options.close(true)
	options.setup(path+".audio")
	check(options.saved_modes==[false,true,false,true],"W and sealed R persist as normal cast without altering Q or E")
	options.open()
	options.keypress(KEY_Q)
	options.keypress(KEY_ESCAPE)
	check(not field.normal_cast(0) and field.normal_cast(1),"Cancel restores each saved key independently")
	field.energy = field.max_energy()
	field.casts = [0.0,0.0,0.0,0.0]
	field.slots[1] = field.seal(1)
	field.handle_key(KEY_W,false,false,key_at)
	check(not field.armed_item.is_empty() and field.energy==field.max_energy(),"Mixed-mode W waits for left click")
	field.handle_key(KEY_Q,false,false,key_at)
	check(field.armed_item.is_empty() and field.energy<field.max_energy(),"Mixed-mode Q fires immediately and clears W targeting")
	options.setup(field.profile_path+".audio")
	DirAccess.remove_absolute(path+".audio")
	DirAccess.remove_absolute(path)

func check_mobility_landings(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var occupier: Dictionary = field.enemies[0]
	field.enemies.clear()
	var home: Vector2 = field.player
	var speed: float = field.movement_speed()
	var first := []
	var sheet := Image.create(240,76,false,Image.FORMAT_RGB8) if capture else null
	for n in [1,32]:
		field.player = home
		field.sprint_left = 1.15
		field.wind_prints.clear()
		field.wind_step_left = field.WIND_STEP
		field.wind_foot = 1
		field.stride = 0
		field.route_to(home+Vector2(32,32))
		field.waypoints = PackedVector2Array([home+Vector2(32,0),home+Vector2(32,32)])
		field.waypoint = 0
		var began: float = field.gait_clock
		var frame: float = 64.1/field.movement_speed()/n
		for j in n:
			field.advance_movement(frame)
		check(field.wind_prints.size()==4 and is_equal_approx(field.stride,fmod(64*field.STRIDE_RATE,TAU)),"Corner gait uses the full distance walked, not the diagonal chord")
		for i in field.wind_prints.size():
			var step: Dictionary = field.wind_prints[i]
			var d: float = (i+1)*field.WIND_STEP
			var at := home+Vector2(minf(d,32),maxf(d-32,0))
			check(step.p.distance_to(at)<0.01 and step.foot==(1 if i%2==0 else -1) and step.dir==(Vector2.RIGHT if d<32 else Vector2.DOWN),"Alternating foot contacts stay on their own leg of the route")
			if n==1:
				first.append(step.born-began)
			else:
				check(i<first.size() and absf(first[i]-(step.born-began))<0.0001,"Footprint age is independent of frame subdivision")
	if capture:
		field.camera = field.clamp_camera(field.player)
		field._process(0)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.resize(480,270,Image.INTERPOLATE_NEAREST)
		image.convert(sheet.get_format())
		sheet.blit_rect(image,Rect2i(Vector2i(field.screen_point(field.player))-Vector2i(70,49),Vector2i(120,76)),Vector2i.ZERO)
	field.advance_movement(field.WIND_PRINT_TIME+0.01)
	check(field.wind_prints.is_empty(),"Stopping lets old prints expire without emitting new ones")
	for single in [true,false]:
		field.player = home
		field.sprint_left = 0.006
		field.fly_left = 0.013
		field.route_to(home+Vector2(80,0))
		if single:
			field.advance_movement(0.04)
		else:
			for i in 8:
				field.advance_movement(0.005)
		var expected := home+Vector2.RIGHT*speed*(0.006*2.2+0.007*1.65+0.027)
		check(field.player.distance_to(expected)<0.003 and field.fly_left==0 and field.sprint_left==0,"Flight and sprint each end at their exact boundary, independent of frame subdivision")
	field.player = home
	field.waypoints.clear()
	var wall_pt := home+Vector2(54,0)
	field.slots[0] = field.seal(15)
	check(field.cast(1,wall_pt) and field.cast(0,wall_pt),"Cast a real rock wall and launch flight into it")
	for i in 70:
		field.advance_movement(0.01)
	check(field.player.distance_to(wall_pt)<0.01 and field.collision(field.player,7) and not field.collision(field.safe_landing,7),"An airborne player reaches the wall while retaining a valid fallback")
	var old_site: Vector2 = field.safe_landing
	field.walls.append({"box":Rect2(old_site-Vector2(6,6),Vector2(12,12)),"hp":24.0,"max_hp":24.0,"ttl":8.0,"color":Color.WHITE})
	field.advance_movement(0.01)
	var marked: Vector2 = field.safe_landing
	check(marked!=old_site and not field.collision(marked,7) and marked.distance_to(old_site)<48,"A second obstacle invalidates the previous footprint even while hovering stationary")
	if capture:
		field.notice_time = 0
		field.camera = field.clamp_camera(field.player)
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/flight-landing.png")==OK,"Capture airborne fallback and its ground timer")
		var image := root.get_texture().get_image()
		image.resize(480,270,Image.INTERPOLATE_NEAREST)
		image.convert(sheet.get_format())
		sheet.blit_rect(image,Rect2i(Vector2i(field.screen_point(field.player))-Vector2i(70,49),Vector2i(120,76)),Vector2i(120,0))
		sheet.resize(720,228,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/wind-mobility.png")==OK,"Capture grounded corner trail beside a stationary airborne pose")
	var airborne_phase: float = field.stride
	field.advance_movement(field.fly_left)
	check(is_equal_approx(field.stride,airborne_phase) and field.wind_prints.is_empty(),"Fallback landing is not a footstep and leaves no ground trail")
	check(field.player==marked and field.fly_left==0 and not field.collision(field.player,7),"Landing resolves exactly to the advertised safe point")
	field.walls.clear()
	field.nav_dirty = true
	field.player = home
	field.casts[0] = 0
	field.casts[1] = 0
	field.energy = field.max_energy()
	var blink: Dictionary = field.seal(13)
	blink.rank = 2
	field.slots[0] = blink
	check(field.cast(0,home+Vector2(72,0)) and field.cast(1,home),"Player can build terrain across their own shadow after leaving it")
	var mana: float = field.energy
	var remote: Vector2 = field.player
	check(not field.cast(0,home) and field.player==remote and field.energy==mana and field.anchors.has(0) and not field.blink_clear(field.anchors[0].p),"A blocked shadow cannot return or spend energy, and keeps its original anchor")
	if capture:
		field.camera = field.clamp_camera(field.player)
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/blocked-shadow.png")==OK,"Capture blocked shadow and exact return slot state")
	field.walls.clear()
	check(field.cast(0,home) and field.player==home and field.energy==mana and not field.anchors.has(0),"Clearing the same shadow within its window restores the free return")
	field.props.clear()
	field.casts[0] = 0
	field.casts[1] = 0
	field.energy = field.max_energy()
	field.cast(1,home+Vector2(58,0))
	field.set_normal_cast(true)
	field.camera = field.clamp_camera(home)
	field._process(0)
	var far := home+Vector2(168,0)
	for id in [13,16]:
		var form: Dictionary = field.seal(id)
		var edge: float = field.Catalog.describe(form).get("range",124.0)
		var exact: Dictionary = field.blink_landing(0,form,home+Vector2(edge,0))
		var beyond: Dictionary = field.blink_landing(0,form,home+Vector2(edge+30,0))
		check(not exact.capped and beyond.capped and beyond.point==exact.point and exact.blocker=="","Each blink family uses its own reach and can cross an intervening wall")
	var point: Vector2 = field.screen_point(far)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = field.get_canvas_transform()*point
	field.handle_key(KEY_Q,false,false,point)
	var endpoint: Vector2 = field.blink_landing(0,blink,field.cast_pointer(point,blink)).point
	var old_mouse := root.get_mouse_position()
	var shots := Image.create_empty(190,140,false,Image.FORMAT_RGB8) if capture else null
	var before: float = field.energy
	for row in 2:
		if row==1:
			occupier.p = endpoint
			field.enemies.assign([occupier])
		if capture:
			var shot: Image
			var seen := false
			for attempt in 8:
				await hover_preview(point)
				field.art.queue_redraw()
				field.hud.queue_redraw()
				await RenderingServer.frame_post_draw
				shot = root.get_texture().get_image()
				shot.resize(480,270,Image.INTERPOLATE_NEAREST)
				var foot := Vector2i(field.screen_point(endpoint))
				if field.get_global_mouse_position().distance_to(point)<2 and (row==0 or shot.get_pixelv(foot).is_equal_approx(Color("#f28478"))):
					seen = true
					break
			check(seen,"A capped portal stays on its actual endpoint and the red X renders over its occupant")
			shot.convert(shots.get_format())
			shots.blit_rect(shot,Rect2i(Vector2i(field.screen_point(home))-Vector2i(12,41),Vector2i(190,70)),Vector2i(0,row*70))
	field._input(click)
	check(field.cast_feedback.get("message","").contains("目标占位") and field.player==home and field.energy==before and field.casts[0]==0 and field.armed_item==blink,"Occupied capped endpoint rejects the click without spending or disarming")
	occupier.p += Vector2(12,0)
	field._input(click)
	check(field.player.is_equal_approx(endpoint) and field.armed_item.is_empty() and field.anchors.has(0) and field.energy==before-field.Catalog.describe(blink).program.energy,"A retry at the identical cursor crosses the wall and pays exactly once at the shown cap")
	occupier.p = home
	var back: Dictionary = field.blink_landing(0,blink,far)
	check(back.returning and not back.capped and back.point==home and back.blocker=="目标占位","A return tests only the real anchor, even with the cursor elsewhere")
	field.enemies.clear()
	if capture:
		shots.resize(760,560,Image.INTERPOLATE_NEAREST)
		check(shots.save_png("res://build/blink-exits.png")==OK,"Capture open capped portal and occupied exit through the same wall")
		root.warp_mouse(old_mouse)
	DirAccess.remove_absolute(path)

func check_hero_response(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.profile.data.music_enabled = false
	field.state = "logistics"
	field.deploy()
	field._process(0)
	field.enemies.clear()
	var origin: Vector2 = field.player
	var sheet := Image.create(318,158,false,Image.FORMAT_RGB8) if capture else null
	for phase in 6:
		field.player = origin
		field.health = field.max_health()-20
		var before: float = field.health
		field.hurt = 0
		field.flinch = 0
		field.recovery_glow = 0
		field.blood_shield = 0
		field.shield_flash = 0
		field.gesture = 0
		field.floods.clear()
		field.particles.clear()
		field.hit_labels.clear()
		field.energy = field.max_energy()
		field.casts[0] = 0
		var foe := {"id":880,"p":origin+Vector2(-18 if phase!=1 else 18,0),"kind":0,"hp":6.0,"face":1,"attack":0.0}
		if phase in [0,1]:
			field.start_swing(foe)
			field.tick_swing(foe,1.0)
			check(field.health<before and field.flinch==field.FLINCH_SPAN and field.impact_dir.x*(1 if phase==0 else -1)>0.99,"Actual melee records the screen-space impact direction from either side")
		elif phase in [2,3]:
			if phase==2:
				field.place_stone(origin,Color.WHITE)
			field.blood_shield = 5
			field.hit_player(9.0,foe.p)
			check((field.health==before and field.stone_flared and field.flinch==0) if phase==2 else (field.health==before-4 and field.flinch>0 and field.blood_flared),"Full blocks and partially absorbed HP hits trigger different reactions")
		elif phase==4:
			field.health = field.max_health()-3
			field.slots[0] = field.seal(10)
			check(field.cast(0,origin) and field.health==field.max_health() and field.hit_labels.back().amount==3 and field.recovery_kind=="heal","Overhealing reports three actual HP instead of the nominal twenty")
		else:
			field.slots[0] = field.seal(12)
			field.enemies.append(foe)
			check(field.cast(0,foe.p) and is_equal_approx(field.health-before,3.3) and field.recovery_kind=="blood" and is_equal_approx(field.hit_labels.back().amount,3.3),"Overkill drain reports only life recovered from the target's remaining HP")
			field.enemies.clear()
		var expected: Vector2 = origin+Vector2.RIGHT*field.SLASH.push*(1 if phase==0 else -1) if phase<2 else origin
		check(field.player.distance_to(expected)<0.01,"Visual flinch adds no movement beyond the swing's own knockback")
		field.simulate(0.055)
		if phase==3 or phase==5:
			var labels: Array = field.art.combat_label_layout()
			check(labels.size()==2 and not labels[0].rect.intersects(labels[1].rect),"Damage plus blood absorption or recovery share the view without overlapping text")
			check(labels.any(func(l): return l.value==("汲取 +3.3" if phase==5 else "-4")),"Damage feedback preserves the actual fractional or integer change")
		if capture:
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.resize(480,270,Image.INTERPOLATE_NEAREST)
			im.convert(sheet.get_format())
			var crop := Rect2i(Vector2i(field.screen_point(field.player))-Vector2i(53,63),Vector2i(106,79))
			sheet.blit_rect(im,crop,Vector2i((phase%3)*106,floori(phase/3.0)*79))
	field.recovery_glow = 0
	field.hit_labels.clear()
	field.health = field.max_health()
	field.restore_health(20,"heal")
	check(field.recovery_glow==0 and field.hit_labels.is_empty(),"No benefit at full HP yields no positive heal feedback")
	field.health -= 3
	field.restore_health(0.5)
	check(field.recovery_glow==0 and field.hit_labels.is_empty() and field.health==field.max_health()-2.5,"Continuous regeneration remains quiet while still restoring HP")
	field.hit_player(1,origin)
	check(field.impact_dir==Vector2.ZERO,"Centered blast cannot invent a directional source")
	var sheltered: float = field.health
	var rift := {"p":origin,"rift":{"arrived":true,"exit":origin,"left":0.01}}
	field.tick_rift(rift,0.02,false,false)
	check(field.health==sheltered and not rift.has("rift"),"Spatial strike respects the same hurt immunity as other attacks")
	if capture:
		sheet.resize(954,474,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/hero-reactions.png")==OK,"Capture directional hits, shield break and both recovery poses")
	DirAccess.remove_absolute(path)

func check_control_fields(field: Node, capture: bool) -> void:
	var spawn: Vector2 = field.SPAWN
	var spot := spawn+Vector2(61,0)
	var unit := {"id":82,"p":spot,"home":spot,"hp":48.0,"max_hp":48.0,"attack":0.0,"flash":0.0,"face":-1,"kind":5,"phase":0.0}
	field.enemies.assign([unit])
	field.props.clear()
	field.walls.clear()
	field.floods.clear()
	field.player = spawn
	field.tick_enemies(0.1)
	check(unit.has("lance"),"Lancer begins a charge before being rooted")
	var use_seal := func(id: int):
		field.slots[0] = field.seal(id)
		field.casts[0] = 0
		field.energy = field.max_energy()
		check(field.cast(0,spot),"Cast real control seal %d"%id)
	use_seal.call(7)
	field.tick_enemies(0.008)
	check(not unit.has("lance") and unit.field_status=="缠根" and unit.p.distance_to(spot-Vector2.RIGHT*field.FOE_SPEED[5]*0.13*0.008)<0.001,"Roots cancel windup but allow exactly the documented 13 percent walk, even at high FPS")
	var stamp: float = unit.get("interrupt_until",0.0)
	check(is_equal_approx(stamp-field.clock,field.INTERRUPT_FLASH),"Interrupting an actual windup starts one short feedback window")
	field.clock += 0.18
	field.tick_enemies(0)
	check(unit.get("interrupt_until",0.0)==stamp,"Standing in the same field does not refresh a canceled action")
	if capture:
		var previous_mouse := root.get_mouse_position()
		root.warp_mouse(field.screen_point(unit.p)-Vector2(0,13))
		await process_frame
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		check(frame.save_png("res://build/interrupted-charge.png")==OK,"Capture broken windup sigil, status and target inspection")
		frame.resize(480,270,Image.INTERPOLATE_NEAREST)
		var mark := Rect2i(Vector2i(field.screen_point(unit.p))-Vector2i(12,53),Vector2i(24,18))
		var gold := 0
		for x in range(mark.position.x,mark.end.x):
			for y in range(mark.position.y,mark.end.y):
				if frame.get_pixel(x,y).to_html(false)=="ffdb93":
					gold += 1
		check(gold>=4,"Both rendered halves leave visible interrupt ink above the health bar")
		root.warp_mouse(previous_mouse)
	field.clock += field.INTERRUPT_FLASH
	unit.swing = {"struck":true}
	field.interrupt_action(unit,"swing")
	check(unit.get("interrupt_until",0.0)<field.clock,"Canceling melee follow-through cannot claim a successful interrupt")
	field.player = unit.p+Vector2.RIGHT*17
	unit.attack = 0
	field.tick_enemies(0.01)
	check(unit.has("swing"),"Root is not a silence: an in-range lancer can still start a jab")
	unit.erase("swing")
	field.tick_effects(2.1)
	field.player = spawn
	unit.p = spot
	unit.attack = 0.0
	use_seal.call(14)
	field.tick_enemies(0.1)
	check(unit.has("lance") and is_equal_approx(unit.lance.wind,field.LANCE_WINDUP-0.038),"Time field slows the actual charge windup rather than only its displayed cooldown")
	var readout: Dictionary = field.hud.foe_windup(unit)
	check(is_equal_approx(readout.seconds,unit.lance.wind/0.38) and is_equal_approx(readout.progress,0.038/field.LANCE_WINDUP),"Hover displays real action progress and an ETA at the slowed rate")
	if capture:
		var previous_mouse := root.get_mouse_position()
		var aim: Vector2 = field.screen_point(unit.p)-Vector2(0,13)
		root.warp_mouse(aim)
		await process_frame
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		check(field.hud.foe_at(aim)==unit and root.get_texture().get_image().save_png("res://build/slowed-windup.png")==OK,"Capture the live time-field windup HUD")
		root.warp_mouse(previous_mouse)
	unit.lance.wind = 0
	field.tick_enemies(0.05)
	check(is_equal_approx(spot.distance_to(unit.p),field.LANCE_SPEED*0.05*0.46),"Active charge uses movement rate, not attack-clock rate or their product")
	field.floods.clear()
	var facing: int = unit.face
	var held: Vector2 = unit.p
	var reach: float = unit.lance.left
	field.emit_payload("freeze",held,Color.WHITE,36)
	field.player = spot+Vector2(40,0)
	field.tick_enemies(0.20)
	check(unit.p==held and unit.face==facing and unit.lance.left==reach,"Freeze holds position, orientation and remaining physical charge")
	field.tick_effects(1.3)
	field.tick_enemies(0.02)
	check(unit.p.x<held.x and unit.face==facing and unit.field_status=="","Thawed charge resumes on its original heading, not the player's new side")
	for op in ["roots","hold_attack","freeze"]:
		unit.p = spot
		unit.attack = 3.8
		unit.lance = {"dir":Vector2.RIGHT,"wind":0.0,"left":80.0,"hit":false}
		field.player = spot+Vector2(27,0)
		field.hurt = 0
		var hp: float = field.health
		unit.erase("interrupt_until")
		var zone := {"p":field.player,"r":14.0,"slow":1.0,"ttl":1.0}
		zone[op] = true
		field.floods.assign([zone])
		field.tick_enemies(0.12)
		check(unit.p.distance_to(field.player)<14.0 and field.health==hp and unit.has("lance")==(op=="freeze"),"Entering %s stops charge contact before damage, even mid-step"%op)
		check(unit.has("interrupt_until")==(op!="freeze"),"A mid-charge cancellation flashes, but a resumable freeze does not")
	if capture:
		var sheet := Image.create(375,68,false,Image.FORMAT_RGB8)
		var seen := {}
		var statuses := ["缠根","冻结","封招","缓时","减速"]
		unit.erase("lance")
		field.player = spawn
		for i in 5:
			field.floods.clear()
			unit.p = spot
			unit.attack = 4
			match i:
				0: use_seal.call(7)
				1: field.emit_payload("freeze",spot,Color.WHITE,36)
				2: use_seal.call(38)
				3: use_seal.call(14)
				4: field.emit_payload("slow",spot,Color.WHITE,36)
			field.tick_enemies(0.0)
			check(unit.field_status==statuses[i],"Displayed control derived from the active field")
			field.art.queue_redraw()
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.resize(480,270,Image.INTERPOLATE_NEAREST)
			im.convert(sheet.get_format())
			var crop := im.get_region(Rect2i(Vector2i(field.screen_point(spot))-Vector2i(37,46),Vector2i(75,68)))
			seen[crop.get_data().hex_encode()] = true
			sheet.blit_rect(crop,Rect2i(0,0,75,68),Vector2i(i*75,0))
		sheet.resize(1125,204,Image.INTERPOLATE_NEAREST)
		check(seen.size()==5 and sheet.save_png("res://build/enemy-controls.png")==OK,"Capture five distinct native enemy control states")

func drag(field: Node, source: int, target: int) -> void:
	field.inventory.press(field.inventory.slot_rect(source).get_center())
	field.inventory.release(field.inventory.slot_rect(target).get_center())

func check_report_shortcuts(field: Node) -> void:
	var ui = field.logistics
	var snapshot: Dictionary = field.profile.data.duplicate(true)
	ui.open_report()
	ui.handle_click(ui.RPT_TYPE.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.report_page==ui.ReportPage.RECIPES,"New recipe tab opens inside settlement report")
	ui.handle_click(ui.RPT_ROWS.position+Vector2(8,6),MOUSE_BUTTON_LEFT)
	check(ui.mode == 2 and ui.pinned_key == "6:6" and ui.zoom_book and not ui.report_open,"Report opens the exact discovered atlas node")
	ui.book_element = 0
	ui.kind_filter = 2
	ui.open_report()
	ui.handle_click(ui.RPT_ROWS.position+Vector2(8,6),MOUSE_BUTTON_LEFT)
	check(ui.mode == 0 and ui.selected_uid == snapshot.last.fresh[0].uid and ui.visible_items().has(snapshot.vault[0]),"Report reveals returned UID even behind an incompatible filter")
	check(snapshot == field.profile.data,"Report actions do not consume or equip items")
	ui.open_report()

func check_report_shards(field: Node, path: String, capture: bool) -> void:
	var old_store = field.profile
	var store := Save.new(path,field.BLUEPRINTS.size())
	var ui = field.logistics
	var returned: Dictionary = field.seal(3)
	var left: Dictionary = field.seal(4)
	var fresh: Dictionary = field.seal(5)
	var stock := store.data.duplicate(true)
	stock.vault = [returned,left]
	stock.plan[0] = returned.uid
	stock.plan[1] = left.uid
	stock.shards["空间"] = 4
	check(store.commit(stock)==OK and store.deploy()==OK,"Deploy report fixture with two traceable items")
	var haul := {"金":1,"木":2,"火":3,"空间":4}
	check(store.settle("escaped",[fresh,returned],4,71,["6:6"],haul)==OK,"Settle mixed haul and dropped equipment")
	field.profile = store
	ui.open_report()
	var report: Dictionary = store.data.last
	check(report.lost==[left] and report.fresh==[fresh] and report.returned==[returned] and store.find_item(left.uid).is_empty(),"Escaping cannot silently omit abandoned equipment or restore it")
	var lists: Array = ui.report_lists(report)
	check(ui.report_row_at(Vector2(247,135),lists)==left and ui.report_row_at(Vector2(239,116),lists).is_empty(),"Report identifies abandoned gear and ignores column gutters")
	var snapshot := store.data.duplicate(true)
	ui.handle_click(ui.RPT_SHARDS.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.report_page==ui.ReportPage.SHARDS,"Shard breakdown opens from the report")
	var target: Vector2 = ui.report_shard_cell(field.Catalog.ELEMENTS.find("空间")).get_center()
	ui.handle_click(ui.report_shard_cell(field.Catalog.ELEMENTS.find("暗")).get_center(),MOUSE_BUTTON_LEFT)
	check(ui.report_open,"An element with no haul cannot start the workshop shortcut")
	if capture:
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/settlement-shards.png")==OK,"Capture per-element haul and current warehouse balance")
	ui.handle_click(target,MOUSE_BUTTON_LEFT)
	check(not ui.report_open and ui.mode==3 and ui.shard_tag=="空间" and ui.quantity==1 and ui.forge_index==0 and store.data==snapshot,"Report targets the matching forge without ordering an item or spending shards")
	check(store.deploy()==OK and store.settle("dead",[],2,44,[],{"空间":2})==OK,"Settle failed raid with missing carried equipment")
	check(store.data.last.lost==[returned] and store.data.shards["空间"]==8,"Failure records omitted normal gear once and never credits forfeited fragments")
	ui.open_report()
	ui.handle_click(ui.RPT_SHARDS.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(target,MOUSE_BUTTON_LEFT)
	check(ui.report_open and ui.report_page==ui.ReportPage.SHARDS,"Lost fragments remain read-only")
	ui.handle_click(ui.RPT_ITEMS.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.report_page==ui.ReportPage.ITEMS,"Return to the gear ledger without closing the report")
	check(Save.new(path,field.BLUEPRINTS.size()).data==store.data,"Breakdowns and balances survive reloading")
	var legacy := store.data.duplicate(true)
	legacy.last.erase("shards")
	check(store.valid(legacy),"Older reports without a shard ledger remain readable")
	legacy.last.shards = {"时间":-1}
	check(store.commit(legacy)==ERR_INVALID_DATA and store.data.shards["空间"]==8,"Malformed report balances cannot overwrite the last valid settlement")
	field.profile = old_store
	ui.open_report()
	DirAccess.remove_absolute(path)

func check_defeats(field: Node, capture: bool) -> void:
	var old_enemies: Array = field.enemies.duplicate()
	var old_drops: Array = field.drops.duplicate()
	var old_motes: Array = field.motes.duplicate()
	var old_kills: int = field.kills
	var old_rng: int = field.rng.state
	var old_notice: String = field.notice
	var old_time: float = field.notice_time
	var sheet := Image.create(284,190,false,Image.FORMAT_RGB8) if capture else null
	var frames := []
	if capture:
		field._process(0)
	field.enemies.clear()
	field.drops.clear()
	field.motes.clear()
	var kinds := [5,6,4,0]
	var center: Vector2 = field.player+Vector2(0,73)
	for i in 4:
		var e: Dictionary = old_enemies[old_enemies.size()-1 if i==3 else 0].duplicate(true)
		e.merge({"kind":kinds[i],"face":1,"p":center+Vector2((i-1.5)*70,0),"hp":42.0,"flash":0.0},true)
		field.enemies.append(e)
	var clip := Rect2i(Vector2i(field.screen_point(center))-Vector2i(142,54),Vector2i(284,62))
	for phase in 3:
		if phase==1:
			for e in field.enemies:
				e.hp = 0
			field.tick_enemies(0)
			check(field.enemies.is_empty() and field.defeats.size()==4 and field.kills==old_kills+4,"All defeated actors stop being targets and count immediately")
			var first_loot := [field.motes.size(),field.drops.size()]
			field.tick_enemies(0.1)
			check(field.chain_targets(center).is_empty() and first_loot==[field.motes.size(),field.drops.size()] and field.kills==old_kills+4,"Death animation neither retargets nor duplicates rewards")
			field.tick_effects(0.22)
		if phase==2:
			field.tick_effects(0.28)
			check(field.defeats.size()==1 and field.defeats[0].boss,"Heavy boss collapse outlasts ordinary defeats")
			field.tick_effects(0.38)
			check(field.defeats.is_empty(),"Every collapse releases its presentation state")
		if capture:
			field.art.queue_redraw()
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.resize(480,270,Image.INTERPOLATE_NEAREST)
			im.convert(sheet.get_format())
			var row := im.get_region(clip)
			frames.append(row)
			sheet.blit_rect(row,Rect2i(Vector2i.ZERO,clip.size),Vector2i(0,phase*64))
	if capture:
		for i in 4:
			var area := Rect2i(14+i*70,4,50,54)
			check(frames[0].get_region(area).get_data()!=frames[1].get_region(area).get_data() and frames[1].get_region(area).get_data()!=frames[2].get_region(area).get_data(),"Native defeat keyframes differ for enemy %d"%i)
		sheet.resize(852,570,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/defeat-sequence.png")==OK,"Capture living, falling and cleared silhouettes")
	field.drops.clear()
	field.motes.clear()
	var inks := {}
	var focus := Vector2.ZERO
	for i in 15:
		var tag: String = "" if i<3 else field.Catalog.ELEMENTS[i-3]
		var mote := {"p":center+Vector2((i%5-2)*50,(floori(i/5.0)-1)*31),"tag":tag,"amount":3+(i%3)*3 if tag=="" else 1}
		field.motes.append(mote)
		var tip: Vector2 = field.screen_point(mote.p)-Vector2(0,field.art.mote_lift(mote))
		check(field.hud.mote_at(tip)==mote,"Resource hover matches actual orb or crystal position")
		if tag!="":
			inks[field.art.shard_colors[tag]] = true
		if tag=="空间":
			focus = tip
	check(inks.size()==12 and field.hud.mote_at(Vector2(415,32)).is_empty(),"All twelve elements retain their own tint and minimap input has no loot tooltip")
	if capture:
		var old_mouse := root.get_mouse_position()
		root.warp_mouse(focus)
		await process_frame
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/element-drops.png")==OK,"Capture three energy sizes and twelve shard types with a named hover")
		root.warp_mouse(old_mouse)
	field.enemies.assign(old_enemies)
	field.drops.assign(old_drops)
	field.motes.assign(old_motes)
	field.kills = old_kills
	field.rng.state = old_rng
	field.notice = old_notice
	field.notice_time = old_time

func check_rifter(field: Node, capture: bool) -> void:
	var roster: Array = field.enemies.duplicate()
	var template: Dictionary = {}
	var kinds := {}
	for e in roster:
		kinds[e.kind] = true
		if e.kind==8:
			template = e.duplicate(true)
	check(kinds.size()==field.FOE_HP.size() and not template.is_empty(),"All ordinary enemy roles spawn without extra camp density")
	if template.is_empty():
		return
	var home: Vector2 = field.player
	var source := home-Vector2(63,0)
	var landing := home+Vector2(25,0)
	var old_energy: float = field.energy
	var old_hp: float = field.health
	var old_hurt: float = field.hurt
	var old_heal: float = field.heal_wait
	var old_cd: float = field.casts[1]
	var old_walls: Array = field.walls.duplicate()
	var old_fx: Array = field.particles.duplicate()
	var old_hits: Array = field.hit_labels.duplicate()
	var old_gesture: float = field.gesture
	var unit := template.duplicate(true)
	field.enemies.assign([unit])
	field.walls.clear()
	var reset := func():
		field.player = home
		unit.merge({"p":source,"home":source,"attack":0.0},true)
		unit.erase("rift")
		field.tick_enemies(0.01)
		check(unit.has("rift") and unit.rift.exit==landing and not unit.rift.arrived,"Rifter locks its far-side exit before moving")
	reset.call()
	if not unit.has("rift"):
		field.enemies.assign(roster)
		return
	field.tick_enemies(0.45)
	var frames := []
	if capture:
		field._process(0)
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	field.player = home+Vector2(5,80)
	field.tick_enemies(0.34)
	check(unit.p==landing and unit.rift.arrived and field.health==old_hp,"Rifter never chases a late sidestep or hits on arrival")
	if capture:
		field.art.queue_redraw()
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
		var sheet := Image.create(190,200,false,Image.FORMAT_RGB8)
		var area := Rect2i(Vector2i(field.screen_point(source))-Vector2i(32,53),Vector2i(190,99))
		for i in 2:
			frames[i].resize(480,270,Image.INTERPOLATE_NEAREST)
			frames[i].convert(sheet.get_format())
			sheet.blit_rect(frames[i],area,Vector2i(0,i*101))
		sheet.resize(760,800,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/rift-stalker.png")==OK,"Capture fixed portal and post-arrival strike window")
	field.tick_enemies(field.RIFT_STRIKE+0.01)
	check(not unit.has("rift") and field.health==old_hp,"Leaving the telegraph avoids all damage")
	reset.call()
	field.tick_enemies(field.RIFT_WIND+0.01)
	field.hurt = 0
	field.tick_enemies(field.RIFT_STRIKE+0.01)
	var struck: float = field.health
	field.tick_enemies(0.02)
	check(struck<old_hp and field.health==struck and not unit.has("rift"),"Staying inside takes one hit, not repeated contact damage")
	reset.call()
	field.casts[1] = 0
	field.energy = field.max_energy()
	check(field.cast(1,landing) and not field.blink_clear(landing),"A real rock wall can seal the advertised exit")
	field.tick_enemies(field.RIFT_WIND+0.01)
	check(unit.p==source and not unit.has("rift") and field.health==struck,"New wall cancels transit without a remote explosion")
	field.walls.clear()
	reset.call()
	var barrier := Rect2(source.lerp(landing,0.35)-Vector2(6,6),Vector2(12,12))
	field.walls.append({"box":barrier,"ttl":10.0,"hp":24.0,"max_hp":24.0,"color":Color.WHITE})
	check(not field.clear_walk(source,landing),"Ground travel is blocked between the two portals")
	field.tick_enemies(field.RIFT_WIND+0.01)
	check(unit.p==landing and unit.rift.arrived,"A barrier between portals does not turn spatial transit into a dash")
	field.walls.clear()
	reset.call()
	var roots := {"p":source,"r":24.0,"roots":true,"slow":0.13}
	field.floods.append(roots)
	field.tick_enemies(0.01)
	field.floods.erase(roots)
	check(not unit.has("rift") and unit.p.distance_to(source)<2,"Root before arrival interrupts spatial travel")
	reset.call()
	field.tick_enemies(field.RIFT_WIND+0.01)
	var prior_slot: Dictionary = field.slots[0]
	var prior_cd: float = field.casts[0]
	field.slots[0] = field.seal(37)
	field.casts[0] = 0
	field.energy = field.max_energy()
	check(field.cast(0,landing) and unit.p.distance_to(landing)>20,"A live space-displacement seal moves the caster off the exit")
	field.slots[0] = prior_slot
	field.casts[0] = prior_cd
	field.tick_enemies(field.RIFT_STRIKE+0.01)
	check(not unit.has("rift") and field.health==struck,"Displacing the landed caster cancels the fixed strike")
	field.enemies.assign(roster)
	field.player = home
	field.energy = old_energy
	field.health = old_hp
	field.hurt = old_hurt
	field.heal_wait = old_heal
	field.casts[1] = old_cd
	field.walls.assign(old_walls)
	field.nav_dirty = true
	field.gesture = old_gesture
	field.particles.assign(old_fx)
	field.hit_labels.assign(old_hits)

func check_gleaner(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var units: Array = field.enemies.filter(func(e): return e.kind==field.GLEANER)
	check(units.size()==2,"Gleaners actually guard a crystal site and the throne camp")
	if units.is_empty():
		return
	var e: Dictionary = units[0]
	var start: Vector2 = field.player
	var pos := start+Vector2(40,27)
	var source := pos+Vector2(48,0)
	e.merge({"p":pos,"home":pos,"attack":0.0},true)
	field.enemies.assign([e])
	field.props.clear()
	field.walls.clear()
	var shard := {"p":pos,"tag":"雷","amount":1,"born":field.clock}
	var orb := {"p":source,"tag":"","amount":7,"born":field.clock}
	field.motes.assign([shard,orb])
	field.tick_enemies(0)
	check(not e.has("glean"),"Healthy scavenger ignores energy even in combat")
	e.hp = e.max_hp-5
	field.tick_enemies(0)
	check(e.has("glean") and is_same(e.glean.mote,orb) and field.hud.foe_windup(e).seconds==field.GLEAN_WIND,"Wounded scavenger marks an energy orb, never the closer shard")
	field.tick_enemies(0.52)
	check(e.hp==e.max_hp-5 and field.motes.size()==2,"Nothing is consumed while the lantern rises")
	if capture:
		var mouse := root.get_mouse_position()
		root.warp_mouse(field.screen_point(pos)-Vector2(0,13))
		await process_frame
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/gleaner.png")==OK,"Render contestable orb, raised lamp and countdown")
		root.warp_mouse(mouse)
	field.tick_enemies(0.49)
	check(e.hp==e.max_hp and field.motes.size()==1 and is_same(field.motes[0],shard),"Completed channel clamps healing and leaves the shard untouched")
	var restart := func():
		e.p = pos
		e.hp = 10
		e.attack = 0
		field.player = start
		field.energy = field.max_energy()-18
		field.tick_enemies(0)
		check(e.has("glean"),"Fresh reachable orb starts a channel")
	field.motes.append(orb)
	restart.call()
	field.player = source
	field.tick_enemies(1.0)
	check(e.hp==10 and not e.has("glean") and field.motes.size()==2,"Hero attraction wins even on the monster's completion frame")
	field.tick_motes(0)
	check(field.energy==field.max_energy()-11 and field.motes.size()==1,"Contested orb grants exactly its normal mana")
	field.motes.append(orb)
	restart.call()
	field.walls.append({"box":Rect2(pos+Vector2(22,-10),Vector2(6,20)),"hp":12.0})
	field.tick_enemies(1.0)
	check(e.hp==10 and not e.has("glean") and field.motes.size()==2,"Terrain severs the beam without consuming the source")
	field.walls.clear()
	e.p = pos
	restart.call()
	field.floods.append({"p":pos,"r":12.0,"hold_attack":true})
	field.tick_enemies(0)
	check(not e.has("glean") and e.interrupt_until>field.clock and field.motes.size()==2,"Control interrupts collection")
	field.floods.clear()
	restart.call()
	var twin := orb.duplicate()
	field.motes[1] = twin
	field.tick_enemies(1.0)
	check(e.hp==10 and is_same(field.motes[1],twin),"A different identical orb cannot substitute for a lost source")
	e.p = pos
	restart.call()
	field.energy = field.max_energy()
	field.player = source
	field.tick_enemies(1.0)
	check(e.hp==24 and field.motes.size()==1 and field.energy==field.max_energy(),"Full-mana hero cannot claim energy; seven points heal the scavenger for fourteen")
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_weaver(field: Node, capture: bool) -> void:
	var roster: Array = field.enemies.duplicate()
	var map_props: Array = field.props.duplicate()
	var walls: Array = field.walls.duplicate()
	var zones: Array = field.floods.duplicate()
	var hp: float = field.health
	var idx := roster.find_custom(func(e): return e.kind==field.WEAVER)
	check(idx>=0,"The eleventh role is present in a deployed camp")
	if idx<0:
		return
	var caster: Dictionary = roster[idx].duplicate(true)
	var ally: Dictionary = roster[0].duplicate(true)
	var source: Vector2 = field.player+Vector2(38,27)
	caster.merge({"p":source,"home":source,"attack":0.0},true)
	ally.merge({"p":source+Vector2(54,0),"home":source,"hp":42.0,"attack":8.0},true)
	field.enemies.assign([caster,ally])
	field.props.clear()
	field.walls.clear()
	field.floods.clear()
	var start := func():
		caster.attack = 0
		check(field.tick_weaver(caster,0.0,true) and caster.has("weave"),"A free ally can be linked in sight")
	start.call()
	check(field.damage_enemy(ally,4)==4 and ally.hp==38 and field.hud.foe_windup(caster).seconds==field.WEAVE_WIND,"The windup offers no armor and shows its true ETA")
	field.tick_weaver(caster,field.WEAVE_WIND,true)
	var other := caster.duplicate(false)
	other.erase("weave")
	other.attack = 0
	field.enemies.append(other)
	check(not field.tick_weaver(other,0.0,true),"Two weavers cannot double-protect one ally or protect each other")
	field.enemies.pop_back()
	field.health = 40
	field.emit_payload("drain",ally.p,Color.WHITE,12)
	check(field.health==40 and ally.hp==38 and caster.weave.armor>0 and caster.weave.armor<18,"Shielded damage cannot fund life steal")
	if capture:
		var mouse := root.get_mouse_position()
		root.warp_mouse(field.screen_point(caster.p)-Vector2(0,13))
		await process_frame
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/armor-weaver.png")==OK,"Capture woven link, armor plates and remaining protection")
		root.warp_mouse(mouse)
	var left: float = caster.weave.armor
	check(field.damage_enemy(ally,left+3)==3 and ally.hp==35 and not caster.has("weave"),"Excess damage spills through once when the shared pool breaks")
	start.call()
	field.tick_weaver(caster,field.WEAVE_WIND,true)
	field.walls.append({"box":Rect2(source+Vector2(22,-10),Vector2(6,20)),"hp":12.0})
	check(field.damage_enemy(ally,2)==2 and not caster.has("weave"),"A new wall severs protection before another AI tick")
	field.walls.clear()
	start.call()
	field.tick_weaver(caster,field.WEAVE_WIND+field.WEAVE_TIME,true)
	check(not caster.has("weave"),"An untouched pool expires after its hold time")
	start.call()
	field.floods.append({"p":source,"r":12.0,"hold_attack":true})
	field.tick_enemies(0)
	check(not caster.has("weave") and caster.get("interrupt_until",0)>field.clock,"Silencing the caster interrupts the link")
	field.floods.clear()
	start.call()
	field.tick_weaver(caster,field.WEAVE_WIND,true)
	caster.hp = 0
	check(field.damage_enemy(ally,2)==2,"A slain weaver stops protecting before corpse removal")
	field.enemies.assign(roster)
	field.props.assign(map_props)
	field.walls.assign(walls)
	field.floods.assign(zones)
	field.hit_labels.clear()
	field.particles.clear()
	field.health = hp

func check_prism(field: Node, capture: bool) -> void:
	var roster: Array = field.enemies.duplicate()
	var index := roster.find_custom(func(e): return e.kind==9 and not e.get("boss",false))
	check(index>=0 and roster.size()==26,"Prism joins the actual camp roster without adding extra enemies")
	if index<0:
		return
	var unit: Dictionary = roster[index].duplicate(true)
	var source: Vector2 = field.SPAWN
	var old_player: Vector2 = field.player
	var old_camera: Vector2 = field.camera
	var old_hp: float = field.health
	var old_hurt: float = field.hurt
	var old_react := [field.flinch,field.impact_dir,field.heal_wait]
	var old_labels: Array = field.hit_labels.duplicate(true)
	var old_walls: Array = field.walls.duplicate()
	var old_zones: Array = field.floods.duplicate()
	var old_mouse: Vector2 = field.get_global_mouse_position()
	field.enemies.assign([unit])
	field.walls.clear()
	field.floods.clear()
	var setup := func():
		unit.merge({"p":source,"home":source,"attack":0.0},true)
		unit.erase("prism")
		field.player = source+Vector2(72,0)
		field.hurt = 0
		field.tick_enemies(0.01)
	setup.call()
	check(unit.has("prism") and unit.prism.t<0 and unit.prism.dir==Vector2.RIGHT,"Prism must fix its aim before releasing light")
	if unit.has("prism"):
		if capture:
			field.camera = field.clamp_camera(field.player)
			root.warp_mouse(field.screen_point(unit.p)-Vector2(0,13))
			await process_frame
			field._process(0)
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://build/prism-windup.png")==OK,"Render harmless sector, sweep direction and windup timer")
		field.tick_enemies(field.PRISM_WIND+0.10)
		check(field.health==old_hp and unit.p==source and unit.has("prism"),"Entering the warned sector is safe before the moving ray reaches the player")
		if capture:
			field._process(0)
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://build/prism-sentry.png")==OK,"Render live sweep, fixed sector and intent panel")
			root.warp_mouse(old_mouse)
		field.tick_enemies(0.74)
		var struck: float = field.health
		check(struck<old_hp and unit.prism.hit,"One long frame sweeping past the player still connects")
		field.hurt = 0
		field.player = source+Vector2.RIGHT.rotated(0.55)*72
		field.tick_enemies(0.34)
		check(field.health==struck and not unit.has("prism"),"A sweep cannot hit a second time even if a player follows it")
		setup.call()
		var cover := Rect2(source+Vector2(38,-24),Vector2(8,48))
		field.walls.append({"box":cover,"hp":24.0})
		check(field.prism_tip(unit.prism,0).distance_to(source)<45,"Newly built cover truncates the visible beam")
		field.tick_enemies(2)
		check(field.health==struck,"Cover inside a locked sector prevents damage on the firing frame")
		field.tick_enemies(0.05)
		check(unit.p!=source and not unit.has("prism"),"After a blocked shot the sentry approaches cover instead of waiting forever at range")
		field.walls.clear()
		setup.call()
		field.player = source-Vector2(50,0)
		field.tick_enemies(2)
		check(field.health==struck,"Stepping behind the caster is safe; the sweep never follows late movement")
		setup.call()
		field.floods.append({"p":source,"r":18.0,"ttl":1.0,"hold_attack":true})
		field.tick_enemies(0.03)
		check(not unit.has("prism") and unit.field_status=="封招","Silence interrupts the sweep instead of leaving an invisible pending hit")
		field.floods.clear()
		setup.call()
		field.floods.append({"p":source,"r":18.0,"ttl":1.0,"roots":true})
		field.tick_enemies(0.03)
		check(unit.has("prism") and unit.field_status=="缠根","A root does not forbid a stationary beam")
		unit.p += Vector2(0,16)
		field.tick_enemies(0.03)
		check(not unit.has("prism"),"Displacing the sentry extinguishes the old beam")
	field.floods.assign(old_zones)
	field.walls.assign(old_walls)
	field.enemies.assign(roster)
	field.hit_labels.assign(old_labels)
	field.health = old_hp
	field.hurt = old_hurt
	field.flinch = old_react[0]
	field.impact_dir = old_react[1]
	field.heal_wait = old_react[2]
	field.player = old_player
	field.camera = old_camera

func check_cast_feedback(field: Node, capture: bool) -> void:
	var mana: float = field.energy
	var original: Dictionary = field.slots[1]
	var initial := [field.notice,field.notice_time,field.selected]
	var pointer := Vector2(312,144)
	var shift := InputEventKey.new()
	shift.physical_keycode = KEY_SHIFT
	shift.keycode = KEY_SHIFT
	field.say("发现配方残页，撤离后解锁")
	field.energy = 8
	field.handle_key(KEY_W,false,false,pointer)
	check(field.cast_feedback.get("slot",-1)==1 and field.cast_feedback.get("message","")=="法力不足" and field.energy==8 and field.casts[1]==0 and field.walls.is_empty(),"Failed cast stays on its own key, spends nothing and does not create terrain")
	if capture:
		shift.pressed = true
		Input.parse_input_event(shift)
		await process_frame
		field._process(0)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var scale_px: Vector2 = Vector2(image.get_size())/field.SIZE
		var first := Vector2i(Vector2(39,48)*scale_px)
		var gap := Vector2i(Vector2(47,48)*scale_px)
		check(image.get_pixelv(first).to_html(false)==field.hud.GOLD.to_html(false) and image.get_pixelv(gap).to_html(false)==field.hud.EMBER.to_html(false),"Shift paints available mana and the exact missing interval in distinct colors")
		check(image.save_png("res://build/cast-feedback.png")==OK,"Capture per-slot rejection, deficit and cost preview")
		shift.pressed = false
		Input.parse_input_event(shift)
		await process_frame
	field.energy = mana
	field.handle_key(KEY_W,false,false,field.screen_point(field.player))
	check(field.cast_feedback.get("message","")=="这里放不下岩墙" and field.casts[1]==0 and field.energy==mana,"Invalid geometry is distinguished from insufficient energy")
	field.casts[1] = 1.5
	field.handle_key(KEY_W,false,false,pointer)
	check(field.cast_feedback.get("message","")=="技能冷却中","Cooldown is a separate rejection")
	field.casts[1] = field.CAST_BUFFER*0.5
	field.handle_key(KEY_W,false,false,pointer)
	check(field.cast_feedback.is_empty() and field.queued_cast.get("slot",-1)==1,"A valid buffered input immediately removes the old failure")
	field.cancel_pending_input()
	field.casts[1] = 0
	field.handle_key(KEY_R,false,false,pointer)
	check(field.cast_feedback.get("slot",-1)==3 and field.selected==1 and field.notice== "发现配方残页，撤离后解锁","Empty sealed slot neither steals aim nor overwrites an important notification")
	field.anchors[1] = {"uid":"different","p":field.player}
	check(not field.can_return(1,original),"An unrelated anchor cannot make a spell appear free")
	field.anchors.erase(1)
	field.notice = initial[0]
	field.notice_time = initial[1]
	field.selected = initial[2]
	field.cast_feedback.clear()

func check_exit_review(field: Node, path: String, capture: bool) -> void:
	var click := func(rect: Rect2,button := MOUSE_BUTTON_LEFT):
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = true
		e.position = field.get_canvas_transform()*rect.get_center()
		field._input(e)
	for wear in [-1,1,2]:
		var store := Save.new(path,field.BLUEPRINTS.size())
		field.profile = store
		var seed := store.data.duplicate(true)
		var original: Dictionary = field.seal(3)
		var protected: Dictionary = field.seal(6)
		if wear>=0:
			protected.rank = 6
			protected.wear = wear
		seed.vault.append_array([original,protected])
		seed.known.append("3:1")
		check(store.commit(seed)==OK and store.set_slot(0,original.uid)==OK and store.set_slot(3,protected.uid)==OK,"Seed gear with a sealed normal, repairable legend or final mark")
		field.state = "logistics"
		field.deploy()
		field.slots[0] = field.seal(4)
		field.slots[1] = field.seal(6)
		for i in 3:
			field.bag[i] = field.seal(3+i)
		field.raid_shards = {"暗":3,"金":4}
		field.recipe_notes.assign(["3:1","4:1","4:1"])
		field.handle_key(KEY_ESCAPE)
		click.call(field.hud.PAUSE_RESUME)
		check(field.state=="play","Visible resume button actually resumes without an attack")
		field.handle_key(KEY_ESCAPE)
		var before := store.data.duplicate(true)
		click.call(field.hud.PAUSE_EXIT)
		var review: Dictionary = field.exit_review
		check(field.state=="abandon" and review.shards==7 and review.pages==1 and review.lost==(7 if wear==2 else 6) and review.worn==int(wear==1),"Review includes unique unlearned pages, discarded originals, current gains and sealed risk")
		check(review.rows[0].source=="封存槽" and review.rows[0].lost==(wear==2) and review.rows.any(func(row): return row.item.uid==original.uid and row.source=="出战携带"),"Sealed item highlighted and abandoned original still counted")
		click.call(field.hud.PAUSE_EXIT)
		click.call(field.hud.EXIT_ROWS,MOUSE_BUTTON_WHEEL_DOWN)
		check(field.state=="abandon" and field.exit_scroll==1 and store.data==before,"Double-clicking the initial action cannot confirm; scrolling never commits")
		click.call(field.hud.EXIT_KEEP)
		check(field.state=="play" and store.data==before and field.bag_count()==3,"Cancel preserves actual raid, resources and checked-out inventory")
		field.handle_key(KEY_ESCAPE)
		field.handle_key(KEY_X)
		if capture and wear==2:
			field._process(0)
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://build/exit-review.png")==OK,"Capture exact final mark, gear loss and forfeited resources")
		if wear==2:
			store.path = "user://missing-exit-%d/s.cfg"%OS.get_process_id()
		click.call(field.hud.EXIT_CONFIRM)
		if wear==2:
			check(field.state=="settlement" and store.data==before,"Failed abandon commit leaves the entire outcome retryable")
			store.path = path
			click.call(field.hud.RETRY)
		check(field.state=="logistics" and store.data.last.outcome=="abandoned" and store.data.last.lost.size()==review.lost and store.data.last.worn.size()==review.worn and store.data.last.lost_recipes.size()==review.pages,"Mouse confirmation and disk retry match the previewed outcome")
		check(store.find_item(protected.uid).is_empty()==(wear==2) and store.data.shards.get("暗",0)==0 and store.data.known==["3:1"],"Sealed original survives except final damage; no forfeited loot credited")
		DirAccess.remove_absolute(path)

func check_audio_panel(field: Node, path: String, capture: bool) -> void:
	var store := Save.new(path,field.BLUEPRINTS.size())
	field.profile = store
	field.state = "logistics"
	var ui = field.mix_panel
	ui.setup(path+".audio")
	field.logistics.report_open = false
	field.logistics.set_mode(0)
	field._process(0)
	var seed := store.data.duplicate(true)
	var item: Dictionary = field.seal(3)
	seed.vault.append(item)
	store.commit(seed)
	store.dismantle(item.uid)
	var before := store.data.duplicate(true)
	var click := func(point: Vector2,pressed := true):
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = field.get_canvas_transform()*point
		field._input(event)
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	field.logistics.filter_open = true
	field._input(escape)
	check(not ui.visible and not field.logistics.filter_open,"Escape dismisses warehouse filters before opening settings")
	field._input(escape)
	check(ui.visible and field.state=="logistics","Escape opens settings from the initial warehouse")
	field._input(escape)
	check(not ui.visible and field.state=="logistics","Escape from settings returns directly to the warehouse")
	click.call(field.hud.BASE_SETTINGS.get_center())
	var score := AudioServer.get_bus_index("Score")
	var effects := AudioServer.get_bus_index("Effects")
	check(ui.visible and score>0 and effects>0 and score!=effects and field.music.voices.warehouse.bus==&"Score","Warehouse opens independent mixer without changing screens")
	click.call(ui.ROWS[0].get_center())
	click.call(ui.ROWS[0].position,false)
	check(ui.levels==[0,100] and AudioServer.is_bus_mute(score) and not AudioServer.is_bus_mute(effects),"Dragging music to zero never mutes combat warnings")
	ui.keypress(KEY_ESCAPE)
	check(not ui.visible and ui.levels==[100,100] and not AudioServer.is_bus_mute(score) and not FileAccess.file_exists(path+".audio"),"Cancel restores live bus gain without persisting preview")
	field.state = "play"
	field.armed_item = field.slots[0]
	click.call(field.hud.RAID_SETTINGS.get_center())
	var remaining: float = field.remaining
	field._process(0.5)
	check(ui.visible and field.state=="pause" and field.remaining==remaining and field.armed_item.is_empty(),"Battle settings freeze the raid and consume armed input")
	click.call(ui.SWITCHES[1].position+Vector2(3,3))
	click.call(ui.CANCEL.get_center())
	check(field.state=="play" and field.mouse_lock_enabled(),"Canceling the battle overlay restores the original controls and resumes play")
	field.state = "pause"
	field._process(0)
	click.call(field.hud.PAUSE_SETTINGS.get_center())
	for i in 2:
		var pos: Vector2 = ui.ROWS[i].position+Vector2(ui.ROWS[i].size.x*(0.35 if i==0 else 0.75),8)
		click.call(pos)
		click.call(pos,false)
	check(ui.visible and field.state=="pause" and ui.levels==[35,75] and is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(effects)),0.75),"Pause mixer auditions the exact user-selected bus levels")
	if capture:
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/game-settings.png")==OK,"Capture the shared general and audio controls over the paused game")
	click.call(ui.SAVE.get_center())
	ui.setup(path+".audio")
	check(not ui.visible and ui.levels==[35,75] and store.data==before and not store.salvage_receipt.is_empty(),"Audio settings survive reload without invalidating salvage undo")
	field.handle_key(KEY_M)
	ui.setup(path+".audio")
	check(not ui.enabled and ui.levels==[35,75] and store.undo_salvage()=="" and not store.find_item(item.uid).is_empty(),"Music hotkey persists independently and preserves the undo transaction")
	ui.open()
	ui.keypress(KEY_M)
	ui.path = "user://no-mix-folder-%d/options"%OS.get_process_id()
	ui.close(true)
	check(ui.visible and ui.error_note,"Failed audio save retains the draft for correction")
	ui.close(false)
	check(not ui.enabled,"Cancel after failed save restores the last committed mute state")
	DirAccess.remove_absolute(path+".audio")
	DirAccess.remove_absolute(path)

func check_spare_picker(field: Node, path: String, capture: bool) -> void:
	var store := Save.new(path,field.BLUEPRINTS.size())
	field.profile = store
	field.state = "logistics"
	var ui = field.logistics
	ui.report_open = false
	ui.set_mode(3)
	var seed := store.data.duplicate(true)
	var roots := []
	for i in 12:
		var item: Dictionary = field.seal(3)
		roots.append(item)
		seed.vault.append(item)
	var peers: Array = Craft.peers(3)
	for origin in peers:
		var branch: Dictionary = field.Catalog.node_item(origin,3,1)
		branch.uid = field.seal(3).uid
		check(branch.id==3,"Other fire roots can converge on the same displayed item and node number")
		seed.vault.append(branch)
	for i in 2:
		seed.vault.append(field.seal(5))
	var legend: Dictionary = field.seal(3)
	legend.rank = 6
	seed.vault.append(legend)
	check(store.commit(seed)==OK and store.set_slot(0,roots[0].uid)==OK and store.save_preset(1)==OK and store.set_slot(0,roots[1].uid)==OK,"Seed real reserved UIDs and a larger-than-one-page inventory")
	ui.material_slots[0] = roots[2].uid
	ui.search.text = "火 主动"
	ui.kind_filter = 1
	ui.element_filter = ui.filters.find("火")
	ui.sort_by = 1
	ui.descending = true
	ui.offset = 4
	var snapshot := store.data.duplicate(true)
	var button: Vector2 = ui.PICK_SPARES.get_center()
	ui.handle_click(button,MOUSE_BUTTON_LEFT)
	var selection: Dictionary = ui.checked.duplicate()
	check(selection.size()==8 and roots.slice(4).all(func(i): return selection.has(i.uid)) and store.data==snapshot,"Pick all filtered surplus across pages, preserving protected originals, oldest free copy and distinct root lineages")
	check(ui.salvage_info().linked==0 and ui.salvage_info().yield_all==8,"Selected duplicates predict the real payout without referencing a preset")
	if capture:
		field._process(0)
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/spare-selection.png")==OK,"Render a filtered, unspent batch with protected stock")
	ui.handle_click(button,MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.ORDER.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(button,MOUSE_BUTTON_LEFT)
	check(ui.checked==selection and store.data==snapshot,"Reversing sort never changes which physical original survives")
	ui.search.text = "找不到这个刻印"
	ui.search.text_changed.emit(ui.search.text)
	ui.handle_click(button,MOUSE_BUTTON_LEFT)
	check(ui.checked.is_empty() and ui.message.contains("没有重复") and store.data==snapshot,"Empty results cannot broaden to the entire warehouse")
	ui.search.text = "火 主动"
	ui.handle_click(button,MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	check(store.data.vault.size()==snapshot.vault.size()-8 and store.data.shards["火"]==snapshot.shards.get("火",0)+8 and not store.find_item(roots[3].uid).is_empty(),"Separate confirmation only dismantles the actual surplus")
	ui.handle_click(ui.UNDO_SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	check(store.data.vault==snapshot.vault and store.data.plan==snapshot.plan and store.preset_review(1).reason=="","Undo restores every original and its acquisition order after duplicate selection")
	ui.material_slots[0] = ""
	ui.search.clear()
	DirAccess.remove_absolute(path)

func check_forge_result(field: Node, path: String, capture: bool) -> void:
	var store := Save.new(path,field.BLUEPRINTS.size())
	field.profile = store
	field.state = "logistics"
	var ui = field.logistics
	ui.report_open = false
	ui.set_mode(3)
	field._process(0)
	ui.handle_click(ui.shard_cell(field.Catalog.ELEMENTS.find("火")).get_center(),MOUSE_BUTTON_LEFT)
	var ids: Array = ui.shard_forms()
	var passive: int = ids.find_custom(func(id): return field.BLUEPRINTS[id].type=="passive")
	var seed := store.data.duplicate(true)
	var twin: Dictionary = field.seal(ids[passive])
	seed.vault.append(twin)
	seed.shards["火"] = 2*Craft.SHARD_COST+1
	check(store.commit(seed)==OK,"Seed forge balance and older identical stock")
	var snapshot := store.data.duplicate(true)
	ui.handle_click(ui.form_cell(passive).get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.Q_MAX.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.quantity==2 and ui.forge_index==passive and store.data==snapshot and not ui.has_forge_result(),"Choosing a passive and a batch only previews the order")
	if capture:
		var mouse := root.get_mouse_position()
		var shift := InputEventKey.new()
		shift.keycode = KEY_SHIFT
		shift.pressed = true
		Input.parse_input_event(shift)
		await hover_detail(ui,ui.form_cell(0).get_center(),ids[0])
		check(ui.details.item.get("id",-1)==ids[0] and ui.forge_index==passive and store.data==snapshot and root.get_texture().get_image().save_png("res://build/forge-preview.png")==OK,"Inspect a different recipe without changing or spending the selected order")
		shift.pressed = false
		Input.parse_input_event(shift)
		root.warp_mouse(mouse)
	ui.handle_click(ui.REFORGE.get_center(),MOUSE_BUTTON_LEFT)
	var minted: String = store.data.vault.back().uid
	check(ui.has_forge_result() and ui.forged_uid==minted and minted!=twin.uid and store.data.shards["火"]==1 and store.data.vault.back().id==ids[passive],"Result points at a newly minted instance of the selected passive")
	var paid := store.data.duplicate(true)
	ui.handle_click(ui.REFORGE.get_center(),MOUSE_BUTTON_LEFT)
	check(store.data==paid and ui.message.contains("不足") and ui.forged_uid==minted,"An unaffordable follow-up cannot create an item or overwrite the original receipt")
	ui.kind_filter = 1
	ui.return_recipe = "3:1"
	ui.handle_click(ui.FORGED_ITEM.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.mode==0 and ui.selected_uid==minted and store.find_item(minted) in ui.visible_items() and ui.return_recipe=="3:1" and store.data==paid,"Reveal bypasses incompatible filters without equipping, spending or losing the recipe breadcrumb")
	DirAccess.remove_absolute(path)

func check_site_hands(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.enemies.clear()
	field.props.clear()
	field.set_normal_cast(true)
	for i in 3:
		field.bag[i] = field.seal(3+i)
	var sheet := Image.create_empty(2*110,2*74,false,Image.FORMAT_RGB8) if capture else null
	var mouse := root.get_mouse_position()
	var gate: Vector2 = field.hud.map_point(field.GATES[1])
	field.toggle_map_pin(gate)
	for s in field.chests:
		var dot: Vector2 = field.hud.map_point(s.p)
		check(field.hud.gate_at(dot)<0 and is_same(field.hud.site_at(dot),s),"All supply icons can be selected separately from exits")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	if capture:
		root.warp_mouse(Vector2(430,24))
		await process_frame
	for row in 2:
		var kind := "archive" if row==0 else "crystal"
		var site: Dictionary = field.chests.filter(func(s): return s.kind==kind)[0]
		var dot: Vector2 = field.hud.map_point(site.p)
		click.position = field.get_canvas_transform()*dot
		var previous_goal: Vector2 = field.move_goal
		field._input(click)
		check(is_same(field.pinned_site,site) and field.pin_destination()==site.p and field.pinned_gate==1 and field.move_goal==previous_goal and not site.open,"Clicking a supply icon tracks the site without moving, looting or erasing the exit")
		field._input(click)
		check(field.pinned_site.is_empty() and field.pin_destination()==field.GATES[1],"Unpinning restores the planned exit")
		field._input(click)
		field.toggle_map_pin(gate)
		check(field.pinned_site.is_empty() and field.pinned_gate==1,"An explicit request for the existing exit overrides the supply detour")
		field._input(click)
		field.player = site.p-Vector2(26,0)
		field.camera = field.clamp_camera(field.player)
		field._process(0)
		if row==1:
			site.shards = 4
			site.tag = "水"
			field.record_shard(site.tag)
		field.update_interact()
		check(field.interact.target==site and (row==0 or site.tag in field.interact.label),"Vein identifies its actual element before committing")
		field.player += Vector2(100,0)
		field.do_interact()
		check(not site.open and is_same(field.pinned_site,site),"Stale interact cannot consume a pin")
		field.player -= Vector2(100,0)
		field.update_interact()
		if capture and row==1:
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://build/supply-trail.png")==OK,"Capture a marked vein and its minimap arrival indicator")
		field.do_interact()
		check(field.pinned_site.is_empty() and field.pin_destination()==field.GATES[1] and not field.toggle_map_pin(dot),"Searching the marked site resumes extraction guidance; spent sites cannot be tracked")
		check(field.site_phase(site)==0 and site.open and field.bag_count()==3 and field.drops.is_empty(),"Loot commits immediately before the presentation despite a full bag")
		if row==0:
			check(field.recipe_notes.count(site.recipe)==1,"Archive puts its real unknown page in the pouch")
		else:
			check(field.raid_shards["水"]==5 and field.shard_notices[0].count==5,"Bulk crystal yield combines with a recent pickup, once")
		var elapsed := 0.0
		for col in 2:
			var age: float = field.SITE_SPANS[kind]*([0.21,0.65][col] as float)
			field.simulate(age-elapsed)
			elapsed = age
			if capture:
				field.art.queue_redraw()
				field.hud.queue_redraw()
				await RenderingServer.frame_post_draw
				var shot := root.get_texture().get_image()
				shot.resize(480,270,Image.INTERPOLATE_NEAREST)
				shot.convert(sheet.get_format())
				var rect := Rect2i(Vector2i(field.screen_point(site.p))-Vector2i(61,48),Vector2i(110,74))
				sheet.blit_rect(shot,rect,Vector2i(col*110,row*74))
		field.player += Vector2(100,0)
		field.do_interact()
		field.simulate(1)
		check(field.site_phase(site)==1 and field.recipe_notes.size()==1 and (row==0 or field.raid_shards["水"]==5),"Leaving before the animation ends cannot revoke or duplicate either result")
	if capture:
		sheet.resize(660,444,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/site-hands.png")==OK,"Capture reaching and stowing a page, raising the pick and recovering four chips")
		root.warp_mouse(mouse)
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_contract(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.set_normal_cast(true)
	field.props.clear()
	field._process(0)
	var center: Vector2 = field.player+Vector2(72,18)
	var thin: Dictionary = field.enemies[0]
	var warded: Dictionary = field.enemies[1]
	var weaver: Dictionary = field.enemies.filter(func(e): return e.kind==field.WEAVER)[0]
	field.enemies.assign([thin,warded,weaver])
	thin.p = center+Vector2(-20,-10)
	thin.hp = 5.0
	warded.p = center+Vector2(20,-16)
	weaver.p = center+Vector2(62,-32)
	weaver.weave = {"ally":warded,"t":0.0,"armor":18.0}
	field.health = field.max_health()-20
	field.slots[0] = field.seal(12)
	var damage: float = field.Details.BASE_HIT[12]*field.attack_power()
	var preview: Dictionary = field.preview_contract(center,damage)
	check(preview.hits.size()==2 and preview.hits[0].lost==5 and preview.hits[1].lost==0 and preview.recover==2.75 and weaver.weave.armor==18 and thin.hp==5,"Preview accounts for remaining life and live armor without spending either")
	field.walls.append({"box":Rect2(warded.p.lerp(weaver.p,0.5)-Vector2(5,5),Vector2(10,10)),"hp":24.0})
	check(field.preview_contract(center,damage).hits[1].lost==damage and weaver.has("weave"),"Inspecting an obstructed ward reads its effective state without severing the live channel")
	field.walls.clear()
	var mouse := root.get_mouse_position()
	var frames := []
	var frame := func():
		field.hud.queue_redraw()
		field.art.queue_redraw()
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	if capture:
		root.warp_mouse(field.screen_point(center))
		field.handle_key(KEY_Q,false,false,field.screen_point(center))
		await process_frame
		await frame.call()
		field.armed_item = {}
	var hp: float = field.health
	check(field.cast(0,center) and field.health==hp+preview.recover and field.arcs.size()==1 and field.arcs[0].points==PackedVector2Array([thin.p]),"One real return path from actual flesh loss, none from the shield")
	if capture:
		field.tick_effects(0.19)
		root.warp_mouse(Vector2(432,27))
		await process_frame
		await frame.call()
	field.arcs.clear()
	warded.hp = 10
	field.health = field.max_health()
	field.emit_payload("drain",warded.p,Color.WHITE,15)
	check(warded.hp<10 and field.arcs.is_empty() and field.health==field.max_health(),"Full-life drain still damages without creating phantom healing")
	warded.hp = 20
	weaver.hp = 1
	weaver.p = center+Vector2(30,5)
	weaver.weave = {"ally":warded,"t":0.0,"armor":18.0}
	field.enemies.assign([weaver,warded])
	field.health -= 24
	preview = field.preview_contract(center,damage)
	check(preview.hits[1].lost==minf(warded.hp,damage) and weaver.hp==1,"Preview anticipates the loss of a guardian earlier in the same area hit")
	field.casts[0] = 0
	field.energy = field.max_energy()
	hp = field.health
	field.cast(0,center)
	check(is_equal_approx(field.health-hp,preview.recover) and field.arcs[0].points.size()==2,"Sequential ward collapse matches the predicted payout")
	if capture:
		var rect := Rect2i(Vector2i(field.screen_point(center))-Vector2i(119,69),Vector2i(195,129))
		var sheet := Image.create_empty(rect.size.x*2,rect.size.y,false,Image.FORMAT_RGB8)
		for i in frames.size():
			var shot: Image = frames[i]
			shot.resize(480,270,Image.INTERPOLATE_NEAREST)
			shot.convert(sheet.get_format())
			sheet.blit_rect(shot,rect,Vector2i(i*rect.size.x,0))
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/blood-contract.png")==OK,"Capture protected and wounded targets before and after a blood contract")
		root.warp_mouse(mouse)
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_breaker(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var crew: Array = field.enemies.filter(func(e): return e.kind==field.BREAKER)
	check(crew.size()==2 and field.enemies.size()==26,"Two breakers occupy existing crystal camp slots")
	if crew.is_empty():
		return
	var unit: Dictionary = crew[0]
	field.enemies.assign([unit])
	field.props.clear()
	field.set_normal_cast(true)
	var home: Vector2 = field.player
	var at: Vector2 = ((home+Vector2(0,45))/field.WALL_CELL).round()*field.WALL_CELL
	unit.p = at+Vector2(0,32)
	unit.home = unit.p
	field._process(0)
	field.slots[1] = field.seal(1)
	var wall := func():
		field.casts[1] = 0
		field.energy = field.max_energy()
		return field.cast(1,at)
	check(wall.call(),"Build a real five-cell barrier between quarry guard and hero")
	field.props.append({"p":unit.p-Vector2(0,13),"r":5.0})
	field.tick_enemies(0)
	check(not unit.has("breach"),"Natural rock in front masks the wall from the chisel")
	field.props.clear()
	field.tick_enemies(0.2)
	check(unit.has("breach") and is_same(unit.breach.tile,field.wall_at(at)) and is_equal_approx(field.hud.foe_windup(unit).seconds,field.BREACH.wind-0.2),"Hammer locks the first physical wall cell with its true windup")
	check(wall.call(),"Overlay the locked cell before impact")
	field.tick_enemies(1)
	check(not unit.has("breach") and field.wall_at(at).hp==24,"A replacement is not the promised cell even at identical coordinates")
	unit.p = at+Vector2(0,32)
	unit.attack = 0
	field.tick_enemies(0.15)
	field.floods.append({"p":unit.p,"r":15,"ttl":1.0,"slow":1.0,"hold_attack":true,"color":Color.WHITE})
	field.tick_enemies(0)
	check(not unit.has("breach") and field.walls.size()==5,"Attack suppression cancels a primed chisel without collateral")
	field.floods.clear()
	field.clock += 1
	unit.attack = 0
	field.tick_enemies(0.58)
	var frames := []
	var frame := func():
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	var mouse := root.get_mouse_position()
	if capture:
		root.warp_mouse(Vector2(433,25))
		await process_frame
		field.particles.clear()
		await frame.call()
	var hp: float = field.health
	field.player = home+Vector2(24,0)
	field.tick_enemies(0.30)
	field.tick_effects(0.03)
	check(field.health==hp and field.wall_at(at).is_empty() and field.walls.size()==4 and field.walls.all(func(w): return w.hp==24),"Committed hammer stays on the original cell, opening one gap without hitting hero or neighbors")
	if capture:
		await frame.call()
		var rect := Rect2i(Vector2i(field.screen_point(at))-Vector2i(78,64),Vector2i(146,106))
		var sheet := Image.create_empty(rect.size.x*2,rect.size.y,false,Image.FORMAT_RGB8)
		for i in frames.size():
			var shot: Image = frames[i]
			shot.resize(480,270,Image.INTERPOLATE_NEAREST)
			shot.convert(sheet.get_format())
			sheet.blit_rect(shot,rect,Vector2i(i*rect.size.x,0))
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/quarry-breaker.png")==OK,"Capture targeted wall and actual single-cell breach")
		root.warp_mouse(mouse)
	field.player = at-Vector2(0,46)
	unit.attack = 0
	field.tick_enemies(0)
	check(unit.has("breach") and unit.breach.clearance==7 and field.walls.all(func(w): return w.hp==24),"Body-width obstruction requires a separate windup to widen a slit")
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_beacon(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.props.clear()
	field.set_normal_cast(true)
	field._process(0)
	var center: Vector2 = field.player+Vector2(45,22)
	var a: Dictionary = field.enemies[0]
	var b: Dictionary = field.enemies[1]
	field.enemies.assign([a,b])
	var id: int = field.BLUEPRINTS.find_custom(func(s): return s.type=="beacon")
	field.slots[0] = field.seal(id)
	var plant := func():
		field.energy = field.max_energy()
		field.casts[0] = 0
		return field.cast(0,center)
	var mouse := root.get_mouse_position()
	var frames := []
	var frame := func():
		field.hud.queue_redraw()
		field.art.queue_redraw()
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	for coarse in [false,true]:
		a.merge({"p":center+Vector2(-30,30),"hp":7.0},true)
		b.merge({"p":center+Vector2(68,0),"hp":42.0},true)
		field.arcs.clear()
		if capture and not coarse:
			root.warp_mouse(field.screen_point(center))
			field.handle_key(KEY_Q,false,false,field.screen_point(center))
			await process_frame
			await frame.call()
			field.armed_item = {}
		check(plant.call(),"Plant a three-wick candelabrum")
		if coarse:
			field.tick_effects(2.12)
		else:
			field.tick_effects(0.12)
			check(a.hp==0 and b.hp==42 and field.floods[0].charges==2 and is_equal_approx(field.floods[0].timer,0.88),"Immediate beam spends one wick and preserves residual cadence")
			if capture:
				root.warp_mouse(Vector2(435,25))
				await process_frame
				await frame.call()
			for i in 20:
				field.tick_effects(0.1)
		check(field.floods.is_empty() and a.hp==0 and b.hp==28 and field.arcs.size()==1 and field.arcs[0].get("sunbeam",false) and is_equal_approx(field.arcs[0].ttl,0.18),"Fine and coarse steps reacquire after death and preserve the last beam age")
	a.p = center
	b.p = center+Vector2(68.1,0)
	plant.call()
	field.tick_effects(5)
	check(field.floods[0].charges==3 and field.floods[0].timer==0,"Dead and out-of-range bodies do not consume or accumulate wicks")
	b.p = center+Vector2(68,0)
	field.tick_effects(1.3)
	check(field.floods.is_empty() and b.hp==21,"Entry into ready radius fires once; next shot exactly at expiry is suppressed")
	if capture:
		var rect := Rect2i(Vector2i(field.screen_point(center))-Vector2i(78,68),Vector2i(157,116))
		var sheet := Image.create_empty(rect.size.x*2,rect.size.y,false,Image.FORMAT_RGB8)
		for i in frames.size():
			var shot: Image = frames[i]
			shot.resize(480,270,Image.INTERPOLATE_NEAREST)
			shot.convert(sheet.get_format())
			sheet.blit_rect(shot,rect,Vector2i(i*rect.size.x,0))
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/candelabrum.png")==OK,"Capture target prediction and fired wick")
		root.warp_mouse(mouse)
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_lure(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.set_normal_cast(true)
	field.props.clear()
	field._process(0)
	var center: Vector2 = field.player+Vector2(56,8)
	var mage: Dictionary = field.enemies[0]
	var outside: Dictionary = field.enemies[1]
	var boss: Dictionary = field.enemies.back()
	field.enemies.assign([mage,outside,boss])
	mage.merge({"p":center+Vector2(-37,28),"home":center,"kind":2,"attack":0.0},true)
	outside.merge({"p":center+Vector2(68,0),"home":center+Vector2(250,0),"attack":8.0},true)
	boss.merge({"p":center+Vector2(36,-40),"home":center,"attack":8.0},true)
	field.slots[0] = field.seal(24)
	field.tick_enemies(0)
	check(mage.has("lob") and field.new_lure_targets(center)==[mage],"Decoy preview excludes boss and ordinary enemy exactly at its rim")
	var mouse := root.get_mouse_position()
	var frames := []
	var frame := func():
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	if capture:
		root.warp_mouse(field.screen_point(center))
		field.handle_key(KEY_Q,false,false,field.screen_point(center))
		await process_frame
		await frame.call()
		field.armed_item = {}
	var before: Vector2 = mage.p
	check(field.cast(0,center),"Place decoy while target is winding up")
	field.tick_enemies(0.1)
	var first: Dictionary = field.floods[0]
	check(not mage.has("lob") and mage.p.distance_to(center)<before.distance_to(center) and is_same(field.enemy_lure(mage),first) and field.enemy_lure(boss).is_empty(),"Decoy interrupts unlaunched attack and redirects movement, not the boss")
	if capture:
		root.warp_mouse(Vector2(435,25))
		await process_frame
		await frame.call()
	var second_p := center+Vector2(20,0)
	check(field.new_lure_targets(second_p)==[outside],"Overlapping placement previews only the newly claimed target")
	field.casts[0] = 0
	field.energy = field.max_energy()
	field.cast(0,second_p)
	var second: Dictionary = field.floods.back()
	check(is_same(field.enemy_lure(mage),first) and is_same(field.enemy_lure(outside),second),"Each enemy responds to the first eligible live source")
	first.ttl = 0.1
	field.tick_effects(0.11)
	check(is_same(field.enemy_lure(mage),second),"Remaining decoy takes over only when the older one expires")
	field.tick_effects(field.LURE_TIME)
	mage.attack = 0
	field.tick_enemies(0)
	check(field.enemy_lure(mage).is_empty() and mage.has("lob"),"Ordinary targeting resumes after final expiration")
	if capture:
		var rect := Rect2i(Vector2i(field.screen_point(center))-Vector2i(82,85),Vector2i(164,131))
		var sheet := Image.create_empty(rect.size.x*2,rect.size.y,false,Image.FORMAT_RGB8)
		for i in frames.size():
			var shot: Image = frames[i]
			shot.resize(480,270,Image.INTERPOLATE_NEAREST)
			shot.convert(sheet.get_format())
			sheet.blit_rect(shot,rect,Vector2i(i*rect.size.x,0))
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/lure-camp.png")==OK,"Capture the placement prediction and actual diversion beside an immune boss")
		root.warp_mouse(mouse)
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_veil(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var home: Vector2 = field.player
	var foe: Dictionary = field.enemies[0]
	field.enemies.clear()
	field.enemies.append(foe)
	field.props.clear()
	field.set_normal_cast(true)
	field._process(0)
	foe.merge({"kind":2,"p":home+Vector2(65,0),"home":home,"attack":0.0},true)
	field.slots[0] = field.seal(11)
	check(field.cast(0,home+Vector2(90,0)) and field.veil_left()==3,"Veil centers on its caster, not the cursor")
	field.tick_enemies(0)
	check(not foe.has("lob"),"Returning to a home coincident with a concealed hero does not authorize a shot")
	field.emit_payload("veil",home,Color.PURPLE,38.0)
	check(field.veil_left()==3,"Shorter secondary veil cannot replace longer coverage")
	var frames := []
	var prior_mouse := root.get_mouse_position()
	if capture:
		root.warp_mouse(Vector2(418,26))
		await process_frame
	field.gesture = 0
	field.particles.clear()
	for distance in [28,22]:
		foe.p = home+Vector2(distance,0)
		field.tick_enemies(0)
		check(foe.has("lob")==bool(distance<28),"Veil detection has a strict world-space boundary")
		if capture:
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			frames.append(root.get_texture().get_image())
	foe.p = home+Vector2(90,0)
	field.tick_enemies(field.EMBER_WIND)
	var hp: float = field.health
	field.tick_effects(field.EMBER_WIND+field.EMBER_AIR+0.01)
	check(field.veil_left()>0 and field.health<hp,"Already committed ember still lands after the caster loses sight")
	foe.attack = 0
	field.player = home+Vector2(40,0)
	field.tick_enemies(0)
	check(field.veil_left()==0 and foe.has("lob"),"Stepping outside cover restores ordinary acquisition")
	if capture:
		var rect := Rect2i(Vector2i(field.screen_point(home))-Vector2i(54,57),Vector2i(108,93))
		var sheet := Image.create_empty(rect.size.x*2,rect.size.y,false,Image.FORMAT_RGB8)
		for i in frames.size():
			var shot: Image = frames[i]
			shot.resize(480,270,Image.INTERPOLATE_NEAREST)
			shot.convert(sheet.get_format())
			sheet.blit_rect(shot,rect,Vector2i(i*rect.size.x,0))
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/veil-sight.png")==OK,"Capture concealed and detected states")
		root.warp_mouse(prior_mouse)
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_bud_lamp(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.set_normal_cast(true)
	field.enemies.clear()
	field.props.clear()
	field._process(0)
	var home: Vector2 = field.player
	var plot := home+Vector2(43,25)
	var plant := func(id: int):
		field.slots[0] = field.seal(id)
		field.casts[0] = 0
		field.energy = field.max_energy()
		return field.cast(0,plot)
	var frames := []
	var frame := func():
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	check(plant.call(27) and plant.call(27),"Two water wells can overlap")
	var prior_mouse := root.get_mouse_position()
	if capture:
		root.warp_mouse(Vector2(422,27))
		await process_frame
	field.player = plot-Vector2(19,0)
	field.health = field.max_health()-30
	field.gesture = 0
	field.tick_effects(1)
	check(field.health==field.max_health()-26 and field.well_glow>0 and field.hit_labels.is_empty(),"Overlapping water wells heal once at normal rate with water feedback but no per-frame floating spam")
	if capture:
		await frame.call()
	field.tick_effects(6)
	check(field.health==field.max_health()-14 and field.floods.is_empty() and field.well_glow==0,"Water heals for exactly its remaining lifetime in a coarse frame")
	field.player = home
	var wall := {"box":Rect2(plot-Vector2(5,6),Vector2(10,12)),"p":plot,"hp":20.0,"max_hp":20.0,"ttl":12.0,"color":Color.WHITE}
	field.walls.append(wall)
	check(not plant.call(30) and field.casts[0]==0 and field.energy==field.max_energy() and field.floods.is_empty(),"Invalid soil costs no mana or cooldown")
	field.walls.clear()
	check(plant.call(30) and field.floods.size()==1 and not field.floods[0].has("heal"),"Wood creates a ripening plant, not another continuous heal field")
	var lamp: Dictionary = field.floods[0]
	field.player = plot+Vector2(14,0)
	var hp: float = field.health
	field.tick_effects(0.5)
	field.gesture = 0
	check(field.ripe_buds(lamp)==0 and field.health==hp,"Injured hero beside an immature plant receives nothing")
	if capture:
		await frame.call()
	field.health = field.max_health()
	field.tick_effects(0.5)
	check(field.ripe_buds(lamp)==1 and lamp.picked==0,"First fruit matures at one second without being wasted at full HP")
	field.player = plot+Vector2(30,4)
	field.tick_effects(1.5)
	check(field.ripe_buds(lamp)==2 and lamp.picked==0,"Both ripe fruits can wait on the same lamp")
	if capture:
		await frame.call()
	field.player = plot+Vector2(14,0)
	wall.box = Rect2(plot+Vector2(6,-6),Vector2(3,12))
	field.walls.append(wall)
	field.health -= 2.5
	field.tick_effects(0.1)
	check(lamp.picked==0 and field.health==field.max_health()-2.5,"A newly constructed wall blocks harvesting between stem and hero")
	field.walls.clear()
	field.tick_effects(0)
	check(field.health==field.max_health() and lamp.picked==1 and field.recovery_kind=="bud" and field.hit_labels.back().amount==2.5,"Slight injury takes exactly one fruit and reports the actual recovery")
	if capture:
		await frame.call()
	field.player = plot+Vector2(21,0)
	field.health -= 12
	field.tick_effects(0.1)
	check(lamp.picked==1,"Leaving the eighteen-unit radius retains fruit despite missing health")
	field.player = plot
	field.tick_effects(0)
	check(field.floods.is_empty() and field.health==field.max_health()-4,"Second harvest consumes the last fruit and removes the lamp")
	field.player = home
	check(plant.call(30),"Plant a second lamp to test expiration")
	field.tick_effects(7.1)
	field.player = plot
	field.tick_effects(0.1)
	check(field.floods.is_empty() and field.health==field.max_health()-4,"Uncollected ripe fruit expires without a delayed heal")
	if capture:
		var rect := Rect2i(Vector2i(field.screen_point(plot))-Vector2i(63,58),Vector2i(124,94))
		var sheet := Image.create_empty(2*rect.size.x,2*rect.size.y,false,Image.FORMAT_RGB8)
		for i in frames.size():
			var shot: Image = frames[i]
			shot.resize(480,270,Image.INTERPOLATE_NEAREST)
			shot.convert(sheet.get_format())
			sheet.blit_rect(shot,rect,Vector2i((i%2)*rect.size.x,floori(i/2.0)*rect.size.y))
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/well-and-buds.png")==OK,"Capture spring, seedling, ripe plant and partial harvest")
		root.warp_mouse(prior_mouse)
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_damage_recap(field: Node, path: String, capture: bool) -> void:
	var store := Save.new(path,field.BLUEPRINTS.size())
	var ui = field.logistics
	field.profile = store
	field.state = "logistics"
	field.deploy()
	field.props.clear()
	var sample: Dictionary = field.enemies.front().duplicate(true)
	field.enemies.clear()
	field.passive_totals.guard = 1
	var strike := func(kind: int):
		sample.kind = kind
		sample.p = field.player-Vector2(16,0)
		field.hurt = 0
		field.start_swing(sample)
		field.tick_swing(sample,sample.swing.rule.wind)
	for i in 3:
		field.remaining = field.ROUND-42-i*2
		strike.call(i%2)
	field.place_stone(field.player,Color.WHITE)
	field.remaining -= 2
	strike.call(1)
	check(field.recent_hits[0].source=="斥候 · 快刺" and field.recent_hits[0].lost==0 and is_equal_approx(field.recent_hits[0].stone,10.2),"A fully shielded jab is attributed without reporting any health loss")
	field.covering_stone().stone_hp = 7
	field.blood_shield = 3
	field.remaining -= 2
	strike.call(4)
	var bash: Dictionary = field.recent_hits[0]
	check(bash.source=="重盾卫 · 盾击" and is_equal_approx(bash.guard,3.6) and bash.stone==7 and bash.blood==3 and is_equal_approx(bash.lost,10.4),"Actual shield bash accounts separately for guard, both shields and unblocked HP")
	field.hurt = 0
	field.remaining -= 3
	field.floods.append({"p":field.player,"r":field.EMBER_RADIUS,"ttl":0.01,"hostile":true,"slow":1.0,"color":Color.WHITE})
	field.tick_effects(0.02)
	check(field.recent_hits[0].source=="焰术师 · 焰弹" and field.recent_hits.size()==store.HIT_LIMIT,"Detached blast keeps its source and drops the oldest entry")
	field.hurt = 0
	field.health = 3.25
	field.remaining -= 2
	var disc := {"p":field.player+Vector2(23,0),"dir":Vector2.LEFT,"left":100.0,"back":true,"hit":false,"delay":0.0}
	field.advance_disc(disc,0.15)
	field.floods.append({"p":field.player,"r":38,"heal":true,"ttl":2.0,"color":Color.WHITE,"slow":1.0})
	field.simulate(0.05)
	var hits: Array = store.data.last.hits
	check(field.state=="logistics" and ui.report_page==ui.ReportPage.HITS and hits.size()==5 and hits[0].lethal and hits[0].source=="回刃哨卫 · 回程" and hits[0].lost==3.25 and hits[0].at==55,"Natural lethal return opens the correct recap, capped at remaining life")
	check(field.health==0 and ui.recap_amount(hits[0].lost)=="3.25" and ui.recap_amount(0)=="-" and ui.recap_amount(10)=="10","Healing pulses cannot undo a fatal hit; recap distinguishes actual fractional, whole and absent damage")
	var reopened := Save.new(path,field.BLUEPRINTS.size())
	check(reopened.error==OK and reopened.data.last.hits[0].source==hits[0].source and reopened.data.last.hits[0].lost==3.25,"Death cause and fractional health loss persist through reload")
	var legacy := reopened.data.duplicate(true)
	legacy.last.erase("hits")
	check(store.valid(legacy),"Reports from before incoming damage accounting still load")
	var corrupt := reopened.data.duplicate(true)
	corrupt.last.hits[0].stone = -2
	check(not store.valid(corrupt),"Malformed negative absorption cannot enter the persisted recap")
	ui.handle_click(ui.RPT_ITEMS.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.RPT_HITS.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.RPT_ROWS.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.report_open and ui.report_page==ui.ReportPage.HITS,"Rows are read-only and the gear ledger remains accessible")
	if capture:
		field._process(0)
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(ui.is_visible_in_tree() and root.get_texture().get_image().save_png("res://build/death-recap.png")==OK,"Capture the last five impacts and the actual lethal source")
	ui.handle_key(KEY_ENTER)
	field.deploy()
	check(field.recent_hits.is_empty() and store.data.last.hits.size()==5,"New raid clears transient hits without erasing the saved recap")
	field.finish("escaped")
	check(ui.report_page==ui.ReportPage.ITEMS and store.data.last.hits.is_empty(),"A clean extraction does not invent a last attacker")
	DirAccess.remove_absolute(path)

func check_disc_camp(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.set_normal_cast(true)
	field._process(0)
	var units: Array = field.enemies.filter(func(e): return e.kind==field.DISC_WARDEN)
	check(units.size()==2 and field.enemies.size()==26,"Two return-disc guards replace ordinary camp slots")
	if units.is_empty():
		return
	var unit: Dictionary = units[0]
	var hero: Vector2 = field.player
	var origin := hero-Vector2(68,0)
	var hp: float = field.max_health()
	field.props.clear()
	var reset := func():
		unit.merge({"p":origin,"home":origin,"attack":0.0,"hp":unit.max_hp},true)
		unit.erase("throw_disc")
		field.enemies.assign([unit])
		field.discs.clear()
		field.walls.clear()
		field.floods.clear()
		field.player = hero
		field.health = hp
		field.hurt = 0
	var advance := func(dt: float):
		field.tick_enemies(dt)
		field.tick_effects(dt)
	var wall_at := func(x: float):
		var tile := {"p":origin+Vector2(x,0),"box":Rect2(origin+Vector2(x-6,-6),Vector2(12,12)),"hp":24.0,"max_hp":24.0,"ttl":10.0,"color":Color("#d0a377")}
		field.walls.append(tile)
		return tile
	reset.call()
	advance.call(0.2)
	check(unit.has("throw_disc") and is_equal_approx(field.hud.foe_windup(unit).seconds,0.5) and field.discs.is_empty(),"Disc throws announce the actual release time before creating a missile")
	field.floods.append({"p":origin,"r":20,"freeze":true,"ttl":2,"color":Color.WHITE})
	advance.call(0.1)
	check(not unit.has("throw_disc") and field.discs.is_empty(),"A freeze interrupts before launch")
	reset.call()
	wall_at.call(30)
	advance.call(0.0)
	check(not unit.has("throw_disc"),"Cannot acquire a new throw through cover")
	reset.call()
	field.props.append({"p":origin+Vector2(32,8),"r":6.0})
	advance.call(0)
	check(field.unobstructed(origin,hero,field.DISC.reach) and not unit.has("throw_disc"),"A narrow gap for a ray is not wide enough for a spinning disc")
	field.props.clear()
	reset.call()
	advance.call(0.24)
	field.floods.append({"p":origin,"r":20,"stasis":true,"ttl":3,"color":Color.WHITE})
	advance.call(0.2)
	check(is_equal_approx(unit.throw_disc.left,0.46-0.2*0.38),"Stasis slows windup, not the released projectile")
	var mouse := root.get_mouse_position()
	var frames := []
	var capture_frame := func():
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	if capture:
		root.warp_mouse(Vector2(440,24))
		await process_frame
		await capture_frame.call()
	field.floods.clear()
	field.player += Vector2(0,30)
	advance.call(unit.throw_disc.left+0.20)
	check(field.discs.size()==1 and field.discs[0].dir==Vector2.RIGHT and field.discs[0].p.distance_to(origin+Vector2(38,0))<0.01,"Locks original direction and travels only the post-release part of a long frame")
	if capture:
		await capture_frame.call()
	unit.hp = 0
	advance.call(0.59)
	check(field.enemies.is_empty() and field.discs[0].back and field.discs[0].dir==Vector2.LEFT and field.health==hp,"Sidestep and caster death leave a live return leg with no outgoing hit")
	if capture:
		await capture_frame.call()
	field.player = hero
	advance.call(1)
	check(field.discs.is_empty() and field.health==hp-field.DISC.damage,"Returning to the locked lane after outbound miss incurs exactly one return hit")
	reset.call()
	advance.call(field.DISC.wind+0.50)
	field.hurt = 0
	advance.call(1)
	check(field.discs.is_empty() and field.health==hp-field.DISC.damage,"Both passes cannot double-hit, even after invulnerability ends")
	reset.call()
	advance.call(0.2)
	var cover: Dictionary = wall_at.call(32)
	var rear: Dictionary = wall_at.call(48)
	advance.call(0.95)
	check(field.health==hp and cover.hp==10 and rear.hp==24 and field.discs.is_empty(),"Fresh outbound cover takes damage only on its first tile")
	reset.call()
	advance.call(0.2)
	field.player = hero+Vector2(0,24)
	advance.call(1.21)
	check(field.discs.size()==1 and field.discs[0].back,"Returning projectile remains physically in the world")
	var return_cover: Dictionary = wall_at.call(95)
	field.player = hero
	advance.call(0.8)
	check(field.discs.is_empty() and field.health==hp and return_cover.hp==10,"Wall constructed behind the outgoing blade can still intercept its return")
	if capture:
		var rect := Rect2i(Vector2i(field.screen_point(origin))-Vector2i(23,47),Vector2i(180,81))
		var sheet := Image.create_empty(rect.size.x,rect.size.y*3,false,Image.FORMAT_RGB8)
		for i in frames.size():
			var frame: Image = frames[i]
			frame.resize(480,270,Image.INTERPOLATE_NEAREST)
			frame.convert(sheet.get_format())
			sheet.blit_rect(frame,rect,Vector2i(0,i*rect.size.y))
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/return-disc.png")==OK,"Capture locked lane, airborne disc and return after caster falls")
		root.warp_mouse(mouse)
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_elemental_mines(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.set_normal_cast(true)
	field._process(0)
	var center: Vector2 = field.player+Vector2(12,42)
	var offsets := [Vector2(18,10),Vector2(37,-18),Vector2(75,5),Vector2(-38,15)]
	var prototype: Dictionary = field.enemies[0]
	var mouse := root.get_mouse_position()
	var frames := []
	field.props.clear()
	for id in [22,31]:
		field.enemies.clear()
		field.arcs.clear()
		field.hit_labels.clear()
		field.particles.clear()
		for i in offsets.size():
			var unit := prototype.duplicate(true)
			unit.merge({"id":i,"p":center+offsets[i],"hp":100.0,"max_hp":100.0},true)
			field.enemies.append(unit)
		field.slots[0] = field.seal(id)
		field.refresh_traits()
		field.casts[0] = 0
		field.energy = field.max_energy()
		var power: float = field.attack_power()
		var element: String = field.BLUEPRINTS[id].tag
		var order: Array = field.mine_targets(center,element).map(func(unit): return unit.id)
		check(order==([0,1,3] if id==22 else [0,1,2]),"Same formation previews area victims versus a unique relay path")
		if capture:
			root.warp_mouse(field.screen_point(center))
			field.handle_key(KEY_Q,false,false,field.screen_point(center))
			await process_frame
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			frames.append(root.get_texture().get_image())
			field.armed_item = {}
		check(field.cast(0,center),"Plant a live elemental trap")
		field.enemies[0].p = center+Vector2(120,0)
		field.tick_effects(0.5)
		check(field.mine_targets(center,element).is_empty() and field.floods.size()==1 and field.floods[0].deployable=="mine" and field.arcs.is_empty() and field.enemies[1].hp==100,"Outer targets alone cannot trip a trap or latch an old preview")
		field.attributes[2] += 20
		field.enemies[0].p = center+Vector2(field.Details.MINE_TRIGGER,0)
		field.tick_effects(0)
		var after := []
		for i in field.enemies.size():
			var base: float = (38 if i in [0,1,3] else 0) if id==22 else ([22,16,10,0][i] as float)
			var hp: float = field.enemies[i].hp
			check(is_equal_approx(hp,100-base*power),"Actual victims include trigger boundary and use strength at placement")
			after.append(hp)
		check((field.floods.size()==1 and field.floods[0].get("scorch",false) and field.arcs.is_empty()) if id==22 else (field.floods.is_empty() and field.arcs.size()==1 and field.arcs[0].points[0]==center and not field.arcs[0].hand),"Actual release creates the correct elemental aftermath at the trap")
		field.tick_effects(0.14)
		if capture:
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			frames.append(root.get_texture().get_image())
		field.tick_effects(0.6)
		check(field.floods.is_empty() and field.arcs.is_empty() and field.enemies.map(func(unit): return unit.hp)==after,"Afterimage cannot trip, chain or hurt twice")
	if capture:
		var rect := Rect2i(Vector2i(field.screen_point(center))-Vector2i(60,63),Vector2i(154,105))
		var sheet := Image.create_empty(rect.size.x*2,rect.size.y*2,false,Image.FORMAT_RGB8)
		for i in frames.size():
			var frame: Image = frames[i]
			frame.resize(480,270,Image.INTERPOLATE_NEAREST)
			frame.convert(sheet.get_format())
			sheet.blit_rect(frame,rect,Vector2i((i%2)*rect.size.x,floori(i/2.0)*rect.size.y))
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/trap-elements.png")==OK,"Capture fire and thunder over the same arrangement before and after release")
		root.warp_mouse(mouse)
	field.slots[0].rank = 2
	field.casts[0] = 0
	field.energy = field.max_energy()
	var before_coil:Array=field.enemies.map(func(e):return e.hp)
	var coil_power:float=field.attack_power()*field.affinity_damage(field.Catalog.describe(field.slots[0]))
	field.cast(0,center)
	field.tick_effects(0)
	check(field.arcs.size()==1 and is_equal_approx(field.enemies[0].hp,before_coil[0]-36*coil_power) and field.enemies[1].hp==before_coil[1],"Rank-two trap strikes the nearest foot once; no inherited chain or second payload")
	field.tick_effects(1)
	field.enemies.clear()
	field.casts[0] = 0
	field.cast(0,center)
	field.tick_effects(field.Details.MINE_LIFE)
	check(field.floods.is_empty() and field.arcs.is_empty(),"Untriggered trap expires without base or fused release")
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_chain_release(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.set_normal_cast(true)
	field._process(0)
	var start: Vector2 = field.player
	var prototype: Dictionary = field.enemies[0]
	field.props.clear()
	field.enemies.clear()
	field.slots[0] = field.seal(9)
	field.refresh_traits()
	var strength: float = field.attack_power()
	var points := PackedVector2Array([start])
	for delta in [Vector2(44,19),Vector2(90,-8),Vector2(137,19)]:
		var e := prototype.duplicate(true)
		e.merge({"id":points.size(),"hp":100.0,"max_hp":100.0,"p":start+delta,"home":start+delta},true)
		field.enemies.append(e)
		points.append(e.p)
	var mana: float = field.energy
	check(not field.cast(0,start-Vector2(90,0)) and field.arcs.is_empty() and field.energy==mana and field.casts[0]==0,"A missed lightning cast creates no phantom arc, cost or lockout")
	var focus := points[1]+Vector2(0,-28)
	check(field.chain_targets(focus)==field.enemies and field.cast(0,focus),"Preview and release choose identical nearest neighbors")
	check(field.arcs[0].points==points and field.gesture_kind=="conduct" and field.gesture_dir.distance_to((field.project(points[1])-field.project(start)).normalized())<0.001,"Direct release points the hand at the first real contact rather than at the cursor")
	for i in 3:
		check(is_equal_approx(field.enemies[i].hp,100.0-strength*field.Details.CHAIN_BASE[i]),"All three distinct hits settle immediately before their afterimages")
	if capture:
		var mouse := root.get_mouse_position()
		root.warp_mouse(Vector2(12,14))
		var arc: Dictionary = field.arcs.pop_back()
		var frames := []
		for age in [-1.0,0.012,0.082,0.148]:
			if age>=0:
				if field.arcs.is_empty():
					field.arcs.append(arc)
				arc.ttl = arc.span-age
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			image.resize(480,270,Image.INTERPOLATE_NEAREST)
			frames.append(image)
		var rect := Rect2i(Vector2i(field.screen_point(start))-Vector2i(18,43),Vector2i(174,68))
		var sheet := Image.create_empty(rect.size.x*3,rect.size.y,false,frames[0].get_format())
		for i in 3:
			sheet.blit_rect(frames[i+1],rect,Vector2i(i*rect.size.x,0))
			for j in 3:
				var midpoint: Vector2 = field.screen_point(points[j].lerp(points[j+1],0.5))
				var sample := Rect2i(Vector2i(midpoint)-Vector2i(5,22),Vector2i(10,20))
				var lit: bool = frames[i+1].get_region(sample).get_data()!=frames[0].get_region(sample).get_data()
				check(lit==(j<=i),"Rendered strike reveals each successive hop in order")
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/chain-release.png")==OK,"Capture lightning stroke in three successive phases")
		root.warp_mouse(mouse)
	field.tick_effects(0.5)
	check(field.arcs.is_empty(),"Chain fades without dealing damage again")
	var at := points[2]+Vector2(7,0)
	field.emit_payload("chain",at,Color.WHITE)
	check(field.arcs.size()==1 and field.arcs[0].points[0]==at and field.arcs[0].points[1]==points[2] and not field.arcs[0].hand,"A remote node originates at the node and does not borrow the player's hand")
	field.enemies[1].p += Vector2(40,0)
	check(field.arcs[0].points[1]==points[2],"Afterimage records the contact position instead of tracking a moving enemy")
	check_wire_route(field,prototype)
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_aim(field: Node) -> void:
	var before: float = field.energy
	field.handle_key(KEY_W, false, true)
	check(field.selected == 1 and field.walls.is_empty() and field.energy == before and field.casts[1] == 0, "Preview selects W without casting")
	field.handle_key(KEY_R, false, true)
	check(field.selected == 1, "Preview ignores empty sealed slot")
	field.handle_key(KEY_Q, false, true)
	var origin: Vector2 = field.player
	var old_units: Array[Dictionary] = field.enemies.duplicate()
	field.enemies.clear()
	for i in 3:
		field.enemies.append({"id":i, "hp":20.0, "p":origin + Vector2(25 + 20*i,0)})
	var target: Vector2 = origin + Vector2(25,0)
	check(field.chain_targets(target) == field.enemies and field.enemies[0].hp == 20, "Chain preview predicts three unique hops without damage")
	check(field.preview_ray(origin, Vector2.RIGHT, 85, 1).is_equal_approx(origin + Vector2(12,0)), "Projectile indicator stops at first target")
	check(field.preview_ray(origin, Vector2.RIGHT, 85, 2).is_equal_approx(origin + Vector2(32,0)), "Pierce indicator reaches a second target")
	check(not field.blink_clear(target), "Target occupying a destination blocks teleport")
	for e in field.enemies:
		e.attack = 0.0
	field.emit_payload("delay", target, Color.WHITE)
	check(is_equal_approx(field.enemies[0].attack, 1.4), "Time needle delays the target's attack clock")
	field.emit_payload("rewind", target, Color.WHITE, 5)
	field.enemies[0].p += Vector2(0,20)
	field.tick_effects(1.25)
	check(field.enemies[0].p == target, "Position rewind returns a living target to its recorded tile")
	field.enemies.assign(old_units)

func check_shot_contacts(field: Node, capture: bool) -> void:
	var old_units: Array = field.enemies.duplicate()
	var old_props: Array = field.props.duplicate()
	var old_slot: Dictionary = field.slots[0]
	var mana: float = field.energy
	var old_cd: float = field.casts[0]
	var start: Vector2 = field.player+Vector2(12,0)
	var aim := start+Vector2(100,0)
	var targets := []
	for i in 3:
		var unit: Dictionary = old_units[0].duplicate(true)
		unit.merge({"p":start+Vector2(50+30*i,0),"hp":100.0,"max_hp":100.0,"id":780+i},true)
		targets.append(unit)
	field.enemies.assign([targets[2],targets[1],targets[0]])
	field.props.clear()
	var head: Vector2 = field.screen_point(targets[0].p)-Vector2(0,22)
	var empty := head-Vector2(16,7)
	var wall_seal: Dictionary = field.seal(1)
	check(field.hud.foe_at(head)==targets[0] and field.cast_pointer(head,field.slots[0])==targets[0].p,"Hovering a foe's upper sprite aims straight shots at its feet in world space")
	check(field.cast_pointer(head,wall_seal).is_equal_approx(field.unproject(head+field.camera.round())) and field.cast_pointer(empty,field.slots[0]).is_equal_approx(field.unproject(empty+field.camera.round())),"Placement and aiming into empty terrain preserve the exact raw cursor point")
	field.casts[0] = 0.06
	field.handle_key(KEY_Q,false,false,head)
	var remembered: Vector2 = targets[0].p
	targets[0].p += Vector2(0,40)
	check(field.queued_cast.get("target",Vector2.INF)==remembered,"A buffered direct shot remembers a position, never a moving enemy reference")
	field.queued_cast.clear()
	targets[0].p = remembered
	var reset_shot := func(id: int):
		field.slots[0] = field.seal(id)
		field.energy = field.max_energy()
		field.casts[0] = 0.0
		field.shots.clear()
		field.shot_marks.clear()
		field.hit_labels.clear()
		field.particles.clear()
		for unit in targets:
			unit.hp = 100.0
			unit.flash = 0.0
		check(field.cast(0,aim),"Fire a live seal to validate projectile contacts")
	var sheet := Image.create(166,126,false,Image.FORMAT_RGB8) if capture else null
	for id in [0,6]:
		reset_shot.call(id)
		var expected: Dictionary = field.trace_ray(start,Vector2.RIGHT,130,2 if id==6 else 1)
		var shot: Dictionary = field.shots[0]
		field.tick_effects(0.33)
		check(shot.p.distance_to(expected.end)<0.001 and field.shots.is_empty(),"Actual endpoint matches the preview for seal %d"%id)
		check(targets[0].hp<100 and (targets[1].hp<100)==(id==6) and targets[2].hp==100,"Weapon hits nearest contacts despite reversed storage order")
		check(field.shot_marks.size()==expected.hits.size(),"Each hit creates exactly one material-specific impact")
		if capture:
			field.tick_effects(0.055)
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.resize(480,270,Image.INTERPOLATE_NEAREST)
			im.convert(sheet.get_format())
			var area := Rect2i(Vector2i(field.screen_point(field.player))-Vector2i(16,53),Vector2i(166,62))
			sheet.blit_rect(im,area,Vector2i(0,63 if id==6 else 0))
	if capture:
		sheet.resize(664,504,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/projectile-contacts.png")==OK,"Capture fire impact and ordered metal cuts")
	var coarse := [targets[0].hp,targets[1].hp,targets[2].hp]
	reset_shot.call(6)
	for n in 12:
		field.tick_effects(0.33/12)
	check(coarse==[targets[0].hp,targets[1].hp,targets[2].hp],"Twelve short frames preserve order, penetration and one hit per enemy")
	targets[0].p = start+Vector2(8,12.99)
	reset_shot.call(0)
	field.tick_effects(0.05)
	check(targets[0].hp<100 and field.shots.is_empty(),"Narrow grazing chord between former samples is a real hit")
	targets[0].p = start+Vector2(21,0)
	reset_shot.call(0)
	var expiring: Dictionary = field.shots[0]
	expiring.age = 0.012
	field.tick_effects(0.05)
	check(targets[0].hp==100 and expiring.p.distance_to(start+Vector2(4.08,0))<0.001 and field.shot_marks.is_empty(),"Final partial frame cannot exceed range or show a false impact")
	var tile := {"box":Rect2(start+Vector2(8,-6),Vector2(12,12)),"ttl":10.0,"hp":100.0,"max_hp":100.0,"color":Color.WHITE}
	field.walls.append(tile)
	reset_shot.call(6)
	field.tick_effects(0.15)
	check(targets[0].hp==100 and targets[1].hp==100 and tile.hp<100 and field.shots.is_empty(),"Wall wins an exact hitbox tie and blocks a penetrating blade")
	reset_shot.call(0)
	tile.hp = 1
	field.shots.append(field.shots[0].duplicate(true))
	field.tick_effects(0.15)
	check(not field.walls.has(tile) and targets[0].hp<100,"Once the first projectile breaks a tile the next cannot be absorbed by zero HP")
	targets[0].p = field.player+Vector2(6,12.9)
	for id in [0,6]:
		reset_shot.call(id)
		check(targets[0].hp<100 and field.shot_marks.size()==1,"A grazing contact before the muzzle is resolved at release")
		var near_hp: float = targets[0].hp
		field.tick_effects(0.33)
		check(targets[0].hp==near_hp and (targets[1].hp<100)==(id==6) and targets[2].hp==100,"Launch and flight share the same piercing budget and hit history")
	targets[0].p = start+Vector2(35,0)
	var corner := {"box":Rect2(field.player+Vector2(8,-2),Vector2(3,4)),"hp":100.0,"ttl":10.0,"max_hp":100.0,"color":Color.WHITE}
	field.walls.append(corner)
	reset_shot.call(0)
	check(field.shots.is_empty() and corner.hp<100 and targets[0].hp==100 and field.shot_marks.size()==1 and field.shot_marks[0].p==field.player+Vector2(8,0),"Cover in the launch segment takes the impact at its near edge")
	field.walls.erase(corner)
	var clipped := Vector2.RIGHT.rotated(-field.FAN_ANGLE)
	var splinter := {"p":field.player+clipped*9,"r":0.7}
	field.props.append(splinter)
	reset_shot.call(3)
	check(field.shots.size()==2 and field.shots.all(func(s): return s.dir.y>=0 and s.p.is_equal_approx(field.player+s.dir*field.MUZZLE_REACH)),"Only the obstructed fan ray is lost; open rays keep their original muzzle and flight range")
	field.props.erase(splinter)
	field.slots[0] = old_slot
	field.casts[0] = old_cd
	field.energy = mana
	field.enemies.assign(old_units)
	field.props.assign(old_props)
	field.shot_marks.clear()
	field.shots.clear()
	field.hit_labels.clear()
	field.particles.clear()

func check_lance_and_cast_buffer(field: Node) -> void:
	var origin: Vector2 = field.player
	var lancer := {"p":origin+Vector2(-48,0),"attack":0.0}
	check(field.tick_lancer(lancer,0.1,true,false) and lancer.p == origin+Vector2(-48,0),"Lancer telegraphs without moving")
	var aimed: Vector2 = lancer.lance.dir
	field.player += Vector2(0,30)
	field.tick_lancer(lancer,0.6,true,false)
	check(lancer.lance.dir == aimed,"Lancer cannot retarget its locked line")
	check(not field.tick_lancer(lancer,0.05,true,true) and not lancer.has("lance"),"Interrupt cancels thrust")
	field.player = origin
	var mana: float = field.energy
	field.casts[0] = 0.09
	field.request_cast(0,origin+Vector2(60,0))
	check(not field.queued_cast.is_empty() and field.energy == mana,"Near-ready cast queues without spending")
	field.simulate(0.10)
	check(field.queued_cast.is_empty() and field.casts[0] > 0 and field.gesture > 0,"Queued cast resolves exactly once with a pose")
	field.casts[0] = 0
	field.energy = mana
	field.shots.clear()
	field.remaining = field.ROUND

func check_melee_feedback(field: Node) -> void:
	var p: Vector2 = field.player
	var hp: float = field.health
	var foe := {"id":9001,"p":p-Vector2(18,0),"face":1,"kind":4,"hp":20.0,"flash":0.0}
	field.start_swing(foe)
	field.tick_swing(foe,0.4)
	check(is_equal_approx(field.health,hp),"Shield bash windup cannot damage early")
	field.player = foe.p-Vector2(10,0)
	field.tick_swing(foe,0.25)
	check(field.health == hp,"Sidestepping behind the locked sector avoids the bash")
	field.player = p
	field.start_swing(foe)
	field.tick_swing(foe,0.65)
	check(field.health < hp and field.player.x > p.x+20,"Bash knocks away from attacker, not inward")
	var after: float = field.health
	field.tick_swing(foe,0.16)
	check(field.health == after and not foe.has("swing"),"One attack produces only one impact")
	field.player = p
	field.health = hp
	field.hurt = 0.0
	field.hit_labels.clear()
	field.damage_enemy(foe,5)
	field.damage_enemy(foe,30)
	check(field.hit_labels.size() == 1 and is_equal_approx(field.hit_labels[0].amount,20.0),"Rapid damage coalesces without reporting overkill")
	field.tick_effects(0.70)
	check(field.hit_labels.is_empty(),"Combat text expires even if the unit dies")

func check_siphon_pulses(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.props.clear()
	field.set_normal_cast(true)
	field._process(0)
	var foe: Dictionary = field.enemies.filter(func(e): return e.kind==6)[0]
	field.enemies.assign([foe])
	var origin: Vector2 = field.player+Vector2(72,18)
	var reset := func():
		foe.merge({"p":origin,"home":origin,"attack":0.0,"hp":18.0,"face":-1},true)
		foe.erase("siphon")
		field.energy = 16
		field.hit_labels.clear()
		field.arcs.clear()
	var step := func(dt: float,rate := 1.0):
		field.tick_siphoner(foe,dt,true,rate)
		field.tick_effects(dt)
	var mouse := root.get_mouse_position()
	var frames := []
	var frame := func():
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		frames.append(root.get_texture().get_image())
	reset.call()
	if capture:
		await hover_preview(field.screen_point(foe.p)-Vector2(0,12))
	step.call(0.79)
	check(field.energy==16 and field.arcs.is_empty() and is_equal_approx(field.hud.foe_windup(foe).seconds,0.01),"No debit or traveling packet before the telegraph completes")
	if capture:
		await frame.call()
	step.call(0.14)
	check(field.energy==9 and foe.hp==21.5 and foe.siphon.remaining==2 and is_equal_approx(field.hud.foe_windup(foe).seconds,0.29) and is_equal_approx(field.arcs[0].ttl,0.17),"First observed pulse and next ETA preserve the frame remainder")
	var pointer: Vector2 = field.screen_point(foe.p)-Vector2(0,12)
	var card: Rect2 = field.hud.target_bounds(foe,field.hud.foe_windup(foe))
	var lines: Array = field.art.combat_label_layout(pointer)
	check(is_same(field.hud.foe_at(pointer),foe) and not lines.is_empty() and lines.all(func(line): return not line.rect.intersects(card)),"Real mana and healing labels avoid the inspected channel card")
	if capture:
		await frame.call()
	step.call(0.85)
	check(field.energy==0 and foe.hp==26 and not foe.has("siphon") and field.arcs.size()==1 and field.arcs[0].amount==2 and is_equal_approx(field.arcs[0].ttl,0.16),"Last two points of mana yield exactly one HP and a small final pulse")
	reset.call()
	step.call(1.78)
	check(field.energy==0 and foe.hp==26 and field.arcs.size()==1 and is_equal_approx(field.arcs[0].ttl,0.16),"One long tick and split ticks agree on damage, healing and final packet age")
	reset.call()
	foe.hp = foe.max_hp
	step.call(1.0,0.38)
	check(field.energy==16 and is_equal_approx(foe.siphon.wind,0.42),"Stasis scales channel progress rather than draining at full speed")
	step.call(1.2,0.38)
	check(field.energy==9 and not field.hit_labels.any(func(label): return label.key.begins_with("siphon_hp")),"A full-health foe still drains but never claims a nonexistent heal")
	var wall := {"p":origin.lerp(field.player,0.5),"hp":24,"max_hp":24,"ttl":9,"color":Color.GOLD}
	wall.box = Rect2(wall.p-Vector2(6,6),Vector2(12,12))
	field.walls.append(wall)
	step.call(0.5)
	check(field.energy==9 and not foe.has("siphon") and field.arcs.is_empty(),"Wall after one payment prevents every subsequent payment")
	if capture:
		await frame.call()
		var rect := Rect2i(137,33,247,131)
		var sheet := Image.create_empty(rect.size.x*3,rect.size.y,false,Image.FORMAT_RGB8)
		for i in frames.size():
			var shot: Image = frames[i]
			shot.resize(480,270,Image.INTERPOLATE_NEAREST)
			shot.convert(sheet.get_format())
			sheet.blit_rect(shot,rect,Vector2i(i*rect.size.x,0))
		sheet.resize(sheet.get_width()*2,sheet.get_height()*2,Image.INTERPOLATE_NEAREST)
		check(sheet.save_png("res://build/siphon-pulses.png")==OK,"Capture windup, real transfer and interruption")
		root.warp_mouse(mouse)
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_siphoner(field: Node) -> void:
	var p: Vector2 = field.player
	var mana: float = field.energy
	var foe := {"p":p+Vector2(48,0),"attack":0.0,"hp":20.0,"max_hp":36.0}
	check(field.tick_siphoner(foe,0.30,true) and field.energy == mana,"No drain in telegraph window")
	field.player += Vector2(-110,0)
	check(not field.tick_siphoner(foe,0.6,true) and not foe.has("siphon"),"Distance snaps the tether before its first tick")
	field.player = p
	foe.attack = 0
	field.tick_siphoner(foe,0.79,true)
	field.walls.append({"box":Rect2(p+Vector2(15,-7),Vector2(12,14))})
	check(not field.tick_siphoner(foe,0.2,true) and field.energy == mana,"Constructing a wall severs a charged tether")
	field.walls.pop_back()
	foe.attack = 0
	field.energy = 4.0
	field.tick_siphoner(foe,1,true)
	field.tick_siphoner(foe,0.1,true)
	check(field.energy == 0 and foe.hp == 22 and not foe.has("siphon"),"Drain conserves actual mana, stops at zero and never hits health")
	field.energy = mana
	field.hit_labels.clear()
	field.arcs.clear()

func check_support_camp(field: Node, preview: bool) -> void:
	var old: Array = field.enemies.duplicate()
	check(old.any(func(e): return e.kind==7),"Sowers actually spawn in staffed camps")
	var origin: Vector2 = field.player
	var medic: Dictionary = old[0].duplicate(true)
	var sower: Dictionary = old[1].duplicate(true)
	var guard: Dictionary = old[2].duplicate(true)
	medic.merge({"kind":3,"p":origin+Vector2(-68,8),"id":101,"hp":32.0,"max_hp":38.0,"attack":0.0},true)
	sower.merge({"kind":7,"p":origin+Vector2(49,-23),"id":102,"hp":43.0,"max_hp":43.0,"attack":0.0},true)
	guard.merge({"kind":4,"p":origin+Vector2(-30,-15),"id":103,"hp":18.0,"max_hp":76.0,"attack":1.0},true)
	for e in [medic,sower,guard]:
		e.home = e.p
	field.enemies.assign([medic,sower,guard])
	field.tick_enemies(0.14)
	check(medic.has("mend") and medic.mend.id==guard.id and guard.hp==18.0,"Medic telegraphs the most injured reachable ally before applying healing")
	check(field.incoming_mend(guard,field.pending_mends())==9 and field.incoming_mend(sower,field.pending_mends())==0,"Only the locked patient previews a dose")
	guard.hp = 74.5
	check(field.incoming_mend(guard,field.pending_mends())==1.5,"A dose can never advertise more than the missing health")
	guard.hp = 18.0
	check(sower.has("sow") and sower.sow.target==origin and not field.in_briars(),"Sower locks a point; warning alone never slows the player")
	if preview:
		field._process(0.0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/support-camp.png")==OK,"Capture concurrent medical and ground-control telegraphs")
	field.tick_medic(medic,field.MEND_WIND)
	check(not medic.has("mend") and guard.hp==27.0,"Medicine resolves once after its windup")
	medic.attack = 0.0
	field.tick_medic(medic,0.1)
	var wall := {"box":Rect2((Vector2(medic.p)+Vector2(guard.p))*0.5-Vector2(5,12),Vector2(10,24))}
	field.walls.append(wall)
	check(field.pending_mends().is_empty(),"Cover immediately removes the phantom recovery before the medic ticks")
	check(not field.tick_medic(medic,1) and not medic.has("mend") and guard.hp==27.0,"Building cover breaks the locked heal without switching recipients")
	field.walls.erase(wall)
	field.player = origin+Vector2(0,50)
	var normal: float = field.movement_speed()
	field.tick_sower(sower,1.0,true)
	check(not sower.has("sow") and not field.in_briars() and field.movement_speed()==normal,"Sidestepping the locked center avoids the patch")
	field.player = origin
	check(field.in_briars() and is_equal_approx(field.movement_speed(),normal*0.55),"Only active ground coverage reduces speed")
	if preview:
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/briar-ground.png")==OK,"Capture active brambles and the movement status")
	field.fly_left = 1.0
	check(not field.in_briars() and field.movement_speed()>normal,"Flight bypasses the thorns")
	field.fly_left = 0
	field.tick_effects(2.81)
	check(not field.in_briars() and field.movement_speed()==normal,"Expired thorns restore movement immediately")
	sower.attack = 0
	medic.attack = 0
	field.tick_enemies(0.05)
	check(sower.has("sow") and medic.has("mend"),"Both channels are active before interruption")
	var silence := {"p":origin,"r":110.0,"slow":1.0,"hold_attack":true}
	field.floods.append(silence)
	field.tick_enemies(0.1)
	check(not sower.has("sow") and not medic.has("mend") and not field.in_briars(),"Control cancels both support casts without spawning a field")
	field.floods.erase(silence)
	field.hit_labels.clear()
	field.enemies.assign(old)

func check_lord_ring(field: Node, preview: bool) -> void:
	var old: Array = field.enemies.duplicate()
	var initial: Vector2 = field.player
	var center := initial+Vector2(58,0)
	var hp: float = field.health
	var hurt: float = field.hurt
	var heal_wait: float = field.heal_wait
	var boss: Dictionary = old.back().duplicate(true)
	var sequence := Image.create_empty(240,220,false,Image.FORMAT_RGB8) if preview else null
	boss.merge({"p":center,"home":center,"hp":130.0,"slam_cd":0.0,"attack":0.0},true)
	field.enemies.assign([boss])
	field.player = center-Vector2(84,0)
	check(not field.tick_lord(boss,0,false),"Unengaged lord cannot start a ranged strike through concealment")
	field.tick_enemies(0.02)
	check(boss.charge==field.LORD_RING.wind and boss.ring,"At half health the lord visibly winds up a midrange fault ring")
	boss.hp += 9
	var glow: float = boss.phase_glow
	field.tick_lord(boss,0,true)
	check(boss.awakened and boss.phase_glow==glow and boss.hp>boss.max_hp/2,"Healing past half health cannot reverse or replay the phase transition")
	var tempo := {"p":center,"r":20.0,"stasis":true,"slow":1.0}
	field.floods.append(tempo)
	field.tick_enemies(0.5)
	check(is_equal_approx(boss.charge,field.LORD_RING.wind-0.19),"Attack slowdown also slows the visible boss windup")
	var frozen := {"p":center,"r":20.0,"freeze":true,"slow":1.0}
	field.floods.append(frozen)
	var clock_before: Dictionary = field.hud.foe_windup(boss)
	field.tick_enemies(0.3)
	var clock_after: Dictionary = field.hud.foe_windup(boss)
	check(clock_before.progress==clock_after.progress and is_inf(clock_after.seconds) and not boss.has("interrupt_until"),"Frozen lord keeps its windup without a false countdown or interrupt")
	field.floods.erase(frozen)
	field.floods.erase(tempo)
	field.tick_enemies(0)
	if preview:
		field._process(0.0)
		await RenderingServer.frame_post_draw
		var marked := root.get_texture().get_image()
		check(marked.save_png("res://build/lord-ring.png")==OK,"Render the hollow danger band, boss pose and charge readout")
		var hold: float = boss.charge
		boss.charge = 0
		field.art.queue_redraw()
		await RenderingServer.frame_post_draw
		var clean := root.get_texture().get_image()
		for im in [clean,marked]:
			im.resize(480,270,Image.INTERPOLATE_NEAREST)
		for offset in [Vector2(0,26),Vector2(0,67),Vector2(53,25),Vector2(0,107)]:
			var sample := Vector2i(field.screen_point(center+offset))
			var colored := clean.get_pixelv(sample)!=marked.get_pixelv(sample)
			check(colored==(offset.length()>=field.LORD_RING.inner and offset.length()<=field.LORD_RING.outer),"Rendered ring fill agrees with damage at offset %s"%offset)
		boss.charge = hold
		field.art.queue_redraw()
	var interrupt := {"p":center,"r":20.0,"hold_attack":true,"slow":1.0}
	field.floods.append(interrupt)
	field.tick_enemies(0.01)
	field.floods.erase(interrupt)
	check(boss.charge==0 and boss.get("recovery",0.0)==0 and field.health==hp and boss.get("interrupt_until",0.0)>field.clock,"Interrupt cancels the pending strike before impact and confirms the cancellation")
	for distance in [0,37,38,60,67.9,68,98,99]:
		boss.merge({"ring":true,"charge":0.01,"strike_center":center,"p":center+Vector2(24,0),"recovery":0.0},true)
		var old_camera: Vector2 = field.camera
		field.health = hp
		field.hurt = 0
		field.player = center+Vector2(distance,0)
		if distance==60 and preview:
			boss.p = center
			field.camera = field.project(center)-Vector2(240,159)
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			var before := root.get_texture().get_image()
			before.resize(480,270,Image.INTERPOLATE_NEAREST)
			before.convert(sequence.get_format())
			sequence.blit_rect(before,Rect2i(120,92,240,110),Vector2i.ZERO)
		var step: int = field.lord_escape(boss,field.player)
		if step!=0:
			var safe: Vector2 = field.player+Vector2(step,0)
			check(field.lord_escape(boss,safe)==0 and field.lord_escape(boss,safe-Vector2(signi(step),0))!=0,"Suggested whole-unit displacement just clears the inclusive hitbox")
			check((step<0)==(distance<68),"Ring points to the nearest rim even when the caster was displaced")
		field.tick_lord(boss,0.02,true)
		var dangerous: bool = distance >= field.LORD_RING.inner and distance <= field.LORD_RING.outer
		check((field.health<hp)==dangerous and boss.recovery>0,"Locked ring, inclusive edges and displaced caster: %d"%distance)
		var after: float = field.health
		field.hurt = 0
		field.tick_lord(boss,0.12,true)
		check(field.health==after,"Afterglow never causes a second hit")
		if preview and distance==60:
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			frame.resize(480,270,Image.INTERPOLATE_NEAREST)
			frame.convert(sequence.get_format())
			var crop := Rect2i(Vector2i(field.screen_point(center))-Vector2i(120,67),Vector2i(240,110))
			sequence.blit_rect(frame,crop,Vector2i(0,110))
			sequence.resize(720,660,Image.INTERPOLATE_NEAREST)
			check(sequence.save_png("res://build/lord-aftershock.png")==OK,"Capture the live danger band and spent fracture footprint")
			field.camera = old_camera
	boss.merge({"p":center,"charge":0.0,"slam_cd":0.0,"recovery":0.0,"ring":true},true)
	field.player = center+Vector2(25,0)
	field.tick_lord(boss,0.02,true)
	check(not boss.ring and boss.charge==field.LORD_SLAM.wind,"A player hugging the wounded lord still has to respond to a close slam")
	check(field.lord_escape(boss,center)==58 and field.lord_escape(boss,center+Vector2(57,0))==1 and field.lord_escape(boss,center+Vector2(57.1,0))==0,"Solid slam has no inner escape, even exactly at its center")
	field.player = initial
	field.health = hp
	field.hurt = hurt
	field.heal_wait = heal_wait
	field.particles.clear()
	field.hit_labels.clear()
	field.enemies.assign(old)

func check_zone_art(field: Node, capture: bool) -> void:
	var old_slot: Dictionary = field.slots[0]
	var old_cd: float = field.casts[0]
	var old_energy: float = field.energy
	var old_selected: int = field.selected
	var old_zones: Array = field.floods.duplicate()
	var spot: Vector2 = field.player+Vector2(86,0)
	var ids := [7,14,-1,38,22,31,24,33,26,27,30,11]
	var sheet := Image.create(4*82,3*62,false,Image.FORMAT_RGB8) if capture else null
	var images := {}
	field.selected = 1
	if capture:
		field._process(0.0)
	for i in ids.size():
		field.floods.clear()
		if ids[i]<0:
			field.emit_payload("freeze",spot,Color.WHITE,36.0)
		else:
			field.slots[0] = field.seal(ids[i])
			field.energy = field.max_energy()
			field.casts[0] = 0
			check(field.cast(0,spot),"Zone comparison uses a legal cast for %d"%ids[i])
		check(field.floods.size()==1,"Each selected cast produced its expected field")
		if capture:
			var f: Dictionary = field.floods[0]
			f.color = Color("#a8e3c2")
			f.r = 36
			f.p = spot
			field.particles.clear()
			field.art.queue_redraw()
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			frame.convert(sheet.get_format())
			frame.resize(480,270,Image.INTERPOLATE_NEAREST)
			var region := Rect2i(Vector2i(field.screen_point(spot))-Vector2i(41,31),Vector2i(82,62))
			var tile := frame.get_region(region)
			images[tile.get_data().hex_encode().sha256_text()] = true
			sheet.blit_rect(tile,Rect2i(Vector2i.ZERO,tile.get_size()),Vector2i((i%4)*82,floori(i/4.0)*62))
	if capture:
		sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
		check(images.size()==ids.size() and sheet.save_png("res://build/zone-families.png")==OK,"Twelve spell zones have distinct rendered markings even with identical color and radius")
	field.floods.clear()
	var foe: Dictionary = field.enemies.front()
	field.emit_payload("root",foe.p,Color.WHITE,36)
	field.tick_enemies(0.0)
	check(foe.field_status=="缠根","Root cue follows the actual affected unit")
	field.emit_payload("freeze",foe.p,Color.WHITE,36)
	field.tick_enemies(0.0)
	check(foe.field_status=="冻结","Freeze takes precedence over a coexisting root for feedback")
	field.floods.clear()
	field.tick_enemies(0.0)
	check(foe.field_status=="","Expired fields leave no stale status on the unit")
	field.floods.assign(old_zones)
	field.slots[0] = old_slot
	field.casts[0] = old_cd
	field.energy = old_energy
	field.selected = old_selected
	field.gesture = 0
	field.particles.clear()

func capture_contact(field: Node) -> void:
	field._process(0.0)
	check(field.art.visible and not field.logistics.visible,"Preview is rendering the battlefield")
	var old: Array = field.enemies.duplicate()
	var shield: Dictionary = old[0].duplicate(true)
	shield.kind = 4
	shield.p = field.player+Vector2(-24,5)
	field.start_swing(shield)
	field.tick_swing(shield,0.35)
	var caster: Dictionary = old[1].duplicate(true)
	caster.kind = 6
	caster.p = field.player+Vector2(77,-22)
	caster.siphon = {"wind":0.0,"tick":0.24,"remaining":2}
	field.enemies.assign([shield,caster])
	check(field.hud.foe_at(field.screen_point(caster.p)-Vector2(0,15)).id == caster.id,"Hover resolves the rendered enemy body")
	field.hit_label("mana",field.player+Vector2(8,5),7,Color("#9fe7ff"),"法力 -")
	field.art.queue_redraw()
	field.hud.queue_redraw()
	await RenderingServer.frame_post_draw
	check(root.get_texture().get_image().save_png("res://build/contact.png")==OK,"Capture the telegraph and mana tether together")
	field.hit_labels.clear()
	field.enemies.assign(old)

func capture_cast_poses(field: Node) -> void:
	var sheet := Image.create(3*68,2*60,false,Image.FORMAT_RGB8)
	var seen := {}
	var pos: Vector2i = Vector2i(field.screen_point(field.player))
	for i in 6:
		field.cast_gesture(["fire","wall","heal","water","flight","blink"][i],Vector2.RIGHT,Color("#94e6d2"),field.player-Vector2(21,0))
		field.gesture = field.gesture_span*0.65
		field.art.queue_redraw()
		await RenderingServer.frame_post_draw
		var frame := root.get_texture().get_image()
		frame.convert(sheet.get_format())
		frame.resize(480,270,Image.INTERPOLATE_NEAREST)
		var region := Rect2i(pos-Vector2i(34,46),Vector2i(68,60))
		seen[frame.get_region(region).get_data().hex_encode().sha256_text()] = true
		var dest := Vector2i((i%3)*68,floori(i/3.0)*60)
		sheet.blit_rect(frame,region,dest)
		check(sheet.get_region(Rect2i(dest,region.size)).get_data() == frame.get_region(region).get_data(),"Pose contact sheet preserves the rendered pixels")
	sheet.resize(sheet.get_width()*3,sheet.get_height()*3,Image.INTERPOLATE_NEAREST)
	check(seen.size() == 6 and sheet.save_png("res://build/cast-poses.png")==OK,"Six rendered silhouettes are distinguishable even with identical casting colors")
	field.gesture = 0

func check_ready_book(field: Node, path: String, capture: bool) -> void:
	var store := Save.new(path,field.BLUEPRINTS.size())
	var ui = field.logistics
	field.profile = store
	field.state = "logistics"
	ui.report_open = false
	ui.set_mode(2)
	ui.book_kind = 0
	ui.book_element = 0
	var next := store.data.duplicate(true)
	var keys := []
	var mains := []
	for root_id in [3,4,5,6,7,8,9,10,17,18]:
		var key: String = Craft.recipe_keys(root_id,4,1)[0]
		var rule := Craft.recipe(key)
		var item: Dictionary = field.Catalog.node_item(root_id,4,1)
		item.uid = field.seal(item.id).uid
		next.vault.append(item)
		mains.append(item.uid)
		for ing in rule.ingredients:
			var mat: Dictionary = field.seal(ing.id)
			mat.rank = ing.rank
			next.vault.append(mat)
		if root_id!=18:
			keys.append(key)
			next.known.append(key)
	next.known.append(Craft.recipe_keys(17,7)[0])
	check(store.commit(next)==OK,"Known recipes plus an undiscovered viable route and a known unavailable tier")
	check(store.set_slot(0,mains[8])==OK and store.save_preset(2)==OK and store.set_slot(0,"")==OK,"Reserve one physical main in a backup preset")
	var saved: Dictionary = store.data.duplicate(true)
	var rng_before := store.craft_rng.state
	ui.handle_click(ui.BOOK_READY.get_center(),MOUSE_BUTTON_LEFT)
	var all: Array = ui.ready_recipes()
	check(ui.ready_open and all.map(func(row): return row.key)==keys and all.back().linked,"List shows exactly the nine viable known branches with the preset-only material last")
	check(is_same(all,ui.ready_recipes()) and is_same(store.craftable_recipes(),store.craftable_recipes()),"Repeated pointer frames reuse the evaluated recipes")
	ui.handle_click(ui.READY_NEXT.get_center(),MOUSE_BUTTON_LEFT)
	var open_pos := Vector2(155,115+2*21+9)
	ui.handle_click(open_pos,MOUSE_BUTTON_LEFT)
	check(not ui.ready_open and ui.pinned_key==keys[8] and ui.zoom_book,"Opening a list row locates its exact branch without consuming materials")
	ui.handle_click(ui.BOOK_READY.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.ready_page==1,"Returning to the list retains the page of a located recipe")
	ui.handle_click(ui.BOOK_KIND.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.ready_recipes().size()==8 and ui.ready_page==0,"Active filter applies to root even when the branch result has a different type")
	ui.handle_click(ui.BOOK_KIND.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.ready_recipes().size()==1 and ui.ready_recipes()[0].key==keys[8],"Passive root filter identifies a saved layout component")
	ui.handle_click(Vector2(8+35*ui.filters.find("土")+10,72),MOUSE_BUTTON_LEFT)
	check(ui.ready_recipes().is_empty(),"Stacked root element and passive filters never reveal an unknown formula")
	ui.handle_click(Vector2(16,72),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.BOOK_KIND.get_center(),MOUSE_BUTTON_LEFT)
	if capture:
		field._process(0)
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(ui.is_visible_in_tree() and root.get_texture().get_image().save_png("res://build/ready-recipes.png")==OK,"Render actionable recipe index from real inventory")
	ui.handle_key(KEY_PAGEDOWN)
	ui.handle_click(Vector2(424,open_pos.y),MOUSE_BUTTON_LEFT)
	check(not ui.craft_sheet.is_empty() and ui.craft_sheet.key==keys[8] and ui.craft_sheet.linked and ui.craft_sheet.uids[0]==mains[8],"Direct review selects the exact branch main on the current page")
	ui.handle_key(KEY_ENTER)
	check(not ui.craft_sheet.done and store.data==saved and store.craft_rng.state==rng_before,"Opening or confirming without preset consent spends nothing and does not roll")
	ui.handle_key(KEY_ESCAPE)
	check(ui.ready_open and ui.ready_page==1,"Cancelled material review preserves list and page")
	check(store.set_slot(3,mains[8])==OK and ui.ready_recipes().size()==8 and not ui.ready_recipes().any(func(row): return row.key==keys[8]),"A fresh commit invalidates readiness when an ingredient is equipped")
	ui.handle_key(KEY_PAGEUP)
	ui.handle_click(Vector2(430,124),MOUSE_BUTTON_LEFT)
	var inputs: Array = ui.craft_sheet.uids.duplicate()
	var probe := RandomNumberGenerator.new()
	for seed_value in 100:
		probe.seed = seed_value
		if probe.randf()<Craft.success_rate(4):
			store.craft_rng.seed = seed_value
			break
	ui.handle_key(KEY_ENTER)
	check(ui.craft_sheet.done and ui.craft_sheet.success and ui.craft_sheet.key==keys[0] and store.find_item(inputs[0]).rank==5,"Explicitly confirming the index review upgrades just the reviewed main")
	ui.handle_key(KEY_ENTER)
	check(ui.ready_open and not ui.ready_recipes().any(func(row): return row.key==keys[0]) and Save.new(path,field.BLUEPRINTS.size()).data==store.data,"After successful craft the consumed recipe drops off the live index and the result survives restart")
	ui.handle_key(KEY_ESCAPE)
	check(not ui.ready_open and ui.mode==2,"Escape from index returns to the atlas")
	DirAccess.remove_absolute(path)

func check_atlas(field: Node, path: String) -> void:
	var ui = field.logistics
	ui.report_open = false
	ui.set_mode(2)
	ui.handle_click(Vector2(230, 140), MOUSE_BUTTON_WHEEL_UP)
	check(ui.book_page == field.BLUEPRINTS.size() - 4, "Wheel wraps backwards to last tree")
	ui.handle_click(Vector2(230, 140), MOUSE_BUTTON_WHEEL_DOWN)
	check(ui.book_page == 0, "Wheel advances to the next family")
	for id in range(3, field.BLUEPRINTS.size()):
		check(Craft.peers(id).size() == (3 if field.Catalog.ITEMS[id].tag=="木" else 2), "Existing three root choices remain; wood additionally offers its planting root")
		var nodes: Array = ui.book_nodes(id)
		check(is_same(nodes,ui.book_nodes(id)),"Atlas hover reuses the current tree geometry")
		check(nodes.size() == 25 and nodes.filter(func(n): return n.item.rank == 9).size() == 3, "Atlas shows three lanes through ninth turn")
		for node in nodes:
			check(not field.Details.lines(node.item, 10).is_empty(), "All rank tooltips resolve")
			if node.key == "":
				continue
			var rule := Craft.recipe(node.key)
			check(rule.child == node.item, "Displayed node equals the exact resulting lineage")
			for other in Craft.recipe_keys(id,rule.rank,rule.node):
				if node.key != other:
					check(not Craft.matches(Craft.recipe(other),rule.ingredients),"Branch ingredients must be unambiguous")
			check("辅材" not in ui.recipe_caption(node, []) and "未发现" in ui.recipe_caption(node, []), "Unknown edges do not disclose ingredients")
	ui.handle_click(Vector2(8+35*12+15,72),MOUSE_BUTTON_LEFT)
	check(ui.book_ids().size() == 3 and ui.book_ids().all(func(id): return field.BLUEPRINTS[id].tag == "时间"), "Filter atlas to the time families")
	ui.turn_book(-1)
	check(ui.book_page == 2, "Wheel wraps within the filtered set")
	ui.handle_click(Vector2(14,72),MOUSE_BUTTON_LEFT)
	var fork: Dictionary = ui.book_nodes(3).filter(func(n): return n.key == "3:2@0.1").front()
	var key: String = fork.key
	var rule := Craft.recipe(key)
	check(ui.format_materials(rule) in ui.recipe_caption(fork, [key]), "Discovered branch shows every ingredient")
	var store := Save.new(path, field.BLUEPRINTS.size())
	var main: Dictionary = field.seal(rule.id)
	main.rank = rule.rank
	var next := store.data.duplicate(true)
	next.vault.append(main)
	var uids := []
	for ing in rule.ingredients:
		var mat: Dictionary = field.seal(ing.id)
		mat.rank = ing.rank
		next.vault.append(mat)
		uids.append(mat.uid)
	check(store.commit(next) == OK, "Create branch recipe inputs")
	check(store.recipe_loadout(key).is_empty(), "Cannot quick craft an unknown recipe")
	check(store.recipe_supplies(key).is_empty(),"Unknown formulas do not leak a shopping list")
	var learned := store.data.duplicate(true)
	learned.known.append(key)
	check(store.commit(learned) == OK and store.recipe_loadout(key) == [main.uid] + uids, "Quick craft selects exact inputs")
	check(store.set_slot(0, main.uid) == OK and store.recipe_loadout(key).is_empty() and store.set_slot(0, "") == OK, "Quick craft never consumes equipped gear")
	var probe := RandomNumberGenerator.new()
	for s in 100:
		probe.seed = s
		if probe.randf() < Craft.success_rate(main.rank):
			store.craft_rng.seed = s
			break
	var prior = field.profile
	field.profile = store
	ui.handle_click(fork.rect.get_center(), MOUSE_BUTTON_LEFT)
	var supplies: Array = ui.supplies(key)
	check(supplies.size() == 1+uids.size() and supplies.all(func(s): return s.state=="ready"),"Ledger enumerates each committed ingredient")
	var needs := store.data.duplicate(true)
	var missing: int = rule.ingredients.size()-1
	while rule.ingredients[missing].rank != 1:
		missing -= 1
	var wanted: int = rule.ingredients[missing].id
	var tag: String = field.Catalog.ITEMS[wanted].tag
	needs.vault = needs.vault.filter(func(item): return item.uid != uids[missing])
	needs.plan[3] = main.uid
	needs.shards[tag] = Craft.SHARD_COST
	check(store.commit(needs)==OK,"Prepare a protected main ingredient and a missing catalyst")
	supplies = ui.supplies(key)
	check(supplies[0].state == "equipped" and supplies[missing+1].state == "missing","Ledger distinguishes protected gear from missing stock after a commit")
	if "--preview" in OS.get_cmdline_user_args():
		var old_visibility: bool = ui.visible
		ui.show()
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/recipe-supplies.png")==OK,"Capture discovered formula with stock, missing and equipped materials")
		ui.visible = old_visibility
	ui.handle_click(ui.supply_rect(missing+1).get_center(),MOUSE_BUTTON_LEFT)
	check(ui.mode==3 and ui.shard_tag==tag and ui.shard_forms()[ui.forge_index]==wanted and store.data.shards[tag]==Craft.SHARD_COST,"Missing rank-one shortcut targets the correct forge without spending shards")
	ui.handle_click(ui.REFORGE.get_center(),MOUSE_BUTTON_LEFT)
	uids[missing] = store.data.vault.back().uid
	ui.handle_click(ui.BACK_RECIPE.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.mode==2 and ui.pinned_key==key and ui.zoom_book and ui.supplies(key)[missing+1].uid==uids[missing],"Round trip keeps the selected branch and sees the newly forged item")
	ui.handle_click(ui.supply_rect(0).get_center(),MOUSE_BUTTON_LEFT)
	check(ui.mode==0 and ui.selected_uid==main.uid and store.data.plan[3]==main.uid,"Locate actual equipped material without removing it")
	ui.handle_click(ui.slot_at(3).get_center(),MOUSE_BUTTON_RIGHT)
	ui.handle_click(ui.BACK_RECIPE.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.pinned_key==key and store.data.plan[3]=="" and ui.supplies(key)[0].state=="ready","Explicit unequip returns to the same formula ready to craft")
	check(ui.success_percent(2)=="82.5%" and ui.success_percent(1)=="90%","Formula shows the actual probability without rounding up")
	check(store.set_slot(3,main.uid)==OK and store.set_slot(0,uids[0])==OK and store.save_preset(1)==OK and store.set_slot(3,"")==OK and store.set_slot(0,"")==OK,"Reserve the original main and catalyst in a spare layout")
	var stocked := store.data.duplicate(true)
	var main_twin := main.duplicate(true)
	main_twin.uid = field.seal(main.id).uid
	var aux_twin := store.find_item(uids[0]).duplicate(true)
	aux_twin.uid = field.seal(aux_twin.id).uid
	stocked.vault.append_array([main_twin,aux_twin])
	check(store.commit(stocked)==OK,"Add unreferenced twins later in warehouse order")
	var picked := store.recipe_loadout(key)
	check(picked[0]==main_twin.uid and picked.has(aux_twin.uid) and not picked.has(main.uid) and not picked.has(uids[0]),"Auto selection protects referenced main and catalysts when interchangeable originals exist")
	ui.quick_prepare(key)
	check(not ui.craft_sheet.linked,"Free ingredients retain the one-confirmation path")
	ui.close_craft()
	ui.set_mode(1)
	ui.material_slots.assign([main.uid,"","",""])
	for i in uids.size():
		ui.material_slots[i+1] = uids[i]
	ui.combine()
	var before_rng: int = store.craft_rng.state
	ui.handle_key(KEY_ENTER)
	check(ui.craft_sheet.linked and not ui.craft_sheet.done and store.data==stocked and before_rng==store.craft_rng.state,"Manual choice is respected but an unauthorized Enter neither mutates materials nor rolls RNG")
	ui.handle_key(KEY_SPACE)
	check(ui.craft_sheet.consent and store.data==stocked,"Keyboard consent alone is not a craft")
	check(store.set_slot(0,main.uid)==OK and store.save_preset(0)==OK and store.set_slot(0,"")==OK,"Change preset references without changing the reviewed item instances")
	ui.confirm_craft()
	check(ui.craft_sheet.is_empty() and store.craft_rng.state==before_rng,"Changed references invalidate the consent even if item snapshots match")
	var no_twins := store.data.duplicate(true)
	no_twins.vault = no_twins.vault.filter(func(item): return item.uid not in [main_twin.uid,aux_twin.uid])
	check(store.commit(no_twins)==OK,"Only referenced originals remain for this recipe")
	ui.focus_recipe(key)
	ui.handle_click(ui.QUICK.get_center(), MOUSE_BUTTON_LEFT)
	check(ui.craft_sheet.uids == [main.uid] + uids and store.find_item(main.uid).rank == rule.rank, "Preview exact materials without spending")
	ui.handle_click(ui.CRAFT_CONFIRM.get_center(),MOUSE_BUTTON_LEFT)
	check(not ui.craft_sheet.consent and not ui.craft_sheet.done and store.craft_rng.state==before_rng,"Quick craft cannot reuse consent from an earlier manual selection")
	if "--preview" in OS.get_cmdline_user_args():
		var was_visible: bool = ui.visible
		ui.show()
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/craft-preset-review.png")==OK,"Render main and material reference badges and unchecked opt-in")
		ui.visible = was_visible
	ui.handle_click(ui.CRAFT_CONSENT.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.CRAFT_CONFIRM.get_center(), MOUSE_BUTTON_LEFT)
	check(ui.mode == 2 and ui.craft_sheet.done and ui.craft_outcome(1)=="已消耗", "Quick craft stays in the atlas with a per-item receipt")
	ui.handle_key(KEY_ENTER)
	field.profile = prior
	var loaded := Save.new(path, field.BLUEPRINTS.size())
	check(loaded.data.known.has(key) and not loaded.data.known.has("3:2") and loaded.find_item(main.uid).id == rule.result_id and loaded.find_item(main.uid).node == 1, "Fork identity and knowledge persist")
	for route in [0,1,2]:
		var seed_item: Dictionary = field.seal(38)
		var stock := loaded.data.duplicate(true)
		stock.vault.append(seed_item)
		check(loaded.commit(stock) == OK, "Seed a time route")
		var current := seed_item
		for rank in range(1,9):
			var keys := Craft.recipe_keys(38,rank,current.get("node",0))
			var step := Craft.recipe(keys[route if keys.size()==3 else 0])
			var mat_ids := []
			stock = loaded.data.duplicate(true)
			for ingredient in step.ingredients:
				var mat: Dictionary = field.seal(ingredient.id)
				mat.rank = ingredient.rank
				stock.vault.append(mat)
				mat_ids.append(mat.uid)
			check(loaded.commit(stock) == OK, "Stock route ingredients")
			for seed_value in 100:
				probe.seed = seed_value
				if probe.randf() < Craft.success_rate(rank):
					loaded.craft_rng.seed = seed_value
					break
			check(loaded.craft(current.uid, mat_ids).is_empty(), "Actual successful craft along selected time lane")
			current = loaded.find_item(current.uid)
		check(current.rank == 9 and current.root == 38 and current.node == route, "All three lanes survive the complete crafting path")
	DirAccess.remove_absolute(path)
	ui.set_mode(0)

func check_search_roles(field: Node, path: String, capture: bool) -> void:
	var prior = field.profile
	var prior_state: String = field.state
	var store := Save.new(path,field.BLUEPRINTS.size())
	var stock := store.data.duplicate(true)
	for form in [[14,5,0],[14,7,0],[14,8,0],[14,9,1],[14,9,2],[18,1,0],[18,2,0],[35,1,0]]:
		var item: Dictionary = field.Catalog.node_item(form[0],form[1],form[2])
		item.uid=field.seal(item.id).uid
		stock.vault.append(item)
	check(store.commit(stock)==OK,"Stock adjacent time forms and mutually exclusive ninth-turn spells")
	field.profile = store
	field.state = "logistics"
	var ui = field.logistics
	ui.report_open = false
	ui.set_mode(0)
	ui.element_filter = 0
	ui.kind_filter = 0
	ui.sort_by = 1
	ui.descending = true
	ui.search.text = "时间　主动 元素相同"
	check(ui.visible_items()==[stock.vault[1]],"Only the paired same-element loan matches, not adjacent tiers or sibling lanes")
	if capture:
		ui.selected_uid = stock.vault[1].uid
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/search-clock-pair.png")==OK,"Capture current-branch mechanical search and actual selected ability")
	ui.search.text = "时间 主动 冻结"
	check(ui.visible_items().is_empty(),"The clock lender is no longer a freezing spell")
	ui.search.text = "控制 打断"
	check(ui.visible_items()==[stock.vault[4]],"The stop-attack lane remains searchable without classifying a clock advance as an interrupt")
	ui.search.text = "被动 护盾"
	check(ui.visible_items().is_empty(),"Neither ordinary armor nor a directional stance creates a shield")
	ui.search.text = "被动 正面 减伤"
	check(ui.visible_items()==[stock.vault[6]],"Only advanced directional armor matches, not the baseline all-angle reduction")
	ui.search.text = "血 护盾 力量"
	check(ui.visible_items()==[stock.vault[7]],"Role combines with true element membership and actual attribute grants")
	ui.element_filter = ui.filters.find("风")
	ui.kind_filter = 2
	check(ui.visible_items().is_empty(),"Contradictory filters yield a recoverable empty state")
	ui.handle_click(ui.RESET_FILTERS.get_center(),MOUSE_BUTTON_LEFT)
	check(not ui.has_item_filters() and ui.visible_items().size()==stock.vault.size() and ui.sort_by==1 and ui.descending and store.data==stock,"Reset clears all matching constraints, retains order and never mutates stock")
	ui.selected_uid = ""
	ui.sort_by = 0
	field.profile = prior
	field.state = prior_state
	DirAccess.remove_absolute(path)

func check_sorting(field: Node, path: String) -> void:
	var prior = field.profile
	var store := Save.new(path,field.BLUEPRINTS.size())
	var next := store.data.duplicate(true)
	for id in [5,22,5,13,17]:
		var item: Dictionary = field.seal(id)
		item.rank = 2 if id != 13 else 5
		next.vault.append(item)
	check(store.commit(next)==OK,"Create a mixed warehouse sort fixture")
	field.profile = store
	var ui = field.logistics
	ui.set_mode(0)
	ui.sort_by = 0
	ui.descending = true
	ui.search.clear()
	for attribute in 5:
		ui.handle_click(ui.SORT.get_center(),MOUSE_BUTTON_LEFT)
		ui.handle_click(ui.SORT_MENU.position+Vector2(10,(attribute+2)*15+6),MOUSE_BUTTON_LEFT)
		check(ui.sort_by == attribute+2,"Sort menu selects the exact attribute")
		for direction in 2:
			var last_value := 999 if ui.descending else -1
			var last_added := 999
			for item in ui.visible_items():
				var value: int = field.seal_attributes(item).get(attribute,0)
				var added: int = next.vault.find(item)
				check(value <= last_value if ui.descending else value >= last_value,"Sort actual equipped bonus in requested direction")
				check(value != last_value or added < last_added,"Equal bonuses retain newest-first order")
				last_value = value
				last_added = added
			ui.handle_click(ui.ORDER.get_center(),MOUSE_BUTTON_LEFT)
	ui.element_filter = ui.filters.find("雷")
	ui.kind_filter = 1
	ui.search.text = "2转"
	check(ui.visible_items().size()==1 and ui.visible_items()[0].id==22,"Compound filters find a hybrid by its secondary element")
	ui.element_filter = 0
	ui.kind_filter = 0
	ui.search.clear()
	var bulk := store.data.duplicate(true)
	for i in 2000:
		bulk.vault.append({"id":3 + i%36,"uid":"sort_fixture_%d"%i,"rank":1+i%9})
	check(store.commit(bulk)==OK,"Stock a large warehouse")
	var started := Time.get_ticks_usec()
	var ordered: Array = ui.visible_items()
	var first_us := Time.get_ticks_usec()-started
	started = Time.get_ticks_usec()
	for i in 100:
		check(is_same(ordered,ui.visible_items()),"Unchanged inventory reuses sorted results")
	print("Warehouse 2005 items: first sort %d us, 100 cached reads %d us" % [first_us,Time.get_ticks_usec()-started])
	ui.sort_by = 0
	field.profile = prior
	DirAccess.remove_absolute(path)

func check_seal_audio(field: Node) -> void:
	var sounds := {}
	var hashes := {}
	for tag in field.Catalog.ELEMENTS:
		var clip: AudioStreamWAV = field.Sound.voice(tag)
		check(clip.get_length() >= 0.12 and not hashes.has(clip.data.hex_encode().sha256_text()),"Distinct element cue for "+tag)
		hashes[clip.data.hex_encode().sha256_text()] = true
		sounds[tag] = clip
	var pair: AudioStreamWAV = field.Sound.cast_clip(["火","雷"],sounds)
	check(pair.data != sounds["火"].data and pair.data != sounds["雷"].data,"Fusion sound mixes both component voices")
	if DisplayServer.get_name() != "headless":
		for id in field.Catalog.FUSION_CATALYST:
			var name: String = field.Catalog.describe({"id":id,"rank":2}).element_name
			check(field.audio_players.has(name),"Native sound bank includes "+name)

func check_music(field: Node) -> void:
	var music = field.music
	for cue in music.SCORE.values():
		check(cue.loop_mode == AudioStreamWAV.LOOP_FORWARD and cue.loop_end > cue.mix_rate * 27, "Complete score loops forward")
	var foe := {"boss":true, "hp":100, "home":Vector2.ZERO, "p":Vector2.ZERO}
	music.update_music(2, "logistics", Vector2.ZERO, [], true)
	check(music.current == "warehouse" and music.voices.warehouse.playing, "Warehouse playback")
	music.update_music(2, "play", Vector2(500,0), [foe], true)
	check(music.current == "expedition" and not music.voices.warehouse.playing, "Deploy crossfade finishes")
	music.update_music(0.3, "play", Vector2.ZERO, [foe], true)
	check(music.voices.lord.playing and music.voices.expedition.playing, "Boss transition overlaps both tracks")
	music.update_music(2, "play", Vector2(155,0), [foe], true)
	check(music.current == "lord", "Boss cue stable near trigger boundary")
	music.update_music(2, "pause", Vector2.ZERO, [], true)
	check(music.current == "lord" and is_equal_approx(music.gains.lord, 0.32), "Pause ducks without restarting")
	foe.hp = 0
	music.update_music(2, "play", Vector2.ZERO, [foe], true)
	check(music.current == "expedition", "Defeating boss restores normal music")
	music.update_music(2, "play", Vector2.ZERO, [], false)
	check(not music.voices.expedition.playing, "Muted score stops after fading")

func check_shards(field: Node, path: String, capture: bool) -> void:
	var store := Save.new(path, field.BLUEPRINTS.size())
	for rank in range(1,6):
		for id in range(3,field.BLUEPRINTS.size()):
			for node in field.Catalog.width_at(rank):
				var parts := {}
				var form: Dictionary = field.Catalog.node_item(id,rank,node)
				Craft.add_salvage_yield(parts,form)
				check(parts.values().reduce(func(a,b): return a+b,0)==rank and parts.keys().all(func(tag): return tag in field.Catalog.describe(form).elements),"Every nonlegendary branch splits only its fixed rank budget")
	var hybrid: Dictionary = field.seal(22)
	hybrid.rank = 5
	var fixture := store.data.duplicate(true)
	fixture.vault.append(hybrid)
	store.commit(fixture)
	var original = field.profile
	field.profile = store
	field.logistics.set_mode(3)
	field.logistics.checked[hybrid.uid] = true
	var predicted: Dictionary = field.logistics.salvage_info()
	check(predicted.yield_all==5 and predicted.free_totals=={"火":3,"雷":2} and predicted.totals==predicted.free_totals,"Preview splits a rank-five fire/lightning seal into 3+2, never 5+5")
	if capture:
		var old_state: String = field.state
		field.state = "logistics"
		field.logistics.report_open = false
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/split-shards.png")==OK,"Capture fixed total and per-element split on the shard workbench")
		field.state = old_state
	check(store.dismantle(hybrid.uid)=="" and store.salvage_receipt.totals==predicted.totals and Save.new(path,field.BLUEPRINTS.size()).data.shards==predicted.totals,"Settlement and persisted inventory agree with the preview")
	check(store.undo_salvage()=="" and store.data==fixture,"Undo restores original multisystem inventory without leaking either element")
	field.profile = original
	var clean := store.data.duplicate(true)
	clean.vault.erase(hybrid)
	store.commit(clean)
	var next := store.data.duplicate(true)
	var items := []
	for rank in range(1, 7):
		var item: Dictionary = field.seal(3)
		item.rank = rank
		next.vault.append(item)
		items.append(item)
	check(store.commit(next) == OK, "Seed laboratory inventory")
	check(store.set_slot(0, items[0].uid) == OK and not store.dismantle(items[0].uid).is_empty(), "Cannot salvage equipped items")
	store.set_slot(0, "")
	var tag: String = field.BLUEPRINTS[3].tag
	for rank in range(1, 6):
		var before: int = store.data.shards.get(tag, 0)
		check(store.dismantle(items[rank-1].uid).is_empty() and store.data.shards[tag] == before + rank, "One shard per turn")
	check(not store.dismantle(items[5].uid).is_empty() and not store.find_item(items[5].uid).is_empty(), "Legendary items protected from salvage")
	check(not store.forge_shards(5).is_empty(), "Different element cannot fund shard forging")
	check(store.forge_shards(3).is_empty(), "Shards forge chosen root")
	var loaded := Save.new(path, field.BLUEPRINTS.size())
	check(loaded.data.shards[tag] == 15 - Craft.SHARD_COST and loaded.data.vault.back().rank == 1 and loaded.data.vault.back().id == 3, "Shard spending and new one-turn item persist together")
	var prior = field.profile
	field.profile = loaded
	var ui = field.logistics
	ui.set_mode(3)
	ui.element_filter = 0
	ui.search.clear()
	check(ui.visible_items().size() == 1, "Legendary items are absent from the shard list")
	ui.handle_click(ui.shard_cell(field.Catalog.ELEMENTS.find(tag)).get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.Q_MAX.get_center(), MOUSE_BUTTON_LEFT)
	check(ui.quantity == 4, "Max quantity uses only the selected element's balance")
	ui.handle_click(ui.REFORGE.get_center(), MOUSE_BUTTON_LEFT)
	check(loaded.data.shards[tag] == 0 and ui.visible_items().size() == 5, "One click forges four distinct one-turn items")
	var candidates: Array = ui.visible_items()
	var before_batch := loaded.data.duplicate(true)
	check(not loaded.dismantle_many([candidates[0].uid,items[5].uid]).is_empty() and loaded.data == before_batch, "An ineligible batch member rejects the whole transaction")
	for y in [94,114]:
		ui.handle_click(Vector2(448,y), MOUSE_BUTTON_LEFT)
	check(ui.checked.size() == 2, "Two rows independently checked")
	check(loaded.data == before_batch, "Preview does not spend selected items")
	ui.handle_click(ui.SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.checked.is_empty() and loaded.data.shards[tag] == 2 and ui.visible_items().size() == 3, "One confirmed batch salvages exactly the checked rows")
	check(Save.new(path,field.BLUEPRINTS.size()).data == loaded.data, "Bulk shard operations persist atomically")
	candidates = ui.visible_items()
	var linked: Dictionary = candidates[0]
	var spare: Dictionary = candidates[1]
	check(loaded.set_slot(0,linked.uid)==OK and loaded.save_preset(0)==OK and loaded.set_slot(3,linked.uid)==OK and loaded.save_preset(2)==OK and loaded.set_slot(3,"")==OK,"Same original is referenced by two saved layouts but otherwise idle")
	for y in [94,114]:
		ui.handle_click(Vector2(448,y),MOUSE_BUTTON_LEFT)
	var untouched := loaded.data.duplicate(true)
	ui.handle_click(ui.SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_key(KEY_ENTER)
	check(ui.salvage_sheet and not ui.search.visible and loaded.data==untouched and ui.salvage_batch.linked==1 and ui.salvage_batch.cells.size()==2,"Two layout references produce a single-item warning, no spend and no Enter confirmation")
	check(ui.salvage_batch.cells.has(Vector2i(0,0)) and ui.salvage_batch.cells.has(Vector2i(2,3)) and ui.salvage_batch.free==[spare.uid],"The receipt identifies the correct slots and preserves the unreferenced identical copy")
	if capture:
		var was_visible: bool = ui.visible
		ui.show()
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/salvage-preset-review.png")==OK,"Render both affected layouts, their slots and the two payout amounts")
		ui.visible = was_visible
	ui.handle_key(KEY_ESCAPE)
	check(not ui.salvage_sheet and ui.checked.size()==2 and loaded.data==untouched,"Esc preserves the batch and its originals")
	ui.handle_click(ui.SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	check(loaded.commit(loaded.data.duplicate(true))==OK,"Simulate a commit between preview and confirmation")
	ui.handle_click(ui.BREAK_ALL.get_center(),MOUSE_BUTTON_LEFT)
	check(not ui.salvage_sheet and loaded.data==untouched and ui.checked.size()==2,"Stale receipt never consumes the original batch")
	ui.handle_click(ui.SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.BREAK_SKIP.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.checked.is_empty() and loaded.find_item(spare.uid).is_empty() and not loaded.find_item(linked.uid).is_empty() and loaded.data.shards[tag]==3,"Safe subset consumes exactly the unreferenced twin and credits its yield only")
	check(loaded.preset_review(0).reason=="" and loaded.preset_review(2).reason=="","Skipping references keeps both saved layouts usable")
	ui.handle_click(Vector2(448,94),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.BREAK_SKIP.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.salvage_sheet and ui.salvage_batch.free.is_empty() and loaded.data.shards[tag]==3,"All-referenced selection cannot submit an empty safe subset")
	loaded.path = "user://missing-%d/salvage.cfg"%OS.get_process_id()
	ui.handle_click(ui.BREAK_ALL.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.checked.has(linked.uid) and not loaded.find_item(linked.uid).is_empty(),"Forced write failure keeps original and selection available")
	loaded.path = path
	ui.handle_click(ui.SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.BREAK_ALL.get_center(),MOUSE_BUTTON_LEFT)
	check(loaded.data.shards[tag]==4 and loaded.preset_review(0).missing==[0] and loaded.preset_review(2).missing==[3] and Save.new(path,field.BLUEPRINTS.size()).data==loaded.data,"Explicit full salvage consumes the shared original once and persists both missing slots")
	check(Save.new(path,field.BLUEPRINTS.size()).salvage_receipt.is_empty(),"Restart does not reopen an old salvage undo")
	ui.handle_click(ui.UNDO_SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	check(loaded.find_item(linked.uid)==linked and loaded.find_item(spare.uid).is_empty() and loaded.data.shards[tag]==3 and loaded.preset_review(0).missing.is_empty() and loaded.preset_review(2).missing.is_empty(),"Undo restores only the last physical original and repairs both preset references")
	var mixed := loaded.data.duplicate(true)
	var water: Dictionary = field.seal(5)
	water.rank = 4
	var water_tag: String = field.BLUEPRINTS[water.id].tag
	mixed.vault.push_front(water)
	check(loaded.commit(mixed)==OK,"Seed mixed-element salvage on distinct physical instances")
	ui.checked = {linked.uid:true,water.uid:true}
	ui.handle_click(ui.SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.BREAK_VIEW.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.salvage_elements and ui.salvage_batch.free_totals=={water_tag:4} and ui.salvage_batch.totals=={water_tag:4,tag:1} and loaded.data==mixed,"Element comparison separates the safe and risky payouts without writing")
	if capture:
		var visible_before: bool = ui.visible
		ui.show()
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/salvage-elements.png")==OK,"Capture the mixed-element comparison on a live batch")
		ui.visible = visible_before
	ui.handle_click(ui.BREAK_SKIP.get_center(),MOUSE_BUTTON_LEFT)
	check(loaded.salvage_receipt.totals=={water_tag:4} and loaded.salvage_receipt.count==1 and loaded.data.shards[tag]==3,"Receipt reports what actually broke, not the entire selection")
	var paid := loaded.data.duplicate(true)
	loaded.path = "user://missing-%d/undo.cfg"%OS.get_process_id()
	ui.handle_click(ui.UNDO_SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	check(loaded.data==paid and not loaded.salvage_receipt.is_empty(),"Failed undo keeps both the credited balance and the retry option")
	loaded.path = path
	ui.handle_click(ui.UNDO_SALVAGE.get_center(),MOUSE_BUTTON_LEFT)
	check(loaded.data==mixed and loaded.salvage_receipt.is_empty() and Save.new(path,field.BLUEPRINTS.size()).data==mixed,"Undo atomically restores the original rank, UID, inventory order and balances on disk")
	check(loaded.dismantle(water.uid)=="" and loaded.forge_shards(5)=="" and loaded.salvage_receipt.is_empty(),"Spending recovered shards invalidates undo")
	var forged := loaded.data.duplicate(true)
	check(not loaded.undo_salvage().is_empty() and loaded.data==forged and loaded.find_item(water.uid).is_empty(),"Expired receipt cannot duplicate shards or the original after forging")
	ui.set_mode(0)
	field.profile = prior
	DirAccess.remove_absolute(path)

func check_motes(field: Node, capture: bool) -> void:
	var old_motes: Array = field.motes.duplicate(true)
	var old_shards: Dictionary = field.raid_shards.duplicate()
	var old_rng: int = field.rng.state
	var old_energy: float = field.energy
	var old_player: Vector2 = field.player
	var old_labels: Array = field.hit_labels.duplicate(true)
	var old_notices: Array = field.shard_notices.duplicate(true)
	var old_camera: Vector2 = field.camera
	var old_clock: float = field.clock
	var old_notice: String = field.notice
	var old_time: float = field.notice_time
	field.shard_notices.clear()
	field.hit_labels.clear()
	field.player = field.SPAWN
	field.rng.seed = 39172
	field.motes.clear()
	var old_drop_count: int = field.drops.size()
	var counts := {}
	for n in 2000:
		var start: int = field.motes.size()
		field.drop_mob_resources(field.player)
		var balls := 0
		for i in range(start,field.motes.size()):
			if field.motes[i].tag == "":
				balls += 1
		counts[balls] = true
	var amounts := {}
	var tags := {}
	var energy_count := 0
	var shard_count := 0
	for m in field.motes:
		if m.tag == "":
			energy_count += 1
			amounts[m.amount] = true
		else:
			shard_count += 1
			tags[m.tag] = true
	check(counts.size()==5 and counts.keys().min()==1 and counts.keys().max()==5 and energy_count >= 2000,"Every ordinary kill drops one through five mana balls")
	check(amounts=={5:true} and shard_count > 80 and shard_count < 360 and tags.size()==12 and field.drops.size()==old_drop_count,"Every ball restores five; all shard types remain possible, full seals never drop")
	field.motes.clear()
	field.raid_shards.clear()
	field.motes.append({"p":field.player,"amount":10,"tag":""})
	field.motes.append({"p":field.player,"amount":1,"tag":"空间"})
	field.say("撤离中断 · 受到攻击")
	field.energy = field.max_energy()
	field.tick_motes(0.1)
	check(field.motes.size() == 1 and field.raid_shards == {"空间":1},"Full energy leaves orb on the ground but collects the shard")
	field.energy -= 2
	field.player += Vector2(48,0)
	field.tick_motes(1.0)
	check(field.motes.size() == 1 and field.energy < field.max_energy(),"Distant orb cannot refill the player")
	field.player = field.SPAWN
	field.tick_motes(0.1)
	check(field.motes.is_empty() and field.energy == field.max_energy(),"Pickup restores energy without exceeding the cap")
	check(field.hit_labels.size()==1 and field.hit_labels[0].prefix=="法力 +" and field.hit_labels[0].amount==2,"A ten-point orb with two missing reports two mana, not ten healing")
	for tag in ["空间","时间","时间"]:
		field.motes.append({"p":field.player,"tag":tag,"amount":1})
	field.tick_motes(0.02)
	check(field.shard_notices.size()==2 and field.shard_notices[0].tag=="空间" and field.shard_notices[0].count==2 and field.shard_notices[1].count==2 and field.notice=="撤离中断 · 受到攻击","Nearby pickups group by element without replacing combat alerts")
	var orb := {"p":Vector2(field.player)-Vector2(26,0),"tag":"","amount":6}
	field.motes.append(orb)
	field.energy -= 7
	field.tick_motes(0.03)
	check(field.motes.size()==1 and Vector2(orb.get("pull_dir",Vector2.ZERO)).is_equal_approx(Vector2.RIGHT),"Only an orb travelling on a clear path has an inward trail")
	if capture:
		field.camera = field.clamp_camera(field.player)
		field.update_interact()
		field.art.queue_redraw()
		field.hud.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/mote-pickup.png")==OK,"Capture incoming orb, capped return and separate shard receipts")
	var stopped: Vector2 = orb.p
	field.walls.append({"box":Rect2(field.player-Vector2(12,5),Vector2(3,10))})
	field.tick_motes(0.1)
	field.walls.pop_back()
	check(not orb.has("pull_dir") and orb.p==stopped,"New obstruction cuts attraction and its trail immediately")
	for tag in ["雷","火"]:
		field.record_shard(tag)
	check(field.shard_notices.size()==3 and field.raid_shards["时间"]==2,"Replacing an old receipt cannot drop inventory credit")
	field.clock += field.SHARD_NOTICE_TIME+0.1
	field.record_shard("空间")
	check(field.shard_notices[0].count==1 and field.raid_shards["空间"]==3,"An expired receipt starts a fresh count without resetting the expedition total")
	field.clock = old_clock
	field.camera = old_camera
	field.notice = old_notice
	field.notice_time = old_time
	field.hit_labels.assign(old_labels)
	field.shard_notices.assign(old_notices)
	field.player = old_player
	field.energy = old_energy
	field.rng.state = old_rng
	field.motes.assign(old_motes)
	field.raid_shards = old_shards
	field.update_interact()

func check_loadout_preview(field: Node, path: String, capture: bool) -> void:
	var prior = field.profile
	var store := Save.new(path,field.BLUEPRINTS.size())
	var tide: Dictionary = field.seal(5)
	tide.rank = 4
	var wind: Dictionary = field.seal(17)
	wind.rank = 3
	var one: Dictionary = field.seal(6)
	var two: Dictionary = field.seal(13)
	one.rank = 6
	two.rank = 7
	var next := store.data.duplicate(true)
	next.vault = [tide,wind,one,two]
	next.plan[0] = tide.uid
	next.plan[3] = one.uid
	check(store.commit(next)==OK,"Seed comparison loadout")
	field.profile = store
	var ui = field.logistics
	ui.set_mode(0)
	ui.selected_uid = wind.uid
	var target: Vector2 = ui.slot_at(0).get_center()
	var preview: Dictionary = ui.loadout_preview(target)
	var before: Array = ui.summary_values(ui.current_traits)
	var projected: Array = ui.summary_values(preview.traits)
	check(projected[1]<before[1] and is_equal_approx(projected[2],field.ground_speed(preview.traits.stats,{})) and preview.traits.passives.get("draft_rank")==3,"Fitting computes lost mana and ordinary speed without pricing a conditional dodge as permanent speed")
	check("获得入眼" in preview.passive_note,"Fitting identifies the gained passive form separately from attributes")
	check(store.data==next and Save.new(path,field.BLUEPRINTS.size()).data==next,"Hover does not mutate equipped gear or write a save")
	if capture:
		var visible_before: bool = ui.visible
		var old_mouse := root.get_mouse_position()
		ui.show()
		root.warp_mouse(target)
		await process_frame
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/loadout-compare.png")==OK,"Render the projected attributes and the exact replacement")
		ui.visible = visible_before
		root.warp_mouse(old_mouse)
	ui.handle_click(target,MOUSE_BUTTON_LEFT)
	check(field.prepared_traits()==preview.traits,"Click commits the exact projected stats and passive effects")
	ui.selected_uid = wind.uid
	var seal_target: Vector2 = ui.slot_at(3).get_center()
	var sealed: Dictionary = ui.loadout_preview(seal_target)
	check(sealed.traits.passives.get("draft_rank",0)==3 and sealed.traits.stats==field.prepared_traits(["","","",wind.uid,""]).stats,"Moving a passive into the sealed slot keeps one copy of its effect alongside the fallback")
	check(sealed.passive_note=="","Moving between two equipped slots does not falsely report a passive stack loss")
	ui.selected_uid = two.uid
	check(ui.loadout_preview(target).error==OK and ui.loadout_preview(target).traits.burden==8 and store.data.plan[0]==wind.uid,"Preview prices two legendary slots without replacing gear")
	ui.selected_uid = tide.uid
	check(ui.loadout_preview(ui.slot_at(4).get_center()).error==ERR_INVALID_PARAMETER,"Passive-only target never previews illegal active stats")
	var removal: Dictionary = ui.loadout_preview(ui.remove_rect(0).get_center())
	ui.handle_click(ui.remove_rect(0).get_center(),MOUSE_BUTTON_LEFT)
	check(field.prepared_traits()==removal.traits and store.data.plan[0]=="","Hovering the actual unload button and clicking it agree")
	ui.selected_uid = wind.uid
	var edge: Vector2 = ui.remove_rect(0).get_center()
	check(ui.loadout_preview(edge).traits.passives.get("draft_rank")==3,"Right side of an empty slot is a valid equip target")
	ui.handle_click(edge,MOUSE_BUTTON_LEFT)
	check(store.data.plan[0]==wind.uid,"An invisible unload button never swallows an equip click")
	ui.handle_click(target,MOUSE_BUTTON_LEFT)
	var list: Array = ui.visible_items()
	var tide_row := Vector2(250,95+20*list.find(tide))
	var two_row := Vector2(250,95+20*list.find(two))
	var saved: Dictionary = store.data.duplicate(true)
	check(ui.fitting_slot==0 and ui.loadout_preview(two_row).error==OK and ui.loadout_preview(two_row).traits.burden==8,"Slot-first inspection previews the same legendary burden")
	var fitting: Dictionary = ui.loadout_preview(tide_row)
	check(fitting.traits==field.prepared_traits([tide.uid,"","",one.uid,""]) and "失去入眼" in fitting.passive_note,"Browsing another row compares net effects against the same equipped slot")
	ui.handle_key(KEY_ENTER)
	check(ui.fitting_slot==0 and store.data==saved and store.data.pending.is_empty(),"An unpinned hover cannot equip or deploy even on Enter")
	ui.handle_click(tide_row,MOUSE_BUTTON_LEFT)
	check(ui.loadout_preview(two_row)==fitting and store.data==saved,"Pinning a row freezes its preview without writing the save")
	if capture:
		var was_visible: bool = ui.visible
		var mouse_before := root.get_mouse_position()
		ui.show()
		root.warp_mouse(tide_row)
		await process_frame
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/warehouse-slot-fitting.png")==OK,"Capture slot-first fitting with pinned candidate and confirm action")
		ui.visible = was_visible
		root.warp_mouse(mouse_before)
	ui.handle_click(ui.slot_at(4).get_center(),MOUSE_BUTTON_LEFT)
	check(ui.loadout_preview(tide_row).error==ERR_INVALID_PARAMETER,"Changing the comparison slot revalidates passive-only eligibility")
	ui.handle_click(ui.DEPART.get_center(),MOUSE_BUTTON_LEFT)
	check(store.data==saved and ui.fitting_slot==4,"Invalid fitting does not consume or deploy the candidate")
	ui.handle_key(KEY_ESCAPE)
	check(ui.fitting_slot==-1 and ui.selected_uid=="" and store.data==saved,"Cancel discards both comparison target and pin")
	ui.handle_click(target,MOUSE_BUTTON_LEFT)
	ui.handle_click(tide_row,MOUSE_BUTTON_LEFT)
	ui.handle_key(KEY_ENTER)
	ui.handle_key(KEY_ENTER)
	ui.handle_click(ui.DEPART.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.fitting_slot==0 and ui.selected_uid=="" and field.prepared_traits()==fitting.traits and store.data.pending.is_empty() and Save.new(path,field.BLUEPRINTS.size()).data.plan[0]==tide.uid,"Explicit confirmation persists the previewed UID; repeated presses cannot accidentally deploy")
	ui.set_mode(0)
	field.profile = prior
	DirAccess.remove_absolute(path)

func hover_preview(point: Vector2) -> void:
	for i in 12:
		root.warp_mouse(point)
		await create_timer(0.035).timeout
		if root.get_mouse_position().distance_to(point)<2:
			return

func hover_detail(ui: Node, point: Vector2, id: int) -> void:
	for attempt in 8:
		await hover_preview(point)
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		if ui.details.item.get("id",-1)==id and ui.details.anchor.distance_to(point)<2:
			await RenderingServer.frame_post_draw
			return

func check_projected_skill(field: Node, path: String, capture: bool) -> void:
	var store := Save.new(path,field.BLUEPRINTS.size())
	var blade: Dictionary = field.seal(6)
	blade.rank = 5
	var clock_a: Dictionary = field.seal(20)
	var clock_b: Dictionary = field.seal(20)
	var next := store.data.duplicate(true)
	next.vault = [blade,clock_a,clock_b]
	next.plan = [blade.uid,clock_b.uid,"","",clock_a.uid]
	check(store.commit(next)==OK and store.save_preset(0)==OK,"Prepare projected damage and two cooldown recovery stacks")
	field.profile = store
	field.state = "logistics"
	var ui = field.logistics
	ui.report_open = false
	ui.set_mode(0)
	var after: Dictionary = field.prepared_traits()
	check(store.set_slot(0,"")==OK and store.set_slot(1,"")==OK and store.set_slot(4,"")==OK,"Comparison starts without either bonus")
	var before: Dictionary = field.prepared_traits()
	ui.selected_uid = blade.uid
	var pos: Vector2 = ui.slot_at(0).get_center()
	var preview: Dictionary = ui.loadout_preview(pos)
	check(ui.show_fitted_detail(pos,preview) and ui.details.item==blade and ui.details.context=="试装" and ui.details.traits==preview.traits and ui.details.traits.stats[2]!=before.stats[2],"Hovering destination describes incoming blade at projected strength, not outgoing fallback")
	check(ui.details.baseline.contains(field.seal_name(field.seal(0))),"Target comparison names the real outgoing fallback")
	store.set_slot(0,blade.uid)
	store.set_slot(3,clock_b.uid)
	ui.set_mode(0)
	ui.handle_click(ui.slot_at(4).get_center(),MOUSE_BUTTON_LEFT)
	var clock_row: int = ui.visible_items().find(clock_b)
	ui.handle_click(Vector2(248,95+20*clock_row),MOUSE_BUTTON_LEFT)
	var linked: Dictionary = ui.loadout_preview(pos)
	var old_plan: Array = store.data.plan.duplicate()
	check(linked.plan==[blade.uid,"","","",clock_b.uid] and linked.traits.passives.get("cooldown",0)==1 and ui.current_traits.passives.get("cooldown",0)==1,"Both sealed and passive-only slots contribute the same cooldown passive")
	check(ui.show_fitted_detail(pos,linked) and ui.details.item==blade and ui.details.traits==linked.traits and ui.details.baseline.contains("冷却 %.2f 秒"%(field.Catalog.describe(blade).program.cooldown/field.cooldown_rate(ui.current_traits.passives))),"Inspecting an unchanged active shows projected recovery alongside actual old spell timing")
	check(ui.show_fitted_detail(ui.slot_at(3).get_center(),linked) and ui.details.item.is_empty(),"Inspecting a vacated sealed slot cannot revive the outgoing tooltip")
	if capture:
		field._process(0)
		var mouse := root.get_mouse_position()
		var shift := InputEventKey.new()
		shift.keycode = KEY_SHIFT
		shift.pressed = true
		Input.parse_input_event(shift)
		await hover_detail(ui,pos,blade.id)
		check(root.get_texture().get_image().save_png("res://build/fitting-cooldown.png")==OK and ui.details.item==blade and ui.details.traits==linked.traits,"Capture linked blade detail (mouse %s; shift %s; context %s; visible %s)"%[ui.get_global_mouse_position(),Input.is_key_pressed(KEY_SHIFT),ui.details.context,ui.is_visible_in_tree()])
		shift.pressed = false
		Input.parse_input_event(shift)
		root.warp_mouse(mouse)
	ui.handle_key(KEY_ESCAPE)
	ui.handle_click(ui.slot_at(1).get_center(),MOUSE_BUTTON_LEFT)
	ui.selected_uid = blade.uid
	linked = ui.loadout_preview(pos)
	check(ui.show_fitted_detail(pos,linked) and ui.details.item.id==0 and ui.details.baseline.contains(field.seal_name(blade)) and store.data.plan==old_plan and Save.new(path,field.BLUEPRINTS.size()).data.plan==old_plan,"Moving an equipped blade previews the fallback on its old slot without changing disk or memory")
	ui.handle_key(KEY_ESCAPE)
	store.set_slot(0,"")
	store.set_slot(3,"")
	ui.select_preset(0)
	ui.inspect_preset_at(Vector2(150,104))
	check(ui.details.item.id==0 and ui.details.traits==before,"Current preset column describes real fallback at current power")
	ui.inspect_preset_at(Vector2(325,104))
	check(ui.details.item==blade and ui.details.traits==after and ui.details.context=="方案" and store.data.plan==["","","","",""],"Target column evaluates complete five-slot plan without applying it")
	if capture:
		field._process(0)
		var mouse := root.get_mouse_position()
		var shift := InputEventKey.new()
		shift.keycode = KEY_SHIFT
		shift.pressed = true
		Input.parse_input_event(shift)
		await hover_detail(ui,Vector2(325,105),blade.id)
		check(ui.is_visible_in_tree() and not field.art.visible and ui.details.context=="方案" and ui.details.item==blade and root.get_texture().get_image().save_png("res://build/preset-skill-power.png")==OK,"Render target loadout with projected formula and actual cooldown")
		shift.pressed = false
		Input.parse_input_event(shift)
		root.warp_mouse(mouse)
	ui.handle_click(ui.PRESET_APPLY.get_center(),MOUSE_BUTTON_LEFT)
	field.deploy()
	field.enemies.clear()
	field.props.clear()
	check(field.attributes==after.stats and field.passive_totals==after.passives and is_equal_approx(field.cooldown_rate(field.passive_totals),1.3),"Deployed loadout matches inspected strength and recovery")
	var target: Vector2 = field.player+Vector2(54,0)
	check(field.cast(0,target),"Fire the inspected blade")
	var base: float = field.Catalog.describe(blade).program.cooldown
	check(is_equal_approx(field.cast_wait(0),base/1.3),"Displayed wait accounts for both worn cooldown passives")
	field.simulate(field.cast_wait(0)-0.13)
	check(not field.request_cast(0,target),"No preinput before last 120 real milliseconds")
	field.simulate(0.02)
	check(field.casts[0]>field.CAST_BUFFER and field.request_cast(0,target),"Preinput is accepted inside 120 real milliseconds even when nominal time exceeds that window")
	field.simulate(0.12)
	check(field.queued_cast.is_empty() and is_equal_approx(field.cast_wait(0),base/1.3),"Buffered cast fires once when the projected timer expires")
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_presets(field: Node, path: String, capture: bool) -> void:
	var prior = field.profile
	var store := Save.new(path,field.BLUEPRINTS.size())
	var ui = field.logistics
	var tide: Dictionary = field.seal(5)
	tide.rank = 3
	var twin := tide.duplicate(true)
	twin.uid = field.seal(5).uid
	var wind: Dictionary = field.seal(17)
	var legend: Dictionary = field.seal(6)
	legend.rank = 6
	var build_a := [tide.uid,"","",legend.uid,wind.uid]
	var build_b := ["",twin.uid,"","",""]
	var next := store.data.duplicate(true)
	next.vault = [tide,twin,wind,legend]
	next.plan = build_a.duplicate()
	check(store.commit(next)==OK,"Prepare two identical items with distinct physical IDs")
	field.profile = store
	ui.set_mode(0)
	ui.report_open = false
	ui.handle_click(ui.PRESETS.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_key(KEY_ENTER)
	check(ui.preset_index==0 and not ui.search.visible and store.data.pending.is_empty(),"Opening presets hides search and Enter never deploys")
	ui.handle_click(ui.PRESET_SAVE.get_center(),MOUSE_BUTTON_LEFT)
	check(Save.new(path,field.BLUEPRINTS.size()).preset_review(0).plan==build_a,"Saved five-slot layout survives reload")
	next = store.data.duplicate(true)
	next.plan = build_b.duplicate()
	check(store.commit(next)==OK,"Switch current equipped layout")
	ui.handle_click(ui.PRESET_SAVE.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.overwrite_armed and store.preset_review(0).plan==build_a,"First overwrite click must not replace the stored layout")
	ui.handle_key(KEY_2)
	ui.handle_click(ui.PRESET_SAVE.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_key(KEY_1)
	check(not ui.overwrite_armed and store.preset_review(1).plan==build_b and ui.read_preset().delta!="","Independent tabs retain their own layout and compare current attributes")
	if capture:
		var was_visible: bool = ui.visible
		ui.show()
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/warehouse-presets.png")==OK,"Render five-slot preset comparison")
		ui.visible = was_visible
	store.path = "user://missing-%d/presets.cfg"%OS.get_process_id()
	ui.handle_click(ui.PRESET_APPLY.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.preset_index==0 and store.data.plan==build_b,"Atomic save failure leaves all five slots unchanged")
	store.path = path
	ui.handle_click(ui.PRESET_APPLY.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.preset_index==-1 and ui.search.visible and store.data.plan==build_a and store.data.vault.size()==4,"Apply restores exact gear without duplicating inventory or deploying")
	check(store.deploy()==OK and store.apply_preset(1)!=OK and store.save_preset(1)!=OK,"Active raid disallows restoring or recording warehouse presets")
	check(store.settle("dead",[tide,wind],0,1)==OK,"Settle raid losing two unsealed originals")
	var intact: Array = store.data.plan.duplicate()
	ui.handle_click(ui.PRESETS.get_center(),MOUSE_BUTTON_LEFT)
	var lost: Dictionary = ui.read_preset().review
	check(lost.missing==[0,4] and store.find_item(twin.uid).id==tide.id,"Identical lookalikes never substitute for missing physical seals")
	ui.handle_click(ui.PRESET_APPLY.get_center(),MOUSE_BUTTON_LEFT)
	check(store.apply_preset(0)!=OK and store.data.plan==intact and store.find_item(legend.uid).wear==1,"An incomplete preset cannot partially equip or rewind legendary wear")
	ui.handle_click(ui.PRESET_SAVE.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(ui.PRESET_SAVE.get_center(),MOUSE_BUTTON_LEFT)
	check(store.preset_review(0).plan==intact and store.preset_review(1).plan==build_b,"Confirmed overwrite only replaces the chosen preset")
	ui.handle_key(KEY_ESCAPE)
	ui.set_mode(0)
	field.profile = prior
	DirAccess.remove_absolute(path)

func check_passive(field: Node, path: String) -> void:
	var prior = field.profile
	var item: Dictionary = field.seal(17)
	var active: Dictionary = field.seal(3)
	var legacy := ConfigFile.new()
	legacy.set_value("logistics", "state", {"vault": [item], "plan": ["", "", "", ""], "last": {}, "pending": {"plan": [active.uid, "", "", ""], "carried": [active]}})
	check(legacy.save(path) == OK, "Prepare legacy pending raid")
	field.profile = Save.new(path, field.BLUEPRINTS.size())
	check(field.profile.error == OK and field.profile.data.pending.plan.size() == 5 and field.recover_interrupted(), "Upgrade and settle a four-slot raid")
	field.state = "logistics"
	var next: Dictionary = field.profile.data.duplicate(true)
	next.vault.append(active)
	check(field.profile.commit(next) == OK, "Stock active and passive seals")
	check(field.profile.set_slot(4, active.uid) != OK and field.profile.set_slot(4, item.uid) == OK, "Logistics accepts only passives in the fifth slot")
	check(field.mouse_lock_enabled(), "Cursor confinement defaults on")
	field.mix_panel.open()
	field.mix_panel.pointer(field.mix_panel.SWITCHES[1].position+Vector2(4,4),true)
	field.mix_panel.close(true)
	field.mix_panel.setup(field.profile_path+".audio")
	check(not field.mouse_lock_enabled(), "Cursor option persists on disk")
	field.toggle_mouse_lock()
	var preview: Array = field.prepared_traits().stats
	field.deploy()
	check(field.attributes == preview, "Warehouse stats match deployment with a passive equipped")
	check(field.passive.uid == item.uid and field.passive_totals.has("move") and field.profile.is_carried(item.uid), "Passive deployed as risky gear and activated")
	if DisplayServer.get_name() != "headless" and field.get_window().has_focus():
		check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED, "Raid confines the visible cursor")
		field.handle_key(KEY_ESCAPE)
		check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Pause releases cursor")
		field.handle_key(KEY_ESCAPE)
		check(Input.mouse_mode == Input.MOUSE_MODE_CONFINED, "Resume confines cursor")
	field.set_inventory(true)
	field.bag[1] = field.seal(4)
	drag(field, 7, 4)
	check(field.passive.uid == item.uid and field.bag[1].id == 4 and field.swap_left == 0, "Reverse swap cannot equip an active in the passive slot")
	for i in 6:
		field.swap_left = 0.0
		drag(field, 7 if i % 2 == 0 else 3, 3 if i % 2 == 0 else 7)
		check(field.passive_totals.has("move") == (i % 2 == 1) and field.swap_left > 0, "Passive toggles immediately across unlimited swaps")
	field.finish("escaped")
	check(field.profile.data.plan[4] == item.uid and field.profile.data.last.returned.size() == 1, "Passive returns to its prepared slot after extraction")
	field.deploy()
	field.finish("dead")
	check(field.profile.find_item(item.uid).is_empty() and field.drops.any(func(d): return d.item.uid == item.uid), "Passive drops on death")
	field.deploy()
	check_forms_and_loot(field)
	field.finish("abandoned")
	field.profile = prior
	DirAccess.remove_absolute(path)

func check_forms_and_loot(field: Node) -> void:
	var catalog = field.Catalog
	for id in range(3, field.BLUEPRINTS.size()):
		var names := {}
		for rank in range(1, 10):
			var spec: Dictionary = catalog.describe({"id": id, "rank": rank})
			names[spec.name] = true
			check(spec.program.op == spec.type and not spec.program.target.is_empty() and not spec.program.writes.is_empty(), "Every seal compiles into a targeted action")
			check(not spec.name.is_empty() and not spec.hint.is_empty(), "Every evolved seal has a name and ability")
		check(names.size() == 9, "Each family has nine different forms")
	var probe := RandomNumberGenerator.new()
	probe.seed = 7321
	for boss_pool in [false, true]:
		var seen := {}
		for i in 16000:
			var roll: Dictionary = catalog.field_drop(probe, boss_pool)
			seen[Vector2i(roll.id, roll.rank)] = true
			check(not Craft.legendary(roll) and roll.rank >= 1, "World loot cannot mint a legendary")
		check(seen.size() == 5 * (field.BLUEPRINTS.size() - 3), "Every nonlegendary collectible form is in the loot table")
	var origin: Vector2 = field.player
	var target := origin + Vector2(32, 0)
	field.slots[0] = field.seal(8)
	var ordinary_speed: float = field.movement_speed()
	check(field.cast(0, target) and field.player == origin and field.movement_speed() > ordinary_speed, "Wind changes speed, not coordinates at cast time")
	field.follow_route(0.02)
	check(field.player != target and field.player.distance_to(origin) < 12, "Wind movement takes time and follows the path")
	field.sprint_left = 0
	field.waypoints.clear()
	field.player = origin
	field.casts[0] = 0
	field.energy = 100
	var blink: Dictionary = field.seal(13)
	blink.rank = 2
	field.slots[0] = blink
	check(field.cast(0, target) and field.player == target and field.anchors.has(0), "Shadow blink leaves a return point")
	var cost_after: float = field.energy
	check(field.cast(0, origin) and field.player == origin and field.anchors.is_empty() and field.energy == cost_after, "Recast returns during cooldown without a second cost")
	field.casts[0] = 0
	field.cast(0, target)
	field.tick_effects(4.1)
	check(field.anchors.is_empty() and not field.cast(0, origin), "Return window expires")
	var boss: Dictionary = field.enemies.back()
	field.player = boss.p + Vector2(40, 0)
	boss.slam_cd = 0.0
	field.tick_enemies(0.01)
	check(boss.charge > 0, "Boss telegraphs its area strike")
	field.player += Vector2(0, 150)
	var before: float = field.health
	field.tick_enemies(1.2)
	check(field.health == before, "Leaving the telegraph avoids the slam")
	boss.hp = 0
	field.tick_enemies(0.01)
	check(field.drops.size() in [2, 3] and field.drops.all(func(d): return not Craft.legendary(d.item)), "Boss drops multiple nonlegendary seals")
	field.player = origin
	var enemy: Dictionary = field.enemies.front()
	enemy.p = target
	for rank in range(2, 10):
		enemy.hp = 200
		field.casts[0] = 0.0
		field.energy = 100
		field.slots[0] = field.seal(3)
		field.slots[0].rank = rank
		field.shots.clear()
		field.echoes.clear()
		field.floods.clear()
		check(field.cast(0, target) and field.shots.size()==[2,3,3,2,3,3,3,5][rank-2], "Fire fan releases only its authored count")
		check(field.echoes.is_empty() and field.floods.is_empty(),"Changing trajectory cannot add a pulse field")
		field.tick_effects(0.2)
	field.apply_form(catalog.describe({"id":33,"rank":6}).program,origin,target,Color.WHITE)
	check(field.echoes.is_empty(),"An authored focusing lamp does not also schedule the old fire domain")
	field.apply_form(catalog.describe({"id":6,"rank":7}).program,origin,target,Color.WHITE)
	check(field.echoes.any(func(e):return e.op=="pierce"),"A real sword domain still schedules its authored pulses")
	field.echoes.clear()
	field.apply_form(catalog.describe({"id":14, "rank":7}).program, origin, target, Color.WHITE)
	field.tick_effects(0.01)
	check(field.floods.is_empty() and field.echoes.is_empty(), "The authored paired clock no longer inherits the old freezing domain")
	field.floods.clear()
	field.echoes.clear()
	field.player = origin
	field.place_stone(origin, Color.WHITE)
	field.place_stone(origin, Color.WHITE)
	var hp: float = field.health
	field.hit_player(12)
	check(field.health == hp and field.covering_stone().stone_hp == 22 and field.floods.size() == 1, "Stone has a finite ground-anchored pool; recasting does not stack it")
	check(field.stone_flared and not field.blood_flared,"Stone-only absorption flashes a stone perimeter")
	field.player = origin + Vector2(-75, 0)
	field.hit_player(3)
	check(field.health == hp - 3 and field.covering_stone().is_empty(), "Walking out immediately loses stone cover")
	field.player = origin
	field.hit_player(22)
	check(field.floods.is_empty() and field.health==hp-3,"A fully spent stone formation leaves neither a misleading visual nor a placement blocker")
	field.place_stone(origin,Color.WHITE)
	check(field.covering_stone().stone_hp==34,"A fresh legal stone placement can reuse the depleted location")
	field.player = origin+Vector2(-75,0)
	enemy.hp = 2
	enemy.p = field.player
	field.apply_form(catalog.describe({"id":12, "rank":5}).program, field.player, enemy.p, Color.WHITE)
	field.tick_links(0.05)
	check(field.blood_shield==0 and field.blood_link.is_empty(),"A divided blood contract does not also conjure the retired shielding tether")
	field.fund_blood(field.damage_enemy(enemy,6))
	check(is_equal_approx(field.blood_shield, 1.6), "Blood shield is funded by actual HP lost, never overkill")
	field.player = origin
	field.floods.clear()
	field.hit_player(1)
	check(is_equal_approx(field.blood_shield, 0.6), "Blood shield follows the owner without a ground anchor")
	check(field.blood_flared and not field.stone_flared,"Blood-only absorption flashes mobile crescents")
	field.place_stone(origin,Color.WHITE)
	hp = field.health
	field.hit_player(34.25)
	check(field.stone_flared and field.blood_flared and field.health==hp and is_equal_approx(field.blood_shield,0.35),"A single hit consuming both shield layers reports both without duplicating absorption")

func check_camera(field: Node) -> void:
	field.handle_key(KEY_A)
	field.handle_key(KEY_D)
	check(field.view_turn == 0, "Camera switching is disabled in play")
	var p := Vector2(203, 827)
	for i in 4:
		check(field.view_turn == i and field.unproject(field.project(p)).is_equal_approx(p), "Camera projection round-trips after turning")
		var step: Vector2 = field.project(p + field.screen_direction(Vector2.RIGHT)) - field.project(p)
		check(step.is_equal_approx(Vector2.RIGHT), "Rightward input stays screen-relative")
		field.rotate_view(1)
	check(field.view_turn == 0 and field.player == field.SPAWN, "Rotating preserves the world position")
	var target: Vector2 = field.player + Vector2(-40, 35)
	field.route_to(target)
	for i in 45:
		field.follow_route(0.033)
	check(field.player.distance_to(target) < 3.0, "Point movement follows the route to the clicked position")
	field.player = field.SPAWN
	field.waypoints.clear()

func check_gate_guidance(field: Node, capture: bool) -> void:
	var hud = field.hud
	var old_mouse: Vector2 = field.get_global_mouse_position()
	var distant: Vector2 = hud.map_point(field.GATES[2])
	for i in field.GATES.size():
		check(hud.gate_at(hud.map_point(field.GATES[i]))==i,"Every minimap gate resolves its own destination")
	field.route_to(field.player+Vector2(26,0),true)
	var path: PackedVector2Array = field.waypoints.duplicate()
	var goal: Vector2 = field.move_goal
	if capture:
		root.warp_mouse(distant)
		await process_frame
		var click := InputEventMouseButton.new()
		click.pressed = true
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = distant
		field._input(click)
		root.warp_mouse(Vector2(310,170))
	else:
		field.toggle_map_pin(distant)
	check(field.pinned_gate==2 and field.move_goal==goal and field.waypoints==path,"Marking a gate preserves ongoing movement")
	if capture:
		field.camera = field.clamp_camera(field.player)
		field._process(0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/gate-guidance.png")==OK,"Capture offscreen gate guidance")
	check(not field.toggle_map_pin(Vector2.ZERO) and field.pinned_gate==2,"An unrelated click cannot clear a destination")
	check(field.toggle_map_pin(distant) and field.pinned_gate==-1,"Click again to clear the pin")
	field.toggle_map_pin(distant)
	field.player = field.GATES[0]+Vector2(8,0)
	field.update_interact()
	field.player += Vector2(100,0)
	field.handle_key(KEY_F)
	check(field.extraction==0,"A stale F prompt cannot start a remote gate")
	field.player = field.GATES[0]+Vector2(8,0)
	field.camera = field.clamp_camera(field.player)
	field.update_interact()
	field.handle_key(KEY_F)
	check(field.extraction==field.EXTRACT_TIME and field.extract_gate==0 and field.pinned_gate==0 and field.waypoints.is_empty(),"F channels at the occupied gate, not the previously marked one")
	check(not field.toggle_map_pin(distant),"A new marker cannot replace an active channel")
	var mana: float = field.energy
	check(not field.cast(0,field.player+Vector2(60,0)) and field.energy==mana,"Cannot spend mana during extraction")
	for step in 24:
		field._process(0.05)
	check(is_equal_approx(field.extraction,field.EXTRACT_TIME-1.2),"Extraction counts real simulated time at the same gate")
	if capture:
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/extraction-channel.png")==OK,"Capture extraction ring and channel pose")
		root.warp_mouse(old_mouse)
	field.steer_input(Vector2(250,145),true)
	check(field.extraction==0 and field.notice.contains("主动移动") and field.pinned_gate==0,"Right-click movement interrupts but retains the pin")
	field.handle_key(KEY_F)
	field.hit_player(1,field.player+Vector2.RIGHT)
	check(field.extraction==0 and field.notice.contains("受到攻击"),"An incoming hit interrupts the channel")
	field.handle_key(KEY_F)
	field.extraction = 0.01
	field.player = field.GATES[1]
	field.simulate(0.02)
	check(field.state=="play" and field.extraction==0 and field.extract_gate==-1 and field.pinned_gate==0 and field.notice.contains("离开阵圈"),"Displacement to a different gate on the final tick cannot settle the raid")
	field.player = field.GATES[0]
	field.update_interact()

func check_command_input(field: Node, capture: bool) -> void:
	var a: Vector2 = field.screen_point(field.player)+Vector2(28,6)
	var b := a+Vector2(30,-12)
	var expected: Vector2 = field.unproject(b+field.camera.round())
	var ui := Vector2(415,32)
	field.steer_input(a,true)
	var first: Vector2 = field.move_goal
	check(field.steering and first.is_equal_approx(field.unproject(a+field.camera.round())),"Right press orders immediately")
	field.tick_steering(0.1,b)
	check(field.move_goal==first,"A brief click never retargets early")
	field.tick_steering(0.11,b)
	check(field.move_goal.is_equal_approx(expected),"Holding retargets to a second world point")
	field.tick_steering(0.2,ui)
	check(field.move_goal.is_equal_approx(expected),"Held steering ignores minimap coordinates")
	field.steer_input(ui,false)
	field.tick_steering(1,a)
	check(not field.steering and field.move_goal.is_equal_approx(expected) and not field.waypoints.is_empty(),"Release over HUD preserves only the last route")
	field.steer_input(ui,true)
	field.tick_steering(1,a)
	check(not field.steering and field.move_goal.is_equal_approx(expected),"Pressing on HUD never arms a world drag")
	field.handle_key(KEY_Q,false,false,ui)
	check(field.casts[0]==0 and field.shots.is_empty(),"Hovering the HUD cannot fire into the ground underneath it")
	field.steer_input(a,true)
	field.casts[0] = field.CAST_BUFFER*0.65
	field.handle_key(KEY_Q,false,false,b)
	field.tick_steering(0.3,a)
	check(field.queued_cast.get("target",Vector2.INF).is_equal_approx(expected),"Movement does not redirect buffered skill aim")
	if capture:
		field._process(0.0)
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var pixel := Vector2i(Vector2(16,260.5)*Vector2(image.get_size())/field.SIZE)
		check(image.get_pixelv(pixel).to_html(false)==field.hud.GOLD.to_html(false),"Buffered slot paints its gold cooldown strip in the actual battle HUD")
		check(image.save_png("res://build/command-buffer.png")==OK,"Capture latched aim and buffered belt state")
	field.release_mouse()
	check(not field.steering and field.queued_cast.is_empty(),"Focus loss cancels both held steering and a buffered cast")
	field.sync_mouse_mode()
	field.steer_input(a,true)
	field.handle_key(KEY_Q,false,false,b)
	field.set_inventory(true)
	check(not field.steering and field.queued_cast.is_empty() and field.waypoints.is_empty(),"Tab cancels pending combat and navigation")
	field.set_inventory(false)
	field.pickup_drag = {"item":field.slots[0]}
	field.request_cast(0,expected)
	check(field.queued_cast.is_empty(),"Dragging a world item cannot queue a new spell")
	field.pickup_drag = {}
	field.casts[0] = 0.0
	field.order_flash = 0

func check_variants(field: Node) -> void:
	field.state = "logistics"
	field.deploy()
	for i in 3:
		field.slots[i] = field.seal(i + 3)
	var target := Vector2(390, 521)
	var segments: Array[Rect2] = field.wall_footprints(target, true)
	var energy_before: float = field.energy
	field.props.append({"p": segments[1].get_center(), "r": 10.0})
	check(not field.cast(1, target) and field.walls.is_empty() and field.energy == energy_before, "Blocked segment prevents the whole cast")
	field.props.pop_back()
	check(field.cast(1, target) and field.walls.size() == 6, "Split wall builds two segments of three tiles each")
	check(not field.collision(target, 7.0), "A player fits through the center gap")
	for segment in segments:
		check(field.collision(segment.get_center(), 1.0), "Each segment blocks projectiles")
	check(field.cast(0, target) and field.shots.size() == 3, "Fan launches three projectiles")
	if field.shots.size() == 3:
		check(field.shots[0].dir.y < field.shots[1].dir.y and field.shots[1].dir.y < field.shots[2].dir.y, "Fan projectiles spread out")

	var enemy: Dictionary = field.enemies[0]
	enemy.p = field.player + Vector2(-50, 0)
	check(field.cast(2, enemy.p) and field.floods.size() == 1, "Cast traveling wave")
	for i in 12:
		field.tick_effects(0.02)
	if field.floods.size() == 1:
		check(field.floods[0].p.x < field.player.x - 40.0, "Wave advances toward the target")
	check(is_equal_approx(enemy.hp, 42.0 - 19.0 * field.attack_power()), "Wave damages the same target only once")

func check_bash_guard(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	field.props.clear()
	var guard: Dictionary = field.enemies.filter(func(e): return e.kind==4)[0]
	var ally: Dictionary = field.enemies[0]
	var center: Vector2 = field.player+Vector2(62,0)
	guard.p = center
	guard.home = center
	guard.attack = 0
	ally.p = center+Vector2(34,0)
	ally.home = ally.p
	field.enemies.assign([guard,ally])
	field.player = center-Vector2(21,0)
	field.tick_enemies(0)
	check(field.raised_shield(guard) and guard.swing.dir==Vector2.LEFT,"Real close-range AI locks its directional shield along the bash")
	field.player = center-Vector2(62,0)
	field.slots[0] = field.seal(6)
	field.camera = field.clamp_camera(center)
	field.set_normal_cast(true)
	field._process(0)
	var pointer: Vector2 = field.screen_point(center)
	field.handle_key(KEY_Q,false,false,pointer)
	var hp: float = guard.hp
	var other_hp: float = ally.hp
	var shot := Image.create_empty(540,552,false,Image.FORMAT_RGB8) if capture else null
	var mouse := root.get_mouse_position()
	for stage in 2:
		if stage==1:
			var trace: Dictionary = field.trace_ray(field.player,Vector2.RIGHT,150,2)
			check(trace.hits.size()==1 and trace.hits[0].guarded and trace.end==center-Vector2(13,0),"Piercing preview ends on the shield, before the protected ally")
			field.armed_item = {}
			check(field.cast(0,center),"Release the inspected blade")
			field.tick_effects(0.17)
			check(guard.hp==hp and ally.hp==other_hp and field.shots.is_empty() and field.hit_labels.is_empty() and field.shot_marks.any(func(mark): return mark.get("guarded",false) and mark.p==trace.end),"Guard contact consumes a real blade, without HP damage, phantom numbers or penetration")
		if capture:
			await hover_preview(pointer)
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			var scale := Vector2(frame.get_size())/Vector2(480,270)
			var crop := frame.get_region(Rect2i(Vector2i((field.screen_point(center)-Vector2(80,45))*scale),Vector2i(Vector2(135,69)*scale)))
			crop.resize(540,276,Image.INTERPOLATE_NEAREST)
			crop.convert(shot.get_format())
			shot.blit_rect(crop,Rect2i(Vector2i.ZERO,crop.get_size()),Vector2i(0,stage*276))
	if capture:
		check(shot.save_png("res://build/shield-front.png")==OK,"Capture raised guard preview and deflection at the exact contact")
		root.warp_mouse(mouse)
	check(field.guards_projectile(guard,Vector2.RIGHT.rotated(field.BASH.arc-0.01)) and not field.guards_projectile(guard,Vector2.RIGHT.rotated(field.BASH.arc+0.01)),"Frontal angular boundary matches the raised rim")
	field.slots[1] = field.seal(0)
	check(field.cast(1,center),"Fire a nonpiercing shot along the guarded line")
	field.tick_effects(0.20)
	check(field.shots.is_empty() and guard.hp==hp and ally.hp==other_hp,"Ordinary fire is also deflected without body damage")
	field.player = center+Vector2(0,62)
	field.casts[0] = 0
	field.cast(0,center)
	field.tick_effects(0.22)
	check(guard.hp<hp and ally.hp==other_hp,"A flank shot passes the locked shield and wounds the guard")
	var wound: float = guard.hp
	check(field.cast(2,center) and guard.hp<wound and ally.hp<other_hp,"A real water area hurts both units during the brace")
	field.tick_swing(guard,field.BASH.wind)
	check(not field.raised_shield(guard) and not field.trace_ray(center-Vector2(64,0),Vector2.RIGHT,150,2).hits[0].get("guarded",false),"The shield opens as soon as the bash strikes")
	field.start_swing(guard)
	field.interrupt_action(guard,"swing")
	check(not field.raised_shield(guard),"Interrupting the bash also removes its guard")
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_wall_forge(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.state = "logistics"
	field.deploy()
	var unit: Dictionary = field.enemies[0]
	field.enemies.clear()
	field.props.clear()
	field.set_normal_cast(true)
	var joint := Vector2(396,516)
	field.player = joint-Vector2(64,0)
	check(field.cast(1,joint),"Establish a five-cell stone wall")
	var neighbor: Dictionary = field.wall_at(joint+Vector2(0,12))
	neighbor.hp = 6
	var old: Dictionary = field.wall_at(joint)
	old.hp = 4
	field.player = joint+Vector2(0,78)
	field.camera = field.clamp_camera(field.player)
	field._process(0)
	field.slots[0] = field.seal(29)
	field.energy = field.max_energy()
	var pointer: Vector2 = field.screen_point(joint)
	field.handle_key(KEY_Q,false,false,pointer)
	var cost: float = field.energy
	var before: Array = field.walls.duplicate(true)
	unit.p = joint+Vector2(24,0)
	field.enemies.assign([unit])
	var shot := Image.create_empty(132,3*76,false,Image.FORMAT_RGB8) if capture else null
	var old_mouse := root.get_mouse_position()
	for stage in 3:
		var plan: Dictionary = field.wall_plan(joint,false)
		if stage==0:
			check(not plan.blocked.is_empty() and plan.replaced==[old.box] and not field.cast(0,joint) and field.walls==before and field.energy==cost and field.casts[0]==0,"A blocked rebuild leaves every cell, hit point, mana point and cooldown untouched")
		elif stage==1:
			check(plan.blocked.is_empty() and plan.replaced==[old.box] and is_same(field.wall_at(joint),old),"Removing the occupant previews exactly the damaged crossing; preview does not rebuild it")
		else:
			var hit := InputEventMouseButton.new()
			hit.position = field.get_canvas_transform()*pointer
			hit.button_index = MOUSE_BUTTON_LEFT
			hit.pressed = true
			field._input(hit)
			var placed: Dictionary = field.wall_at(joint)
			check(not is_same(placed,old) and placed.hp==24 and placed.metal and field.walls.size()==9 and field.collision(joint,1) and is_same(neighbor,field.wall_at(neighbor.box.get_center())) and neighbor.hp==6 and not neighbor.metal,"Metal rises with collision already live; replacing the crossing preserves the neighboring stone and its damage")
			field.tick_effects(0.25)
		if capture:
			await hover_preview(pointer)
			field.art.queue_redraw()
			field.hud.queue_redraw()
			await RenderingServer.frame_post_draw
			var frame := root.get_texture().get_image()
			frame.resize(480,270,Image.INTERPOLATE_NEAREST)
			frame.convert(shot.get_format())
			shot.blit_rect(frame,Rect2i(Vector2i(field.screen_point(joint))-Vector2i(66,46),Vector2i(132,76)),Vector2i(0,stage*76))
		field.enemies.clear()
	if capture:
		shot.resize(396,684,Image.INTERPOLATE_NEAREST)
		check(shot.save_png("res://build/wall-forge.png")==OK,"Capture blocked blueprint, legal single-cell rebuild and metal crossing")
		root.warp_mouse(old_mouse)
	field.slots[0].rank=9
	field.energy=field.max_energy()
	field.casts[0]=0
	check(field.cast(0,joint) and field.forge_cells(field.slots[0]).size()==5,"Ninth-turn iron raises five independently redeemable wall cells")
	var cells:Array=field.forge_cells(field.slots[0])
	field.walls.erase(cells[0])
	var cross:Vector2=cells[1].box.get_center()
	field.coop.receive({"t":"wall","p":[cross.x,cross.y],"hp":24,"max":24,"color":"ffee77","metal":true,"owner":"ally","forge":field.slots[0].uid,"fresh":true})
	var replaced:Dictionary=field.wall_at(cross)
	check(replaced.owner=="ally" and field.forge_cells(field.slots[0]).size()==3,"Replicated wall placement replaces ownership even at identical health and position")
	var cd:float=field.casts[0]
	field.energy=0
	field.extraction=1
	check(not field.cast(0,joint) and field.swords.planted.is_empty(),"Extraction locks the second press without consuming walls")
	field.extraction=0
	check(field.request_cast(0,joint) and field.swords.planted.size()==3 and field.energy==0 and field.casts[0]==cd,"Free second press converts only three surviving original cells during cooldown")
	for i in range(2,5):
		var pos:Vector2=cells[i].box.get_center()
		check(field.wall_at(pos).is_empty() and field.swords.planted.any(func(s):return s.p==pos and s.age==0),"Wall and sword never occupy the same redeemed cell")
	check(field.walls.has(replaced) and not field.cast(0,joint) and field.swords.planted.size()==3,"Replacement survives and repeated redemption cannot mint extra swords")
	field.slots[1]=field.seal(6)
	field.slots[1].rank=9
	field.energy=field.max_energy()
	field.casts[1]=0
	check(field.cast(1,joint) and field.swords.dragons.has("") and field.swords.planted.is_empty(),"Forged swords join the same pool as scattered swords")
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_dragon_muster(field:Node,path:String) -> void:
	field.profile=Save.new(path,field.BLUEPRINTS.size())
	field.state="logistics"
	field.deploy()
	field.enemies.clear()
	field.props.clear()
	field.slots[0]=field.seal(6)
	field.slots[0].rank=9
	var aim:Vector2=field.player+Vector2.RIGHT*90
	var planned:Dictionary=field.swords.summon_plan(100,72,0)
	check(planned.count==9 and planned.take==9 and planned.cost==9,"Tap buys nine, not nine free plus all map swords")
	check(field.swords.summon_plan(100,5,0).cost==17 and field.swords.summon_plan(100,0,0).cost==27,"Existing blades cost one before forging any at three")
	var at_mark:Dictionary=field.swords.summon_plan(100,72,planned.mark)
	check(at_mark.take==72 and at_mark.fresh==0 and at_mark.cost==72 and field.swords.summon_plan(100,72,planned.mark-0.001).take==71,"The charge-bar tick is the earliest instant that buys every existing sword")
	check(field.swords.summon_plan(50,72,1).mark>1 and field.swords.summon_plan(50,72,1).take==50,"Unreachable gather-all marks never promise extra swords")
	field.energy=26
	check(not field.cast(0,aim) and field.energy==26 and field.casts[0]==0,"Insufficient mana cannot form a partial tap or enter cooldown")
	var points:Array=field.swords.scatter(aim,24,0.0)
	field.swords.sow(points,"",1,true)
	field.energy=60
	check(field.cast(0,aim) and field.energy==51 and field.swords.dragons[""].count==9 and field.swords.planted.size()==15,"Tap takes only nine real swords and leaves the other fifteen active")
	field.swords.dragons.clear()
	field.energy=61.75
	field.casts[0]=0
	check(field.cast(0,aim,{},1) and field.energy==0 and field.swords.dragons[""].count==30 and field.swords.planted.is_empty(),"Full charge spends the remaining mana; 15 recalled and 15 forged, no fractional extra sword")
	var saved:Dictionary=field.profile.data.duplicate(true)
	field.attributes[0]=10
	field.passive_totals.move=1
	var pace:float=(field.MOVE_SPEED+20)*1.12
	check_dragon_step(field,"",pace,"Agility and passive movement bonuses")
	field.profile.data.manual="metal.quill"
	field.profile.data.manual_paths={"metal.quill":["breath","stride",""]}
	pace*=1.05*1.06
	check_dragon_step(field,"",pace,"Manual pace and trained stride")
	field.slots[2]=field.seal(8)
	field.energy=100
	check(field.cast(2,aim),"Cast the wind dash after releasing the dragon")
	check_dragon_step(field,"",pace*2.2,"Sprint starts while the same dragon is airborne")
	field.waypoints.clear()
	field.advance_movement(field.sprint_left)
	check_dragon_step(field,"",pace,"Sprint expires with the caster standing still")
	field.floods.append({"briar":true,"r":45.0,"p":field.player})
	check_dragon_step(field,"",pace*.55,"Briar slowdown")
	field.floods.clear()
	field.profile.data=saved
	field.refresh_traits()
	field.swords.dragons.clear()
	field.coop.active=true
	field.coop.receive({"t":"recall","owner":"peer","from":[350,520],"p":[430,520],"power":1.,"points":[],"moveSpeed":160.})
	check_dragon_step(field,"peer",160.,"Remote dragon inherits the caster's speed at summon")
	field.coop.receive({"t":"state","left":270.,"team":[["peer",350,520,[430,520,200.]]],"foes":[]})
	check_dragon_step(field,"peer",200.,"Remote speed updates independently of the spectator")
	field.coop.active=false
	field.coop.teammates.clear()
	field.coop.ally_pose.clear()
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_dragon_step(field:Node,owner:String,pace:float,note:String) -> void:
	var dragon=field.swords.dragons[owner]
	var head:Vector2=dragon.spine[0]
	field.swords.tick(field,.05)
	var actual:=head.distance_to(dragon.spine[0])/.05
	check(absf(actual-pace*1.2)<.003,"%s: expected %.3f, got %.3f"%[note,pace*1.2,actual])

func capture_swords(field:Node) -> void:
	field.deploy()
	field.props.clear()
	field.enemies.clear()
	field.player=Vector2(960,600)
	field.camera=field.clamp_camera(field.player)
	field._process(0)
	field.notice_time=0
	field.energy=100
	var aim:Vector2=field.player+Vector2(85,-12)
	field.swords.sow(field.swords.scatter(aim,24,0.2),"",1,true)
	for sword in field.swords.planted:sword.age=1.0
	field.slots[0]=field.seal(6)
	field.slots[0].rank=9
	field.slots[2]=field.seal(8)
	field.refresh_traits()
	field.selected=0
	field.armed_item=field.slots[0]
	field.aim_started=field.clock-1.0
	var shots:=["sword-charge","white-longswords","sword-sprint"]
	for i in shots.size():
		if i==1:
			check(field.cast(0,aim,{},0.5),"Release the charged formation shown in the proof")
			field.armed_item={}
			var dragon=field.swords.dragons[""]
			for j in 46:dragon.advance(1.0/60,field.player,[],func(_e,d,_id):return d,field.movement_speed())
		elif i==2:
			check(field.cast(2,aim),"Activate the speed boost with the same dragon in flight")
			field.swords.tick(field,.05)
		field.art.refresh_stage()
		field.hud.queue_redraw()
		field.art.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var shot:=root.get_texture().get_image()
		check(shot.save_png("res://build/"+shots[i]+".png")==OK,"Captured actual sword renderer")

func check_fire_loadout(field:Node,path:String) -> void:
	field.profile=Save.new(path,field.BLUEPRINTS.size())
	field.state="logistics"
	field.deploy()
	var foe:Dictionary=field.enemies[0]
	var home:=Vector2(480,480)
	foe.p=home+Vector2(100,0)
	foe.hp=10000.0
	foe.max_hp=10000.0
	field.enemies.assign([foe])
	field.props.clear()
	field.walls.clear()
	field.player=home
	field.slots[0]=field.seal(3)
	field.slots[0].rank=9
	field.passive=field.seal(25)
	field.passive.rank=9
	field.refresh_traits()
	field.casts[0]=1
	check(not field.cast(0,foe.p) and field.fire_count==0,"Rejected casts cannot stoke the passive")
	for i in 3:
		var before:float=foe.hp
		field.casts[0]=0
		field.energy=field.max_energy()
		field.cast(0,foe.p,{},1)
		field.tick_effects(0.5)
		check(is_equal_approx(before-foe.hp,(1260 if i==2 else 420)*field.attack_power()),"Five hits converge and reset per volley; only every third paid cast uses Ninefold Fuel")
	field.passive={}
	field.refresh_traits()
	check(field.fire_count==0 and field.fuel_multiplier(3)==1,"Unequipping the passive cannot bank free powered casts")
	field.enemies.clear()
	field.slots[0]=field.seal(22)
	field.slots[0].rank=9
	for p in [home+Vector2(55,0),home+Vector2(55,84)]:
		field.energy=field.max_energy()
		field.casts[0]=0
		check(field.cast(0,p),"Plant a linked ninth-turn cinder")
	field.tick_effects(3)
	foe.p=home+Vector2(55,42)
	field.enemies.assign([foe])
	var before:float=foe.hp
	field.tick_effects(0)
	check(foe.hp==before,"Standing in a blast radius alone does not trip the smaller fuse")
	field.travel_shot({"p":home,"dir":Vector2.RIGHT,"damage":24,"color":Color.WHITE,"flame":true},80)
	field.tick_effects(0)
	check(is_equal_approx(before-foe.hp,240*field.attack_power()),"Only the first furnace has burst while the fire traverses the path")
	field.tick_effects(0.526)
	check(is_equal_approx(before-foe.hp,480*field.attack_power()) and field.floods.filter(func(f):return f.get("deployable","")=="mine").is_empty(),"One fire ray lights two mature connected cinders; each strikes exactly once")
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func capture_guise_forms(field:Node) -> void:
	field.deploy()
	var unit:Dictionary=field.enemies[0].duplicate(true)
	var boss:Dictionary=field.enemies.back().duplicate(true)
	field.player=Vector2(960,600)
	field.camera=field.clamp_camera(field.player)
	field.props.clear()
	field.chests.clear()
	field.enemies.clear()
	field._process(0)
	field.hud.hide()
	var point:Vector2=field.player+Vector2(90,0)
	var mask:Dictionary=field.seal(24)
	mask.rank=9
	field.slots[0]=mask
	field.set_normal_cast(true)
	var page:=Image.create_empty(360,192,false,Image.FORMAT_RGB8)
	var rendered:=[]
	for i in 6:
		field.props.clear()
		field.enemies.clear()
		field.chests.clear()
		match i:
			1,2:field.props.append({"p":point,"kind":i-1,"r":9,"v":2,"prop_id":300})
			3:field.chests.append({"p":point,"kind":"relic","tag":"土","open":false})
			4,5:
				var sample:Dictionary=unit if i==4 else boss
				sample.p=point
				field.enemies.append(sample)
		if i>0:
			field.casts[0]=0
			field.energy=100
			check(field.cast(0,point),"Capture an actual confirmed disguise")
		field.particles.clear()
		field.art.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var frame:=root.get_texture().get_image()
		frame.resize(480,270,Image.INTERPOLATE_NEAREST)
		var tile:=frame.get_region(Rect2i(Vector2i(field.screen_point(field.player))-Vector2i(60,74),Vector2i(120,96)))
		tile.convert(page.get_format())
		var code:=hash(tile.get_data())
		check(code not in rendered,"Each confirmed form visibly changes the caster silhouette")
		rendered.append(code)
		page.blit_rect(tile,Rect2i(0,0,120,96),Vector2i(120*(i%3),96*floori(i/3.0)))
	page.resize(720,384,Image.INTERPOLATE_NEAREST)
	check(page.save_png("res://build/guise-forms.png")==OK,"Capture hero, tree, rock, cache, patrol and boss forms")
	print("Rendered six guise samples: ",rendered.size())

func check_banks_and_guise(field:Node,path:String) -> void:
	field.profile=Save.new(path,field.BLUEPRINTS.size())
	field.state="logistics"
	field.deploy()
	var mob:Dictionary=field.enemies[0]
	field.props.clear()
	field.enemies.clear()
	var center:=Vector2(564,480)
	field.player=Vector2(480,480)
	var item:Dictionary=field.seal(4)
	field.slots[0]=item
	for rank in range(1,10):
		item.rank=rank
		field.energy=100
		field.casts[0]=0
		field.walls.clear()
		if rank==8:
			check(not field.cast(0,center) and field.energy==100 and field.casts[0]==0,"Joining earth needs an actual nearby support")
			field.props.append({"p":center+Vector2(0,36),"r":4})
		var spec:Dictionary=field.Catalog.describe(item)
		var plan:Dictionary=field.wall_plan(center,true,spec.program.get("bank",""))
		check(field.cast(0,center) and field.walls.map(func(w):return w.box)==Array(plan.tiles) and field.walls.size()==[6,6,5,3,7,11,10,3,8][rank-1],"Earth turn %d exactly instantiates its preview"%rank)
		field.props.clear()
	var src:=center+Vector2(0,24)
	var plate:Dictionary=field.wall_at(src)
	plate.hp=7
	var wreck:Vector2=center-Vector2(0,48)
	field.wall_at(wreck).hp=0
	field.tick_effects(30)
	check(field.walls.size()==7 and field.wall_at(src).hp==7 and field.wall_at(wreck).is_empty(),"Earth retains damage beyond the old timer; zero-HP tiles alone disappear")
	var cd:float=field.CAST_BUFFER*0.5
	field.casts[0]=cd
	field.energy=0
	mob.p=center
	field.enemies.assign([mob])
	check(not field.request_cast(0,src) and is_same(field.wall_at(src),plate),"Cannot close a gate on an occupant")
	field.enemies.clear()
	check(not field.request_cast(0,wreck+Vector2(0,12)) and field.queued_cast.is_empty(),"A broken pair cannot be borrowed or buffered")
	check(field.request_cast(0,src) and is_same(field.wall_at(center),plate) and plate.hp==7 and field.walls.size()==7 and field.casts[0]==cd and field.energy==0,"Moving the pair preserves damage, count, mana and cooldown")
	check(field.clear_walk(src+Vector2(-22,6),src+Vector2(22,6)) and field.wall_at(wreck).is_empty(),"New opening admits a character; old breach is not repaired")
	field.casts[0]=0
	field.energy=100
	check(field.cast(0,field.player+Vector2(0,84)) and field.door_cells(item).size()==8 and field.walls.size()==15 and not plate.has("door"),"A paid new gate retires control, not terrain, of the previous gate")
	field.walls.clear()
	field.slots[1]=field.seal(29)
	field.casts[1]=0
	check(field.cast(1,center),"Timed iron wall baseline")
	field.tick_effects(12)
	check(field.walls.is_empty(),"Earth permanence does not extend to metal")
	var mask:Dictionary=field.seal(24)
	field.slots[0]=mask
	mob.p=center
	mob.home=center
	mob.kind=0
	var other:Dictionary=mob.duplicate(true)
	other.kind=1
	var lord:Dictionary=mob.duplicate(true)
	lord.boss=true
	lord.id=9001
	lord.p=center+Vector2(0,20)
	field.enemies.assign([mob,lord])
	for rank in [5,9]:
		mask.rank=rank
		field.energy=100
		field.casts[0]=0
		check(not field.cast(0,field.player) and field.energy==100 and field.casts[0]==0,"No shape without a living model under the pointer")
		check(field.cast(0,center) and not field.guise.is_empty() and field.floods.is_empty(),"Disguise changes the player, never spawns a lure")
		check(not field.sees_player(mob,false) and field.sees_player(other,false)==(rank==5) and field.sees_player(lord,false),"Perception distinguishes kin, other species and bosses")
		if rank==5:field.damage_enemy(mob,1)
		else:field.hit_player(1)
		check(field.guise.is_empty() and field.sees_player(mob,false),"Outbound damage and incoming hits independently reveal the caster")
	field.enemies.assign([lord])
	lord.p=center
	field.casts[0]=0
	mask.rank=5
	check(not field.cast(0,center) and field.guise.is_empty(),"Borrowed Kin cannot take a boss form")
	mask.rank=9
	field.energy=100
	check(field.cast(0,center) and field.guise.boss and field.sees_player(lord,false),"A boss that watches Wild Aspect being cast can still recognize the caster")
	field.enemies.clear()
	var rock:={"p":center,"r":9,"kind":1,"v":2,"hp":90,"max_hp":90,"prop_id":700}
	field.props.append(rock)
	field.build_navigation()
	field.casts[0]=0
	field.energy=100
	check(field.cast(0,center) and field.guise.aspect=="prop" and field.guise.v==2 and field.props.size()==1,"Copy the rock variant without minting a second obstacle")
	var peer:Dictionary=mob.duplicate()
	peer.p=field.player
	check(not field.sees_player(peer,false),"An inanimate disguise also fools ordinary monsters")
	var projectile:={"p":field.player,"dir":Vector2.RIGHT,"damage":30,"color":Color.WHITE}
	check(field.travel_shot(projectile,110) and rock.hp==60 and field.guise.is_empty(),"Shot stops on rock and hurts the real obstacle while exposing the attacker")
	field.player=center-Vector2(20,0)
	field.update_interact()
	check(field.interact.kind=="obstacle","Nearby scenery has a real interaction on desktop and touch")
	field.do_interact()
	field.do_interact()
	check(rock.hp==45,"Repeated interaction cannot bypass the dismantle interval")
	var cell:=Vector2i((center/field.NAV_SIZE).floor())
	field.damage_prop(rock,45)
	field.refresh_navigation()
	check(not field.props.has(rock) and not field.collision(center,7) and not field.nav.is_point_solid(cell) and field.clear_walk(center-Vector2(25,0),center+Vector2(25,0)),"Breaking rock releases collision, ray cover and navigation")
	var chest:Dictionary=field.chests[0]
	field.player=chest.p-Vector2(45,0)
	field.casts[0]=0
	field.energy=100
	check(field.cast(0,chest.p) and field.guise.aspect=="chest" and not chest.open and field.chests.size()==field.CAMPS.size(),"Copying a resource site never opens or duplicates it")
	field.clock=field.guise.until+0.01
	field._process(0)
	check(field.guise.is_empty(),"An undamaged object disguise still expires normally")
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_spark_route(field:Node,path:String) -> void:
	field.profile=Save.new(path,field.BLUEPRINTS.size())
	field.state="logistics"
	field.deploy()
	var foe:Dictionary=field.enemies[0].duplicate(true)
	foe.kind=0
	field.enemies.clear()
	field.props.clear()
	field.walls.clear()
	var home:=Vector2(480,480)
	var aim:=home+Vector2(100,0)
	field.player=home
	field.camera=field.clamp_camera(home)
	var pointer:Vector2=field.screen_point(aim)
	var item:Dictionary=field.seal(3)
	field.slots[0]=item
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(1,10):
		item.rank=rank
		var spec:Dictionary=field.Catalog.describe(item)
		for ch in spec.name+spec.hint:check(font.has_char(ch.unicode_at(0)),"Fire skill has local glyph "+ch)
		var rays:Array=field.spark_rays(spec,aim,0)
		check(rays.size()==[3,2,3,3,2,3,3,3,5][rank-1],"Authored fire count at rank %d"%rank)
		check(spec.program.shape=="" and spec.program.signature=="","One trigger creates one volley")
		field.casts[0]=0
		field.energy=field.max_energy()
		field.shots.clear()
		check(field.cast(0,aim) and field.shots.size()==rays.size(),"Cast releases all and only advertised lanes")
		for i in rays.size():
			var ray:Dictionary=rays[i]
			var shot:Dictionary=field.shots[i]
			var preview:Dictionary=field.preview_spark(home,ray,spec)
			field.travel_shot(shot,shot.age*field.SHOT_SPEED)
			check(shot.p.distance_to(preview.points[-1])<0.01,"Rank %d live trajectory ends at the displayed endpoint"%rank)
			if rank==3:check(shot.dir.is_equal_approx(Vector2.RIGHT),"Parallel lanes stop spreading")
			if rank==4:check(is_equal_approx(home.distance_to(shot.p),248.0 if i==1 else 84.0),"Only the core has long reach")
			if rank==6:check(is_equal_approx(shot.dir.angle(),deg_to_rad((i-1)*40)),"Delayed petals open at prescribed angles")
			if rank==8:check(is_equal_approx(shot.dir.angle(),(i-1)*PI/2),"Outer fire sweeps across the corridor")
	item.rank=7
	field.walls.assign([{"box":Rect2(home+Vector2(32,-12),Vector2(5,6)),"hp":100.0}])
	var lanes:Array=field.spark_rays(field.Catalog.describe(item),aim,0)
	check(lanes[0].dir.is_equal_approx(Vector2.RIGHT) and lanes[1].dir.is_equal_approx(Vector2.RIGHT) and lanes[2].dir.y>0,"Only the obstructed flank joins the center")
	field.walls.clear()
	item.rank=5
	var spec:Dictionary=field.Catalog.describe(item)
	foe.p=aim
	foe.hp=500
	foe.max_hp=500
	field.enemies.append(foe)
	for cover in [false,true]:
		field.walls.clear()
		if cover:field.walls.append({"box":Rect2(home+Vector2(16,-17),Vector2(5,9)),"hp":999.0,"ttl":10.0})
		field.shots.clear()
		field.casts[0]=0
		field.energy=field.max_energy()
		var before:float=foe.hp
		var expected:=1 if cover else 2
		var predicted:=0
		for ray in field.spark_rays(spec,aim,0):
			predicted+=field.preview_spark(home,ray,spec).contacts.size()
		field.cast(0,aim)
		field.tick_effects(1)
		check(predicted==expected and is_equal_approx(before-foe.hp,expected*49*field.attack_power()),"Shears independently hit their crossing; cover on the first leg removes exactly one hit")
	field.walls.clear()
	field.enemies.clear()
	item.rank=9
	field.selected=0
	var original_modes:Array=field.mix_panel.saved_modes.duplicate()
	field.mix_panel.saved_modes[0]=false
	field.energy=field.max_energy()
	field.casts[0]=0
	field.shots.clear()
	field.select_cast(0,pointer)
	field.clock+=1
	check(field.shots.is_empty() and not field.release_focus_key(KEY_W,pointer),"Holding focus or releasing a different key does not spend")
	var cursor_ray:Vector2=home.direction_to(field.cast_pointer(pointer,item))
	check(field.release_focus_key(KEY_Q,pointer) and field.shots.size()==5 and field.shots.all(func(s):return s.dir.is_equal_approx(cursor_ray)),"Quick focus fires five aligned contacts on releasing its own key")
	field.mix_panel.saved_modes[0]=true
	field.casts[0]=0
	field.energy=field.max_energy()
	field.shots.clear()
	field.select_cast(0,pointer)
	check(not field.release_focus_key(KEY_Q,pointer) and field.shots.is_empty(),"Normal cast waits for click instead of key release")
	field.clock+=0.45
	var click:=InputEventMouseButton.new()
	click.position=field.get_canvas_transform()*pointer
	click.button_index=MOUSE_BUTTON_LEFT
	click.pressed=true
	field._input(click)
	check(field.shots.size()==5 and is_equal_approx(absf(cursor_ray.angle_to(field.shots[0].dir)),deg_to_rad(16)),"A half-focused normal click retains exactly half the initial angle")
	field.profile.data.manual="fire.ember"
	field.profile.data.manuals={"fire.ember":0}
	field.energy=field.max_energy()
	field.casts[0]=0.04
	field.shots.clear()
	field.select_cast(0,pointer)
	field.clock+=0.675
	check(field.request_cast(0,aim) and is_equal_approx(field.queued_cast.focus,0.75),"Cast buffer snapshots the released angle")
	field.armed_item={}
	field.simulate(0.05)
	check(field.shots.size()==5 and is_equal_approx(field.repeat_casts.back().focus,0.75),"Buffered shot transfers exactly that angle to cultivation repeat")
	field.shots.clear()
	field.tick_effects(0.3)
	check(field.shots.size()==5 and is_equal_approx(absf(field.shots[0].dir.angle()),deg_to_rad(8)),"The second volley cannot read a later or cleared aim state")
	field.profile.data.manual=""
	var touch_before:bool=field.touch_controls
	var phone_before:bool=field.mix_panel.saved_phone_modes[0]
	field.touch_controls=true
	var button:Vector2=field.hud.skill_rect(0).get_center()
	for normal in [false,true]:
		field.mix_panel.saved_phone_modes[0]=normal
		field.energy=field.max_energy()
		field.casts[0]=0
		field.shots.clear()
		field.touch_field_input(button,true)
		field.clock+=1
		check(field.shots.is_empty() and field.touch_aim_drag,"Mobile focus waits even for a quick-mode skill button")
		field.touch_field_input(field.thumb_cancel_center(),false)
		check(field.shots.is_empty() and field.casts[0]==0 and field.energy==field.max_energy(),"Moving onto mobile cancel and releasing never spends")
		field.touch_field_input(button,true)
		field.clock+=1
		field.touch_field_input(button+Vector2.RIGHT*field.THUMB_RANGE,false)
		check(field.shots.size()==5 and field.shots.all(func(s):return s.dir.is_equal_approx(Vector2.RIGHT) and s.heat==1),"Full touch drag releases one focused volley")
	field.touch_controls=touch_before
	field.mix_panel.saved_phone_modes[0]=phone_before
	field.shots.clear()
	foe.p=home+Vector2(64,0)
	foe.hp=500
	foe.flash=0.0
	field.enemies.assign([foe])
	field.coop.active=true
	field.coop.receive({"t":"fx","color":"ffaa00","p":[aim.x,aim.y],"from":[home.x,home.y],"sparks":[[0,192,32,0]]})
	field.tick_effects(0.5)
	check(foe.hp==500 and foe.flash==0 and field.shots.is_empty(),"A teammate sees a stopped projectile but never applies its hit twice")
	field.coop.active=false
	field.mix_panel.saved_modes=original_modes
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_fold_route(field:Node,path:String) -> void:
	field.profile=Save.new(path,field.BLUEPRINTS.size())
	field.state="logistics"
	field.deploy()
	var unit:Dictionary=field.enemies[0].duplicate(true)
	field.enemies.clear()
	field.props.clear()
	field.walls.clear()
	var home:=Vector2(480,480)
	var item:Dictionary=field.seal(13)
	field.slots[0]=item
	var aim:=home+Vector2(60,0)
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(1,10):
		item.rank=rank
		field.player=home
		field.casts[0]=0
		field.energy=field.max_energy()
		field.anchors.clear()
		field.walls.clear()
		field.enemies.clear()
		if rank==3:
			check(not field.cast(0,aim) and field.energy==field.max_energy() and field.casts[0]==0,"Threshold jump cannot be used on open ground")
			field.walls.append({"box":Rect2(home+Vector2(22,-12),Vector2(12,24))})
		elif rank==6:
			check(not field.cast(0,aim),"Flank requires a real target")
			unit.p=aim
			field.enemies.append(unit)
		var spec:Dictionary=field.Catalog.describe(item)
		for ch in spec.name+spec.hint:check(font.has_char(ch.unicode_at(0)),"Fold description renders "+ch)
		var preview:Dictionary=field.blink_landing(0,item,aim)
		var point:Vector2=home+[Vector2(60,0),Vector2(60,0),Vector2(60,0),Vector2(108,0),Vector2(60,0),Vector2(82,0),Vector2(60,0),Vector2(60,0),Vector2.ZERO][rank-1]
		check(preview.point==point and preview.blocker=="" and field.cast(0,aim),"Rank %d casts at its advertised point"%rank)
		check(field.player==(home if rank in [5,8,9] else point) and field.floods.is_empty() and field.echoes.is_empty(),"No inherited AOE; only marking forms stay put")
		if not rank in [2,5,7,8,9]:
			check(field.anchors.is_empty(),"Single step leaves no second action")
			continue
		field.energy=0
		var second:Vector2=home
		if rank==5:
			second=aim
			field.player=home-Vector2(160,0)
			check(not field.cast(0,home) and field.anchors.has(0),"A booked crossing keeps its place while out of range")
			field.player=home
		elif rank==7:second=aim+Vector2(0,60)
		elif rank==8:
			field.player=aim+Vector2(10,30)
			second=aim-Vector2(10,30)
		elif rank==9:
			field.tick_effects(30)
			field.player=home+Vector2(690,0)
			field.extraction=0.1
			check(not field.cast(0,aim) and field.anchors.has(0),"Home gate cannot bypass extraction channel")
			field.extraction=0
		field.walls.assign([{"box":Rect2(second-Vector2(5,5),Vector2(10,10))}])
		var pointer:Vector2=field.player+Vector2(0,200)
		check(not field.cast(0,pointer) and field.anchors.has(0),"Occupied exact endpoint denies second action without consuming gate")
		field.walls.clear()
		check(field.blink_landing(0,item,pointer).point==second and field.cast(0,pointer) and field.player==second and field.energy==0 and not field.anchors.has(0),"Second action %d uses exact preview, costs zero and closes once"%rank)
		if rank==9:check(field.casts[0]==20,"Cooldown restarts on successful homecoming")
	item.rank=9
	field.energy=field.max_energy()
	field.casts[0]=0
	field.cast(0,aim)
	check(field.move_item(0,3)=="" and field.anchors.is_empty(),"Stowing the physical seal closes its indefinite door")
	field.slots[0]=item
	field.bag[0]={}
	field.coop.active=true
	field.coop.fold_supported=false
	field.energy=field.max_energy()
	field.casts[0]=0
	check(not field.cast(0,home) and field.energy==field.max_energy(),"Old room protocol cannot charge for an unavailable return")
	field.coop.fold_supported=true
	field.player=home
	check(field.cast(0,home),"Register local mark before room response")
	field.coop.receive({"t":"fold_denied","op":"mark","uid":item.uid,"slot":0,"message":"不同步"})
	check(field.energy==field.max_energy() and field.casts[0]==0 and field.anchors.is_empty(),"Registration denial refunds mana and closes only the rejected mark")
	check(field.cast(0,home),"Second registration can retry")
	field.player=home+Vector2(690,0)
	check(field.cast(0,aim) and field.player!=home and field.move_item(0,3)!="","No optimistic teleport or loadout swap while room checks the door")
	field.coop.receive({"t":"fold_denied","op":"back","uid":item.uid,"slot":0,"message":"门址被占"})
	check(field.anchors.has(0) and field.coop.fold_wait==0,"Return denial unlocks input and preserves marker")
	field.cast(0,aim)
	field.coop.receive({"t":"folded","slot":0,"uid":item.uid,"p":[home.x,home.y]})
	check(field.player==home and field.anchors.is_empty() and field.casts[0]==20,"Only the room confirmation completes the cooperative return")
	field.coop.active=false
	field.coop.fold_supported=false
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_wind_runup(field:Node,path:String) -> void:
	field.profile=Save.new(path,field.BLUEPRINTS.size())
	field.state="logistics"
	field.deploy()
	field.props.clear()
	field.walls.clear()
	field.enemies.clear()
	field.floods.clear()
	field.slots[0]=field.seal(8)
	field.slots[0].rank=9
	field.player=Vector2(480,480)
	var home:Vector2=field.player
	var normal:float=field.movement_speed()
	check(field.cast(0,home+Vector2(420,0)) and field.movement_speed()==normal,"Runup begins at ordinary ground speed")
	field.advance_movement(1.3)
	check(is_equal_approx(field.movement_speed(),3*normal) and field.floods.is_empty(),"An uninterrupted run builds speed without spawning a damaging or slowing field")
	field.route_to(field.player+Vector2(0,240))
	field.advance_movement(1.0/60.0)
	check(field.movement_speed()<normal*1.2,"A right-angle turn spends the accumulated speed")
	field.advance_movement(0.35)
	field.waypoints.clear()
	field.advance_movement(0.1)
	check(field.movement_speed()==normal and field.sprint_left>0,"Stopping loses momentum even inside the four-second window")
	field.route_to(field.player+Vector2(240,0))
	field.advance_movement(0.2)
	check(field.movement_speed()>normal,"The same cast can start gaining ground again")
	field.advance_movement(4)
	check(field.wind_stride.rank==0 and field.movement_speed()==normal,"Expired stance grants no lingering movement buff")
	field.finish("escaped")
	DirAccess.remove_absolute(path)

func check_wire_route(field:Node,prototype:Dictionary) -> void:
	var home:=Vector2(450,500)
	var at:=home+Vector2(48,0)
	field.player=home
	field.enemies.clear()
	for offset in [Vector2.ZERO,Vector2(10,18),Vector2(48,0),Vector2(80,0)]:
		var unit:=prototype.duplicate(true)
		var n:int=field.enemies.size()
		unit.merge({"id":n,"kind":0,"hp":200.0,"max_hp":200.0,"p":at+offset,"flash":0},true)
		field.enemies.append(unit)
	field.enemies[2].hp=180
	field.enemies[2].max_hp=400
	field.enemies[3].hp=350
	field.enemies[3].max_hp=600
	var expected:=[[0,1,2],[0,1],[0,2,1],[0,2,3],[0,2,3],[0,2,3],[0,1,0],[0,1,2],[0,1,2]]
	var font:Font=load("res://fonts/game-ui.ttf")
	for rank in range(1,10):
		field.slots[0].rank=rank
		var program:Dictionary=field.Catalog.describe(field.slots[0]).program
		for ch in program.name+program.summary+"引落雷份":
			check(font.has_char(ch.unicode_at(0)),"Offline UI font covers "+ch)
		var plan:Dictionary=field.chain_plan(home,at,program.get("wire",""))
		check(plan.targets.map(func(e):return e.id)==expected[rank-1],"Rank %d predicts its authored conduction path"%rank)
		check(program.shape=="" and program.signature=="" and program.weave.is_empty(),"A wire is a replacement, not a field plus a second arc")
		var before:Array=field.enemies.map(func(e):return e.hp)
		var losses:Array=[0.0,0.0,0.0,0.0]
		for i in plan.targets.size():losses[plan.targets[i].id]+=plan.hits[i]*field.attack_power()
		field.energy=field.max_energy()
		field.casts[0]=0
		field.arcs.clear()
		check(field.cast(0,at) and field.arcs.size()==1,"The entire cast is one discharge")
		for i in 4:
			check(is_equal_approx(before[i]-field.enemies[i].hp,losses[i]),"Live wire damage agrees with rank %d preview, including the untouched conductors"%rank)
			field.enemies[i].hp=before[i]
	field.enemies.resize(2)
	check(field.chain_plan(home,at,"isolated").hits==[32,64] and field.chain_plan(home,at,"terminal").hits==[0,84],"Two opponents share the budget or relay it according to the spell")
	field.coop.active=true
	var hp:float=field.enemies[0].hp
	field.coop.receive({"t":"fx","from":[home.x,home.y],"p":[at.x,at.y],"color":"f6ed8b","links":[[at.x,at.y,0],[at.x+50,at.y,84]]})
	field.coop.active=false
	check(field.arcs.back().loads==[0,84] and not field.arcs.back().hand and field.enemies[0].hp==hp,"Remote relay displays the same path and its heavy endpoint without striking a second time")
	check(field.chain_plan(home,at,"climb").hits==[14],"Ascending charge cannot jump sideways between equals")
	field.enemies[0].hp=1
	var path:PackedVector2Array=field.cast_chain(home,at,1.0,Color.GOLD,true,"return_arc")
	check(path.size()==4 and field.enemies[0].hp==-15 and field.enemies[1].hp==178,"Return discharge does not hit a corpse again or redirect its heavy strike")
	field.enemies[0].hp=200
	field.enemies[1].p=at+Vector2(112,0)
	check(field.chain_plan(home,at,"bridge").targets.size()==2 and field.chain_plan(home,at,"isolated").hits==[96],"Only the bridge reaches a conductor exactly 112 away; an isolated target takes the whole storm")
	field.enemies[1].p.x+=1
	check(field.chain_plan(home,at,"bridge").hits==[22] and field.chain_plan(home,at,"return_arc").hits==[16] and field.chain_plan(home,at,"terminal").hits==[84],"Broken bridge and broken circuit do not invent a target; terminal still resolves")
	field.enemies.clear()
	check(field.chain_plan(home,at,"isolated").hits.is_empty(),"Without an initial contact no budget is spent")

func check_wall_tiles(field: Node) -> void:
	field.player = field.SPAWN
	field.slots[1] = field.seal(1)
	field.walls.clear()
	field.shots.clear()
	field.casts[1] = 0.0
	field.energy = 100.0
	var junction := Vector2(396, 516)
	check(field.cast(1, junction), "Build an initial tile wall")
	var crossing: Dictionary = field.wall_at(junction)
	var neighbor: Dictionary = field.wall_at(junction + Vector2(0, 12))
	crossing.hp = 5.0
	neighbor.hp = 11.0
	field.player = junction + Vector2(0, 70)
	field.casts[1] = 0.0
	check(field.cast(1, junction), "Perpendicular wall can overlap the existing wall")
	check(field.walls.size() == 9 and field.wall_at(junction).hp == 24.0 and field.wall_at(junction + Vector2(0, 12)).hp == 11.0, "Only the overlapping tile is replaced with full health")
	field.slots[0] = field.seal(0)
	field.casts[0] = 0.0
	check(field.cast(0, junction), "Fire at the lower section of the wall")
	for i in 12:
		field.tick_effects(0.025)
	check(field.walls.size() == 8 and field.wall_at(junction).hp == 24.0, "An impact destroys only the wall tile it hits")
	field.player = field.SPAWN
	var target := Vector2(440, 536)
	var blocked_target := Vector2(396, 528)
	check(not field.collision(target, 7.0) and field.collision(Vector2(396, 528), 7.0), "Detour test uses a clear destination beyond a wall")
	field.route_to(blocked_target,true)
	var fallback: Vector2 = field.waypoints[-1]
	check(field.collision(blocked_target, 7.0) and not field.collision(fallback, 7.0), "A blocked destination resolves to a walkable point")
	if "--preview" in OS.get_cmdline_user_args():
		field.camera = field.clamp_camera(field.player)
		field._process(0.0)
		field.art.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/wall-order.png")==OK,"Render requested blocked point and corrected move order together")
	field.route_to(target)
	var start: Vector2 = field.player
	var turns: PackedVector2Array = field.waypoints.duplicate()
	var prev := start
	for turn in turns:
		check(field.clear_walk(prev,turn),"Every smoothed corner has full body clearance")
		prev = turn
	var travel: float = start.distance_to(turns[0])+1.5
	field.follow_route(travel/field.movement_speed())
	check(field.waypoint>0 and field.player.distance_to(turns[0])>1,"Player spends leftover movement in the same frame as a turn")
	var single: Vector2 = field.player
	field.player = start
	field.route_to(target)
	for n in 12:
		field.follow_route(travel/(12*field.movement_speed()))
	check(field.player.distance_to(single)<0.02,"Splitting time across frames yields the same position past a corner")
	for i in 180:
		field.follow_route(0.033)
	check(field.player.distance_to(target) < 3.0, "Point movement goes around constructed wall tiles")
	field.player = start
	var close := start+Vector2(2,-1)
	field.route_to(close)
	check(field.waypoints==PackedVector2Array([close]),"Tiny open-ground click never detours to a cell center")
	field.follow_route(0.15)
	check(field.player.distance_to(close)<0.001,"Tiny retarget reaches the exact requested pixel")
	field.route_to(close)
	field.follow_route(0.10)
	check(field.player==close and not field.walking,"Clicking one's own feet neither changes heading nor starts a step")
	field.player = start
	field.route_to(target)
	var revision: int = field.route_revision
	var saved_walls: Array = field.walls.duplicate()
	field.walls.clear()
	field.nav_dirty = true
	check(field.route_points(target,false)==PackedVector2Array([target]),"Wind indicator immediately uses newly opened ground")
	check(not field.nav_dirty and field.nav_revision!=revision,"Preview refreshes map once without consuming the current order's need to reroute")
	field.follow_route(0.01)
	check(field.route_revision==field.nav_revision and field.waypoints==PackedVector2Array([target]),"Active movement independently replans after an aim preview")
	field.walls.assign(saved_walls)
	field.nav_dirty = true
	field.player = field.SPAWN
	field.slots[0] = field.seal(15)
	field.casts[0] = 0.0
	field.energy = 100.0
	check(field.cast(0, target), "Activate wind flight")
	var crossed := false
	for i in 30:
		field.follow_route(0.033)
		crossed = crossed or field.collision(field.player, 7.0)
	check(crossed and field.player.distance_to(target) < 3.0, "Flight crosses terrain rather than using the ground route")
	field.fly_left = 0.0
	field.waypoints.clear()
	field.player = junction + Vector2(0, 70)

func check_full_backpack(field: Node) -> void:
	field.player = field.CAMPS[0]
	for i in 3:
		field.take(field.seal(3 + i), field.player)
	var previous: Dictionary = field.bag[1]
	field.update_interact()
	field.handle_key(KEY_F)
	var ground: Dictionary = field.nearby_at(field.hud.ground_rect().position + Vector2(4, 4))
	check(not ground.is_empty() and field.chests[0].open, "Full backpack still opens chests and exposes the drop in the nearby list")
	var point: Vector2 = field.hud.ground_rect().position + Vector2(4, 4)
	check(field.hud.ground_preview_at(point) == ground.item, "Hover resolves the exact ground item's details")
	check(field.hud.ground_preview_at(point + Vector2(0, 16)).is_empty(), "Empty list rows show no tooltip")
	field.pickup_drag = ground
	check(field.hud.ground_preview_at(point).is_empty(), "Tooltip hides while dragging the item")
	field.pickup_drag = {}
	field.handle_key(KEY_TAB)
	check(field.inventory.ground_preview_at(field.inventory.ground_rect().position + Vector2(4, 4)) == ground.item, "Inventory lists provide the same details")
	field.handle_key(KEY_TAB)
	field.swap_ground_item(ground, 1)
	check(field.bag_count() == 3 and field.bag[1].uid == ground.item.uid, "Ground loot replaces the item in the target backpack slot")
	check(field.nearby_drops().any(func(drop): return drop.item.uid == previous.uid), "Replaced loot remains nearby")
	field.handle_key(KEY_2, true)
	check(field.hot_swap == -1, "Ctrl chords no longer arm backpack swaps")
	field.handle_key(KEY_2)
	field.handle_key(KEY_ESCAPE)
	check(field.hot_swap == -1 and field.state == "play", "Esc cancels the selected slot without pausing")
	field.handle_key(KEY_2)
	field.handle_key(KEY_W)
	check(field.slots[1].uid == ground.item.uid and field.hot_swap == -1, "Tap number then W to equip")

func check_ground_pile(field: Node, preview: bool) -> void:
	var before: Array = field.drops.duplicate()
	var old_bag: Array = field.bag.duplicate()
	var origin: Vector2 = field.player
	field.drops.clear()
	for i in 13:
		var item: Dictionary = field.seal(3+i%6)
		item.rank = 1+floori(i/6.0)
		field.drops.append({"item":item,"p":origin})
	field.ground_offset = 0
	var rect: Rect2 = field.ground_list_rect()
	var point := rect.position+Vector2(4,4)
	check(not field.browse_ground(Vector2(10,90),MOUSE_BUTTON_WHEEL_DOWN) and field.ground_offset==0,"World scroll never changes the loot selection")
	check(field.browse_ground(point,MOUSE_BUTTON_WHEEL_DOWN) and field.nearby_at(point)==field.drops[1],"Mouse wheel scrolls exactly one visible drop")
	field.browse_ground(field.hud.ground_arrow(rect,1).get_center(),MOUSE_BUTTON_LEFT)
	check(field.ground_offset==6 and field.nearby_at(point+Vector2(0,96))==field.drops.back(),"Field pager reaches the final entry without blank rows")
	field.set_inventory(true)
	rect = field.ground_list_rect()
	point = rect.position+Vector2(4,4)
	check(field.inventory.ground_preview_at(point).uid==field.drops[6].item.uid,"Tab retains the first visible UID at the previous offset")
	for i in 8:
		field.browse_ground(point,MOUSE_BUTTON_WHEEL_DOWN)
	var last: Dictionary = field.drops.back()
	check(field.inventory.ground_preview_at(point+Vector2(0,16)).uid==last.item.uid,"Two-row inventory can inspect the last UID")
	field.pickup_drag = last
	field.browse_ground(point,MOUSE_BUTTON_WHEEL_UP)
	check(field.ground_offset==11 and field.pickup_drag==last,"Scrolling cannot change the item being dragged")
	field.handle_key(KEY_ESCAPE)
	check(field.pickup_drag.is_empty() and field.inventory_open,"Escape cancels the drag without closing the inventory")
	field.set_inventory(false)
	rect = field.ground_list_rect()
	point = rect.position+Vector2(4,4)
	field.nearby_at(point)
	check(field.ground_offset==6 and field.hud.bag_at(Vector2(392,240))==-1,"Expanded view reclamps correctly and bag gutters reject drops")
	var outgoing: Dictionary = field.seal(12)
	field.bag[1] = outgoing
	var old_mouse := root.get_mouse_position()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	if preview:
		root.warp_mouse(point+Vector2(0,96))
		await process_frame
		var old_cd: float = field.casts[0]
		field.casts[0] = 0.08
		field.request_cast(0,field.player+Vector2(60,0))
		check(not field.queued_cast.is_empty(),"Arm a buffered skill before dragging loot")
		click.pressed = true
		click.position = point+Vector2(0,96)
		field._input(click)
		check(field.pickup_drag==last and field.queued_cast.is_empty(),"Native pickup press takes the exact row and cancels its pending combat command")
		field.casts[0] = old_cd
		root.warp_mouse(Vector2(407,248))
		await process_frame
		field._process(0.0)
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/loot-swap.png")==OK,"Capture overflow paging and exact drop trade")
	else:
		field.pickup_drag = last
	field.player = origin+Vector2(85,0)
	field.swap_ground_item(last,1)
	check(field.bag[1].uid==outgoing.uid and field.drops.has(last),"Running out of range while dragging cannot spend either item")
	field.player = origin
	if preview:
		click.pressed = false
		click.position = Vector2(407,248)
		field._input(click)
		check(field.pickup_drag.is_empty(),"Native pointer release ends the exchange")
		root.warp_mouse(old_mouse)
	else:
		field.swap_ground_item(last,1)
	check(field.bag[1].uid==last.item.uid and field.drops.back().item.uid==outgoing.uid and field.drops.size()==13,"Swap exchanges exactly two UIDs at the same list position")
	field.pickup_drag = {}
	field.player = field.GATES[0]+Vector2(5,0)
	field.drops.append({"p":field.player,"item":field.seal(7)})
	field.update_interact()
	check(field.bag_count()==3 and field.interact.kind=="gate","An uncollectable full-bag item cannot mask a nearby extraction gate")
	field.player = origin
	field.drops.assign(before)
	field.bag.assign(old_bag)
	field.ground_offset = 0

func check_new_elements(field: Node) -> void:
	var start: Vector2 = field.SPAWN
	var target := start + Vector2(0, 64)
	var enemy: Dictionary = field.enemies[0]
	for id in range(6, 15):
		field.player = start
		field.energy = 100.0
		field.health = 60.0
		field.slots[0] = field.seal(id)
		field.casts[0] = 0.0
		enemy.p = target if id in [9, 12] else start + Vector2(-70, 30)
		enemy.hp = 42.0
		check(field.cast(0, target), "New element casts: %d" % id)
		if id == 13:
			check(field.player.distance_to(start) > 30.0, "Space immediately relocates the hero")
		if id == 8:
			check(field.player == start and field.sprint_left > 0, "Wind sprints instead of teleporting")
		if id in [10, 12]:
			check(field.health > 60.0, "Recovery seal heals the hero")
		if id == 9:
			check(not field.arcs.is_empty() and enemy.hp < 42.0, "Lightning selects and damages a target")
		if id in [7, 11, 14]:
			check(not field.floods.is_empty() and field.floods[-1].has("color"), "Control seal creates an elemental zone")
	var initial: float = field.movement_speed()
	field.slots[0] = field.seal(17)
	field.refresh_traits()
	check(field.passive_totals.has("move") and field.movement_speed() > initial, "Equipped passive seal changes movement")
	var passive: Dictionary = field.slots[0]
	field.slots[0] = field.seal(0)
	field.sealed = passive
	field.refresh_traits()
	var locked_stats: Array = field.attributes.duplicate()
	var energy: float = field.energy
	check(field.passive_totals.get("move",0)==1 and not field.cast(3,target) and field.energy==energy and field.cast_feedback.message=="被动已生效，无需施放","A sealed passive works automatically; R spends no energy")
	field.sealed = {}
	field.refresh_traits()
	for attr in field.seal_attributes(passive):
		check(locked_stats[attr]-field.attributes[attr]==field.seal_attributes(passive)[attr],"A sealed passive supplies each listed attribute exactly once")
	field.sealed = field.Catalog.node_item(21,9,0)
	field.sealed.uid = "sealed-cast-passive"
	field.refresh_traits()
	field.floods.clear()
	field.casts[0] = 0
	field.energy = 100
	field.passive_proc_wait = 0
	check(field.cast(0,target) and field.sap.rank==9 and field.floods.is_empty(),"Sealed sap gathers personal mana balls; casting no longer creates healing fields")
	field.sealed = field.Catalog.node_item(20,9,0)
	field.refresh_traits()
	field.floods.clear()
	field.casts[0]=0.0
	field.energy=100
	field.passive_proc_wait=0
	check(field.cast(0,target) and field.passive_totals.get("clock_rank",0)==9 and field.floods.is_empty(),"A sealed master clock reallocates time instead of stacking an on-cast field")
	field.sealed = {}
	field.refresh_traits()

func check_crafting(field: Node, path: String) -> void:
	var store := Save.new(path, field.BLUEPRINTS.size())
	var main: Dictionary = field.seal(3)
	var first: Dictionary = field.seal(4)
	var second: Dictionary = field.seal(5)
	var next := store.data.duplicate(true)
	main.erase("rank")
	main.power = 1.19
	next.erase("known")
	next.vault.append_array([main, first, second])
	check(store.commit(next) == OK, "Create legacy crafting test inventory")
	store = Save.new(path, field.BLUEPRINTS.size())
	check(store.error == OK and Craft.rank_of(store.find_item(main.uid)) == 1 and store.data.known.is_empty(), "Existing saves load as rank one with no discovered recipes")
	check(not store.find_item(main.uid).has("power") and not first.has("power"), "Existing and new seals do not carry a roll")
	var probe := RandomNumberGenerator.new()
	for seed in 2000:
		probe.seed = seed
		var a := probe.randf()
		var b := probe.randf()
		var c := probe.randf()
		if a < 0.15 and b >= 0.15 and b < 0.50 and c >= 0.50:
			store.craft_rng.seed = seed
			break
	var rejected := store.craft(main.uid, [first.uid, second.uid])
	check(rejected.contains("配方不匹配") and store.find_item(main.uid).is_empty(), "Wrong count can destroy a material")
	check(store.find_item(first.uid) == first and store.find_item(second.uid) == second, "Surviving ordinary materials remain unchanged")
	check(store.data.known.is_empty(), "Failed guesses cannot reveal a recipe")
	var high: Dictionary = field.seal(9)
	high.rank = 8
	high.wear = Craft.wear_limit(high)-1
	var key := Craft.key_for(high.id, high.rank)
	var rule := Craft.recipe(key)
	var materials: Array = []
	var ids: Array = []
	for ingredient in rule.ingredients:
		var item: Dictionary = field.seal(ingredient.id)
		item.rank = ingredient.rank
		materials.append(item)
		ids.append(item.uid)
	check(materials.size() == 3, "A high recipe requires variable material count")
	var setup := store.data.duplicate(true)
	var batch := [high] + materials
	setup.vault.append_array(batch)
	check(store.commit(setup) == OK, "Add high-tier materials")
	for seed in 1000:
		probe.seed = seed
		if probe.randf() >= Craft.success_rate(high.rank) and probe.randf()<Craft.LEGEND_WEAR_CHANCE:
			store.craft_rng.seed = seed
			break
	var prior = field.profile
	var ui = field.logistics
	var visible_before: bool = ui.visible
	field.profile = store
	ui.report_open = false
	ui.set_mode(1)
	ui.material_slots = [high.uid]+ids
	var saved_data := store.data.duplicate(true)
	var rng_before: int = store.craft_rng.state
	ui.handle_key(KEY_ENTER)
	check(ui.craft_sheet.key=="" and not ui.craft_sheet.done and ui.craft_risk(high)=="35% 耗尽消失","Review discloses last durability without confirming a secret valid recipe")
	ui.handle_click(ui.FILTER.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_key(KEY_ESCAPE)
	check(ui.craft_sheet.is_empty() and ui.search.visible and not ui.filter_open and store.data==saved_data and store.craft_rng.state==rng_before,"Cancel leaves slots, RNG, knowledge and materials untouched")
	ui.combine()
	var changed := store.data.duplicate(true)
	for item in changed.vault:
		if item.uid==high.uid:
			item.wear -= 1
	check(store.commit(changed)==OK,"Prepare changed durability on the same UID")
	ui.confirm_craft()
	check(ui.craft_sheet.is_empty() and store.craft_rng.state==rng_before and store.data==changed,"A new durability state cannot use an obsolete confirmation")
	check(store.commit(saved_data)==OK,"Restore known wear for the destructive trial")
	ui.combine()
	if "--preview" in OS.get_cmdline_user_args():
		ui.show()
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/craft-review.png")==OK,"Capture sealed formula and individual legendary risks")
	store.path = "user://missing-%d/crafting.cfg"%OS.get_process_id()
	ui.confirm_craft()
	check(not ui.craft_sheet.done and ui.craft_sheet.note.contains("未保存") and store.data==saved_data and store.craft_rng.state==rng_before,"Failed save preserves resources and retries the same rolls")
	store.path = path
	ui.confirm_craft()
	check(ui.craft_sheet.done and not ui.craft_sheet.success and ui.craft_outcome(0)=="耐久耗尽 · 消失" and ui.craft_sheet.note.contains("配方正确") and not store.data.known.has(key) and not Save.new(path,field.BLUEPRINTS.size()).data.known.has(key),"Failed trials show the actual broken legendary without granting recipe knowledge")
	if "--preview" in OS.get_cmdline_user_args():
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/craft-receipt.png")==OK,"Capture per-material failure outcomes")
	ui.handle_key(KEY_ENTER)
	var retry := store.data.duplicate(true)
	for item in batch:
		retry.vault = retry.vault.filter(func(existing): return existing.uid != item.uid)
	retry.vault.append_array(batch)
	check(store.commit(retry) == OK, "Restore crafted ingredients for successful-roll test")
	for seed in 1000:
		probe.seed = seed
		if probe.randf() < Craft.success_rate(high.rank):
			store.craft_rng.seed = seed
			break
	ids.reverse()
	ui.material_slots = [high.uid]+ids
	ui.combine()
	ui.confirm_craft()
	check(ui.craft_sheet.done and ui.craft_sheet.success and ui.craft_sheet.note=="新配方已收录" and ui.craft_outcome(1)=="已消耗","Successful manual trial with reordered materials learns the formula and accounts for each UID")
	ui.book_kind = 2
	ui.handle_click(ui.CRAFT_CANCEL.get_center(),MOUSE_BUTTON_LEFT)
	check(ui.mode==2 and ui.book_page>=0 and ui.pinned_key==key and ui.zoom_book and ui.craft_sheet.is_empty(),"Discovery receipt opens its exact atlas node even after an incompatible filter")
	ui.book_element = 0
	ui.book_kind = 0
	ui.visible = visible_before
	ui.set_mode(0)
	field.profile = prior
	var loaded := Save.new(path, field.BLUEPRINTS.size())
	check(loaded.error == OK and loaded.find_item(high.uid).rank == 9 and loaded.data.known.has(key), "Nine-turn rank and recipe knowledge persist")
	check(ids.all(func(uid): return loaded.find_item(uid).is_empty()), "Successful crafting consumes every catalyst")
	check(loaded.craft(high.uid, [second.uid]).contains("九转"), "Nine-turn gear cannot upgrade past the cap")
	DirAccess.remove_absolute(path)

func check_legendary(field: Node, path: String) -> void:
	var store := Save.new(path, field.BLUEPRINTS.size())
	var seven: Dictionary = field.seal(7)
	check(not Craft.legendary({"rank": 5}) and Craft.legendary({"rank": 6}) and Craft.wear_limit({"rank": 6}) == 3, "Six is the first legendary rank and lasts three marks")
	seven.rank = 7
	seven.wear = 2
	var nine: Dictionary = field.seal(7)
	nine.rank = 9
	nine.wear = 0
	var normal: Dictionary = field.seal(8)
	var feather: Dictionary = field.seal(17)
	feather.rank = 6
	var shell_seal: Dictionary = field.seal(18)
	shell_seal.rank = 6
	var next := store.data.duplicate(true)
	var fifth:Dictionary=field.seal(6)
	fifth.rank=9
	next.vault.append_array([seven, nine, normal, feather, shell_seal, fifth])
	check(store.commit(next) == OK, "Seed legendary warehouse")
	check(Craft.wear_limit(seven) == 4 and Craft.wear_limit(nine) == 6, "Legendary rank defines its damage limit")
	check(store.set_slot(3, seven.uid) == OK and store.set_slot(0, nine.uid) == OK, "Two active legends can deploy together")
	check(store.set_slot(4, feather.uid)==OK and store.set_slot(1,shell_seal.uid)==OK,"Multiple passive legends can deploy alongside two actives")
	check(store.set_slot(2,fifth.uid)==OK,"The fifth legendary can equip without a special slot")
	var actor=field
	var previous:=[field.profile,field.slots,field.sealed,field.passive,field.bag,field.health,field.energy]
	actor.profile=store
	var gear: Array=[nine,shell_seal,fifth,seven,feather]
	for n in 6:
		var count: int = actor.legendary_count(gear.slice(0,n)+[normal,{}])
		check(count==n and actor.legend_burden(count)==[0,3,8,15,24,35][n],"Only equipped rank six or higher counts toward cumulative burden")
	actor.slots=actor.slots.duplicate()
	actor.slots.assign(gear.slice(0,3))
	actor.bag=actor.bag.duplicate()
	actor.sealed=seven
	actor.passive=feather
	actor.energy=999
	actor.refresh_traits()
	var kit:Dictionary=actor.prepared_traits()
	check(kit.burden==35 and kit.stats==actor.attributes and actor.energy==floorf(actor.energy_limit(kit.stats)*65.0/100.0),"Full loadout clamps current energy after wisdom and matches warehouse")
	var chart = actor.logistics.chart
	chart.open(true)
	check(chart.departure_mana=="传奇 5 枚 · 法力上限 %d 降至 %d（-35%%）"%[int(actor.energy_limit(kit.stats)),int(actor.max_energy())],"Departure uses the equipped plan and the actual raid capacity")
	chart.open(false)
	check(chart.departure_mana=="","Scouting never shows a stale deployment burden")
	chart.close(false)
	actor.energy=20
	actor.bag.append(actor.slots[2])
	actor.slots[2]=actor.seal(2)
	actor.refresh_traits()
	check(actor.legend_load==24 and actor.energy==20,"Stowing a legendary frees capacity without creating mana")
	actor.profile=previous[0]
	actor.slots=previous[1]
	actor.sealed=previous[2]
	actor.passive=previous[3]
	actor.bag=previous[4]
	actor.refresh_traits()
	actor.health=previous[5]
	actor.energy=previous[6]
	check(Save.new(path,field.BLUEPRINTS.size()).data.plan==store.data.plan and store.save_preset(0)==OK and store.apply_preset(0)==OK,"Mixed legendary plan survives reload and preset round trip")
	check(store.deploy() == OK and store.settle("dead", [], 0, 10) == OK, "Settle a failed raid with a protected legendary")
	check(store.find_item(feather.uid).wear==1,"Both legendary roles take independent failure wear")
	var worn := store.find_item(seven.uid)
	check(worn.wear == 3 and worn.rank == seven.rank, "Failure adds wear without changing legendary rank")
	var pristine := seven.duplicate()
	pristine.wear = 0
	check(Craft.legend_claim(pristine, worn) == "loot" and Craft.legend_claim(worn, pristine) == "repair" and Craft.legend_claim(nine, worn) == "", "Legend claims require the same evolved form")
	check(Craft.legend_claim(nine, seven) == "" and Craft.legend_claim(nine, normal) == "", "Full legends cannot over-repair or claim healthy gear")
	check(store.deploy() == OK and store.repair_legend(seven.uid) == OK and store.settle("escaped", [], 0, 10) == OK, "Repair a protected legendary during a successful raid")
	check(store.find_item(seven.uid).wear == 2, "Repair removes exactly one mark")
	for i in 2:
		check(store.deploy() == OK and store.settle("timeout", [], 0, 240) == OK, "Settle repeated failed sorties")
	check(store.find_item(seven.uid).is_empty() and store.data.plan[3].is_empty(), "A legendary shatters at its limit and clears the sealed slot")
	var probe := RandomNumberGenerator.new()
	for seed in 1000:
		probe.seed = seed
		probe.randf()
		if probe.randf() < Craft.LEGEND_WEAR_CHANCE:
			store.craft_rng.seed = seed
			break
	var eight := nine.duplicate()
	eight.rank = 8
	var setup := store.data.duplicate(true)
	setup.vault = [eight, normal]
	check(store.commit(setup) == OK and Craft.wear_limit(eight) == 5, "Rank eight has five marks of durability")
	check(store.craft(normal.uid, [eight.uid]).contains("配方不匹配"), "Legendary catalyst cannot match a low-tier recipe")
	var craft_wear := store.find_item(eight.uid)
	check(craft_wear.get("wear", 0) == 1 and craft_wear.rank == eight.rank, "Craft failure marks legendary wear without a rank penalty")
	DirAccess.remove_absolute(path)

func check_skill_language(field: Node) -> void:
	var origin: Vector2 = field.SPAWN
	var aim := origin+Vector2.RIGHT*80
	for shape in ["orbit","domain"]:
		field.player = origin
		field.echoes.clear()
		field.floods.clear()
		var form := {"shape":shape,"payload":"slow"}
		var text := " ".join(field.Details.form_lines(form,10))
		var follow: bool = shape=="orbit"
		check(text.contains("0.55") and text.contains("7" if follow else "5") and text.contains("1.25") and text.contains("50%") and text.contains("你当时所在的位置" if follow else "固定在落点"),"Description identifies center, pulse count, interval, zone lifetime and actual slow")
		field.apply_form(form,origin,aim,Color.CYAN)
		field.tick_effects(0)
		var first: Dictionary = field.floods.back()
		field.player += Vector2.DOWN*46
		field.tick_effects(field.Catalog.Program.PULSE_PERIOD)
		var second: Dictionary = field.floods.back()
		check(first.p==(origin if follow else aim) and second.p==(field.player if follow else aim) and first.r==(62 if follow else 42) and second.slow==0.5,"Moving after the first pulse matches the description, without relocating an existing field")
	var longest := {}
	for root_id in range(3,field.BLUEPRINTS.size()):
		var max_chars := 0
		for n in field.Catalog.width_at(9):
			var item: Dictionary = field.Catalog.node_item(root_id,9,n)
			var length := " ".join(field.Details.lines(item,42)).length()
			if length>max_chars:
				longest[root_id] = item
				max_chars = length
	for item in longest.values():
		var layout: Dictionary = field.hud.detail_layout(item,42,12)
		check(layout.w<=464 and layout.h<=260,"Even the longest ninth-rank detail in each family fits the play surface with trial loadout comparison")
	check(field.Details.lines({"id":21},0)[0].contains("0.6"),"Spring passive tooltip uses actual regeneration")

func check_cultivation(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	var store = field.profile
	var ui = field.logistics
	var found := {}
	var local_counts := [0,0,0]
	var probe := RandomNumberGenerator.new()
	probe.seed = 19273
	for region in 3:
		for i in 5000:
			var id: String = field.Cultivation.draw(probe,region)
			found[id] = true
			if field.Cultivation.BOOKS[id].tags[0] in field.Cultivation.REGIONS[region]:
				local_counts[region] += 1
	var names := {}
	var per_school := {}
	for id in field.Cultivation.ALL_IDS:
		var rule: Dictionary = field.Cultivation.BOOKS[id]
		names[rule.name] = true
		if not id in field.Cultivation.ORIGINALS:
			per_school[rule.tags[0]] = per_school.get(rule.tags[0],0)+1
		check(field.Cultivation.TRAITS.has(rule.perk) and rule.tags.all(func(tag): return tag in field.Catalog.ELEMENTS) and field.Cultivation.percent(id,240)>rule.base,"Manual has supported elements, perk and advancing affinity")
	check(found.size()==127 and names.size()==127 and per_school.size()==12 and per_school.values().all(func(n): return n==10) and local_counts.all(func(n): return n>3900 and n<4500),"127 distinct books, ten additions per school, all reachable with regional weighting")
	var archives := 0
	for i in 1000:
		var site: Dictionary = field.make_site(2,[[],[],[],[],[],[],[],[]])
		archives += int(site.has("manual"))
	check(archives>320 and archives<480,"Standard archive actually drops manuals at its listed rate")
	for result in ["dead","escaped"]:
		field.state = "logistics"
		field.deploy()
		var shelf: Dictionary = field.chests[2]
		shelf.manual = "forge"
		field.player = shelf.p
		field.update_interact()
		field.do_interact()
		check(field.raid_scrolls==["forge"],"Searching the archive collects the scroll only in the current raid")
		field.finish(result)
		check(store.data.get("manuals",{}).has("forge")==(result=="escaped"),"Only extraction unlocks a recovered manual")
	ui.report_open = false
	ui.set_mode(0)
	ui.fitting_slot = -1
	ui.handle_click(ui.MANUAL_PICK.get_center(),MOUSE_BUTTON_LEFT)
	var lib = ui.library
	check(lib.filtered()==["forge"],"One owned book remains immediately accessible in the expanded library")
	ui.handle_click(lib.OWNED.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(lib.NEXT.get_center(),MOUSE_BUTTON_LEFT)
	check(lib.page==1,"Catalog paginates without equipping an item")
	lib.query.text = "破阵"
	lib.reset_list()
	ui.handle_click(lib.tag_rect(1).get_center(),MOUSE_BUTTON_LEFT)
	check(not lib.filtered().is_empty() and lib.filtered().all(func(id): return "金" in field.Cultivation.BOOKS[id].tags and field.Cultivation.BOOKS[id].perk=="siege"),"Text and secondary-affinity filters combine across the collection")
	if capture:
		ui.show()
		field.art.hide()
		field.hud.hide()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/manual-library.png")==OK,"Capture searchable expanded manual catalog")
	lib.query.clear()
	ui.handle_click(lib.tag_rect(0).get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(lib.OWNED.get_center(),MOUSE_BUTTON_LEFT)
	ui.handle_click(Vector2(lib.ACTION_X+12,lib.row_rect(0).get_center().y),MOUSE_BUTTON_LEFT)
	check(ui.manual_open and store.data.manual=="forge","Owned book can be equipped in the warehouse")
	ui.handle_key(KEY_ESCAPE)
	field.deploy()
	check(store.equip_manual("")!=OK,"Manual choice is locked for the sortie")
	var before: float = field.energy
	var spec: Dictionary = field.Catalog.describe(field.slots[0])
	var cost: int = field.cast_cost(spec)
	check(cost<spec.program.energy and field.cast(0,field.player+Vector2.RIGHT*50) and is_equal_approx(before-field.energy,cost),"Fire affinity changes actual mana spent")
	field.raid_scrolls = ["forge","well"]
	field.kills = 6
	field.handle_key(KEY_TAB)
	var inv = field.inventory
	inv.press(inv.CULTIVATION.get_center())
	check(inv.notes_open and inv.viewing_manuals and inv.drag_from<0,"Manual pouch opens without starting a drag or requiring a recipe page")
	var snapshot: Dictionary = store.data.duplicate(true)
	var projection: Dictionary = field.Cultivation.study(store.data.manuals,store.data.manual,field.raid_scrolls,field.kills)
	check(projection.drops.forge.xp==20 and not projection.drops.forge.new and projection.drops.well.new and projection.training==40 and snapshot==store.data,"Preview separates duplicate XP, new books and combat practice without changing the ledger")
	var capped: Dictionary = field.Cultivation.study({"forge":field.Cultivation.MAX_XP-5},"forge",["forge","forge"],12)
	check(capped.books.forge==field.Cultivation.MAX_XP and capped.drops.forge.xp==5 and capped.training==0,"Scroll duplicates and practice never promise XP beyond mastery")
	if capture:
		field._process(0)
		inv.queue_redraw()
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://build/manual-pouch.png")==OK,"Capture equipped training and unextracted books")
	field.handle_key(KEY_ESCAPE)
	check(not inv.notes_open and field.inventory_open,"Escape from manuals returns to the live inventory")
	field.handle_key(KEY_TAB)
	field.handle_key(KEY_ESCAPE)
	field.handle_key(KEY_X)
	check(field.state=="abandon" and field.exit_review.scrolls==2 and snapshot==store.data,"Exit risk includes both scrolls and cannot unlock them")
	field.handle_key(KEY_ESCAPE)
	field.finish("escaped")
	check(store.data.manuals==projection.books and store.data.manuals=={"forge":60,"well":0} and field.Cultivation.level(60)==1,"Actual extraction agrees with forecast; training and duplicate copies feed only their respective books")
	check(store.equip_manual("well")==OK and field.cast_cost(spec)==spec.program.energy and is_equal_approx(field.base_regen([0,0,0,0,0],{}),2.4),"Switching removes old affinity and activates the new passive")
	var reloaded := Save.new(path,field.BLUEPRINTS.size())
	check(reloaded.error==OK and reloaded.data.manual=="well" and reloaded.data.manuals==store.data.manuals,"Selected manual and separate experience survive reload")
	var expanded: Dictionary = store.data.duplicate(true)
	for id in ["metal.mirror","metal.magnet","earth.rampart","earth.ley","thunder.beat","fire.kiln"]:
		expanded.manuals[id] = 0
	check(store.commit(expanded)==OK and store.equip_manual("metal.mirror")==OK,"New handbooks can be learned beside legacy books")
	var common := {"p":field.player,"hp":100.0,"max_hp":100.0}
	var boss := common.duplicate()
	boss.boss = true
	check(is_equal_approx(field.damage_enemy(boss,10),10.9) and is_equal_approx(field.damage_enemy(common,10),10),"Siege applies to a real boss hit but not ordinary targets")
	check(store.equip_manual("metal.magnet")==OK and field.player_draws_mote({"tag":"金","p":field.player+Vector2(field.LOOT_RADIUS+3,0)}),"Magnet pulls an otherwise out-of-range shard")
	check(store.equip_manual("earth.rampart")==OK and field.life_limit([0,0,0,0,0])==112,"Fortification changes maximum health")
	check(store.equip_manual("earth.ley")==OK,"Equip spring manual")
	field.player = field.POOLS[0]
	check(is_equal_approx(field.regen_rate(),field.base_regen(field.attributes,field.passive_totals)+6),"Spring cultivation grants exactly the indicated local bonus")
	check(store.equip_manual("thunder.beat")==OK and is_equal_approx(field.cooldown_rate({}),1.08),"Rhythm changes real cooldown recovery")
	check(store.equip_manual("fire.kiln")==OK,"Equip low mana manual")
	field.player = field.SPAWN
	field.energy = field.max_energy()*0.29
	check(is_equal_approx(field.regen_rate(),field.base_regen(field.attributes,field.passive_totals)+1.2),"Low-mana recovery triggers below threshold only")
	field.energy = field.max_energy()*0.31
	check(is_equal_approx(field.regen_rate(),field.base_regen(field.attributes,field.passive_totals)),"Low-mana recovery switches off after replenishment")
	check_promotions(field,store,lib)
	check_cast_modifiers(field,store)
	DirAccess.remove_absolute(path)

func check_promotions(field: Node, store, lib) -> void:
	var cfg = field.Cultivation
	var step := 100
	for rank in range(2,10):
		check(cfg.threshold(rank)-cfg.threshold(rank-1)==step,"Every XP step is exactly ten times the preceding one")
		step *= 10
	check(cfg.threshold(9)==cfg.MAX_XP,"Maximum banked XP covers all nine ranks")
	var setup: Dictionary = store.data.duplicate(true)
	setup.manual = "forge"
	setup.manuals.forge = cfg.MAX_XP
	setup.shards["火"] = 200
	check(store.commit(setup)==OK,"Bank excess experience without bypassing promotion")
	check(store.free_points("forge")==10,"Unpassed third-rank gate grants only the ten points earned by two ranks")
	for i in 3:
		var gate: Dictionary = store.manual_gate("forge")
		check(cfg.level(cfg.MAX_XP,store.manual_choices("forge"))==gate.rank-1,"Each gate requires its own choice even with banked XP")
		var item: Dictionary = field.seal(gate.form.id)
		item.merge(gate.form,true)
		var next: Dictionary = store.data.duplicate(true)
		next.vault.append(item)
		check(store.commit(next)==OK,"Seed exact named nonlegendary offering")
		var chosen: String = ["vessel","tempo","focus"][i]
		var before: Dictionary = store.data.duplicate(true)
		check(store.promote_manual("forge",gate.rank,item.uid,chosen,[item.uid])!="" and store.data==before,"Reserved crafting material cannot be consumed")
		var saved_path: String = store.path
		store.path = "user://missing-promotion-%d/state.cfg"%OS.get_process_id()
		check(store.promote_manual("forge",gate.rank,item.uid,chosen)!="" and store.data==before,"A failed promotion write consumes nothing and grants no trait")
		store.path = saved_path
		lib.open_practice("forge")
		var used: String = lib.gate.candidates.front()
		lib.practice_click(lib.trait_rect(gate.choices.find(chosen)).get_center())
		lib.practice_click(lib.PROMOTE.get_center())
		check(store.find_item(used).is_empty() and store.data.vault.size()==before.vault.size()-1 and store.data.shards["火"]==before.shards["火"]-gate.count and store.manual_choices("forge").size()==i+1,"Confirmation consumes exactly one available copy and the shown shard cost")
		check(store.promote_manual("forge",gate.rank,item.uid,chosen)!="","Stale confirmation cannot advance twice")
	lib.close_practice()
	var reloaded = Save.new(store.path,field.BLUEPRINTS.size())
	check(reloaded.error==OK and reloaded.manual_choices("forge")==["vessel","tempo","focus"] and cfg.level(cfg.MAX_XP,reloaded.manual_choices("forge"))==9,"Nine-rank manual reloads with the three chosen traits")
	check(field.energy_limit([0,0,0,0,0])==118 and is_equal_approx(field.cooldown_rate({}),1.10) and cfg.percent("forge",cfg.MAX_XP,store.manual_choices("forge"))==41,"All three learned traits apply only through the equipped manual")
	check(store.equip_manual("well")==OK and field.energy_limit([0,0,0,0,0])==100 and field.cooldown_rate({})==1,"Changing books removes the original promotion bonuses")
	check_manual_points(field,store,lib)

func check_manual_points(field: Node, store, lib) -> void:
	check(store.free_points("forge")==45 and store.free_points("metal.mirror")==5,"Legacy owned manuals start with all earned ranks unspent")
	check(store.assign_points("metal.mirror",[0,0,0,0,1])==OK,"An unequipped book keeps its own allocation")
	var base: Array = field.prepared_traits().stats
	lib.open_practice("forge")
	lib.practice_click(lib.STAT_TAB.get_center())
	lib.practice_click(lib.adjust_rect(3,true).get_center())
	lib.practice_click(lib.adjust_rect(3,true).get_center())
	lib.practice_click(lib.adjust_rect(3,false).get_center())
	check(lib.draft[3]==1 and store.free_points("forge")==45,"A draft can be undone without mutating the book")
	var projection: Array = lib.stat_preview().duplicate(true)
	var as_forge: Dictionary = field.prepared_traits([],"forge")
	var expect_mana: float = 100+4*as_forge.stats[3]+18
	check(projection[3][0]=="法力上限  "+lib.stat_change(expect_mana,expect_mana+4,0) and store.data.manual=="well","Preview uses the inspected manual's vessel passive without actually equipping it")
	check(projection[3][1]=="自然回能  "+lib.stat_change(2+0.05*as_forge.stats[3]+0.6*as_forge.passives.get("regen",0),2.05+0.05*as_forge.stats[3]+0.6*as_forge.passives.get("regen",0),2,"/秒"),"Preview accounts for wisdom but excludes the other manual's active regen passive")
	lib.draft = [0,0,0,0,44]
	var lucky: Array = lib.stat_preview()[4]
	check(lucky[0].ends_with("15.0%") and lucky[1].ends_with("60.0%"),"Luck preview obeys both independent live drop ceilings")
	lib.draft = [0,0,0,1,0]
	lib.practice_click(lib.PROMOTE.get_center())
	check(store.assign_points("forge",[0,0,44,0,0])==OK and store.free_points("forge")==0,"Partial lock leaves the remaining points for later")
	check(store.assign_points("forge",[0,0,-1,1,0])!=OK and store.assign_points("forge",[0,0,0,0,1])!=OK,"Locked points cannot be moved or overspent")
	check(field.prepared_traits().stats==base and store.equip_manual("forge")==OK,"An unequipped manual adds nothing to the loadout")
	var buffed: Array = field.prepared_traits().stats
	check(buffed[2]==base[2]+44 and buffed[3]==base[3]+1,"Equipping the book adds locked strength and wisdom to preparation")
	field.state = "logistics"
	field.deploy()
	check(field.attributes==buffed and store.restart_manual("forge")!=OK and store.assign_points("metal.mirror",[1,0,0,0,0])!=OK,"Live stats match preparation and the raid locks both operations")
	field.finish("escaped")
	var disk = Save.new(store.path,field.BLUEPRINTS.size())
	check(disk.manual_stats("forge")==[0,0,44,1,0],"Allocation survives disk reload")
	lib.practice_click(lib.RESTART.get_center())
	lib.practice_click(lib.RESET_NO.get_center())
	check(store.free_points("forge")==0 and store.data.manuals.forge==field.Cultivation.MAX_XP,"Canceling restart preserves rank, XP and allocation")
	var old_shards: Dictionary = store.data.shards.duplicate()
	lib.practice_click(lib.RESTART.get_center())
	lib.practice_click(lib.RESET_YES.get_center())
	check(store.data.manual=="forge" and store.data.manuals.forge==0 and store.manual_choices("forge").is_empty() and store.free_points("forge")==5 and store.manual_stats("forge")==field.Cultivation.EMPTY_STATS,"Restart keeps the selected book, clears rank rewards, and makes exactly five points available")
	check(store.data.shards==old_shards and store.manual_stats("metal.mirror")==[0,0,0,0,1] and field.prepared_traits().stats==base,"Restart neither refunds materials nor resets another book's attributes")
	lib.close_practice()

func check_cast_modifiers(field: Node, store) -> void:
	var setup: Dictionary = store.data.duplicate(true)
	setup.manuals["fire.ember"] = 0
	setup.manuals["metal.quill"] = 0
	setup.manuals["metal.edge"] = field.Cultivation.MAX_XP
	setup.manual_paths["metal.edge"] = ["intensity","homing","repeat"]
	setup.manual = "fire.ember"
	check(store.commit(setup)==OK,"Innate and learned cast modifiers coexist with old manuals")
	var library = field.logistics.library
	library.open()
	library.query.text = "自动寻敌"
	var present: Array = library.filtered().duplicate()
	check("metal.edge" in present and library.evidence["metal.edge"]==[["homing","6转已选"]] and "metal.quill" in present and library.evidence["metal.quill"]==[["homing","先天"]],"Searching a homing synonym distinguishes learned from innate traits")
	check("forge" not in present and "fire.ember" not in present,"Future choices are off by default")
	library.click(library.SCOPE.get_center(),MOUSE_BUTTON_LEFT)
	var possible: Array = library.filtered()
	check(possible.slice(0,present.size())==present and "forge" in possible and library.evidence["forge"]==[["homing","6转可选"]],"Current matches precede compatible future choices and display the exact gate")
	library.query.text = "纳海 增幅"
	check(library.filtered().is_empty(),"Mutually exclusive picks are never treated as a viable build")
	library.query.text = "增幅 自动寻敌 双发"
	check("forge" in library.filtered() and library.evidence["forge"].size()==3,"Different gates can satisfy a three-modifier build")
	library.query.text = "纳海"
	check("metal.edge" not in library.filtered(),"Locked-in promotions permanently exclude discarded alternatives until retraining")
	library.hide()
	field.state = "logistics"
	field.deploy()
	var unit: Dictionary = field.enemies[0]
	field.enemies.clear()
	var aim: Vector2 = field.player+Vector2.RIGHT*110
	var spec: Dictionary = field.Catalog.describe(field.slots[0])
	var cost: int = field.cast_cost(spec)
	check(cost==20,"Repeat pays 150 percent after affinity discount and rounds up once")
	field.energy = cost-1
	check(not field.cast(0,aim) and field.shots.is_empty() and field.repeat_casts.is_empty(),"Not enough mana rejects both casts atomically")
	field.energy = cost
	check(field.cast(0,aim) and field.energy==0 and field.repeat_casts.size()==1,"At the threshold the first cast spends exactly one combined price")
	var cd: float = field.casts[0]
	field.tick_effects(0.24)
	check(field.shots.size()==1 and field.repeat_casts.size()==1,"No early second shot")
	field.tick_effects(0.02)
	check(field.shots.size()==2 and field.repeat_casts.is_empty() and field.casts[0]==cd and field.energy==0,"Echo casts exactly once, without second payment, cooldown or recursive copy")
	check(field.cast_cost(field.Catalog.describe(field.slots[1]))==field.Catalog.describe(field.slots[1]).program.energy,"Terrain does not pay extra for an ineligible repeat")
	field.finish("escaped")
	check(store.equip_manual("metal.edge")==OK,"Equip a damage-affinity manual with three chosen modifiers")
	field.deploy()
	field.enemies.assign([unit])
	unit.p = field.player+Vector2(80,32)
	unit.home = unit.p
	field.slots[0] = field.seal(6)
	spec = field.Catalog.describe(field.slots[0])
	check(field.cast_cost(spec)==33 and field.affinity_damage(spec)>1.0,"Damage affinity boosts metal attack power instead of silently discounting the 22-mana blade")
	field.cast(0,aim)
	var shot: Dictionary = field.shots[0]
	var before: Vector2 = shot.dir
	field.tick_effects(0.025)
	check(shot.dir.y>before.y and absf(shot.dir.angle_to(before))<=PI*0.025+0.0001,"The real projectile bends toward a visible target within the turn limit")
	var barrier := {"box":Rect2(shot.p.lerp(unit.p,0.5)-Vector2(6,6),Vector2(12,12)),"hp":24.0}
	field.walls.append(barrier)
	before = shot.dir
	field.steer_shot(shot,0.1)
	check(shot.dir==before,"A wall prevents target acquisition")
	field.walls.clear()
	shot.hit[unit.id] = true
	field.steer_shot(shot,0.1)
	check(shot.dir==before,"Piercing projectiles cannot seek a target they already hit")
	unit.hp = 120
	unit.max_hp = 120
	var actual: float = field.damage_enemy(unit,shot.damage)
	var base: float = field.Details.BASE_HIT[6]*field.attack_power()
	check(is_equal_approx(actual,base*field.affinity_damage(spec)*1.12),"Affinity power and learned global intensity both reach live hit resolution")
	var details := "".join(field.hud.detail_layout(field.slots[0],field.attributes[2],0).rows)
	check(details.contains(" = %.2f（减伤前）"%actual) and details.contains("亲和") and details.contains("增幅"),"Blade tooltip matches a live unarmored hit with both damage modifiers")
	var lamp := "".join(field.hud.detail_layout(field.seal(33),field.attributes[2],0).rows)
	check(lamp.contains("7.84") and not lamp.contains("复诵："),"Fixed-strength beacon can benefit from global damage but not a projectile recast")
	var chain := "".join(field.hud.detail_layout(field.seal(9),field.attributes[2],0).rows)
	check(chain.contains("%.2f / %.2f / %.2f"%[25*field.attack_power()*1.12,20*field.attack_power()*1.12,15*field.attack_power()*1.12]),"All three chain hits display their own modified damage")
	var payload := "".join(field.Details.form_lines({"shape":"echo","payload":"burn"},field.attributes[2],field.unconditional_damage_rate()))
	check(payload.contains("%.2f 伤害"%(8*field.attack_power()*1.12)) and not payload.contains("亲和"),"Additional pulse uses universal damage only, never the main attack's elemental affinity")
	field.shots.clear()
	field.repeat_casts.clear()
	field.shot_marks.clear()
	field.props.clear()
	unit.p = field.player+Vector2(84,26)
	unit.hp = 90.0
	var first: Dictionary = field.Catalog.describe(field.seal(0))
	var predicted: Dictionary = field.preview_projectile(field.player,Vector2.RIGHT,first)
	check(predicted.contacts.size()==1 and unit.hp==90 and field.shots.is_empty() and field.shot_marks.is_empty(),"Homing aim anticipates an off-axis target without consuming health, ammo or feedback")
	field.launch_shot(Vector2.RIGHT,first,4)
	for i in 50:
		if field.shots.is_empty():
			break
		field.tick_effects(1.0/60.0)
	check(not field.shot_marks.is_empty() and not predicted.contacts.is_empty() and field.shot_marks.back().p.distance_to(predicted.contacts[0].p)<0.1,"Homing path predicts an actual first impact to within a tenth of a world unit")
	var wall := {"box":Rect2(field.player+Vector2(36,-30),Vector2(10,75)),"hp":24.0}
	field.walls.append(wall)
	var stopped: Dictionary = field.preview_projectile(field.player,Vector2.RIGHT,first)
	check(stopped.contacts.is_empty() and stopped.points[-1].distance_to(field.player+Vector2.RIGHT*36)<0.1 and wall.hp==24.0,"Aim stops at the real wall boundary without damaging the wall or marking the hidden target")
	field.walls.erase(wall)
	field.echoes.clear()
	var network := {"shape":"network","payload":"pierce"}
	for goal in [field.player,field.player+Vector2(112,0)]:
		var sites: PackedVector2Array = field.array_sites("network",field.player,goal)
		field.apply_form(network,field.player,goal,Color.WHITE)
		check(sites.size()==5 and field.echoes.size()==5 and sites[1]!=sites[0],"Both self-target and far-target blade networks have five distinct preview sites")
		for j in sites.size():
			check(sites[j]==field.echoes[j].p,"Preview marker matches the actual delayed emitter")
		field.echoes.clear()
	var blade: Dictionary = field.pulse_blade(field.player,field.player+Vector2(28,0))
	var simulated: Dictionary = field.preview_flight(blade.p,blade.dir,blade.age,blade.pierce+1,0,[wall])
	check(simulated.points[-1].distance_to(field.player+Vector2(36,0))<0.1 and field.walls.is_empty(),"Previewing a wall spell's extra blade sees prospective cover without placing it")
	field.finish("escaped")

func check_biomes(field: Node, path: String, capture: bool) -> void:
	field.profile = Save.new(path,field.BLUEPRINTS.size())
	field.chosen_map = 0
	var starts := {}
	var locals := {}
	for map in [1,2,0]:
		field.state = "logistics"
		field.logistics.set_mode(0)
		field.logistics.return_recipe = ""
		field.logistics.report_open = false
		field.logistics.handle_click(field.logistics.MAP_PICK.get_center(),MOUSE_BUTTON_LEFT)
		var chart = field.logistics.chart
		field.logistics.handle_click(chart.tab(map).get_center(),MOUSE_BUTTON_LEFT)
		field.logistics.handle_click(chart.difficulty_rect(map).get_center(),MOUSE_BUTTON_LEFT)
		check(chart.visible and not field.logistics.search.visible and field.chosen_map!=map and field.active_map!=map,"Browsing a battlefield cannot change the loadout or rebuild the active map")
		var objective: Vector2 = chart.layout.gates[1] if map==2 else chart.layout.camps[2]
		field.logistics.handle_click(chart.point(objective),MOUSE_BUTTON_LEFT)
		field.logistics.handle_key(KEY_ESCAPE)
		check(not chart.visible and field.chosen_map!=map and field.chosen_difficulty!=map and field.logistics.search.visible,"Cancel closes the chart without committing the route or difficulty")
		field.logistics.handle_click(field.logistics.MAP_PICK.get_center(),MOUSE_BUTTON_LEFT)
		field.logistics.handle_key(KEY_RIGHT)
		field.logistics.handle_click(chart.difficulty_rect(map).get_center(),MOUSE_BUTTON_LEFT)
		field.logistics.handle_click(chart.point(objective),MOUSE_BUTTON_LEFT)
		if capture and map==1:
			field.art.hide()
			field.hud.hide()
			field.logistics.show()
			await RenderingServer.frame_post_draw
			check(root.get_texture().get_image().save_png("res://build/expedition-chart.png")==OK,"Capture chart with real road geometry, local enemies and selected first stop")
		field.logistics.handle_click(chart.APPLY.get_center(),MOUSE_BUTTON_LEFT)
		field.deploy()
		check(field.raid_difficulty==map and field.enemies.back().hp==roundf([260,290,275][map]*field.Maps.DIFFICULTIES[map].hp),"Confirmed difficulty scales boss health once on deployment")
		check(field.active_map==map and field.remaining==300 and field.state=="play","Map selection deploys into the chosen five-minute raid")
		check(field.pin_destination()==objective and (field.pinned_gate==1 if map==2 else is_same(field.pinned_site,field.chests[2])),"The planned first stop points at the live camp or gate on entry")
		starts[field.player] = true
		for dest in field.GATES+field.CAMPS+field.POOLS:
			var path_cells: PackedVector2Array = field.nav.get_point_path(Vector2i((field.player/field.NAV_SIZE).floor()),Vector2i((dest/field.NAV_SIZE).floor()))
			check(not path_cells.is_empty(),"Every gate, spring and camp is reachable from the selected spawn")
		var present := {}
		for foe in field.enemies:
			if not foe.has("species"):
				continue
			present[foe.species] = true
			locals[foe.species] = true
		check(present.size()==(0 if map==0 else 3),"Each new map spawns two local guards and its own boss")
		if map!=0:
			var boss: Dictionary = field.enemies.back()
			var center: Vector2 = boss.p
			field.player = center+Vector2(80,0)
			field.camera = field.clamp_camera(field.player)
			boss.attack = 0
			field.tick_pattern(boss,0,true)
			var stage: Array = boss.pattern.stages[0]
			var area: Dictionary = stage[0]
			check(field.BiomeFoes.contains(area,area.p+Vector2(area.outer-1,0)) and not field.BiomeFoes.contains(area,area.p+Vector2(area.outer+1,0)),"Telegraph and impact share the exact world-space boundary")
			check((area.inner>0)==(map==2) and (area.p==center)==(map==2),"Sand tracks the locked aim line while frost leaves the center safe")
			var count: int = boss.pattern.stages.size()
			if capture:
				field.art.visible = true
				field.logistics.visible = false
				field.hud.visible = true
				field.art.queue_redraw()
				field.hud.queue_redraw()
				await RenderingServer.frame_post_draw
				check(root.get_texture().get_image().save_png("res://build/map-boss-%d.png"%map)==OK,"Capture native biome boss and its warning")
			field.player = area.p + Vector2((area.inner+area.outer)/2.0,0)
			var before: float = field.health
			field.hurt = 0
			field.tick_pattern(boss,0.9,true)
			check(is_equal_approx(before-field.health,field.BiomeFoes.FORMS[boss.species].damage*field.Maps.DIFFICULTIES[map].damage),"Boss impact applies exactly the chosen difficulty multiplier")
			field.damage_enemy(boss,boss.hp*0.6)
			check(boss.awakened and field.BiomeFoes.attack(boss,field.player).size()>count,"Wounded biome boss extends its own sequence")
		field.finish("escaped")
	check(starts.size()==3 and locals.size()==6,"Maps have distinct entry points and six unique native encounters")
	DirAccess.remove_absolute(path)
