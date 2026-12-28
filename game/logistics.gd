extends "res://hud.gd"

class DetailOverlay extends "res://hud.gd":
	var item := {}
	var anchor := Vector2.ZERO
	var traits := {}
	var context := "当前"
	var sealed := false
	var baseline := ""
	var paper := StyleBoxFlat.new()

	func _ready() -> void:
		super._ready()
		paper.bg_color = Color("#11231f")
		paper.set_corner_radius_all(4)
		paper.set_border_width_all(1)
		paper.border_color = Color("#436158")
		paper.shadow_size = 5
		paper.shadow_color = Color(0,0,0,0.35)

	func panel(x: float, y: float, w: float, h: float, _accent := LINE) -> void:
		draw_style_box(paper,Rect2(x,y,w,h))

	func detail_wrap(paragraphs: PackedStringArray, width: float) -> PackedStringArray:
		# Use Chinese line breaking so punctuation and decimal values stay together.
		var rows := PackedStringArray()
		for paragraph in paragraphs:
			var block := TextParagraph.new()
			block.width = width
			block.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
			block.add_string(paragraph,type,9,"zh")
			for i in block.get_line_count():
				var span := block.get_line_range(i)
				rows.append(paragraph.substr(span.x,span.y-span.x))
		return rows

	func _draw() -> void:
		if item.is_empty():
			return
		var point := anchor
		if game.touch_controls or not game.logistics.mobile_detail.is_empty():
			draw_rect(PhoneFrame.extend(Rect2(0,0,480,270)),Color(0.02,0.06,0.05,0.78))
			var layout := detail_layout(item,traits.stats[2],12 if baseline!="" else 0)
			# The shared tooltip places its right edge eight units before the anchor.
			point = Vector2(248+layout.w*0.5,135)
		render_skill_detail(item,point,traits,context,sealed,baseline)

const SLOT_Y := [86, 114, 142, 170, 198]
const SLOT_NAMES := ["技能 1", "技能 2", "技能 3", "封存槽", "被动槽"]
const VAULT_BG := Color("#0c1917")
const VAULT_BAR := Color("#142823")
const VAULT_RULE := Color("#2c443c")
const VAULT_HOVER := Color("#1b352e")
const VAULT_PICK := Color("#1c483c")
const VAULT_QUIET := Color("#78958a")
var vault_fill := StyleBoxFlat.new()
const Craft = preload("res://crafting.gd")
const Catalog = preload("res://seal_catalog.gd")
const SEARCH := Rect2(200, 63, 76, 22)
const FILTER := Rect2(279, 65, 55, 20)
const KIND := Rect2(337,65,42,20)
const SORT := Rect2(382,65,66,20)
const ORDER := Rect2(450,65,21,20)
const SORT_MENU := Rect2(382,85,88,105)
const SORT_NAMES := ["入库时间","转数","敏捷","体力","力量","智慧","幸运"]
const KINDS := ["全类型","主动","被动"]
const FILTER_MENU := Rect2(251, 86, 150, 77)
const MODES := ["整备", "合成", "配方簿", "碎片"]
const QUICK := Rect2(370, 232, 96, 23)
const CRAFT_CANCEL := Rect2(193,211,96,20)
const CRAFT_CONFIRM := Rect2(298,211,125,20)
const CRAFT_CONSENT := Rect2(51,211,130,20)
const PICK_SPARES := Rect2(200,237,61,23)
const SALVAGE := Rect2(264,237,66,23)
const UNDO_SALVAGE := Rect2(8,238,65,21)
const BREAK_VIEW := Rect2(348,40,80,18)
const BREAK_CANCEL := Rect2(51,207,74,22)
const BREAK_SKIP := Rect2(139,207,137,22)
const BREAK_ALL := Rect2(289,207,140,22)
const REFORGE := Rect2(337, 237, 132, 23)
const BOOK_PREV := Rect2(8, 78, 49, 121)
const BOOK_NEXT := Rect2(423, 78, 49, 121)
const MATERIAL_Y := [86, 112, 138, 164]
const ROW_COUNT := 6
const REPORT := Rect2(412, 36, 56, 24)
const DEPART := Rect2(365, 235, 107, 27)
const ROWS := Rect2(200, 86, 272, 119)
const ITEM_INFO := Rect2(438,207,34,23)
const RESET_FILTERS := Rect2(300,153,72,19)
const CLEAR_RESULTS := Rect2(400,207,72,23)
const RPT_CLOSE := Rect2(359, 48, 69, 20)
const RPT_ITEMS := Rect2(166,48,56,20)
const RPT_HITS := Rect2(122,48,40,20)
const RPT_SHARDS := Rect2(226,48,56,20)
const RPT_TYPE := Rect2(286,48,66,20)
const RPT_ROWS := Rect2(55,110,369,108)
const RPT_COUNT := 6
const OUTCOMES := {"escaped": "撤离成功", "dead": "战局阵亡", "timeout": "撤离超时", "abandoned": "中途离场"}

var selected_uid := ""
const MOBILE_PREV := Rect2(69,8,22,22)
const MOBILE_NEXT := Rect2(92,8,22,22)
const MOBILE_INFO := Rect2(115,8,25,22)
var mobile_detail := {}
var touch_choice := ""
const CHOICE_BOX := Rect2(38,34,404,206)
const CHOICE_INFO := Rect2(50,198,98,32)
const CHOICE_REMOVE := Rect2(157,198,104,32)
const CHOICE_CLOSE := Rect2(324,198,106,32)
var fitting_slot := -1
var filters := ["全部"] + Catalog.ELEMENTS
var element_filter := 0
var sort_by := 0
var descending := true
var sort_open := false
var kind_filter := 0
var list_source := {}
var list_options := []
var list_result := []
var traits_source := {}
var current_traits := {}
var preview_key := []
var preview_value := {}
var search := LineEdit.new()
var details := DetailOverlay.new()
var offset := 0
var report_open := false:
	set(value):
		report_open = value
		search.visible = not value and mode != 2
enum ReportPage { ITEMS, SHARDS, RECIPES, HITS }
var report_page := ReportPage.ITEMS
var report_scroll := 0
var message := ""
var mode := 0
var material_slots := ["", "", "", ""]
var book_page := 0
var book_element := 0
var book_kind := 0
var zoom_book := false
var book_center := 0.5
const CHART := Rect2(61,108,356,94)
const BOOK_KIND := Rect2(211,80,66,15)
const BOOK_ZOOM := Rect2(283,80,62,15)
const BOOK_READY := Rect2(351,80,64,15)
const READY_ROWS := Rect2(12,115,456,126)
const READY_PREV := Rect2(359,245,24,16)
const READY_NEXT := Rect2(442,245,24,16)
const READY_COUNT := 6
var ready_open := false
var ready_page := 0
var ready_filter_key := []
var ready_all := []
var ready_visible := []
var book_lane := 0
var chart_id := -1
var chart_scale := false
var chart_center := 0.5
var chart_nodes := []
var pinned_key := ""
var craft_sheet := {}
var supply_source := {}
var supply_key := ""
var supply_rows := []
var return_recipe := ""
const BACK_RECIPE := Rect2(116,66,77,16)
const PRESETS := Rect2(69,64,42,20)
const MAP_PICK := Rect2(114,64,81,20)
const MANUAL_PICK := Rect2(251,236,109,24)
var library := preload("res://manual_library.gd").new()
var manual_open := false
var chart := preload("res://expedition_chart.gd").new()
const PRESET_CLOSE := Rect2(378,35,38,17)
const PRESET_SAVE := Rect2(185,211,104,21)
const PRESET_APPLY := Rect2(298,211,118,21)
var preset_index := -1
var overwrite_armed := false
var preset_note := ""
var preset_source := {}
var preset_view := {}
var shard_tag := "火"
var forge_index := 0
var forged_uid := ""
const FORGED_ITEM := Rect2(54,66,59,16)
var checked := {}
var salvage_sheet := false
var salvage_elements := false
var salvage_source := {}
var salvage_selection := {}
var salvage_refs := {}
var salvage_batch := {}
var quantity := 1
const Q_MINUS := Rect2(8,207,20,19)
const Q_PLUS := Rect2(67,207,20,19)
const Q_MAX := Rect2(90,207,38,19)
var filter_open := false
var message_ok := false

func _ready() -> void:
	super._ready()
	vault_fill.corner_detail = 8
	search.position = SEARCH.position
	search.placeholder_text = "名称 / 效果"
	search.tooltip_text = "可组合名称、元素、效果、词条或转数，例如：时间 主动 冻结"
	search.clear_button_enabled = true
	search.expand_to_text_length = false
	var clear_icon := search.get_theme_icon("clear").get_image()
	clear_icon.resize(10, 10, Image.INTERPOLATE_LANCZOS)
	search.add_theme_icon_override("clear", ImageTexture.create_from_image(clear_icon))
	search.add_theme_font_override("font", type)
	search.add_theme_font_size_override("font_size", 9)
	search.add_theme_constant_override("minimum_character_width", 1)
	for style in ["normal", "focus"]:
		var frame := StyleBoxFlat.new()
		frame.bg_color = INK
		frame.set_border_width_all(1)
		frame.border_color = MINT if style == "focus" else LINE
		frame.content_margin_left = 4
		search.add_theme_stylebox_override(style, frame)
	add_child(search)
	details.game = game
	details.z_index = 1
	add_child(details)
	chart.game = game
	chart.hide()
	add_child(chart)
	search.size = SEARCH.size
	library.game = game
	library.hide()
	add_child(library)
	library.setup(search)
	# The library takes its own copy of the original field in setup().
	for style in ["normal", "focus"]:
		var frame := StyleBoxFlat.new()
		frame.bg_color = VAULT_BAR
		frame.set_corner_radius_all(3)
		frame.set_border_width_all(1)
		frame.border_color = MINT if style == "focus" else VAULT_RULE
		frame.content_margin_left = 5
		frame.content_margin_right = 3
		frame.content_margin_top = 0
		frame.content_margin_bottom = 0
		search.add_theme_stylebox_override(style, frame)
	search.add_theme_color_override("font_color",WHITE)
	search.add_theme_color_override("font_placeholder_color",SOFT)
	search.add_theme_color_override("caret_color",MINT)
	search.add_theme_color_override("selection_color",VAULT_PICK)
	search.size = SEARCH.size
	search.text_changed.connect(func(_value): offset = 0; selected_uid = ""; checked.clear())
	search.text_submitted.connect(func(_value): search.release_focus())

func show_message(value: String) -> void:
	message = value
	message_ok = false

func open_report() -> void:
	report_open = true
	var report: Dictionary = game.profile.data.last
	var hits: Array = report.get("hits",[])
	report_page = ReportPage.HITS if report.get("outcome","")=="dead" and not hits.is_empty() and hits[0].lethal else ReportPage.ITEMS
	report_scroll = 0
	set_mode(0)
	message = ""
	selected_uid = ""
	offset = 0

func visible_items() -> Array:
	var options := [mode,element_filter,kind_filter,search.text,sort_by,descending]
	if mode == 3:
		options.append(material_slots.duplicate())
	# Profile commits replace the state atomically; hovering only redraws the same list.
	if is_same(list_source,game.profile.data) and options == list_options:
		return list_result
	var items: Array = game.profile.data.vault.duplicate()
	if mode == 3:
		items = items.filter(func(item): return not Craft.legendary(item) and not game.profile.data.plan.has(item.uid) and not material_slots.has(item.uid))
	if element_filter > 0:
		items = items.filter(func(item): return filters[element_filter] in game.Catalog.describe(item).elements)
	if kind_filter != 0:
		items = items.filter(func(item): return (Catalog.ITEMS[item.id].type == "passive") == (kind_filter == 2))
	var words := Array(search.text.replace("　"," ").replace("\t"," ").strip_edges().split(" ",false))
	if not words.is_empty():
		items = items.filter(func(item):
			var spec: Dictionary = game.Catalog.describe(item)
			for word: String in words:
				if word in Catalog.ELEMENTS:
					if word not in spec.elements:
						return false
				elif word in Catalog.ATTRIBUTES:
					if not game.seal_attributes(item).has(Catalog.ATTRIBUTES.find(word)):
						return false
				elif word in ["主动","被动"]:
					if (word=="被动")!=(spec.type=="passive"):
						return false
				elif not (spec.search_text.contains(word) or game.rank_name(item).contains(word) or spec.element_name.contains(word) or Catalog.ITEMS[item.get("root",item.id)].name.contains(word)):
					return false
			return true)
	if sort_by == 0:
		if descending:
			items.reverse()
	else:
		var values := {}
		var added := {}
		for i in items.size():
			var item: Dictionary = items[i]
			added[item.uid] = i
			values[item.uid] = Craft.rank_of(item) if sort_by == 1 else game.seal_attributes(item).get(sort_by-2,0)
		items.sort_custom(func(a,b):
			if values[a.uid] == values[b.uid]:
				return added[a.uid] > added[b.uid]
			return values[a.uid] > values[b.uid] if descending else values[a.uid] < values[b.uid])
	list_source = game.profile.data
	list_options = options
	list_result = items
	return list_result

func slot_at(index: int) -> Rect2:
	return Rect2(8, MATERIAL_Y[index] if mode == 1 else SLOT_Y[index], 184, 25)

func row_height()->int:
	return 30 if game.touch_controls else 20

func menu_step() -> int:
	return 20 if game.touch_controls else 15

func vault_menu_rect(sorting: bool) -> Rect2:
	var rect := SORT_MENU if sorting else FILTER_MENU
	rect.size.y = menu_step()*(SORT_NAMES.size() if sorting else ceili(filters.size()/3.0))
	return rect

func rows_shown()->int:
	return 4 if game.touch_controls else ROW_COUNT

func item_at_row(p:Vector2)->Dictionary:
	if not ROWS.has_point(p):return {}
	var i:=offset+floori((p.y-ROWS.position.y)/row_height())
	var items:=visible_items()
	return items[i] if i<items.size() else {}

func target_slot(p:Vector2)->int:
	for i in (4 if mode==1 else SLOT_NAMES.size()):
		if slot_at(i).has_point(p):return i
	return -1

func choose_item(uid:String)->void:
	touch_choice=uid
	selected_uid=uid
	message=""
	search.release_focus()
	search.hide()

