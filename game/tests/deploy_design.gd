extends SceneTree

# In an isolated copy, use deploy_design.cfg as override.cfg and run with
# --windowed --position -4000,-4000 --audio-driver Dummy --script res://tests/deploy_design.gd.
# Resolutions: 1280x720, 844x390 with -- --phone, or 390x844 with -- --phone --portrait.
var field
var chart
var failures := 0
var phone := "--phone" in OS.get_cmdline_user_args()
var portrait := "--portrait" in OS.get_cmdline_user_args()
var before := "--before" in OS.get_cmdline_user_args()

func _initialize() -> void:
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS,true)
		DisplayServer.window_set_position(Vector2i(-4000,-4000))
	run.call_deferred()

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		push_error(what)

func click(at: Vector2) -> void:
	if phone:
		var uv: Vector2 = (field.get_canvas_transform()*at)/field.get_viewport_rect().size
		for phase in ["down","up"]:
			field._browser_pointer([phase,uv.x,uv.y,17,true])
		return
	var event := InputEventMouseButton.new()
	event.position = field.get_canvas_transform() * at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	field._input(event)
	event.pressed = false
	field._input(event)

func check_text() -> void:
	var font: FontFile = load("res://fonts/game-ui.ttf")
	var missing := ""
	for c in FileAccess.get_file_as_string("res://expedition_chart.gd"):
		var cp := c.unicode_at(0)
		if cp>=128 and not font.has_char(cp) and not c in missing:
			missing += c
	check(missing.is_empty(),"Missing game-ui.ttf glyphs: "+missing)
	for row in chart.DOSSIERS:
		check(chart.type.get_string_size(row[0],HORIZONTAL_ALIGNMENT_LEFT,-1,8).x<=77,"Map tab: "+row[0])
		check(chart.type.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,9).x<=203,"Boss: "+row[1])
	for hint in field.basic.HINTS:
		check(chart.type.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x<=175,"Weapon: "+hint)

func capture(state: String) -> void:
	if DisplayServer.get_name()=="headless":
		return
	for i in 3:
		await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	var device := "portrait" if portrait else ("phone" if phone else "pc")
	var name := "deploy_design-%s%s-%s" % ["before-" if before else "", device, state]
	if not before:
		var transform: Transform2D = root.get_final_transform()*chart.get_global_transform_with_canvas()
		var sample := Vector2i(transform*(chart.APPLY.position+Vector2(6,4)))
		check(frame.get_pixelv(sample).g>0.8,name+": primary action")
		var choices := [chart.tab(chart.index),chart.difficulty_rect(chart.difficulty)]
		if chart.has_weapons():
			choices.append(chart.weapon_rect(chart.equipment))
		for rect in choices:
			sample = Vector2i(transform*(rect.position+Vector2(5,4)))
			check(absf(frame.get_pixelv(sample).g-chart.SELECTED.g)<0.03,name+": selected "+str(rect))
	check(frame.save_png("res://build/"+name+".png")==OK, name)
	print(name, " ", frame.get_size())

