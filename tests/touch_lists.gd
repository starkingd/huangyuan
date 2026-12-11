extends SceneTree

var field
var failed := false
var identifier := -1870012345

func _initialize() -> void:
	call_deferred("run")

func expect(ok: bool, title: String) -> void:
	if not ok:
		printerr(title)
		failed = true

func finger(down: bool, p: Vector2, canceled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.index=identifier
	e.position = field.get_canvas_transform()*p
	e.pressed = down
	e.canceled = canceled
	field._input(e)

func drag(p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index=identifier
	e.position = field.get_canvas_transform()*p
	field._input(e)

func swipe(a: Vector2, b: Vector2) -> void:
	finger(true,a)
	for i in range(1,9):
		drag(a.lerp(b,i/8.0))
	finger(false,b)

func run() -> void:
	var frame=root.get_node("PhoneFrame")
	var base:=Rect2(0,0,480,270)
	for size in [Vector2(896,414),Vector2(926,428),Vector2(932,430),Vector2(956,440),Vector2(440,956),Vector2(845,325)]:
		var screen:=Rect2(Vector2.ZERO,size)
		for cut in [Vector4.ZERO,Vector4(62,0,18,21),Vector4(18,0,62,21),Vector4(0,65,0,34)]:
			var safe:=screen.grow_individual(-cut.x,-cut.y,-cut.z,-cut.w)
			var view:Transform2D=frame.fit_frame(size,safe,size.y>size.x)
			var inverse:=view.affine_inverse()
			var ui_rect:=view*base
			expect(safe.grow(.01).encloses(ui_rect) and ui_rect.get_center().distance_to(safe.get_center())<.01,"The whole UI fits and centers within all four real insets")
			expect(absf(ui_rect.size.x-safe.size.x)<.01 or absf(ui_rect.size.y-safe.size.y)<.01,"Use the available safe area without extra letterboxing")
			var covered:=view*(inverse*screen)
			expect(covered.position.distance_to(screen.position)<.01 and covered.end.distance_to(screen.end)<.01,"World extends behind asymmetric insets")
			for p in [Vector2(45,185),Vector2(441,238),Vector2(320,100)]:
				expect((inverse*(view*p)).distance_to(p)<.01,"Drawn controls agree with pointer coordinates after a turn")
	field = load("res://main.tscn").instantiate()
	field.profile_path = "user://touch-list-qa-%d.cfg"%OS.get_process_id()
	root.add_child(field)
	await process_frame
	field.set_process(false)
	var ui = field.logistics
	var cfg := ConfigFile.new()
	if cfg.load("res://demo/full_unlock.cfg")!=OK or field.profile.commit(cfg.get_value("logistics","state"))!=OK:
		quit(1)
		return
	var a := Vector2(446,183)
	var b := Vector2(446,100)
	for mode in [0,1,3]:
		ui.set_mode(mode)
		swipe(a,b)
		expect(ui.offset==2 and ui.selected_uid=="" and ui.checked.is_empty(),"Swipe must scroll, not select, in mode %d"%mode)
		swipe(b,a)
		expect(ui.offset==0,"Reverse swipe")
		swipe(Vector2(469,89),Vector2(469,226))
		expect(ui.offset==ui.visible_items().size()-ui.rows_shown(),"Scrollbar reaches last item")
	finger(true,b)
	finger(false,b,true)
	expect(ui.checked.is_empty(),"Canceled tap cannot check a material")
	swipe(b,b+Vector2(1,2))
	expect(ui.checked.size()==1,"Tap with slight finger jitter checks exactly once")
	finger(true,b)
	field.touch_lists.pressed_at -= 450
	finger(false,b)
	expect(not ui.mobile_detail.is_empty() and ui.checked.size()==1,"Long press reads a salvage candidate without altering the selection")
	swipe(b,b)
	expect(ui.mobile_detail.is_empty(),"Tap dismisses details")
	ui.salvage_sheet = true
	var offset: int = ui.offset
	swipe(a,b)
	expect(ui.offset==offset and ui.checked.size()==1,"Modal swipe cannot reach list behind it")
	ui.salvage_sheet = false
	ui.set_mode(0)
	var seed:Dictionary=ui.item_at_row(b)
	identifier=1870012345
	var before:Array=field.profile.data.plan.duplicate()
	swipe(b,b+Vector2(6,2))
	expect(ui.touch_choice==seed.uid and field.profile.data.plan==before,"Tapping a row with finger drift opens slot choices without equipping")
	swipe(ui.CHOICE_INFO.get_center(),ui.CHOICE_INFO.get_center())
	expect(ui.mobile_detail==seed,"The item sheet opens skill details")
	swipe(b,b)
	expect(ui.mobile_detail.is_empty() and ui.touch_choice==seed.uid,"Dismissing details returns to the same item")
	swipe(ui.choice_target(3).get_center(),ui.choice_target(3).get_center())
	expect(ui.touch_choice=="" and field.profile.data.plan[3]==seed.uid,"Tapping a destination equips exactly that seal")
	var next:Dictionary=ui.item_at_row(b+Vector2(0,30))
	swipe(b+Vector2(0,30),ui.slot_at(0).get_center())
	expect(field.profile.data.plan[0]==next.uid,"Dragging an item onto a slot persists the correct UID")
	before=field.profile.data.plan.duplicate()
	swipe(b,Vector2(194,236))
	expect(before==field.profile.data.plan and ui.touch_choice=="","A missed drag neither equips nor opens another view")
	ui.set_mode(1)
	swipe(b+Vector2(0,60),ui.slot_at(1).get_center())
	expect(ui.material_slots[1]==ui.item_at_row(b+Vector2(0,60)).uid and before==field.profile.data.plan,"Dragging a crafting material never changes the equipped plan")
	ui.set_mode(0)
	ui.set_manual_open(true)
	ui.library.owned_only = false
	var manual: String = field.profile.data.manual
	swipe(Vector2(435,180),Vector2(435,88))
	expect(ui.library.page==1 and field.profile.data.manual==manual,"Swiping over manual equip buttons only pages")
	ui.set_manual_open(false)
	ui.set_mode(2)
	swipe(Vector2(340,146),Vector2(130,146))
	expect(ui.book_page==1 and not ui.zoom_book,"Horizontal tree swipe turns one route without selecting a node")
	ui.zoom_book = true
	ui.book_center = 0.5
	swipe(Vector2(220,181),Vector2(220,114))
	expect(ui.book_center>0.5 and ui.book_page==1,"Vertical zoomed tree pan keeps its route")
	ui.ready_open = true
	swipe(Vector2(431,215),Vector2(431,130))
	expect(ui.ready_page==1 and ui.craft_sheet.is_empty(),"Ready list pages, does not open crafting")
	ui.set_mode(0)
	field.profile.data.last = {"outcome":"escaped","returned":field.profile.data.vault.slice(0,12),"lost":[],"fresh":[]}
	ui.open_report()
	swipe(Vector2(190,195),Vector2(190,121))
	expect(ui.report_scroll==4 and ui.report_open,"Report item rows scroll without jumping to the warehouse")
	field.profile.data.last = {}
	ui.report_open = false
	field.deploy()
	for i in 13:
		field.drops.append({"item":field.seal(3+i%5),"p":field.player})
	var g: Rect2 = field.ground_list_rect()
	swipe(g.position+Vector2(10,59),g.position+Vector2(10,-5))
	expect(field.ground_offset==4 and field.drops.size()==13 and field.pickup_drag.is_empty(),"Ground pile scroll leaves loot untouched")
	var source: Vector2 = g.position+Vector2(20,8)
	var loot: Dictionary = field.nearby_at(source)
	finger(true,source)
	drag(source+Vector2(-17,1))
	expect(is_same(field.pickup_drag,loot),"Sideways ground gesture carries the touched drop")
	finger(false,Vector2(23,246))
	expect(field.bag[0]==loot.item and not field.drops.has(loot),"Ground drag lands in the intended bag slot")
	field.set_inventory(true)
	field.inventory.notes_open = true
	field.inventory.note_titles = PackedStringArray(["a","b","c","d","e","f","g","h"])
	swipe(Vector2(173,169),Vector2(173,103))
	expect(field.inventory.note_offset==3,"Recipe notes clamp to the final page")
	field.inventory.viewing_manuals = true
	field.inventory.note_offset = 0
	field.inventory.manual_drops = {"a":{},"b":{},"c":{},"d":{},"e":{}}
	swipe(Vector2(173,169),Vector2(173,103))
	expect(field.inventory.note_offset==2,"Manual scroll pile exposes all entries")
	field.set_inventory(false)
	field.state = "abandon"
	field.exit_review = {"rows":range(9)}
	swipe(Vector2(147,174),Vector2(147,110))
	expect(field.exit_scroll==3 and field.state=="abandon","Exit review scroll cannot confirm a loss")
	print("Touch list checks: ","failed" if failed else "passed")
	var path: String = field.profile_path
	field.free()
	DirAccess.remove_absolute(path)
	quit(1 if failed else 0)