func close_choice()->void:
	touch_choice=""
	selected_uid=""
	search.visible=not report_open and mode!=2

func choice_target(i:int)->Rect2:
	if mode==0 and i>=3:
		return Rect2(50 if i==3 else 238,146,184 if i==3 else 192,42)
	return Rect2(50+128*(i%3),99+47*floori(i/3.0),124,42)

func slot_title(i:int)->String:
	return (["主刻印","材料一","材料二","材料三"][i] if mode==1 else SLOT_NAMES[i])

func put_touch_item(i:int,uid:String)->void:
	var item:Dictionary=game.profile.find_item(uid)
	if item.is_empty():return
	selected_uid=uid
	place(i,uid)
	if selected_uid.is_empty():
		fitting_slot=-1
		close_choice()
		message="已放入%s · %s"%[slot_title(i),Catalog.describe(item).name]
		message_ok=true

func choice_click(p:Vector2)->void:
	if CHOICE_CLOSE.has_point(p) or not CHOICE_BOX.has_point(p):
		close_choice()
	elif CHOICE_INFO.has_point(p):
		mobile_detail=game.profile.find_item(touch_choice)
	elif mode==0 and CHOICE_REMOVE.has_point(p):
		var i:int=game.profile.data.plan.find(touch_choice)
		if i>=0:
			place(i,"")
			if game.profile.data.plan[i]=="":close_choice()
	else:
		for i in (4 if mode==1 else SLOT_NAMES.size()):
			if choice_target(i).has_point(p):
				put_touch_item(i,touch_choice)
				return

func draw_choice()->void:
	var item:Dictionary=game.profile.find_item(touch_choice)
	if item.is_empty():return
	var spec:Dictionary=Catalog.describe(item)
	box(0,0,480,270,VAULT_BG)
	vault_seal(spec,Vector2(61,48),10)
	label(spec.name,79,53,14)
	label(game.rank_name(item)+("传奇" if Craft.legendary(item) else ""),164,52,10,GOLD if Craft.legendary(item) else SOFT)
	label(spec.element_name+"  ·  "+("被动" if spec.type=="passive" else "主动"),218,52,10,SOFT)
	label(game.legend_status(item),356,52,10,GOLD)
	label(game.attribute_text(item),51,68,9)
	if spec.type!="passive":
		label("耗法 %d     冷却 %.2f 秒" % [game.cast_cost(spec),spec.program.cooldown/game.cooldown_rate(current_traits.passives)],167,68,9)
	var hints := detail_wrap(PackedStringArray([message if message!="" else spec.hint]),378)
	for i in hints.size():
		label(hints[i],51,82+i*11,9,EMBER if message!="" else SOFT)
	for i in (4 if mode==1 else SLOT_NAMES.size()):
		var r:=choice_target(i)
		var uid:String=material_slots[i] if mode==1 else game.profile.data.plan[i]
		var current:Dictionary=game.profile.find_item(uid) if mode==1 else planned_item(i,uid)
		var valid:bool=mode==1 or i!=4 or spec.type=="passive"
		var active := uid==touch_choice
		vault_surface(r,VAULT_PICK if active else (VAULT_HOVER if valid else VAULT_BAR),4)
		var slot := slot_title(i)
		if mode==0 and i==3:
			slot += "  ·  局内不能更换"
		elif not valid:
			slot += "  ·  仅限被动"
		label(slot,r.position.x+10,r.position.y+15,9,MINT if active else SOFT)
		var name:String="空" if current.is_empty() else Catalog.describe(current).name
		if active:
			name = "已装备" if mode==0 else "已放入"
		elif not current.is_empty():
			name += "   " + ("基础" if uid=="" else game.rank_name(current))
		label(name,r.position.x+10,r.position.y+32,10,WHITE if valid else VAULT_QUIET)
		if valid and not active:
			vault_arrow(Vector2(r.end.x-11,r.get_center().y),Vector2.RIGHT,MINT,3)
	vault_action(CHOICE_INFO,"技能详情",true)
	if mode==0 and game.profile.data.plan.has(touch_choice):
		center("卸下刻印",CHOICE_REMOVE.get_center().x,217,10,WHITE)
	vault_action(CHOICE_CLOSE,"返回")

func remove_rect(index: int) -> Rect2:
	if mode==0 and game.touch_controls:
		return Rect2(158,slot_at(index).position.y,34,25)
	return Rect2(158,slot_at(index).position.y+4,30,17)

func button(rect: Rect2, title: String, active := false) -> void:
	if game.touch_controls:
		title = title.replace("  [Enter]","").replace("  [Esc]","")
	var mouse := get_global_mouse_position()
	var color := MINT if active else LINE
	if rect.has_point(mouse):
		color = GOLD
	panel(rect.position.x, rect.position.y, rect.size.x, rect.size.y, color)
	center(title, rect.get_center().x, rect.get_center().y + 3, 9, WHITE if active else SOFT)

func handle_key(key: Key) -> void:
	if not mobile_detail.is_empty() or touch_choice!="":
		if key==KEY_ESCAPE:
			if not mobile_detail.is_empty():mobile_detail={}
			else:close_choice()
		return
	if chart.visible:
		chart.keypress(key)
		return
	if manual_open:
		library.keypress(key)
		return
	if salvage_sheet:
		if key==KEY_ESCAPE:
			close_salvage()
		return
	if preset_index>=0:
		if key==KEY_ESCAPE:
			close_presets()
		elif key in [KEY_1,KEY_2,KEY_3]:
			select_preset(key-KEY_1)
		return
	if not craft_sheet.is_empty():
		if key==KEY_SPACE and not craft_sheet.done and craft_sheet.linked:
			craft_sheet.consent = not craft_sheet.consent
			return
		if key==KEY_ESCAPE or (key==KEY_ENTER and craft_sheet.done):
			close_craft()
		elif key==KEY_ENTER:
			confirm_craft()
		return
	if search.has_focus():
		if key==KEY_ESCAPE:
			search.release_focus()
		return
	if key==KEY_ESCAPE and (sort_open or filter_open):
		sort_open = false
		filter_open = false
		return
	if report_open:
		if key == KEY_ESCAPE or key == KEY_ENTER:
			report_open = false
		return
	if mode == 2:
		if ready_open:
			if key in [KEY_UP,KEY_LEFT,KEY_PAGEUP]:
				step_ready(-1)
			elif key in [KEY_DOWN,KEY_RIGHT,KEY_PAGEDOWN]:
				step_ready(1)
			elif key==KEY_ESCAPE:
				ready_open = false
		elif key == KEY_LEFT:
			turn_book(-1)
		elif key == KEY_RIGHT:
			turn_book(1)
		elif key == KEY_ESCAPE:
			set_mode(0)
		return
	if mode == 3:
		if key == KEY_ESCAPE:
			checked.clear()
			selected_uid = ""
		return
	match key:
		KEY_ENTER:
			if mode == 1:
				combine()
			elif fitting_slot>=0:
				confirm_fitting()
			else:
				open_chart(true)
		KEY_ESCAPE:
			if mode==0 and fitting_slot<0 and selected_uid=="":
				game.mix_panel.open()
				return
			selected_uid = ""
			if fitting_slot>=0:
				message = ""
			fitting_slot = -1
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			if fitting_slot>=0:
				fitting_slot = key-KEY_1
			elif not selected_uid.is_empty() and (mode != 1 or key != KEY_5):
				place(key - KEY_1, selected_uid)
		KEY_UP, KEY_DOWN:
			var items := visible_items()
			if items.is_empty():
				return
			var index := items.find(game.profile.find_item(selected_uid))
			index = 0 if index < 0 else clampi(index + (-1 if key == KEY_UP else 1), 0, items.size() - 1)
			selected_uid = items[index].uid
			if index < offset:
				offset = index
			elif index >= offset + rows_shown():
				offset = index - rows_shown() + 1

func touch_region(p: Vector2) -> String:
	if chart.visible or not mobile_detail.is_empty() or touch_choice!="" or salvage_sheet or not craft_sheet.is_empty() or preset_index>=0:
		return "menu"
	if manual_open:
		return "manual" if library.practice=="" and library.ROWS.has_point(p) else "menu"
	if report_open:
		return "report" if RPT_ROWS.has_point(p) else "menu"
	if mode==2:
		if ready_open:
			return "ready" if READY_ROWS.has_point(p) else "menu"
		return "tree" if CHART.has_point(p) else "menu"
	if ROWS.has_point(p) and not filter_open and not sort_open and not visible_items().is_empty():
		return "track" if p.x>=459 and visible_items().size()>rows_shown() else "vault"
	return "menu"

func handle_click(p: Vector2, key: int) -> void:
	if not mobile_detail.is_empty():
		mobile_detail = {}
		return
	if touch_choice!="":
		if key==MOUSE_BUTTON_LEFT:choice_click(p)
		return
	if chart.visible:
		chart.click(p,key)
		return
	if manual_open:
		library.click(p,key)
		return
	if salvage_sheet:
		if key==MOUSE_BUTTON_LEFT:
			if BREAK_CANCEL.has_point(p):
				close_salvage()
			elif BREAK_VIEW.has_point(p):
				salvage_elements = not salvage_elements
			elif BREAK_SKIP.has_point(p) or BREAK_ALL.has_point(p):
				if not is_same(salvage_source,game.profile.data) or salvage_selection!=checked:
					close_salvage()
					message = "仓库已变化，请重新核对"
				else:
					var uids: Array = salvage_batch.free if BREAK_SKIP.has_point(p) else checked.keys()
					if not uids.is_empty():
						commit_salvage(uids)
		return
	if preset_index>=0:
		if key==MOUSE_BUTTON_LEFT:
			preset_click(p)
		return
	if not craft_sheet.is_empty():
		if key==MOUSE_BUTTON_LEFT:
			if not craft_sheet.done and craft_sheet.linked and CRAFT_CONSENT.has_point(p):
				craft_sheet.consent = not craft_sheet.consent
			elif CRAFT_CONFIRM.has_point(p):
				if craft_sheet.done:
					close_craft()
				else:
					confirm_craft()
			elif not craft_sheet.done and CRAFT_CANCEL.has_point(p):
				close_craft()
			elif craft_sheet.done and craft_sheet.success and CRAFT_CANCEL.has_point(p):
				focus_recipe(craft_sheet.key)
		return
	if search.is_visible_in_tree() and search.get_rect().has_point(p):
		sort_open = false
		filter_open = false
		return
	if search.has_focus() and key in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		search.release_focus()
	if report_open:
		report_click(p,key)
		return
	if game.touch_controls and key==MOUSE_BUTTON_LEFT:
		if MOBILE_PREV.has_point(p) or MOBILE_NEXT.has_point(p):
			var direction := -1 if MOBILE_PREV.has_point(p) else 1
			if mode==2:
				if ready_open:
					step_ready(direction)
				else:
					turn_book(direction)
			else:
				offset = clampi(offset+direction*rows_shown(),0,maxi(0,visible_items().size()-rows_shown()))
			return
		if MOBILE_INFO.has_point(p):
			var item: Dictionary = game.profile.find_item(selected_uid)
			if mode==2:
				item = Craft.recipe(pinned_key).get("child",{}) if pinned_key!="" else {}
			elif item.is_empty() and fitting_slot>=0:
				item = planned_item(fitting_slot,game.profile.data.plan[fitting_slot])
			if not item.is_empty():
				mobile_detail = item
				search.release_focus()
			return
	if mode==0 and key==MOUSE_BUTTON_LEFT and PRESETS.has_point(p):
		select_preset(0)
		return
	if mode==0 and fitting_slot<0 and key==MOUSE_BUTTON_LEFT and MANUAL_PICK.has_point(p):
		set_manual_open(true)
		return
	if mode==0 and return_recipe=="" and MAP_PICK.has_point(p):
		if key==MOUSE_BUTTON_LEFT:
			open_chart(false)
		elif key==MOUSE_BUTTON_RIGHT:
			game.chosen_map = posmod(game.chosen_map-1,game.Maps.NAMES.size())
			game.map_objective.clear()
		return
	if return_recipe != "" and key == MOUSE_BUTTON_LEFT and BACK_RECIPE.has_point(p):
		focus_recipe(return_recipe)
		return
	if key == MOUSE_BUTTON_LEFT and Rect2(142, 8, 196, 23).has_point(p):
		set_mode(int((p.x - 142) / 49.0))
		return
	if key == MOUSE_BUTTON_LEFT and REPORT.has_point(p) and not game.profile.data.last.is_empty():
		open_report()
		return
	if mode == 2:
		if key in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := 1 if key == MOUSE_BUTTON_WHEEL_DOWN else -1
			if ready_open:
				step_ready(step)
			elif zoom_book and CHART.has_point(p):
				book_center = clampf(book_center + step/27.0,0.07,0.93)
			else:
				turn_book(step)
		elif key == MOUSE_BUTTON_LEFT:
			if Rect2(8,66,455,12).has_point(p):
				book_element = int((p.x-8)/35)
				ready_page = 0
				book_page = 0
				turn_book(0)
			elif BOOK_KIND.has_point(p):
				book_kind = (book_kind+1)%3
				ready_page = 0
				book_page = 0
				turn_book(0)
			elif BOOK_READY.has_point(p):
				ready_open = not ready_open
			elif ready_open:
				if READY_PREV.has_point(p):
					step_ready(-1)
				elif READY_NEXT.has_point(p):
					step_ready(1)
				elif READY_ROWS.has_point(p):
					var rows := ready_recipes()
					var index := ready_page*READY_COUNT+floori((p.y-READY_ROWS.position.y)/21.0)
					if index<rows.size():
						if p.x>=400:
							quick_prepare(rows[index].key)
						else:
							var page := ready_page
							focus_recipe(rows[index].key)
							ready_page = page
			elif BOOK_ZOOM.has_point(p):
				zoom_book = not zoom_book
			elif QUICK.has_point(p) and pinned_key != "" and not supplies(pinned_key).is_empty() and supplies(pinned_key).all(func(row): return row.state == "ready"):
				quick_prepare(pinned_key)
			elif Rect2(14,228,349,31).has_point(p) and pinned_key != "":
				var rows := supplies(pinned_key)
				for i in rows.size():
					if supply_rect(i).has_point(p) and rows[i].state == "equipped":
						var previous := pinned_key
						reveal_item(rows[i].uid)
						return_recipe = previous
						break
					if supply_rect(i).has_point(p) and rows[i].state == "missing" and rows[i].need.rank == 1:
						var target: int = rows[i].need.id
						var previous := pinned_key
						set_mode(3)
						shard_tag = Catalog.ITEMS[target].tag
						forge_index = shard_forms().find(target)
						return_recipe = previous
						break
			elif BOOK_PREV.has_point(p):
				turn_book(-1)
			elif BOOK_NEXT.has_point(p):
				turn_book(1)
			elif CHART.has_point(p) and not book_ids().is_empty():
				for n in book_nodes(book_ids()[book_page]):
					if n.rect.has_point(p):
						book_lane = n.choice
						pinned_key = n.key
						if not zoom_book:
							book_center = clampf(n.level,0.07,0.93)
							zoom_book = true
						message = ""
						break
		return
	if key == MOUSE_BUTTON_LEFT and FILTER.has_point(p):
		sort_open = false
		filter_open = not filter_open
		return
	if key == MOUSE_BUTTON_LEFT and SORT.has_point(p):
		filter_open = false
		sort_open = not sort_open
		return
	if key == MOUSE_BUTTON_LEFT and ORDER.has_point(p):
		descending = not descending
		sort_open = false
		filter_open = false
		offset = 0
		return
	if key == MOUSE_BUTTON_LEFT and KIND.has_point(p):
		kind_filter = (kind_filter+1)%3
		sort_open = false
		filter_open = false
		offset = 0
		checked.clear()
		selected_uid = ""
		return
	if sort_open:
		sort_open = false
		if key == MOUSE_BUTTON_LEFT and vault_menu_rect(true).has_point(p):
			sort_by = floori((p.y-SORT_MENU.position.y)/menu_step())
			offset = 0
		return
	if filter_open:
		filter_open = false
		if key == MOUSE_BUTTON_LEFT and vault_menu_rect(false).has_point(p):
			var index := int((p.x - FILTER_MENU.position.x) / 50.0) + 3 * int((p.y - FILTER_MENU.position.y) / menu_step())
			if index < filters.size():
				element_filter = index
				checked.clear()
				offset = 0
				selected_uid = ""
		return
	if key==MOUSE_BUTTON_LEFT and filter_reset_at(p):
		search.clear()
		kind_filter = 0
		element_filter = 0
		offset = 0
		selected_uid = ""
		checked.clear()
		return
	if ROWS.has_point(p) and key in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		offset = clampi(offset + (1 if key == MOUSE_BUTTON_WHEEL_DOWN else -1), 0, maxi(0, visible_items().size() - rows_shown()))
		return
	if key != MOUSE_BUTTON_LEFT and key != MOUSE_BUTTON_RIGHT:
		return
	if mode == 3 and key == MOUSE_BUTTON_LEFT and shard_click(p):
		return
	for i in (0 if mode == 3 else (4 if mode == 1 else SLOT_NAMES.size())):
		var rect := slot_at(i)
		if rect.has_point(p):
			var occupied: bool = material_slots[i] != "" if mode == 1 else game.profile.data.plan[i] != ""
			if fitting_slot>=0:
				if key==MOUSE_BUTTON_RIGHT or fitting_slot==i:
					fitting_slot = -1
					selected_uid = ""
				else:
					fitting_slot = i
			elif key == MOUSE_BUTTON_RIGHT or (occupied and remove_rect(i).has_point(p)):
				place(i, "")
			elif not selected_uid.is_empty():
				place(i, selected_uid)
			elif mode==0:
				fitting_slot = i
			if fitting_slot>=0:
				message = ""
			return
	if key != MOUSE_BUTTON_LEFT:
		return
	if mode==0 and selected_uid!="" and ITEM_INFO.has_point(p):
		mobile_detail = game.profile.find_item(selected_uid)
	elif mode != 3 and DEPART.has_point(p):
		if mode == 1:
			combine()
		elif fitting_slot>=0:
			confirm_fitting()
		else:
			open_chart(true)
	elif ROWS.has_point(p):
		var item:=item_at_row(p)
		if not item.is_empty():
			if mode == 3:
				var uid: String = item.uid
				if not checked.erase(uid):
					checked[uid] = true
				message = ""
				return
			if game.touch_controls and fitting_slot<0:
				choose_item(item.uid)
				return
			selected_uid = "" if selected_uid == item.uid else item.uid
			message = ""

