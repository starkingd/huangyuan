extends SceneTree

class TextProbe extends "res://manual_library.gd":
	var drawn := PackedStringArray()

	func _draw() -> void:
		drawn.clear()
		super._draw()

	func label(value: String, x: float, y: float, size := 9, color := WHITE) -> void:
		drawn.append(value)
		super.label(value,x,y,size,color)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var field = load("res://game.gd").new()
	field.profile = load("res://logistics_save.gd").new("user://search-ui-%d.cfg"%OS.get_process_id(),field.BLUEPRINTS.size())
	var ui = load("res://logistics.gd").new()
	ui.game = field
	field.logistics = ui
	ui.library.free()
	ui.library = TextProbe.new()
	root.add_child(ui)
	ui.set_manual_open(true)
	var library = ui.library
	var query: LineEdit = library.query
	for i in 3:
		await process_frame
	print("Manual search: rect=",query.get_rect()," minimum=",query.get_combined_minimum_size()," font=",query.get_theme_font_size("font_size")," filter row=",library.tag_rect(0))
	var passed := true
	for sample in ["","焰","雷 火"]:
		query.text = sample
		query.grab_focus()
		await process_frame
		var bounds := query.get_rect()
		passed = passed and bounds.is_equal_approx(library.SEARCH) and bounds.end.y+2<=library.tag_rect(0).position.y
		for i in 13:
			passed = passed and not bounds.intersects(library.tag_rect(i))
	query.clear()
	if DisplayServer.get_name()!="headless":
		query.release_focus()
		library.queue_redraw()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://build/manual-search-layout.png")
	var sample_book: Dictionary = field.profile.data.duplicate(true)
	sample_book.manuals = {"forge":100}
	passed = passed and field.profile.commit(sample_book)==OK
	library.open_practice("forge")
	library.click(library.STAT_TAB.get_center(),MOUSE_BUTTON_LEFT)
	library.click(library.adjust_rect(2,true).get_center(),MOUSE_BUTTON_LEFT)
	passed = passed and library.stat_page and not query.visible and library.draft[2]==1
	if DisplayServer.get_name()!="headless":
		library.queue_redraw()
		await RenderingServer.frame_post_draw
		passed = passed and root.get_texture().get_image().save_png("res://build/manual-attributes.png")==OK
	library.click(library.RESTART.get_center(),MOUSE_BUTTON_LEFT)
	library.keypress(KEY_ESCAPE)
	passed = passed and library.stat_page and not library.reset_confirm and library.draft[2]==1
	library.close_practice()
	var catalog: Dictionary = field.profile.data.duplicate(true)
	catalog.manuals["metal.edge"] = field.Cultivation.threshold(6)
	catalog.manuals["metal.quill"] = 0
	catalog.manual_paths = {"metal.edge":["intensity","homing"]}
	passed = passed and field.profile.commit(catalog)==OK
	library.open()
	query.text = "自动寻敌"
	library.click(library.SCOPE.get_center(),MOUSE_BUTTON_LEFT)
	passed = passed and library.filtered().size()==3 and library.filtered().back()=="forge"
	if DisplayServer.get_name()!="headless":
		library.queue_redraw()
		await RenderingServer.frame_post_draw
		passed = passed and root.get_texture().get_image().save_png("res://build/manual-trait-search.png")==OK
	var materials: Dictionary = field.profile.data.duplicate(true)
	materials.manuals["sword"] = field.Cultivation.threshold(3)
	materials.shards["金"] = 1
	for i in 6:
		materials.vault.append({"uid":"hidden-instance-%d-b17e9f"%i,"id":6,"rank":1})
	materials.plan[0] = materials.vault.back().uid
	passed = passed and field.profile.commit(materials)==OK
	library.open_practice("sword")
	passed = passed and library.gate.candidates.size()==5 and not library.gate.candidates.has(materials.plan[0])
	if DisplayServer.get_name()!="headless":
		library.queue_redraw()
		await RenderingServer.frame_post_draw
		var words := " ".join(library.drawn)
		passed = passed and not words.contains("hidden-instance") and not words.contains("b17e9f") and words.contains("还差 7 片") and words.contains("仓库可用 5 枚")
		passed = passed and root.get_texture().get_image().save_png("res://build/manual-promotion-materials.png")==OK
	library.practice_click(library.trait_rect(0).get_center())
	library.practice_click(library.PROMOTE.get_center())
	passed = passed and field.profile.data==materials
	var funded := materials.duplicate(true)
	funded.shards["金"] = 8
	passed = passed and field.profile.commit(funded)==OK
	library.practice_click(library.PROMOTE.get_center())
	passed = passed and field.profile.data.vault.size()==5 and field.profile.data.shards["金"]==0 and field.profile.find_item(materials.plan[0]).id==6
	var mastered: Dictionary = field.profile.data.duplicate(true)
	mastered.manuals.sword = field.Cultivation.MAX_XP
	mastered.manual_paths.sword = ["","",""]
	passed = passed and field.profile.commit(mastered)==OK and field.profile.free_points("sword")==45
	library.open_practice("sword")
	if DisplayServer.get_name()!="headless":
		library.queue_redraw()
		await RenderingServer.frame_post_draw
		passed = passed and " ".join(library.drawn).contains("还有 3 项特性待选")
	library.close_practice()
	var disk = load("res://logistics_save.gd").new(field.profile.path,field.BLUEPRINTS.size())
	passed = passed and disk.error==OK and disk.manual_choices("sword")==["","",""]
	library.open_practice("sword")
	for stage in 3:
		passed = passed and library.gate.rank==field.Cultivation.GATES[stage]
		library.practice_click(library.trait_rect(1).get_center())
		library.practice_click(library.PROMOTE.get_center())
	passed = passed and library.gate.is_empty() and field.profile.manual_choices("sword").count("")==0 and field.profile.data.vault==mastered.vault and field.profile.data.shards==mastered.shards
	ui.free()
	field.music.free()
	field.mix_panel.free()
	field.free()
	print("Search geometry: ","passed" if passed else "failed")
	quit(0 if passed else 1)
