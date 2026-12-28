extends SceneTree

# First run --headless --script res://tests/vault_design.gd to stage a windowed copy.
# Then add --path <copy> --windowed --position -4000,-4000 --audio-driver Dummy without --headless.
var field
var ui
var output: String
var device: String
var failed := false

func _initialize() -> void:
	if DisplayServer.get_name() != "headless" and root.mode == Window.MODE_WINDOWED:
		root.position = Vector2i(-4000,-4000)
	call_deferred("run")

func check(ok: bool, note: String) -> void:
	if not ok:
		failed = true
		printerr("VAULT CHECK: ", note)

func shot(state: String) -> void:
	for i in 3:
		ui.queue_redraw()
		await RenderingServer.frame_post_draw
	var picture := root.get_texture().get_image()
	check(picture.get_size() == root.size and not picture.is_invisible(), state + " frame")
	if state in ["empty","stock","preview","blocked"]:
		var point := (Vector2(373,241)-Vector2(240,135)) * root.size.y/270.0 + Vector2(root.size)*0.5
		var fill := picture.get_pixelv(Vector2i(point))
		check((fill.g>0.72 and fill.g>fill.r*1.2) == (state!="blocked"),state + " primary action contrast")
	check(picture.save_png(output.path_join(device + "-" + state + ".png")) == OK, state)

func finger(down: bool, p: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 170331
	event.pressed = down
	event.position = field.get_canvas_transform() * p
	field._input(event)

func press(p: Vector2) -> void:
	if not field.touch_controls:
		ui.handle_click(p, MOUSE_BUTTON_LEFT)
		return
	finger(true,p)
	finger(false,p)

func layout(phone: bool) -> void:
	device = "phone" if phone else "pc"
	field.touch_controls = phone
	root.position = Vector2i(-4000,-4000)
	root.size = Vector2i(844,390) if phone else Vector2i(1280,720)
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	await process_frame
	var frame := root.get_node("PhoneFrame")
	frame.active = phone
	var screen := root.get_visible_rect()
	root.canvas_transform = frame.fit_frame(screen.size,screen,false)
	frame.bounds = root.canvas_transform.affine_inverse() * screen
	frame.safe_bounds = frame.bounds
	await process_frame
	check(root.mode == Window.MODE_WINDOWED and DisplayServer.window_get_position().x < 0, "isolated window")
	check(ui.search.get_rect().end.y <= ui.ROWS.position.y, "search overlaps list: "+str(ui.search.get_rect()))

func stock_vault() -> void:
	var stock: Dictionary = field.profile.data.duplicate(true)
	for pair in [[3,2],[16,4],[20,5],[7,3],[13,1],[10,2],[17,3],[9,8],[36,5],[39,7],[5,1],[6,9]]:
		var item: Dictionary = field.seal(pair[0])
		item.rank = pair[1]
		if item.rank >= 6:
			item.wear = 2
		stock.vault.append(item)
	for i in 5:
		stock.plan[i] = stock.vault[[7,1,10,9,8][i]].uid
	check(field.profile.valid(stock), "fixture")
	field.profile.data = stock

func measure_catalog() -> void:
	var longest := ["",""]
	var widths := [0.0,0.0]
	var max_height := 0
	var missing := ""
	for id in range(3,field.Catalog.ITEMS.size()):
		for rank in range(1,field.Craft.MAX_RANK+1):
			for node in field.Catalog.width_at(rank):
				var form: Dictionary = field.Catalog.node_item(id,rank,node)
				var spec: Dictionary = field.Catalog.describe(form)
				if node==0 and rank in [1,6,9]:
					var layout: Dictionary = ui.details.detail_layout(form,16,12)
					max_height = maxi(max_height,layout.h)
					check(layout.h<=260,"detail height: "+spec.name)
					for line in layout.rows:
						var line_width: float = ui.type.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x
						check(line_width<=layout.w-12,"detail line width: "+line)
				for i in 2:
					var title: String = [spec.name,spec.hint][i]
					var width: float = ui.type.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,9-i).x
					if width > widths[i]:
						widths[i] = width
						longest[i] = title
	for ch in "仓库还没有刻印成功撤离后带回的会存入选择战区主动被动装备耗法冷却分钟内返回预览技能详情卸下传奇":
		if not ui.type.has_char(ch.unicode_at(0)) and not missing.contains(ch):
			missing += ch
	print("Vault label widths: ",widths," ",longest," missing: ",missing," max detail height: ",max_height)
	check(widths[0] <= 49 and missing.is_empty(), "name width and glyphs")