func set_mode(next: int) -> void:
	touch_choice=""
	mobile_detail={}
	chart.hide()
	salvage_sheet = false
	forged_uid = ""
	preset_index = -1
	craft_sheet.clear()
	mode = next
	ready_open = false
	ready_page = 0
	return_recipe = ""
	zoom_book = false
	book_center = 0.5
	search.visible = not report_open and mode != 2
	selected_uid = ""
	message = ""
	offset = 0
	fitting_slot = -1
	book_page = 0
	checked.clear()
	quantity = 1
	filter_open = false
	book_lane = 0
	sort_open = false
	pinned_key = ""

func place(index: int, uid: String) -> void:
	if mode != 1:
		assign(index, uid)
		return
	if not uid.is_empty() and game.profile.data.plan.has(uid):
		show_message("请先卸下出战配置中的材料")
		return
	var previous := material_slots.find(uid)
	if not uid.is_empty() and previous >= 0:
		material_slots[previous] = ""
	material_slots[index] = uid
	selected_uid = ""
	message = ""

func combine() -> void:
	var uids := material_slots.slice(1).filter(func(uid): return not uid.is_empty())
	review_craft([material_slots[0]]+uids)

func known_match(main: Dictionary, materials: Array) -> String:
	for key in Craft.recipe_keys(main.get("root",main.id),Craft.rank_of(main),main.get("node",0)):
		if game.profile.data.known.has(key) and Craft.matches(Craft.recipe(key),materials):
			return key
	return ""

func review_craft(uids: Array) -> void:
	var problem: String = game.profile.craft_error(uids[0],uids.slice(1))
	if problem!="":
		show_message(problem)
		return
	var items := uids.map(func(uid): return game.profile.find_item(uid).duplicate(true))
	var slots := uids.map(func(uid): return material_slots.find(uid)) if mode==1 else range(uids.size())
	var refs := material_references(uids)
	craft_sheet = {"uids":uids.duplicate(),"slots":slots,"items":items,"key":known_match(items[0],items.slice(1)),"done":false,"note":"","refs":refs,"linked":refs.any(func(list): return not list.is_empty()),"consent":false}
	message = ""
	search.release_focus()
	search.hide()

func close_craft() -> void:
	craft_sheet.clear()
	search.visible = not report_open and mode!=2

func material_references(uids: Array) -> Array:
	var refs: Dictionary = game.profile.preset_references()
	return uids.map(func(uid): return refs.get(uid,[]))

func reference_label(refs: Array) -> String:
	var ids := PackedStringArray()
	for cell in refs:
		ids.append(str(cell.x+1))
	return "方案 "+"、".join(ids)

func confirm_craft() -> void:
	if craft_sheet.is_empty() or craft_sheet.done:
		return
	var ids: Array = craft_sheet.uids
	var problem: String = game.profile.craft_error(ids[0],ids.slice(1))
	if problem!="" or ids.map(func(uid): return game.profile.find_item(uid))!=craft_sheet.items or material_references(ids)!=craft_sheet.refs:
		close_craft()
		show_message(problem if problem!="" else "材料状态已变化，请重新核对")
		return
	if craft_sheet.linked and not craft_sheet.consent:
		return
	var prior: Dictionary = game.profile.data
	var result: String = game.profile.craft(ids[0],ids.slice(1))
	if is_same(prior,game.profile.data):
		craft_sheet.note = result
		return
	var success := result.is_empty()
	if success:
		craft_sheet.key = known_match(craft_sheet.items[0],craft_sheet.items.slice(1))
	craft_sheet.done = true
	craft_sheet.success = success
	craft_sheet.after = ids.map(func(uid): return game.profile.find_item(uid).duplicate(true))
	craft_sheet.note = ("新配方已收录" if prior.known.size()<game.profile.data.known.size() else "刻印已入库") if success else result.get_slice("\n",0)
	message = ("已合成 · "+game.seal_name(game.profile.find_item(ids[0]))) if success else result
	message_ok = success
	for i in material_slots.size():
		if (success and ids.has(material_slots[i])) or game.profile.find_item(material_slots[i]).is_empty():
			material_slots[i] = ""
	if mode==1 and success:
		selected_uid = ids[0]

func turn_book(delta: int) -> void:
	book_page = posmod(book_page + delta, maxi(1,book_ids().size()))
	zoom_book = false
	book_center = 0.5
	book_lane = 0
	pinned_key = ""
	message = ""

func book_ids() -> Array[int]:
	var ids: Array[int] = []
	for id in range(3,Catalog.ITEMS.size()):
		if (book_kind == 0 or (Catalog.ITEMS[id].type == "passive") == (book_kind == 2)) and (book_element == 0 or Catalog.ITEMS[id].tag == filters[book_element]):
			ids.append(id)
	return ids

func quick_prepare(key: String) -> void:
	if not game.profile.data.known.has(key):
		message = "配方未发现"
		return
	var picked: Array = game.profile.recipe_loadout(key)
	if picked.is_empty():
		message = "在库闲置主材或辅材不足"
		return
	review_craft(picked)

func assign(index: int, uid: String) -> void:
	var result: int = game.profile.set_slot(index, uid)
	if result == OK:
		selected_uid = ""
		message = ""
	elif result == ERR_INVALID_PARAMETER and index == 4:
		show_message("被动槽只能放被动刻印")
	else:
		show_message("配置未保存，请重试")

func confirm_fitting() -> void:
	if selected_uid=="" or not loadout_preview(DEPART.get_center()).has("traits"):
		return
	assign(fitting_slot,selected_uid)
	if selected_uid=="":
		message = "已装入%s"%SLOT_NAMES[fitting_slot]
		message_ok = true

func vault_surface(rect: Rect2, tint: Color, radius := 3) -> void:
	vault_fill.bg_color = tint
	vault_fill.set_corner_radius_all(radius)
	draw_style_box(vault_fill,rect)

func vault_rule(x: float, y: float, end: float) -> void:
	draw_line(Vector2(x,y),Vector2(end,y),VAULT_RULE)

func vault_hover(rect: Rect2) -> bool:
	return not game.touch_controls and rect.has_point(get_global_mouse_position())

func vault_arrow(p: Vector2, direction: Vector2, tint: Color, length := 2.5) -> void:
	# Keep the antialias fringe narrow when the logical canvas is upscaled.
	draw_set_transform(p,0,Vector2.ONE*0.25)
	var d := direction * length * 4
	draw_polyline(PackedVector2Array([-d*0.5+d.orthogonal(),d*0.5,-d*0.5-d.orthogonal()]),tint,3.6,true)
	draw_set_transform(Vector2.ZERO)

func vault_action(rect: Rect2, title: String, selected := false, arrow := Vector2.ZERO) -> void:
	var hovered := vault_hover(rect)
	if hovered or selected:
		vault_surface(rect,VAULT_PICK if selected else VAULT_HOVER)
	var tint := MINT if selected or hovered else WHITE
	var mid := rect.get_center()
	if arrow != Vector2.ZERO:
		vault_arrow(Vector2(rect.end.x-6,mid.y),arrow,tint if selected else SOFT,2.0)
		mid.x -= 4
	center(title,mid.x,mid.y+3,9,tint)

func vault_header(stock: Dictionary) -> void:
	box(0,0,480,270,VAULT_BG)
	var touch: bool = game.touch_controls and not manual_open and not report_open
	label("后勤处",9,23,14)
	if touch:
		var last_page := maxi(0,visible_items().size()-rows_shown()) if mode!=2 else 0
		for rect: Rect2 in [MOBILE_PREV,MOBILE_NEXT]:
			var back := rect == MOBILE_PREV
			var available := mode==2 or (offset>0 if back else offset<last_page)
			vault_arrow(rect.get_center(),Vector2.LEFT if back else Vector2.RIGHT,WHITE if available else LINE,3.5)
		center("详情",MOBILE_INFO.get_center().x,22,9,WHITE if selected_uid!="" or fitting_slot>=0 or mode==2 else VAULT_QUIET)
	else:
		label("荒原",61,22,9,SOFT)
	for i in MODES.size():
		var r := Rect2(142+49*i,8,47,22)
		if vault_hover(r):
			vault_surface(r,VAULT_HOVER)
		center(MODES[i],r.get_center().x,22,10,MINT if mode==i else (WHITE if vault_hover(r) else SOFT))
		if mode==i:
			vault_surface(Rect2(r.position.x+7,29,33,1.5),MINT,1)
	var settings_tint := MINT if vault_hover(BASE_SETTINGS) else SOFT
	for j in 2:
		var y := 16 + j*6
		draw_line(Vector2(355,y),Vector2(367,y),settings_tint,0.9)
		draw_set_transform(Vector2(359+4*j,y),0,Vector2.ONE*0.25)
		draw_circle(Vector2.ZERO,8,settings_tint,true,-1,true)
		draw_set_transform(Vector2.ZERO)
	label("设置",372,22,9,settings_tint)
	center("仓库  %d 枚" % stock.vault.size(),437,22,9)