func check_burden() -> void:
	var original: Dictionary = field.profile.data
	field.profile.data = original.duplicate(true)
	for i in 5:
		var item: Dictionary = field.seal([7,18,6,7,17][i])
		item.rank = [9,6,9,7,6][i]
		field.profile.data.vault.append(item)
		field.profile.data.plan[i] = item.uid
	field.logistics.open_chart(true)
	var kit: Dictionary = field.prepared_traits()
	var full := int(field.energy_limit(kit.stats))
	var usable := int(field.energy_limit(kit.stats,field.equipped_manual(),kit.burden))
	check(chart.departure_mana=="传奇 5 枚 · 法力上限 %d 降至 %d（-35%%）"%[full,usable],"Full burden")
	check(chart.type.get_string_size(chart.departure_mana,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x<=203,"Burden text width")
	click(chart.point(chart.layout.camps.back()))
	click(chart.weapon_rect(1).get_center())
	await capture("burden")
	field.handle_key(KEY_ESCAPE)
	field.profile.data = original
	check(not chart.visible and field.basic.kind==0 and field.map_objective.is_empty(),"Escape discards changes")

func run() -> void:
	var offscreen := DisplayServer.window_get_position() == Vector2i(-4000,-4000)
	var windowed := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_WINDOWED
	print("deploy_design: windowed=",windowed," position=",DisplayServer.window_get_position())
	if OS.has_feature("bili_toy") or has_meta("selected_role") or (DisplayServer.get_name()!="headless" and not (offscreen and windowed)):
		push_error("Run the editor build in windowed mode with an isolated profile")
		quit(1)
		return
	var path := "user://deploy_design-%d-%d.cfg" % [OS.get_process_id(),Time.get_ticks_usec()]
	var settings := ConfigFile.new()
	settings.set_value("controls","fullscreen",false)
	settings.set_value("controls","lock_mouse",false)
	settings.set_value("mix","music_enabled",false)
	if FileAccess.file_exists(path) or FileAccess.file_exists(path+".audio") or settings.save(path+".audio")!=OK:
		quit(1)
		return
	field = load("res://main.tscn").instantiate()
	field.profile_path = path
	root.add_child(field)
	await process_frame
	chart = field.logistics.chart
	field.touch_controls = phone
	if phone:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		root.content_scale_size = Vector2i(270,480) if portrait else Vector2i(480,270)
		var frame := root.get_node("PhoneFrame")
		var screen := root.get_visible_rect()
		var safe := screen.grow_individual(-6,-24,-6,-14) if portrait else screen
		frame.active = true
		frame.turned = portrait
		root.canvas_transform = frame.fit_frame(screen.size,safe,portrait)
		frame.bounds = root.canvas_transform.affine_inverse()*screen
		frame.safe_bounds = root.canvas_transform.affine_inverse()*safe
		chart.type = load("res://fonts/game-ui.ttf")
	check(not field.mix_panel.saved_controls[2],"Temporary settings")
	if not before:
		check_text()
	click(Vector2(420,248))
	check(chart.visible and chart.departing and field.profile.data.pending.is_empty(),"Open deployment without reserving gear")
	await capture("ready")
	click(Vector2(388,52))
	click(Vector2(261,19))
	click(Vector2(438,166))
	click(chart.point(chart.layout.gates[1]))
	check(chart.index==2 and chart.difficulty==2 and chart.objective=={"gate":1},"Select map, difficulty and exit")
	check(chart.equipment==(0 if phone else 3),"Weapon choice")
	await capture("frost")
	if phone and not before:
		click(chart.point(chart.layout.pools[0]))
		check(chart.inspected.get("kind")=="pool" and chart.objective=={"gate":1},"Inspect spring without losing exit")
	click(chart.point(chart.layout.gates[1]))
	check(chart.objective.is_empty(),"Tap the same exit to remove it")
	click(chart.point(chart.layout.gates[1]))
	click(Vector2(332,244))
	check(not chart.visible and field.logistics.search.visible,"Cancel returns to camp")
	check(field.chosen_map==0 and field.chosen_difficulty==0 and field.basic.kind==0 and field.map_objective.is_empty(),"Cancel discards choices")
	await check_burden()
	field.logistics.open_chart(false)
	check(chart.departure_mana.is_empty(),"Scouting clears burden")
	field.handle_key(KEY_RIGHT)
	field.handle_key(KEY_UP)
	click(chart.point(chart.layout.camps[2]))
	await capture("scout")
	field.handle_key(KEY_ENTER)
	check(field.chosen_map==1 and field.chosen_difficulty==1 and field.map_objective=={"camp":2} and field.state=="logistics","Confirm scouting without deploying")
	field.logistics.open_chart(true)
	click(Vector2(380,164))
	click(Vector2(420,245))
	check(field.state=="play" and field.active_map==1 and field.raid_difficulty==1,"Existing bottom departure target")
	check(field.basic.kind==(0 if phone else 2) and field.pinned_site==field.chests[2],"Deploy with chosen equipment and first stop")
	field.queue_free()
	await process_frame
	for suffix in ["",".audio"]:
		if FileAccess.file_exists(path+suffix):
			check(DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))==OK,"Remove temporary profile"+suffix)
	print("deploy_design failures: ",failures)
	quit(1 if failures else 0)