func exercise(phone: bool) -> void:
	await layout(phone)
	ui.set_mode(0)
	ui.sort_by = 0
	ui.descending = true
	var row := Vector2(404,99)
	var first: Dictionary = ui.item_at_row(row)
	var before: Dictionary = field.profile.data.duplicate(true)
	await shot("stock")
	press(row)
	check(ui.selected_uid == first.uid, "select first")
	if phone:
		await shot("choice")
		press(ui.CHOICE_INFO.get_center())
		check(ui.mobile_detail == first, "touch details")
		await shot("detail")
		press(row)
		check(ui.mobile_detail.is_empty() and ui.touch_choice == first.uid, "back to choice")
		press(ui.CHOICE_CLOSE.get_center())
		press(ui.MOBILE_NEXT.get_center())
		check(ui.offset == ui.rows_shown(), "next page")
		press(ui.MOBILE_PREV.get_center())
	else:
		await shot("selected")
		var shift := InputEventKey.new()
		shift.keycode = KEY_SHIFT
		shift.physical_keycode = KEY_SHIFT
		shift.pressed = true
		Input.parse_input_event(shift)
		await shot("detail")
		check(ui.details.item == first and ui.details.z_index > ui.search.z_index, "Shift details")
		shift.pressed = false
		Input.parse_input_event(shift)
		ui.handle_key(KEY_ESCAPE)
	press(ui.slot_at(4).get_center())
	press(row)
	check(ui.loadout_preview(ui.DEPART.get_center()).get("error") == ERR_INVALID_PARAMETER, "reject active passive slot")
	await shot("blocked")
	press(ui.slot_at(2).get_center())
	check(ui.loadout_preview(ui.DEPART.get_center()).has("traits"), "preview")
	await shot("preview")
	press(ui.ITEM_INFO.get_center())
	await shot("comparison")
	check(ui.details.item == first and ui.details.context=="试装" and not ui.details.baseline.is_empty(),"preview detail uses fitted traits")
	press(row)
	ui.handle_key(KEY_ESCAPE)
	press(ui.FILTER.get_center())
	await shot("elements")
	press(Vector2(230,100))
	check(not ui.filter_open and ui.selected_uid=="" and ui.touch_choice=="","outside tap closes only the menu")
	press(ui.FILTER.get_center())
	press(ui.FILTER_MENU.position + Vector2(75,7))
	check(ui.element_filter == 1 and not ui.visible_items().is_empty(), "filter")
	press(ui.SORT.get_center())
	await shot("sort")
	press(ui.SORT_MENU.position + Vector2(32,ui.menu_step()*4+7))
	check(ui.sort_by == 4, "sort by strength")
	await shot("filtered")
	ui.search.text = "不存在的刻印"
	ui.search.text_changed.emit(ui.search.text)
	check(ui.visible_items().is_empty(), "combined filters")
	await shot("zero")
	press(ui.RESET_FILTERS.get_center())
	check(not ui.has_item_filters(), "reset filters")
	press(ui.KIND.get_center())
	press(ui.KIND.get_center())
	check(ui.kind_filter==2 and ui.visible_items().all(func(item): return field.Catalog.ITEMS[item.id].type=="passive"),"type filter")
	press(ui.CLEAR_RESULTS.get_center())
	check(not ui.has_item_filters() and ui.visible_items().size()==before.vault.size(),"clear filter with matches")
	press(ui.ORDER.get_center())
	check(not ui.descending, "reverse order")
	press(Vector2(420,248))
	check(ui.chart.visible and ui.chart.departing, "toy departure hotspot")
	ui.chart.close(false)
	check(field.profile.data == before, "inspection or map cancellation changed inventory")