func _draw() -> void:
	if not details.item.is_empty():
		details.item = {}
		details.queue_redraw()
	if game == null or game.profile == null:
		return
	if chart.visible:
		return
	if touch_choice!="":
		draw_choice()
		if not mobile_detail.is_empty():draw_skill_detail(mobile_detail,Vector2(240,134))
		return
	var stock: Dictionary = game.profile.data
	vault_header(stock)
	if manual_open:
		return
	var preview := loadout_preview(get_global_mouse_position())
	if not mobile_detail.is_empty():
		if fitting_slot>=0 and preview.has("traits") and preview.uid==mobile_detail.get("uid",""):
			show_fitted_detail(DEPART.get_center(),preview)
		else:
			draw_skill_detail(mobile_detail,Vector2(240,134))
	draw_summary(stock.last,preview)
	if return_recipe != "":
		button(BACK_RECIPE,"< 返回配方")
	if mode == 2:
		draw_recipe_book(stock.known)
		if not craft_sheet.is_empty():
			draw_craft_sheet()
		return
	if mode == 3:
		draw_shards(stock)
		if salvage_sheet:
			draw_salvage_sheet()
		return
	if mode == 1:
		draw_crafting(stock)
		if not craft_sheet.is_empty():
			draw_craft_sheet()
		else:
			draw_warehouse_detail()
		return
	var trying := fitting_slot>=0 or not preview.is_empty()
	label("试装预览" if trying else "出战装备", 9, 78, 10, MINT if trying else WHITE)
	vault_action(PRESETS,"方案",preset_index>=0,Vector2.RIGHT)
	if return_recipe=="":
		vault_action(MAP_PICK,"选择战区",false,Vector2.RIGHT)
	vault_rule(8,84,192)
	for i in SLOT_NAMES.size():
		draw_slot(i, stock.plan[i],preview)
	draw_warehouse(stock,preview)
	draw_departure(stock,preview)
	if preset_index>=0:
		draw_presets()
		if Input.is_key_pressed(KEY_SHIFT):
			inspect_preset_at(get_global_mouse_position())
	elif report_open:
		draw_report(stock.last)
	else:
		draw_warehouse_detail()

func draw_departure(stock: Dictionary, preview: Dictionary) -> void:
	vault_rule(8,231,472)
	var fitting := fitting_slot>=0
	var caption := ""
	var tone := SOFT
	if not preview.is_empty():
		caption = preview.caption
		tone = MINT if preview.error==OK else EMBER
	elif message!="":
		caption = message
		tone = MINT if message_ok else EMBER
	elif fitting:
		caption = "%s  ·  选择要试装的刻印" % SLOT_NAMES[fitting_slot]
	elif selected_uid!="":
		var chosen: Dictionary = game.profile.find_item(selected_uid)
		if not chosen.is_empty():
			caption = "已选 %s  ·  选择装配槽位" % game.seal_name(chosen)
	else:
		label(game.Maps.NAMES[game.chosen_map],10,252,11)
		label(game.Maps.DIFFICULTIES[game.chosen_difficulty].name,64,252,9,SOFT)
		label("%d 分钟内撤离" % (game.ROUND/60.0),97,252,9,SOFT)
	var note: String = preview.get("passive_note","")
	var room := 345 if fitting else 235
	var size := 9 if type.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x<=room else 8
	if type.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x>room:
		label(caption,10,243,size,tone)
		var lines := detail_wrap(PackedStringArray([note]),room)
		for i in lines.size():
			label(lines[i],10,254+i*11,8,SOFT)
	else:
		label(caption,10,246 if note!="" else 252,size,tone)
		if note!="":
			label(note,10,259,8,SOFT)
	if not fitting:
		var manual: String = stock.get("manual","")
		var title: String = "未携带" if manual=="" else game.Cultivation.BOOKS[manual].name
		vault_surface(MANUAL_PICK,VAULT_HOVER if vault_hover(MANUAL_PICK) else VAULT_BAR)
		label("功法",258,251,9,SOFT)
		label(title,282,251,9)
		vault_arrow(Vector2(352,248),Vector2.RIGHT,SOFT)
	var ready := not fitting or (selected_uid!="" and preview.has("traits"))
	if not ready:
		var reason := "已装备" if selected_uid!="" and selected_uid==stock.plan[fitting_slot] else ("不可装配" if selected_uid!="" else "待选刻印")
		vault_surface(DEPART,VAULT_BAR)
		center(reason,DEPART.get_center().x,252,10,SOFT)
		return
	vault_surface(DEPART,MINT.lightened(0.14) if vault_hover(DEPART) else MINT,4)
	center("确认装配" if fitting else "出发",DEPART.get_center().x-5,252,11,VAULT_BG)
	vault_arrow(Vector2(458,249),Vector2.RIGHT,VAULT_BG,3.0)

func open_chart(departing: bool) -> void:
	search.release_focus()
	search.hide()
	filter_open = false
	sort_open = false
	chart.open(departing)

func set_manual_open(value: bool) -> void:
	manual_open = value
	if value:
		library.open()
	else:
		library.query.release_focus()
		library.hide()
	search.release_focus()
	search.visible = not value
	filter_open = false
	sort_open = false

func draw_warehouse_detail() -> void:
	if not mobile_detail.is_empty() or not Input.is_key_pressed(KEY_SHIFT) or filter_open or sort_open or search.has_focus():
		return
	var p := get_global_mouse_position()
	var preview := loadout_preview(p)
	if preview.has("traits") and show_fitted_detail(p,preview):
		return
	var item: Dictionary = game.profile.find_item(selected_uid)
	if ROWS.has_point(p):
		item = item_at_row(p)
	else:
		for i in (4 if mode == 1 else SLOT_NAMES.size()):
			if slot_at(i).has_point(p):
				item = game.profile.find_item(material_slots[i] if mode == 1 else game.profile.data.plan[i])
				if mode == 0 and i < 3 and item.is_empty():
					item = game.seal(i)
				break
	if not item.is_empty():
		draw_skill_detail(item, p)

func draw_skill_detail(item: Dictionary, mouse: Vector2) -> void:
	show_detail(item,mouse,current_traits,"当前")

func show_detail(item: Dictionary, mouse: Vector2, traits: Dictionary, context: String, sealed := false, baseline := "") -> void:
	details.item = item
	details.anchor = mouse
	details.traits = traits
	details.context = context
	details.sealed = sealed
	details.baseline = baseline
	details.queue_redraw()

func planned_item(index: int, uid: String) -> Dictionary:
	return game.seal(index) if uid=="" and index<3 else game.profile.find_item(uid)

func show_fitted_detail(p: Vector2, preview: Dictionary) -> bool:
	var slot: int = preview.slot
	if ROWS.has_point(p):
		var row := offset+floori((p.y-ROWS.position.y)/row_height())
		var list := visible_items()
		if row>=list.size() or list[row].uid!=preview.uid:
			return false
	elif not DEPART.has_point(p):
		var inspected := -1
		for i in SLOT_NAMES.size():
			if slot_at(i).has_point(p):
				inspected = i
				break
		if inspected<0:
			return false
		slot = inspected
	var item := planned_item(slot,preview.plan[slot])
	if not item.is_empty():
		var original := planned_item(slot,game.profile.data.plan[slot])
		var baseline := "原槽：空"
		if not original.is_empty():
			var spec: Dictionary = Catalog.describe(original)
			baseline = "原槽：%s · 力量 %d"%[spec.name,current_traits.stats[2]]
			if spec.type!="passive":
				baseline += " · 耗 %d · 冷却 %.2f 秒"%[game.cast_cost(spec),spec.program.cooldown/game.cooldown_rate(current_traits.passives)]
			else:
				baseline += " · 被动生效"
		show_detail(item,p,preview.traits,"试装",slot==3,baseline)
	else:
		details.item = {}
		details.queue_redraw()
	return true

func loadout_preview(mouse: Vector2) -> Dictionary:
	if not is_same(traits_source,game.profile.data):
		traits_source = game.profile.data
		current_traits = game.prepared_traits()
		preview_key.clear()
	if mode!=0 or report_open or preset_index>=0 or sort_open or filter_open or search.has_focus():
		return {}
	for i in SLOT_NAMES.size():
		if (fitting_slot>=0 and i!=fitting_slot) or (fitting_slot<0 and not slot_at(i).has_point(mouse)):
			continue
		var from: String = game.profile.data.plan[i]
		var remove := fitting_slot<0 and from!="" and remove_rect(i).has_point(mouse)
		var uid := "" if remove else selected_uid
		if fitting_slot>=0 and uid=="" and ROWS.has_point(mouse):
			var items := visible_items()
			var row := offset+floori((mouse.y-ROWS.position.y)/row_height())
			if row<items.size():
				uid = items[row].uid
		if not remove and (uid=="" or uid==from):
			return {}
		var key := [i,uid]
		if preview_key==key:
			return preview_value
		preview_key = key
		var change: Dictionary = game.profile.slot_change(i,uid)
		preview_value = {"slot":i,"error":change.error,"caption":change.get("reason","")}
		if change.error==OK:
			preview_value.uid = uid
			preview_value.plan = change.plan
			preview_value.traits = game.prepared_traits(change.plan)
			var effects := PackedStringArray()
			var before:int=current_traits.passives.get("draft_rank",0)
			var after:int=preview_value.traits.passives.get("draft_rank",0)
			if before!=after:
				if before:effects.append("失去"+str(Catalog.Program.Feather.FORMS[before][0]))
				if after:effects.append("获得"+str(Catalog.Program.Feather.FORMS[after][0]))
			for base in Catalog.ITEMS:
				if base.has("passive"):
					var diff: int = preview_value.traits.passives.get(base.passive,0)-current_traits.passives.get(base.passive,0)
					if diff!=0:
						effects.append("%s %+d层"%[base.hint,diff])
			preview_value.passive_note = "被动："+"   ".join(effects) if not effects.is_empty() else ""
			var old_name := slot_item_name(i,from)
			var new_name := slot_item_name(i,uid)
			preview_value.caption = "%s：%s → %s" % [SLOT_NAMES[i],old_name,new_name]
			if i==3:
				preview_value.caption += "   局内不能更换"
			elif i==4 and remove:
				preview_value.caption += "   卸下后该槽被动失效"
			elif uid!="" and game.profile.data.plan.has(uid):
				preview_value.caption += "   从%s移入"%SLOT_NAMES[game.profile.data.plan.find(uid)]
		return preview_value
	return {}

func slot_item_name(index: int, uid: String) -> String:
	if uid=="":
		return game.Catalog.ITEMS[index].name+"（基础）" if index<3 else "空"
	var item: Dictionary = game.profile.find_item(uid)
	return game.seal_name(item)+game.rank_name(item)

func preset_tab(i: int) -> Rect2:
	return Rect2(64+119*i,58,114,18)

func select_preset(i: int) -> void:
	if fitting_slot>=0:
		fitting_slot = -1
		selected_uid = ""
	preset_index = i
	search.release_focus()
	search.hide()
	filter_open = false
	sort_open = false
	overwrite_armed = false
	preset_note = ""
	preset_source = {}

func close_presets() -> void:
	preset_index = -1
	overwrite_armed = false
	search.visible = mode!=2 and not report_open

func read_preset() -> Dictionary:
	if not is_same(preset_source,game.profile.data):
		preset_source = game.profile.data
		var review: Dictionary = game.profile.preset_review(preset_index)
		preset_view = {"review":review,"current":[],"target":[],"delta":""}
		preset_view.current_traits = current_traits if is_same(traits_source,preset_source) else game.prepared_traits()
		for i in SLOT_NAMES.size():
			preset_view.current.append(slot_item_name(i,preset_source.plan[i]))
			if not review.is_empty():
				preset_view.target.append(review.slots[i].label if i in review.missing else slot_item_name(i,review.plan[i]))
		if not review.is_empty() and review.reason=="":
			preset_view.traits = game.prepared_traits(review.plan)
		if preset_view.has("traits") and review.plan!=preset_source.plan:
			var now: Array = preset_view.current_traits.stats
			var after: Array = preset_view.traits.stats
			var changes := PackedStringArray()
			for i in now.size():
				if now[i]!=after[i]:
					changes.append("%s %+d"%[Catalog.ATTRIBUTES[i],after[i]-now[i]])
			preset_view.delta = "   ".join(changes) if not changes.is_empty() else "基础属性不变"
	return preset_view

func inspect_preset_at(p: Vector2) -> void:
	if not Rect2(132,95,283,85).has_point(p):
		return
	var slot := floori((p.y-95)/17)
	var view := read_preset()
	var target := p.x>=280
	if target and not view.has("traits"):
		return
	var plan: Array = view.review.plan if target else game.profile.data.plan
	var item := planned_item(slot,plan[slot])
	if not item.is_empty():
		show_detail(item,p,view.traits if target else view.current_traits,"方案" if target else "当前",slot==3)

func preset_click(p: Vector2) -> void:
	if PRESET_CLOSE.has_point(p):
		close_presets()
		return
	for i in game.profile.PRESET_COUNT:
		if preset_tab(i).has_point(p):
			select_preset(i)
			return
	var review: Dictionary = read_preset().review
	if PRESET_SAVE.has_point(p):
		if not review.is_empty() and review.plan==game.profile.data.plan:
			return
		if not review.is_empty() and not overwrite_armed:
			overwrite_armed = true
			preset_note = "再次点击以覆盖旧方案"
			return
		overwrite_armed = false
		preset_note = "方案已保存" if game.profile.save_preset(preset_index)==OK else "保存失败，原方案未变"
	elif PRESET_APPLY.has_point(p) and not review.is_empty() and review.reason=="" and review.plan!=game.profile.data.plan:
		overwrite_armed = false
		if game.profile.apply_preset(preset_index)==OK:
			close_presets()
			selected_uid = ""
			message = ""
		else:
			preset_note = "读取失败，出战配置未变"

func draw_presets() -> void:
	box(0,0,480,270,Color(INK,0.84))
	panel(54,28,372,212)
	label("配装方案",64,48,13,MINT)
	button(PRESET_CLOSE,"关闭")
	for i in game.profile.PRESET_COUNT:
		button(preset_tab(i),"方案 %d"%(i+1),i==preset_index)
	var view := read_preset()
	var review: Dictionary = view.review
	label("槽位",67,91,8,SOFT)
	label("当前出战",134,91,8,SOFT)
	label("方案配置",282,91,8,SOFT)
	for i in SLOT_NAMES.size():
		var y := 107+i*17
		box(64,y+4,351,1,Color(LINE,0.42))
		label(SLOT_NAMES[i],67,y,9,SOFT)
		label(view.current[i],134,y,9)
		var missing: bool = not review.is_empty() and i in review.missing
		var changed: bool = not review.is_empty() and review.plan[i]!=game.profile.data.plan[i]
		label("-" if review.is_empty() else view.target[i],282,y,9,EMBER if missing else (GOLD if changed else SOFT))
		if missing:
			label("缺失",392,y,8,EMBER)
	var same: bool = not review.is_empty() and review.plan==game.profile.data.plan
	if view.has("traits") and not same:
		var a: Dictionary = view.current_traits
		var b: Dictionary = view.traits
		if a.burden != b.burden:
			var cap_a := int(game.energy_limit(a.stats,game.equipped_manual(),a.burden))
			var cap_b := int(game.energy_limit(b.stats,game.equipped_manual(),b.burden))
			label("传奇 %d → %d 枚    占用 %d%% → %d%%    法力上限 %d → %d" % [a.legends,b.legends,a.burden,b.burden,cap_a,cap_b],66,186,8,GOLD)
	var note: String = "尚未保存" if review.is_empty() else ("与当前配置相同" if same else review.reason)
	if note=="":
		note = view.delta
	label(preset_note if preset_note!="" else note,66,198,9,EMBER if review.get("reason","")!="" else SOFT)
	button(PRESET_SAVE,"确认覆盖" if overwrite_armed else ("已保存" if same else "保存当前配置"),overwrite_armed)
	if not same and not review.is_empty() and review.reason=="":
		button(PRESET_APPLY,"应用到出战",true)
	else:
		center("尚不可用" if not same else "当前已装配",PRESET_APPLY.get_center().x,225,9,SOFT)

func summary_values(traits: Dictionary) -> Array:
	return [game.life_limit(traits.stats),game.energy_limit(traits.stats,game.equipped_manual(),traits.burden),game.ground_speed(traits.stats,traits.passives),game.base_regen(traits.stats,traits.passives)]

func vault_stat(x: float, title: String, value: String, delta: float, decimals := 0, burden := 0) -> void:
	if burden:
		center("法力上限 -%d%%" % burden,x,42,8,EMBER)
	else:
		center(title,x,42,8,SOFT)
	if is_zero_approx(delta):
		center(value,x,56,11)
		return
	var change := ("+" if delta>0 else "")+String.num(delta,decimals)
	var width := type.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
	var total := width+2+type.get_string_size(change,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x
	var start := roundf(x-total*0.5)
	label(value,start,56,10)
	label(change,start+width+2,56,8,MINT if delta>0 else EMBER)

func draw_summary(report: Dictionary, preview: Dictionary) -> void:
	box(0,32,480,30,VAULT_BAR)
	draw_line(Vector2(196,37),Vector2(196,57),LINE)
	var comparing := preview.has("traits")
	var traits: Dictionary = preview.get("traits",current_traits)
	var stats: Array = traits.stats
	for i in stats.size():
		var delta: int = stats[i]-current_traits.stats[i]
		vault_stat(26+i*37,Catalog.ATTRIBUTES[i],str(stats[i]),delta)
	var values := summary_values(traits)
	var before := summary_values(current_traits) if comparing else values
	var step := 68 if report.is_empty() else 53
	for i in values.size():
		var decimals: int = [0,0,1,2][i]
		var diff: float = values[i]-before[i]
		vault_stat(199+step*(i+0.5),["生命上限","法力上限","移速","回能 / 秒"][i],String.num(values[i],decimals),diff,decimals,traits.burden if i==1 else 0)
	if not report.is_empty():
		vault_action(REPORT,"战报",false,Vector2.RIGHT)

func shard_forms() -> Array[int]:
	var ids: Array[int] = []
	for id in range(3, Catalog.ITEMS.size()):
		if Catalog.ITEMS[id].tag == shard_tag:
			ids.append(id)
	return ids

func shard_cell(i: int) -> Rect2:
	return Rect2(8 + (i % 4) * 46, 85 + floori(i / 4.0) * 18, 44, 17)

func form_cell(i: int) -> Rect2:
	var step:=floori(184.0/maxi(3,shard_forms().size()))
	return Rect2(8 + i * step, 153, step-2, 20)

func has_forge_result() -> bool:
	var vault: Array = game.profile.data.vault
	return forged_uid!="" and not vault.is_empty() and vault.back().uid==forged_uid

func select_spares() -> void:
	var candidates := {}
	var reserved: Dictionary = game.profile.preset_references()
	for item in visible_items():
		if not reserved.has(item.uid):
			candidates[item.uid] = true
	var kept := {}
	# Vault order is acquisition order, independent of the current sort and scroll.
	for item in game.profile.data.vault:
		if not candidates.has(item.uid):
			continue
		var form := Vector3i(item.get("root",item.id),Craft.rank_of(item),item.get("node",0))
		if kept.has(form):
			checked[item.uid] = true
		else:
			kept[form] = true
	message = "没有重复的闲置刻印" if checked.is_empty() else "已选 %d 枚 · 每形留一"%checked.size()

func shard_click(p: Vector2) -> bool:
	if filter_open:
		return false
	if FORGED_ITEM.has_point(p) and has_forge_result():
		var key := return_recipe
		reveal_item(forged_uid)
		return_recipe = key
		return true
	for i in Catalog.ELEMENTS.size():
		if shard_cell(i).has_point(p):
			shard_tag = Catalog.ELEMENTS[i]
			quantity = 1
			forge_index = 0
			message = ""
			return true
	var ids := shard_forms()
	for i in ids.size():
		if form_cell(i).has_point(p):
			forge_index = i
			message = ""
			return true
	var available := int(game.profile.data.shards.get(shard_tag, 0) / Craft.SHARD_COST)
	if Q_MINUS.has_point(p) or Q_PLUS.has_point(p) or Q_MAX.has_point(p):
		quantity = clampi(available if Q_MAX.has_point(p) else quantity + (1 if Q_PLUS.has_point(p) else -1), 1, maxi(1, available))
		return true
	if REFORGE.has_point(p):
		var result: String = game.profile.forge_shards(ids[forge_index], quantity)
		message = "已重铸 %s ×%d" % [Catalog.ITEMS[ids[forge_index]].name, quantity] if result.is_empty() else result
		if result.is_empty():
			forged_uid = game.profile.data.vault.back().uid
			quantity = 1
		return true
	if PICK_SPARES.has_point(p):
		if checked.is_empty():
			select_spares()
		else:
			checked.clear()
			message = ""
		return true
	if SALVAGE.has_point(p):
		if checked.is_empty():
			message = "请先勾选要分解的刻印"
		elif salvage_info().linked>0:
			salvage_sheet = true
			salvage_elements = false
			search.release_focus()
			search.hide()
		else:
			commit_salvage(checked.keys())
		return true
	if UNDO_SALVAGE.has_point(p) and not game.profile.salvage_receipt.is_empty():
		var count: int = game.profile.salvage_receipt.count
		var result: String = game.profile.undo_salvage()
		message = "已撤销分解，取回 %d 枚刻印"%count if result=="" else result
		return true
	return false

func close_salvage() -> void:
	salvage_sheet = false
	search.visible = not report_open and mode!=2

func commit_salvage(uids: Array) -> void:
	var result: String = game.profile.dismantle_many(uids)
	close_salvage()
	message = "已分解 %d 枚刻印"%uids.size() if result=="" else result
	if result=="":
		checked.clear()

func salvage_info() -> Dictionary:
	var stock: Dictionary = game.profile.data
	var changed := not is_same(stock,salvage_source)
	if changed:
		salvage_source = stock
		salvage_refs = game.profile.preset_references()
	if not changed and salvage_selection==checked and not salvage_batch.is_empty():
		return salvage_batch
	salvage_selection = checked.duplicate()
	salvage_batch = {"free":[],"linked":0,"cells":{},"totals":{},"free_totals":{},"yield_all":0,"yield_free":0}
	if checked.is_empty():
		return salvage_batch
	for item in stock.vault:
		if not checked.has(item.uid):
			continue
		salvage_batch.yield_all += Craft.add_salvage_yield(salvage_batch.totals,item)
		if salvage_refs.has(item.uid):
			salvage_batch.linked += 1
			for cell in salvage_refs[item.uid]:
				salvage_batch.cells[cell] = game.seal_name(item)+" "+game.rank_name(item)
		else:
			salvage_batch.free.append(item.uid)
			salvage_batch.yield_free += Craft.add_salvage_yield(salvage_batch.free_totals,item)
	return salvage_batch

func draw_salvage_sheet() -> void:
	box(0,0,480,270,Color(INK,0.84))
	panel(41,31,398,208,GOLD)
	label("分解将影响配装方案",52,52,13,GOLD)
	label("已选 %d 枚，配装方案会用到其中 %d 枚。"%[checked.size(),salvage_batch.linked],52,68,9,WHITE)
	button(BREAK_VIEW,"查看方案" if salvage_elements else "碎片明细",salvage_elements)
	if salvage_elements:
		label("两种分解方式分别能得到多少碎片？",52,86,9,SOFT)
		for i in Catalog.ELEMENTS.size():
			var tag: String = Catalog.ELEMENTS[i]
			var x := 52+(i%4)*95
			var y := 101+floori(i/4.0)*28
			var all_amount: int = salvage_batch.totals.get(tag,0)
			var free_amount: int = salvage_batch.free_totals.get(tag,0)
			label(tag,x,y,9,WHITE if all_amount else SOFT)
			label("仅闲置 +%d"%free_amount,x+24,y,8,SOFT)
			label("全分解 +%d"%all_amount,x+24,y+10,8,GOLD if free_amount!=all_amount else SOFT)
			box(x,y+15,89,1,LINE)
	else:
		for i in 3:
			label("方案 %d"%(i+1),132+i*100,88,9,MINT)
		for slot in SLOT_NAMES.size():
			var y := 105+slot*16
			label(SLOT_NAMES[slot],52,y,8,SOFT)
			for i in 3:
				var key := Vector2i(i,slot)
				label(salvage_batch.cells.get(key,"-"),132+i*100,y,8,EMBER if salvage_batch.cells.has(key) else SOFT)
			box(52,y+4,376,1,LINE)
	label("仅分解闲置刻印：%d 片    全部分解：%d 片"%[salvage_batch.yield_free,salvage_batch.yield_all],52,192,9,WHITE)
	button(BREAK_CANCEL,"返回")
	if not salvage_batch.free.is_empty():
		button(BREAK_SKIP,"仅分解闲置的 %d 枚"%salvage_batch.free.size(),true)
	else:
		center("没有闲置刻印",BREAK_SKIP.get_center().x,221,9,SOFT)
	button(BREAK_ALL,"仍分解全部 ×%d"%checked.size())

func draw_shards(stock: Dictionary) -> void:
	# Keep the confirmation bound to what the player saw, even across a profile commit.
	var batch := salvage_batch if salvage_sheet else salvage_info()
	label("元素碎片", 8, 81, 10, GOLD)
	if has_forge_result():
		button(FORGED_ITEM,"查看成品 >",true)
	for i in Catalog.ELEMENTS.size():
		var tag: String = Catalog.ELEMENTS[i]
		button(shard_cell(i), "%s %d" % [tag, stock.shards.get(tag, 0)], tag == shard_tag)
	label("重铸目标 · 一转", 8, 149, 9)
	var ids := shard_forms()
	for i in ids.size():
		button(form_cell(i), Catalog.ITEMS[ids[i]].name, forge_index == i)
	var item := {"id":ids[forge_index],"rank":1}
	var spec: Dictionary = Catalog.describe(item)
	var fee := Craft.SHARD_COST*quantity
	var balance: int = stock.shards.get(shard_tag,0)
	bounded_label(("被动 · " if spec.type=="passive" else "主动 · ")+spec.hint,8,186,182,8,spec.color)
	label(game.attribute_text(item),8,199,8,MINT)
	button(Q_MINUS, "-")
	center(str(quantity), 48, 220, 9)
	button(Q_PLUS, "+")
	button(Q_MAX, "最大")
	label("耗 %d"%fee,134,214,8,SOFT)
	label("差 %d"%(fee-balance) if balance<fee else "余 %d"%(balance-fee),134,225,8,EMBER if balance<fee else MINT)
	draw_warehouse(stock)
	box(8, 232, 464, 1, LINE)
	var totals: Dictionary = batch.totals
	var receipt: Dictionary = game.profile.salvage_receipt
	if checked.is_empty() and not receipt.is_empty():
		totals = receipt.totals
	var parts := PackedStringArray()
	for tag in totals:
		parts.append("%s+%d" % [tag, totals[tag]])
	for row in 2:
		label("  ".join(parts.slice(row*6,row*6+6)), 201, 216+row*12, 8, MINT)
	if not receipt.is_empty():
		button(UNDO_SALVAGE,"撤销分解")
	var selection := "已选 %d 枚 · 共 %d 碎片"%[checked.size(),batch.yield_all] if not checked.is_empty() else "未勾选刻印"
	label(message if not message.is_empty() else selection,79 if not receipt.is_empty() else 8,253,8,GOLD)
	button(PICK_SPARES,"选重复件" if checked.is_empty() else "清除勾选")
	button(SALVAGE, "分解 ×%d" % checked.size(), not checked.is_empty())
	button(REFORGE, "重铸 %s ×%d" % [Catalog.ITEMS[ids[forge_index]].name,quantity], stock.shards.get(shard_tag, 0) >= Craft.SHARD_COST * quantity)
	if not salvage_sheet and not report_open and not filter_open and not sort_open:
		var mouse := get_global_mouse_position()
		if ROWS.has_point(mouse):
			draw_warehouse_detail()
		elif Input.is_key_pressed(KEY_SHIFT) and not search.has_focus():
			for i in ids.size():
				if form_cell(i).has_point(mouse):
					show_detail({"id":ids[i],"rank":1},Vector2(192,mouse.y),current_traits,"当前")
					break

func draw_crafting(stock: Dictionary) -> void:
	label("合成工作台", 8, 81, 10)
	for i in 4:
		var rect := slot_at(i)
		var item: Dictionary = game.profile.find_item(material_slots[i])
		panel(8, rect.position.y, 184, 25, GOLD if not selected_uid.is_empty() else LINE)
		label("主刻印" if i == 0 else "辅材 %d" % i, 14, rect.position.y + 16, 9)
		if item.is_empty():
			label("空", 75, rect.position.y + 16, 9, SOFT)
		else:
			var spec: Dictionary = game.Catalog.describe(item)
			draw_emblem(spec, Vector2(61, rect.position.y + 6))
			label(spec.name + " " + game.rank_name(item), 79, rect.position.y + 16, 9, spec.color)
			button(remove_rect(i), "移除")
	var main: Dictionary = game.profile.find_item(material_slots[0])
	panel(8, 192, 184, 38)
	if main.is_empty():
		label("可放一至三枚辅材", 14, 206, 9, SOFT)
		label("失败时各材料独立受损", 14, 220, 8, EMBER)
	else:
		var rank := Craft.rank_of(main)
		if rank >= Craft.MAX_RANK:
			label("主刻印已达九转", 14, 206, 9, EMBER)
		else:
			label("%d转 > %d转    配方正确时 %s" % [rank, rank + 1, success_percent(rank)], 14, 206, 8, GOLD)
			var materials: Array = material_slots.slice(1).map(func(uid): return game.profile.find_item(uid)).filter(func(i): return not i.is_empty())
			var key := known_match(main,materials)
			label("已知配方 · "+game.seal_name(Craft.recipe(key).child) if key!="" else "无已知配方匹配，可自行试验",14,220,8,SOFT)
	draw_warehouse(stock)
	box(8, 232, 464, 1, LINE)
	if message.is_empty():
		label("选择仓库刻印，再点对应材料槽", 10, 244, 9, SOFT)
		label("普通材料可能破碎，传奇可能损伤", 10, 257, 8, EMBER)
	else:
		var lines := message.split("\n", false, 1)
		var color := MINT if message_ok else EMBER
		label(lines[0], 10, 244 if lines.size() > 1 else 252, 9, color)
		if lines.size() > 1:
			label(lines[1], 10, 257, 8, color)
	button(DEPART, "尝试合成  [Enter]", not main.is_empty() and material_slots.slice(1).any(func(uid): return not uid.is_empty()))

func craft_risk(item: Dictionary) -> String:
	if not Craft.legendary(item):
		return "%d%% 破碎" % roundi(100*Craft.BREAK_CHANCE)
	var last := Craft.wear_limit(item)-int(item.get("wear",0))<=1
	return ("%d%% 耗尽消失" if last else "%d%% 损伤 +1") % roundi(100*Craft.LEGEND_WEAR_CHANCE)

func craft_outcome(i: int) -> String:
	var before: Dictionary = craft_sheet.items[i]
	var after: Dictionary = craft_sheet.after[i]
	if craft_sheet.success:
		return ("进转 · %s %d转" % [game.seal_name(after),Craft.rank_of(after)]) if i==0 else "已消耗"
	if after.is_empty():
		return "耐久耗尽 · 消失" if Craft.legendary(before) else "已破碎"
	return "损伤 +1" if after.get("wear",0)>before.get("wear",0) else "完好"

func draw_craft_sheet() -> void:
	var done: bool = craft_sheet.done
	var main: Dictionary = craft_sheet.items[0]
	var known: bool = craft_sheet.key!=""
	var ink := (MINT if craft_sheet.get("success",false) else EMBER) if done else GOLD
	box(0,0,480,270,Color(0.025,0.046,0.05,0.88))
	panel(38,27,404,214,ink)
	label(("合成成功" if craft_sheet.success else "合成失败") if done else "合成核对",52,48,14,ink)
	var rate := success_percent(Craft.rank_of(main))
	var caption := ""
	if done:
		caption = craft_sheet.note
	elif known:
		caption = "已知配方 · %s  |  成功率 %s" % [game.seal_name(Craft.recipe(craft_sheet.key).child),rate]
	else:
		caption = "未匹配已知配方  |  配方正确时成功率 %s" % rate
	label(caption,142,47,9,SOFT)
	label("材料",53,73,9,GOLD)
	label("耐久",195,73,9,GOLD)
	label("本次结果" if done else "合成失败时 · 每枚独立判定",263,73,9,GOLD)
	for i in craft_sheet.items.size():
		var item: Dictionary = craft_sheet.items[i]
		var y: int = 80+24*i
		var spec := Catalog.describe(item)
		box(52,y,374,1,LINE)
		label("主" if i==0 else "辅%d" % craft_sheet.slots[i],53,y+16,9,WHITE if i==0 else SOFT)
		draw_emblem(spec,Vector2(72,y+4))
		var refs: Array = craft_sheet.refs[i]
		label("%s %d转" % [spec.name,Craft.rank_of(item)],90,y+(11 if not refs.is_empty() else 16),9,spec.color)
		if not refs.is_empty():
			label(reference_label(refs),90,y+21,7,GOLD)
		var legendary := Craft.legendary(item)
		var limit := Craft.wear_limit(item) if legendary else 0
		var remaining: int = limit-item.get("wear",0)
		var condition := "%d/%d" % [remaining,limit] if legendary else "普通"
		if done:
			var after: Dictionary = craft_sheet.after[i]
			if Craft.legendary(after):
				var next_limit := Craft.wear_limit(after)
				remaining = next_limit-after.get("wear",0)
				legendary = true
				condition = "%d/%d" % [remaining,next_limit]
			elif after.is_empty() and legendary:
				condition = "耗尽" if not craft_sheet.success else "已消耗"
		label(condition,195,y+16,9,EMBER if legendary and remaining<=1 else SOFT)
		var status := craft_outcome(i) if done else craft_risk(item)
		var tint := (MINT if status=="完好" else (SOFT if status=="已消耗" else ink)) if done else (EMBER if legendary and remaining<=1 else WHITE)
		label(status,263,y+16,9,tint)
	if not done:
		var summary := "成功：主刻印升一转，所列辅材全部消耗。"
		if craft_sheet.linked:
			summary = "合成成功后，方案里的主刻印升一转，用作辅材的刻印会消耗。"
		label(craft_sheet.note if craft_sheet.note!="" else summary,53,197,9,EMBER if craft_sheet.note!="" else SOFT)
		button(CRAFT_CANCEL,"取消  [Esc]")
		if craft_sheet.linked:
			var box_at := CRAFT_CONSENT.position+Vector2(2,5)
			draw_rect(Rect2(box_at,Vector2(10,10)),MINT if craft_sheet.consent else GOLD,false)
			if craft_sheet.consent:
				draw_polyline(PackedVector2Array([box_at+Vector2(1,5),box_at+Vector2(4,8),box_at+Vector2(9,1)]),MINT)
			label("允许消耗配装方案中的材料",69,225,9,WHITE)
	elif craft_sheet.success:
		button(CRAFT_CANCEL,"查看配方")
	if not done and craft_sheet.linked and not craft_sheet.consent:
		center("等待勾选",CRAFT_CONFIRM.get_center().x,225,9,SOFT)
	else:
		button(CRAFT_CONFIRM,"返回  [Enter]" if done else "确认合成  [Enter]",true)

func format_materials(rule: Dictionary) -> String:
	var parts := PackedStringArray()
	for ingredient in rule.ingredients:
		parts.append("%s%d转" % [game.seal_name(ingredient), ingredient.rank])
	return " + ".join(parts)

func success_percent(rank: int) -> String:
	return String.num(snappedf(Craft.success_rate(rank)*100,0.1),1).trim_suffix(".0")+"%"

func book_nodes(id: int) -> Array:
	var focus := book_center if zoom_book else 0.5
	if chart_id == id and chart_scale == zoom_book and chart_center == focus:
		return chart_nodes
	var nodes := []
	var previous := []
	for rank in range(1,10):
		var width := Catalog.width_at(rank)
		var layer := []
		for i in width:
			var level := (i+0.5)/width
			var pos := Vector2(83+(rank-1)*39,155+(level-focus)*(540 if zoom_book else 89))
			var size := Vector2(37,16) if zoom_book or width <= 3 else Vector2(10,7 if width == 9 else 3)
			var parent := 0 if rank<=2 else i
			var key := "" if rank==1 else str(Craft.recipe_keys(id,rank-1,parent)[i])
			nodes.append({"item":Catalog.node_item(id,rank,i),"key":key,"choice":i,"rect":Rect2(pos-size/2,size),"level":level,"from":Vector2.ZERO if rank==1 else previous[parent]})
			layer.append(pos)
		previous = layer
	chart_id = id
	chart_scale = zoom_book
	chart_center = focus
	chart_nodes = nodes
	return nodes

func recipe_caption(node: Dictionary, known: Array) -> String:
	if node.key == "":
		return "一转起始刻印，可从战局中获取"
	if not known.has(node.key):
		return "配方未发现 · 首次合成成功或带回对应残页后收录"
	var rule := Craft.recipe(node.key)
	return "主材 %s%d转   +   %s     成功率 %s" % [game.seal_name(rule), rule.rank, format_materials(rule), success_percent(rule.rank)]

func supplies(key: String) -> Array:
	if key != supply_key or not is_same(supply_source,game.profile.data):
		supply_key = key
		supply_source = game.profile.data
		supply_rows = game.profile.recipe_supplies(key)
	return supply_rows

func focus_recipe(key: String) -> void:
	var rule := Craft.recipe(key)
	set_mode(2)
	if not book_ids().has(rule.root):
		book_element = filters.find(Catalog.ITEMS[rule.root].tag)
		book_kind = 0
	book_page = book_ids().find(rule.root)
	pinned_key = key
	zoom_book = true
	book_center = clampf((rule.child.node+0.5)/Catalog.width_at(rule.child.rank),0.07,0.93)

func supply_rect(i: int) -> Rect2:
	return Rect2(15+87*i,228,85,30)

func draw_supplies(node: Dictionary, pinned: bool) -> void:
	var rows := supplies(node.key)
	var rule := Craft.recipe(node.key)
	var ready := 0
	var title := "%s · %s   成功率 %s" % [game.seal_name(node.item),game.rank_name(node.item),success_percent(rule.rank)]
	label(title,16,222,10,GOLD)
	if pinned and message != "":
		label(message.get_slice("\n",0),184,222,9,SOFT)
	for i in rows.size():
		var row: Dictionary = rows[i]
		var r := supply_rect(i)
		var c := (MINT if row.refs.is_empty() else GOLD) if row.state == "ready" else (GOLD if row.state == "equipped" else EMBER)
		var x := int(r.position.x)
		var reforge: bool = pinned and row.state == "missing" and row.need.rank == 1
		if row.state == "ready":
			ready += 1
		box(x,229,2,26,c)
		label("%s %s%d转" % ["主" if i==0 else "辅",game.seal_name(row.need),row.need.rank],x+5,239,8,WHITE)
		var status := "就绪" if row.state == "ready" else ("已装备" if row.state == "equipped" else "缺少")
		if row.state=="ready" and not row.refs.is_empty():
			status = reference_label(row.refs)
		if row.state == "equipped":
			status = SLOT_NAMES[game.profile.data.plan.find(row.uid)]+"占用"+(" >" if pinned else "")
		label(status+(" · 去重铸 >" if reforge else ""),x+5,252,8,c)
	if pinned:
		if ready == rows.size() and ready > 0:
			button(QUICK,"查看所用配装" if rows.any(func(row): return not row.refs.is_empty()) else "快捷合成",true)
		else:
			center("材料 %d / %d" % [ready,rows.size()],418,247,10,SOFT)
		if "\n" in message and QUICK.has_point(get_global_mouse_position()):
			panel(74,180,332,22,EMBER)
			center(message.get_slice("\n",1),240,195,9,WHITE)

func draw_recipe_book(known: Array) -> void:
	var ids := book_ids()
	for i in filters.size():
		button(Rect2(8+i*35,66,34,12), filters[i], i == book_element)
	button(BOOK_KIND,"起点·"+KINDS[book_kind],book_kind != 0)
	button(BOOK_READY,"看图谱" if ready_open else "可合成",ready_open)
	if ready_open:
		draw_ready_book()
		return
	if ids.is_empty():
		center("没有符合条件的起始刻印",240,155,11,SOFT)
		return
	var id := ids[book_page]
	button(BOOK_ZOOM,"返回全图" if zoom_book else "放大节点",zoom_book)
	var base: Dictionary = Catalog.ITEMS[id]
	var nodes := book_nodes(id)
	var hovered := {}
	var mouse := get_global_mouse_position()
	for delta in [-1, 1]:
		var side: Rect2 = BOOK_PREV if delta < 0 else BOOK_NEXT
		var neighbor: Dictionary = Catalog.ITEMS[ids[posmod(book_page + delta, ids.size())]]
		panel(side.position.x, side.position.y, side.size.x, side.size.y, LINE)
		var x := side.get_center().x
		center(neighbor.tag, x, 108, 11, Color(neighbor.color).darkened(0.32))
		center(neighbor.name, x, 133, 11, SOFT.darkened(0.25))
		draw_line(Vector2(x - 17, 148), Vector2(x + 17, 148), LINE, 1)
		draw_polyline(PackedVector2Array([Vector2(x, 148), Vector2(x + 7, 154), Vector2(x + 17, 154)]), LINE, 1)
		for j in 5:
			box(x - 18 + 8 * j, 146, 4, 4, Color(neighbor.color).darkened(0.55))
		center("<" if delta < 0 else ">", x, 174, 12, SOFT)
	label("%s  /  %s谱系" % [base.tag, base.name], 67, 91, 14, base.color)
	center("%02d/%02d" % [book_page + 1,ids.size()],BOOK_NEXT.get_center().x,192,8,SOFT)
	for rank in range(1,10):
		center("%d转" % rank,83+39*(rank-1),106,8,GOLD if rank in [3,6,9] else SOFT)
	for n in nodes:
		if n.key != "":
			var a: Vector2 = n.from
			var b: Vector2 = n.rect.get_center()
			if maxf(a.y,b.y) < CHART.position.y or minf(a.y,b.y) > CHART.end.y:
				continue
			if not is_equal_approx(a.y,b.y):
				var src := a
				a = src.lerp(b,(clampf(src.y,CHART.position.y,CHART.end.y)-src.y)/(b.y-src.y))
				b = src.lerp(b,(clampf(b.y,CHART.position.y,CHART.end.y)-src.y)/(b.y-src.y))
			draw_line(a,b,GOLD.darkened(0.28) if n.key == pinned_key else LINE,1)
	var pinned := {}
	for n in nodes:
		var rect: Rect2 = n.rect
		var spec := Catalog.describe(n.item)
		var lit: bool = n.key == "" or known.has(n.key)
		var accent: Color = spec.color if lit else LINE
		if n.key != "" and n.key == pinned_key:
			pinned = n
			accent = MINT
		if not CHART.encloses(rect):
			continue
		if rect.has_point(mouse):
			hovered = n
			accent = WHITE
		if rect.size.y < 10:
			draw_rect(rect,accent.lightened(0.15))
		else:
			panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,accent)
			center(spec.name,rect.get_center().x,rect.position.y+11,8,spec.color if lit else SOFT)
	panel(8, 206, 464, 56)
	if hovered.is_empty():
		hovered = pinned
	if hovered.is_empty():
		label("已发现配方  %d  ·  每次升转可转入同谱任一支路" % known.size(), 18, 227, 11, MINT)
		label("点两侧换谱 · 点节点选择配方" if game.touch_controls else "滚轮换谱   ·   点击节点选择配方   ·   Shift 详解", 18, 249, 9, SOFT)
	else:
		var item: Dictionary = hovered.item
		if known.has(hovered.key):
			draw_supplies(hovered,hovered.key == pinned_key)
		else:
			label("%s   %s   ·   %s" % [game.seal_name(item), game.rank_name(item), Catalog.describe(item).hint], 18, 227, 11)
			label(recipe_caption(hovered,known),18,249,9,SOFT)
		if Input.is_key_pressed(KEY_SHIFT) and craft_sheet.is_empty():
			if hovered.key == pinned_key and known.has(pinned_key):
				var rows := supplies(pinned_key)
				for i in rows.size():
					if supply_rect(i).has_point(mouse):
						item = rows[i].need if rows[i].uid == "" else game.profile.find_item(rows[i].uid)
						break
			draw_skill_detail(item, mouse)