func edge_cases() -> void:
	var stock: Dictionary = field.profile.data.duplicate(true)
	stock.last = {"outcome":"escaped","kills":2,"seconds":107,"fresh":[],"returned":[],"lost":[]}
	stock.manuals = {"well":0}
	stock.manual = "well"
	var long_item: Dictionary = field.seal(34)
	long_item.rank = 9
	stock.vault.append(long_item)
	check(field.profile.valid(stock),"report fixture")
	field.profile.data = stock
	field.chosen_map = 2
	field.chosen_difficulty = 1
	var row := Vector2(396,97)
	for phone in [false,true]:
		await layout(phone)
		ui.set_mode(0)
		ui.sort_by = 0
		ui.descending = true
		await shot("report-link")
		press(row)
		if phone:
			await shot("long-choice")
			press(ui.CHOICE_CLOSE.get_center())
		else:
			press(ui.ITEM_INFO.get_center())
			await shot("long-detail")
			press(row)
			ui.handle_key(KEY_ESCAPE)
		press(ui.slot_at(4).get_center())
		press(row+Vector2(0,ui.row_height()))
		check(ui.loadout_preview(ui.DEPART.get_center()).get("error")==ERR_INVALID_PARAMETER, "passive only")
		press(ui.slot_at(3).get_center())
		await shot("sealed")
		ui.handle_key(KEY_ESCAPE)
		if not phone:
			continue
		finger(true,row)
		field.touch_lists.pressed_at -= 450
		finger(false,row)
		check(ui.mobile_detail==long_item,"long press")
		press(row)
		finger(true,row)
		var drag := InputEventScreenDrag.new()
		drag.index = 170331
		var end: Vector2 = ui.slot_at(1).get_center()
		drag.position = field.get_canvas_transform()*end
		field._input(drag)
		await shot("drag")
		finger(false,end)
		check(field.profile.data.plan[1]==long_item.uid, "drag exact item")
		press(ui.remove_rect(1).get_center())
		check(field.profile.data.plan[1]=="", "remove dragged seal")
		ui.set_mode(0)
		press(ui.slot_at(1).get_center())
		press(row)
		press(ui.DEPART.get_center())
		check(field.profile.data.plan[1]==long_item.uid and not ui.chart.visible,"confirm fits without departing")
		ui.handle_key(KEY_ENTER)
		check(not ui.chart.visible and field.profile.data.pending.is_empty(),"repeated Enter never departs after fitting")
		ui.handle_key(KEY_ESCAPE)

func stage() -> void:
	# Godot can restore the project's fullscreen mode even with --windowed on Windows.
	for folder in ["", "tests", "data", "fonts", "art", "paper", "music", ".godot/imported"]:
		var target := output.path_join(folder)
		check(DirAccess.make_dir_recursive_absolute(target) == OK, target)
		var source := "res://".path_join(folder)
		for file in DirAccess.get_files_at(source):
			if folder == "" and not (file.ends_with(".gd") or file in ["default_bus_layout.tres","main.tscn"]):
				continue
			if folder == "tests" and file != "vault_design.gd":
				continue
			check(DirAccess.copy_absolute(source.path_join(file),target.path_join(file)) == OK,file)
	var overrides := {
		"display/window/size/mode": Window.MODE_WINDOWED,
		"display/window/size/initial_position_type": Window.WINDOW_INITIAL_POSITION_ABSOLUTE,
		"display/window/size/initial_position": Vector2i(-4000,-4000),
		"application/config/name": "VaultDesignQA",
	}
	for key in overrides:
		ProjectSettings.set_setting(key,overrides[key])
	check(ProjectSettings.save_custom(output.path_join("project.godot")) == OK,"windowed project")
	print("Vault design project: ",output)
	quit(1 if failed else 0)

func run() -> void:
	output = OS.get_environment("TEMP").replace("\\","/").path_join("huangyuan-vault-design-%d" % OS.get_process_id())
	var create_error := DirAccess.make_dir_absolute(output)
	if create_error != OK:
		printerr(output,": ",error_string(create_error))
		quit(2)
		return
	if DisplayServer.get_name() == "headless":
		stage()
		return
	DisplayServer.window_set_position(Vector2i(-4000,-4000))
	await process_frame
	print("Vault display: ",DisplayServer.get_name()," mode=",root.mode," position=",DisplayServer.window_get_position())
	if root.mode != Window.MODE_WINDOWED or DisplayServer.window_get_position().x >= 0 or OS.has_feature("bili_toy"):
		printerr("Expected offscreen windowed desktop renderer")
		quit(2)
		return
	print("Vault design captures: ",output)
	field = load("res://main.tscn").instantiate()
	field.profile_path = output.path_join("vault-design.cfg")
	var settings := ConfigFile.new()
	settings.set_value("controls","fullscreen",false)
	settings.set_value("controls","lock_mouse",false)
	settings.set_value("mix","music_enabled",false)
	if settings.save(field.profile_path + ".audio") != OK:
		quit(2)
		return
	root.add_child(field)
	await process_frame
	ui = field.logistics
	if not OS.get_cmdline_user_args().has("--native"):
		ui.type = load("res://fonts/game-ui.ttf")
		ui.details.type = ui.type
		ui.search.add_theme_font_override("font",ui.type)
	measure_catalog()
	for phone in [false,true]:
		await layout(phone)
		await shot("empty")
	stock_vault()
	for phone in [false,true]:
		await exercise(phone)
	await edge_cases()
	field.free()
	print("Vault design: ", "failed" if failed else "passed")
	quit(1 if failed else 0)