func ready_recipes() -> Array:
	var all: Array = game.profile.craftable_recipes()
	var opts := [book_element,book_kind]
	if not is_same(all,ready_all) or opts!=ready_filter_key:
		ready_all = all
		ready_filter_key = opts
		var ids := book_ids()
		ready_visible = all.filter(func(row): return row.root in ids)
	ready_page = clampi(ready_page,0,maxi(0,ceili(ready_visible.size()/float(READY_COUNT))-1))
	return ready_visible

func step_ready(step: int) -> void:
	var pages := ceili(ready_recipes().size()/float(READY_COUNT))
	ready_page = clampi(ready_page+step,0,maxi(0,pages-1))

func draw_ready_book() -> void:
	var rows := ready_recipes()
	label("可合成  %d"%rows.size(),15,93,13,MINT)
	label("产物",18,110,8,SOFT)
	label("谱系 / 分支",143,110,8,SOFT)
	label("成功率",279,110,8,SOFT)
	label("材料",337,110,8,SOFT)
	var mouse := get_global_mouse_position()
	var hover := {}
	for i in mini(READY_COUNT,rows.size()-ready_page*READY_COUNT):
		var row: Dictionary = rows[ready_page*READY_COUNT+i]
		var spec := Catalog.describe(row.item)
		var y := 115+21*i
		var rect := Rect2(12,y,456,21)
		if rect.has_point(mouse):
			box(12,y,456,21,Color(MINT,0.08))
			hover = row.item
		box(12,y,456,1,LINE)
		box(14,y+5,2,12,spec.color)
		label("%d转  %s"%[row.item.rank,spec.name],21,y+14,10,spec.color)
		var branch := Craft.branch_path(row.item)
		label(Catalog.ITEMS[row.root].name+"谱"+(" · "+branch if branch!="" else ""),143,y+14,9)
		label(success_percent(row.item.rank-1),279,y+14,9)
		label("配装在用" if row.linked else "闲置",337,y+14,9,GOLD if row.linked else MINT)
		button(Rect2(401,y+2,64,17),"核对材料")
	if rows.is_empty():
		center("尚未收录配方" if game.profile.data.known.is_empty() else "当前筛选下没有材料齐备的配方",240,172,11,SOFT)
	else:
		var pages := ceili(rows.size()/float(READY_COUNT))
		center("%d / %d"%[ready_page+1,pages],412,257,9,SOFT)
		if ready_page>0:
			button(READY_PREV,"<")
		if ready_page+1<pages:
			button(READY_NEXT,">")
	if not message.is_empty():
		label(message.get_slice("\n",0),15,257,9,SOFT)
	if not hover.is_empty() and craft_sheet.is_empty() and Input.is_key_pressed(KEY_SHIFT):
		draw_skill_detail(hover,mouse)

func draw_slot(index: int, uid: String, preview: Dictionary) -> void:
	var rect := slot_at(index)
	var projected: bool = fitting_slot>=0 and preview.has("plan") and preview.plan[index]!=uid
	if projected:
		uid = preview.plan[index]
	var item: Dictionary = game.profile.find_item(uid)
	var filled := not item.is_empty()
	var y := rect.position.y
	var target: bool = fitting_slot==index or preview.get("slot",-1)==index
	if target or projected:
		var blocked: bool = preview.get("error",OK)!=OK
		vault_surface(rect,Color(EMBER,0.12) if blocked else VAULT_PICK)
		vault_surface(Rect2(9,y+4,1.5,17),EMBER if blocked else MINT,1)
	elif vault_hover(rect):
		vault_surface(rect,VAULT_HOVER)
	if index>0:
		vault_rule(8,y-1.5,192)
	label(SLOT_NAMES[index],13,y+16,9,WHITE if target else SOFT)
	if index >= 3 and not filled:
		var p := Vector2(55,y+12.5)
		draw_set_transform(p,0,Vector2.ONE*0.25)
		draw_circle(Vector2.ZERO,32,LINE,false,2.4,true)
		draw_line(Vector2(-13,0),Vector2(13,0),SOFT,3.6,true)
		draw_line(Vector2(0,-13),Vector2(0,13),SOFT,3.6,true)
		draw_set_transform(Vector2.ZERO)
		label("仅限被动刻印" if index==4 else "封存后局内不能更换",70,y+16,9,SOFT)
	else:
		if not filled:
			item = game.seal(index)
		var spec: Dictionary = game.Catalog.describe(item)
		vault_seal(spec,Vector2(55,y+12.5),9)
		label(spec.name,70,y+11,10)
		var rare := filled and Craft.legendary(item)
		var rank: String = game.rank_name(item) if filled else "基础"
		center(rank+("传奇" if rare else ""),138,y+11,8,GOLD if rare else SOFT)
		var traits: Dictionary = preview.get("traits",current_traits) if fitting_slot>=0 else current_traits
		var line: String
		if index==3:
			line = "被动生效，局内不能更换" if spec.type=="passive" else "局内不能更换"
		elif spec.type=="passive":
			line = "被动   " + game.attribute_text(item)
		else:
			line = "耗法 %d    冷却 %s 秒" % [game.cast_cost(spec),String.num(spec.program.cooldown/game.cooldown_rate(traits.passives),2)]
		label(line,70,y+22,8,SOFT)
	if fitting_slot==index:
		vault_action(remove_rect(index),"取消",true)
	elif filled and fitting_slot<0:
		var remove := remove_rect(index)
		center("卸下",remove.get_center().x,y+16,9,EMBER if vault_hover(remove) else SOFT)

func vault_seal(spec: Dictionary, p: Vector2, radius: float) -> void:
	draw_set_transform(p,0,Vector2.ONE*0.25)
	draw_circle(Vector2.ZERO,radius*4,Color(spec.color,0.09),true,-1,true)
	draw_circle(Vector2.ZERO,radius*4,Color(spec.color,0.55),false,2.2,true)
	draw_set_transform(Vector2.ZERO)
	center(spec.tag.left(1),p.x,p.y+3,9 if radius>=8 else 8,spec.color)

func draw_emblem(spec: Dictionary, p: Vector2) -> void:
	box(p.x, p.y, 13, 13, Color(spec.color, 0.19))
	center(spec.tag.left(1), p.x + 6, p.y + 10, 8, spec.color)

func has_item_filters() -> bool:
	return search.text!="" or element_filter!=0 or kind_filter!=0

func filter_reset_at(p: Vector2) -> bool:
	if not has_item_filters():
		return false
	if visible_items().is_empty():
		return RESET_FILTERS.has_point(p)
	return mode==0 and selected_uid=="" and CLEAR_RESULTS.has_point(p)

func warehouse_filters() -> void:
	vault_action(FILTER,"全部元素" if element_filter==0 else filters[element_filter],element_filter!=0 or filter_open,Vector2.UP if filter_open else Vector2.DOWN)
	vault_action(KIND,KINDS[kind_filter],kind_filter!=0,Vector2.RIGHT)
	vault_action(SORT,SORT_NAMES[sort_by],sort_open or sort_by!=0,Vector2.UP if sort_open else Vector2.DOWN)
	var direction := Vector2.DOWN if descending else Vector2.UP
	var mid := ORDER.get_center()
	var tint := MINT if vault_hover(ORDER) else WHITE
	draw_line(mid-direction*5,mid+direction*4,tint,0.9)
	vault_arrow(mid+direction*3,direction,tint,3.2)

func warehouse_menu() -> void:
	draw_rect(ROWS,Color(VAULT_BG,0.65))
	var area := vault_menu_rect(sort_open)
	var options: Array = SORT_NAMES if sort_open else filters
	var chosen := sort_by if sort_open else element_filter
	var columns := 1 if sort_open else 3
	var width := area.size.x/columns
	var height := menu_step()
	vault_surface(area.grow(1),VAULT_RULE,4)
	vault_surface(area,VAULT_BAR)
	for i in options.size():
		var start := area.position+Vector2((i%columns)*width,floorf(float(i)/columns)*height)
		var rect := Rect2(start,Vector2(width,height))
		if i==chosen or vault_hover(rect):
			vault_surface(rect.grow(-1),VAULT_PICK if i==chosen else VAULT_HOVER,2)
		if i==chosen:
			var p := rect.position+Vector2(9,height*0.5)
			draw_set_transform(p,0,Vector2.ONE*0.25)
			draw_polyline(PackedVector2Array([Vector2(-12,0),Vector2(-4,8),Vector2(12,-8)]),MINT,4,true)
			draw_set_transform(Vector2.ZERO)
		center(options[i],rect.get_center().x,rect.get_center().y+3,9,MINT if i==chosen else WHITE)

func empty_warehouse(stock: Dictionary) -> void:
	if has_item_filters():
		center("没有符合条件的刻印",336,143,11)
		vault_action(RESET_FILTERS,"清除筛选",true)
		return
	# The three outlines use the same shape as stacked, unfilled seals.
	draw_set_transform(Vector2(336,125),0,Vector2.ONE*0.25)
	for i in 3:
		var y := i*24.0
		var points := PackedVector2Array([Vector2(-60,y),Vector2(0,y+28),Vector2(60,y)])
		if i==0:
			points.append(Vector2(0,-28))
			points.append(points[0])
		draw_polyline(points,SOFT if i==0 else VAULT_QUIET,4,true)
	draw_set_transform(Vector2.ZERO)
	center("还没有刻印" if stock.vault.is_empty() else "没有可分解的刻印",336,163,11)
	if stock.vault.is_empty():
		center("成功撤离后，带回的刻印会存入仓库。",336,181,9,SOFT)

func warehouse_row(item: Dictionary, stock: Dictionary, preview: Dictionary, y: float, height: int) -> void:
	var rect := Rect2(200,y,264,height)
	var selected: bool = selected_uid==item.uid or (mode==3 and checked.has(item.uid))
	var hovering := not sort_open and not filter_open and vault_hover(rect)
	if selected or hovering:
		vault_surface(rect.grow_individual(0,-0.5,0,-0.5),VAULT_PICK if selected else VAULT_HOVER)
	if selected:
		vault_surface(Rect2(201,y+4,1.5,height-8),MINT,1)
	var spec: Dictionary = game.Catalog.describe(item)
	var rare := Craft.legendary(item)
	var mid := rect.get_center().y
	var two_lines: bool = game.touch_controls and mode==0
	var baseline := mid-3 if two_lines else mid+3
	var size := 9 if two_lines else 8
	vault_seal(spec,Vector2(212,mid),9 if two_lines else 7)
	label(spec.name,225,baseline,size+1,WHITE)
	label(game.rank_name(item)+("传奇" if rare else ""),286 if two_lines else 275,baseline,size,GOLD if rare else SOFT)
	label("被动" if spec.type=="passive" else "主动",338 if two_lines else 312,baseline,size,SOFT)
	var attributes: String = ""
	if sort_by>=2:
		var value: int = game.seal_attributes(item).get(sort_by-2,0)
		attributes = "%s+%d" % [SORT_NAMES[sort_by],value]
	elif mode==0:
		attributes = game.attribute_text(item)
	if two_lines:
		label(attributes,225,mid+9,9,SOFT)
		if spec.type!="passive":
			label("耗法 %d" % game.cast_cost(spec),338,mid+9,9,SOFT)
		if rare:
			label(game.legend_status(item),402,mid+9,9,GOLD)
	elif attributes!="":
		label(attributes,339,baseline,8,SOFT)
	var equipped: int = stock.plan.find(item.uid)
	if mode==3:
		if salvage_refs.has(item.uid):
			label(reference_label(salvage_refs[item.uid]),382,baseline,8,GOLD)
		draw_rect(Rect2(442,mid-5,10,10),MINT if selected else LINE,false,0.9,true)
		if selected:
			draw_polyline(PackedVector2Array([Vector2(443,mid),Vector2(446,mid+3),Vector2(451,mid-4)]),MINT,1.2,true)
	elif mode==1 and equipped<0 and game.profile.preset_references().has(item.uid):
		label(reference_label(game.profile.preset_references()[item.uid]),382,baseline,8,GOLD)
	elif fitting_slot>=0 and preview.has("plan") and preview.plan.find(item.uid)!=equipped:
		var next: int = preview.plan.find(item.uid)
		center("将卸下" if next<0 else "换到"+SLOT_NAMES[next],430 if two_lines else 440,baseline,size,MINT)
	else:
		var tint := MINT if equipped>=0 else (SOFT if selected else VAULT_QUIET)
		center("在库" if equipped<0 else SLOT_NAMES[equipped],430 if two_lines else 440,baseline,size,tint)

func selected_summary(item: Dictionary, preview: Dictionary) -> void:
	var spec: Dictionary = game.Catalog.describe(item)
	var width := 234 if mode==0 else 269
	var size := 9 if type.get_string_size(spec.hint,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x<=width else 8
	bounded_label(spec.hint,201,216,width,size,WHITE)
	label(game.attribute_text(item),201,227,8,SOFT)
	if spec.type=="passive":
		label("被动",276,227,8,SOFT)
	else:
		var traits: Dictionary = preview.get("traits",current_traits) if fitting_slot>=0 else current_traits
		label("耗法 %d" % game.cast_cost(spec),276,227,8,SOFT)
		label("冷却 %s 秒" % String.num(spec.program.cooldown/game.cooldown_rate(traits.passives),2),319,227,8,SOFT)
	label(game.legend_status(item),383,227,8,GOLD)
	if mode==0:
		vault_action(ITEM_INFO,"详情",true)

func draw_warehouse(stock: Dictionary, preview := {}) -> void:
	warehouse_filters()
	var items := visible_items()
	var capacity:=rows_shown()
	var height_per_row:=row_height()
	offset = clampi(offset, 0, maxi(0, items.size() - capacity))
	if items.is_empty():
		empty_warehouse(stock)
	else:
		for index in range(offset, mini(offset + capacity, items.size())):
			var y := 86 + (index - offset) * height_per_row
			if index>offset:
				vault_rule(201,y,464)
			warehouse_row(items[index],stock,preview,y,height_per_row)
		if items.size() > capacity:
			vault_surface(Rect2(468,ROWS.position.y,3,ROWS.size.y),VAULT_RULE,1)
			var height := maxf(8.0, ROWS.size.y * capacity / items.size())
			var scroll := (ROWS.size.y - height) * offset / (items.size() - capacity)
			vault_surface(Rect2(468,ROWS.position.y+scroll,3,height),SOFT,1)
	if filter_open or sort_open:
		warehouse_menu()
	else:
		var item: Dictionary = game.profile.find_item(selected_uid)
		if not item.is_empty():
			selected_summary(item,preview)
		elif mode==0 and not items.is_empty() and has_item_filters():
			label("符合条件  %d 枚" % items.size(),202,222,9,SOFT)
			vault_action(CLEAR_RESULTS,"清除筛选",true)
	if game.touch_lists.region=="drag_vault":
		var pos:Vector2=game.touch_lists.last
		var slot:=target_slot(pos)
		var spec:=Catalog.describe(game.touch_lists.loot)
		if slot>=0:
			var accent := MINT if mode==1 or slot!=4 or spec.type=="passive" else EMBER
			vault_surface(slot_at(slot),Color(accent,0.18))
			vault_surface(Rect2(slot_at(slot).position,Vector2(2,25)),accent,1)
		var badge:=(pos-Vector2(32,34)).clamp(Vector2(2,2),Vector2(407,245))
		vault_surface(Rect2(badge,Vector2(70,20)),VAULT_PICK,4)
		center(spec.name,badge.x+35,badge.y+14,10,WHITE)

func report_lists(report: Dictionary) -> Array:
	return [report.fresh,report.returned + report.lost] if report.outcome == "escaped" else [report.lost,report.get("worn",[])]

func report_shard_cell(i: int) -> Rect2:
	return Rect2(55+(i%4)*93,111+floori(i/4.0)*36,89,32)

func report_click(p: Vector2, key: int) -> void:
	var report: Dictionary = game.profile.data.last
	if report.is_empty():
		return
	if key == MOUSE_BUTTON_LEFT and RPT_CLOSE.has_point(p):
		report_open = false
		return
	var notes: Array = report.get("recipes" if report.outcome=="escaped" else "lost_recipes",[])
	var shards: Dictionary = report.get("shards",{})
	if key == MOUSE_BUTTON_LEFT:
		if RPT_HITS.has_point(p) and not report.get("hits",[]).is_empty():
			report_page = ReportPage.HITS
			report_scroll = 0
			return
		if RPT_ITEMS.has_point(p):
			report_page = ReportPage.ITEMS
			report_scroll = 0
			return
		if not notes.is_empty() and RPT_TYPE.has_point(p):
			report_page = ReportPage.RECIPES
			report_scroll = 0
			return
		if not shards.is_empty() and RPT_SHARDS.has_point(p):
			report_page = ReportPage.SHARDS
			report_scroll = 0
			return
	if report_page==ReportPage.HITS:
		return
	if report_page == ReportPage.SHARDS:
		if key == MOUSE_BUTTON_LEFT and report.outcome == "escaped":
			for i in Catalog.ELEMENTS.size():
				var tag: String = Catalog.ELEMENTS[i]
				if shards.get(tag,0)>0 and report_shard_cell(i).has_point(p):
					report_open = false
					set_mode(3)
					shard_tag = tag
					forge_index = 0
					quantity = 1
					return
		return
	if not RPT_ROWS.has_point(p):
		return
	var lists := report_lists(report)
	var count := notes.size() if report_page == ReportPage.RECIPES else maxi(lists[0].size(),lists[1].size())
	if key in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		report_scroll = clampi(report_scroll+(1 if key == MOUSE_BUTTON_WHEEL_DOWN else -1),0,maxi(0,count-RPT_COUNT))
		return
	if key != MOUSE_BUTTON_LEFT:
		return
	var index := report_scroll+floori((p.y-RPT_ROWS.position.y)/18.0)
	if report_page == ReportPage.RECIPES:
		if report.outcome=="escaped" and index < notes.size():
			var rule := Craft.recipe(notes[index])
			if not rule.is_empty():
				report_open = false
				book_kind = 0
				book_element = filters.find(Catalog.ITEMS[rule.root].tag)
				focus_recipe(notes[index])
		return
	var item := report_row_at(p,lists)
	if not item.is_empty():
		reveal_item(item.uid)

func report_row_at(p: Vector2, lists: Array) -> Dictionary:
	var col := 1 if p.x>=242 else 0
	var x := 242 if col else 55
	var row := floori((p.y-110)/18)
	var i := row+report_scroll
	if row>=0 and row<RPT_COUNT and i<lists[col].size() and Rect2(x,110+row*18,180,17).has_point(p):
		return lists[col][i]
	return {}

func reveal_item(uid: String) -> void:
	var item: Dictionary = game.profile.find_item(uid)
	if item.is_empty():
		return
	report_open = false
	set_mode(0)
	if not visible_items().has(item):
		kind_filter = 0
		element_filter = 0
		search.clear()
	selected_uid = uid
	var items := visible_items()
	offset = clampi(items.find(item)-2,0,maxi(0,items.size()-rows_shown()))

func draw_report(report: Dictionary) -> void:
	if report.is_empty():
		return
	box(0, 0, 480, 270, Color(0.025, 0.046, 0.05, 0.86))
	var color := MINT if report.outcome == "escaped" else EMBER
	panel(44, 39, 392, 192, color)
	var manual_names := PackedStringArray()
	for id in report.get("scrolls",[]):
		manual_names.append(game.Cultivation.BOOKS[id].name)
	if not manual_names.is_empty() or report.get("training",0)>0:
		var summary := ("带回" if report.outcome=="escaped" else "遗失")+"功法："+("、".join(manual_names) if not manual_names.is_empty() else "无")
		label(summary+"    修炼经验 +%d"%report.get("training",0),47,244,9,color)
	label(OUTCOMES.get(report.outcome, "战局结算"), 55, 62, 16, color)
	var time := "时长未记录"
	if report.seconds >= 0:
		time = "用时 %02d:%02d" % [floori(report.seconds / 60.0), report.seconds % 60]
	label("%s    击退 %d" % [time, report.kills], 55, 81, 9, SOFT)
	var shard_count := 0
	for count in report.get("shards",{}).values():
		shard_count += int(count)
	if report.outcome == "escaped":
		label("带回刻印 %d    遗留 %d" % [report.fresh.size()+report.returned.size(),report.lost.size()],244,81,9,color)
	else:
		label("损失刻印 %d    传奇损伤 %d" % [report.lost.size(),report.get("worn",[]).size()],244,81,9,color)
	button(RPT_CLOSE, "整备  [Enter]", true)
	if not report.get("hits",[]).is_empty():
		button(RPT_HITS,"受击",report_page==ReportPage.HITS)
	var notes: Array = report.get("recipes" if report.outcome=="escaped" else "lost_recipes",[])
	button(RPT_ITEMS,"刻印",report_page == ReportPage.ITEMS)
	if shard_count:
		button(RPT_SHARDS,"碎片 %d" % shard_count,report_page == ReportPage.SHARDS)
	if not notes.is_empty():
		button(RPT_TYPE,("新配方 %d" if report.outcome=="escaped" else "遗失残页 %d") % notes.size(),report_page == ReportPage.RECIPES)
	box(54, 89, 372, 1, LINE)
	if report_page==ReportPage.HITS:
		draw_hit_recap(report)
		return
	if report_page == ReportPage.SHARDS:
		var escaped: bool = report.outcome == "escaped"
		label("已入库 · 元素碎片" if escaped else "未撤出 · 元素碎片",55,105,10,color)
		for i in Catalog.ELEMENTS.size():
			var tag: String = Catalog.ELEMENTS[i]
			var amount: int = report.shards.get(tag,0)
			var rect := report_shard_cell(i)
			var x := rect.position.x
			var y := rect.position.y
			panel(x,y,rect.size.x,rect.size.y,(GOLD if rect.has_point(get_global_mouse_position()) and escaped else color) if amount else LINE)
			label(tag,x+5,y+13,10,WHITE if amount else SOFT)
			label(("+%d" if escaped else "遗失 %d") % amount if amount else "·",x+39,y+13,9,color if amount else LINE)
			label("现存 %d" % game.profile.data.shards.get(tag,0),x+5,y+26,8,SOFT)
			if escaped and amount:
				label("去重铸",x+56,y+26,8,MINT)
		return
	var lists := report_lists(report)
	var rows := notes.size() if report_page == ReportPage.RECIPES else maxi(lists[0].size(),lists[1].size())
	if rows>RPT_COUNT:
		label("%d–%d / %d" % [report_scroll+1,mini(report_scroll+RPT_COUNT,rows),rows],364,226,8,SOFT)
	if report_page == ReportPage.RECIPES:
		var unlocked: bool = report.outcome=="escaped"
		label("本局解锁的配方" if unlocked else "未撤出 · 未解锁配方",55,106,10,GOLD if unlocked else EMBER)
		for i in range(report_scroll,mini(notes.size(),report_scroll+RPT_COUNT)):
			var y := 110+(i-report_scroll)*18
			if unlocked:
				button(Rect2(55,y,368,17),Craft.page_title(notes[i])+"    >")
			else:
				label(Craft.page_title(notes[i]),60,y+12,9,SOFT)
		return
	if report.outcome == "escaped":
		draw_report_column("新获", report.fresh, 55, GOLD)
		draw_report_column("出战刻印", lists[1], 242, MINT, report.returned.size())
	else:
		draw_report_column("损失", report.lost, 55, EMBER)
		draw_report_column("传奇损伤", report.get("worn", []), 242, GOLD)
	if Input.is_key_pressed(KEY_SHIFT):
		var mouse := get_global_mouse_position()
		var item := report_row_at(mouse,lists)
		if not item.is_empty():
			draw_skill_detail(item,mouse)

func recap_amount(value: float) -> String:
	if value==0:
		return "-"
	var text := ("%.2f"%value).rstrip("0").trim_suffix(".")
	return "<0.01" if text=="0" else text

func draw_hit_recap(report: Dictionary) -> void:
	var hits: Array = report.get("hits",[])
	if hits.is_empty():
		return
	var lethal: bool = report.outcome=="dead" and hits[0].lethal
	label("致命一击  "+hits[0].source if lethal else "最近受击",56,105,11,EMBER if lethal else WHITE)
	label("最近 %d 击"%hits.size(),378,105,8,SOFT)
	var xs := [240,284,328,382]
	var has_light:=hits.any(func(h):return h.get("light",0)>0)
	var cols:=["guard","stone","blood","lost"]
	var heads:=["减伤","石盾","血盾","失血"]
	if has_light:
		xs=[218,256,294,332,382]
		cols.insert(3,"light")
		heads.insert(3,"化光")
	label("局内时间",56,123,8,SOFT)
	label("攻击来源",105,123,8,SOFT)
	for j in cols.size():
		label(heads[j],xs[j],123,8,SOFT)
	for i in hits.size():
		var h: Dictionary = hits[i]
		var y := 140+18*i
		box(55,y-13,371,1,LINE)
		label("%02d:%02d"%[floori(h.at/60.0),h.at%60],56,y,9,SOFT)
		label(h.source,105,y,9,EMBER if lethal and i==0 else WHITE)
		for j in cols.size():
			var value: float=h.get(cols[j],0)
			label(recap_amount(value),xs[j],y,9,(EMBER if cols[j]=="lost" else MINT) if value>0 else SOFT)

func draw_report_column(title: String, items: Array, x: int, color: Color, returned := -1) -> void:
	label("%s  %d" % [title, items.size()], x, 106, 10, color)
	if items.is_empty():
		label("空", x, 125, 9, SOFT)
	for i in range(report_scroll,mini(items.size(),report_scroll+RPT_COUNT)):
		var item: Dictionary = items[i]
		var spec: Dictionary = game.Catalog.describe(item)
		var y := 110 + 18 * (i-report_scroll)
		var owned: bool = not game.profile.find_item(item.uid).is_empty()
		var rect := Rect2(x,y,180,17)
		var hover := rect.has_point(get_global_mouse_position())
		if owned:
			panel(x,y,180,17,GOLD if hover else LINE)
		draw_emblem(spec, Vector2(x, y + 3))
		label(spec.name, x + 18, y + 13, 9, spec.color)
		label(game.rank_name(item), x + 66, y + 13, 8, SOFT)
		if Craft.legendary(item):
			label("损 %d/%d" % [item.get("wear",0),Craft.wear_limit(item)],x+92,y+13,8,GOLD)
		if returned>=0 and i>=returned:
			label("未带回",x+146,y+13,8,EMBER)
		elif owned:
			label("在库 >",x+146,y+13,8,MINT)
		elif returned>=0:
			label("已带回",x+146,y+13,8,SOFT)
		elif Craft.legendary(item) and item.get("wear",0)>=Craft.wear_limit(item):
			label("已破碎",x+146,y+13,8,EMBER)
