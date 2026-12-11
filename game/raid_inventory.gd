extends "res://hud.gd"

const ABILITY := [
	["远距离发射一枚火矢", "命中敌人或障碍后消失"],
	["构造一道连续岩墙", "阻挡移动和火矢"],
	["在目标位置留下水域", "击伤目标并持续减速"],
	["近距离发射三枚星火", "扇形散射，单发威力较低"],
	["落下两段短墙", "中间留出可通过的缺口"],
	["沿瞄准方向推出水浪", "伤害和减速沿途目标"],
	["发射一道金属锋刃", "可以贯穿两个目标"],
	["在目标附近展开根须", "大幅减慢目标移动"],
	["加速沿地面路径奔行", "可中途转向，不能穿墙"],
	["电击落点附近的目标", "闪电最多跳击三名"],
	["释放明辉", "立即回复自己的生命"],
	["在脚下展开暗幕", "远处目标难以发现你"],
	["抽取目标范围内的生命", "按实际伤害回复生命"],
	["跃迁到瞄准位置", "可越过中间的障碍"],
	["在目标处制造缓时域", "减慢目标移动和攻击"],
	["短时升空并提高速度", "飞行中忽略地形碰撞"],
	["传送至远处安全落点", "可跨越障碍与封锁线"],
	["提高地面移动速度", "装备后自动生效"],
	["减少受到的伤害", "装备后自动生效"],
	["一段时间未受击时回血", "装备后自动生效"],
	["加快技能冷却恢复", "装备后自动生效"],
	["提高元素能量回复", "装备后自动生效"],
	["埋下可触发的烬种", "近敌触发一次范围爆炸"],
	["从落点向外排浪", "推开附近敌人，不穿墙"],
	["布下吸引目标的假影", "无法诱导遗迹领主"],
]
const Catalog = preload("res://seal_catalog.gd")
const CLOSE := Rect2(407, 10, 62, 22)
const MORE := Rect2(343,10,58,22)
const CLOCK := Rect2(212,10,104,22)
var mobile_info := false
const NOTES := Rect2(342,241,65,20)
const CULTIVATION := Rect2(268,241,69,20)
const NOTE_BOX := Rect2(70,54,340,159)
const NOTE_CLOSE := Rect2(354,61,46,17)
const NOTE_PREV := Rect2(324,185,34,18)
const NOTE_NEXT := Rect2(366,185,34,18)
const NOTE_ROWS := 5
const SCROLL_ROWS := 3
var notes_open := false
var viewing_manuals := false
var note_offset := 0
var note_titles := PackedStringArray()
var manual_drops := {}
var inspected := 0
var drag_from := -1
var drag_origin := Vector2.ZERO
var feedback := ""

func slot_rect(index: int) -> Rect2:
	if index >= game.SEALED_SLOT:
		return Rect2(134 if index == game.SEALED_SLOT else 233, 190, 92, 37)
	return Rect2(134 + (index % 3) * 65, 68 if index < 3 else 128, 62, 41)

func hit_slot(p: Vector2) -> int:
	for i in range(game.PASSIVE_SLOT + 1):
		if slot_rect(i).has_point(p):
			return i
	return -1

func inspect(index: int) -> void:
	inspected = index
	feedback = ""

func inspected_clock() -> int:
	return 3 if inspected==game.SEALED_SLOT else (inspected if inspected<3 else -1)

func press(p: Vector2) -> void:
	if mobile_info:
		mobile_info = false
		return
	if game.touch_controls and MORE.has_point(p):
		mobile_info = not game.item_at(inspected).is_empty()
		return
	if CLOCK.has_point(p) and game.clock_candidate(inspected_clock()):
		game.select_clock(inspected_clock())
		return
	if CLOSE.has_point(p):
		game.set_inventory(false)
		return
	if CULTIVATION.has_point(p):
		notes_open = true
		viewing_manuals = true
		note_offset = 0
		var stock: Dictionary = game.profile.data.get("manuals",{})
		manual_drops = game.Cultivation.study(stock,game.profile.data.get("manual",""),game.raid_scrolls,game.kills).drops
		return
	if NOTES.has_point(p) and not game.recipe_notes.is_empty():
		notes_open = true
		viewing_manuals = false
		note_offset = 0
		note_titles.clear()
		for i in range(game.recipe_notes.size()-1,-1,-1):
			note_titles.append(game.Craft.page_title(game.recipe_notes[i]))
		return
	var index := hit_slot(p)
	if index < 0:
		return
	inspect(index)
	var item: Dictionary = game.item_at(index)
	if index != game.SEALED_SLOT and not item.is_empty() and item.id >= 3:
		drag_from = index
		drag_origin = p

func release(p: Vector2) -> void:
	var origin := drag_from
	drag_from = -1
	if origin < 0:
		return
	var target := hit_slot(p)
	if target < 0 or target == origin:
		return
	feedback = game.move_item(origin, target)
	if feedback.is_empty():
		inspected = target

func note_input(p: Vector2, key: int) -> void:
	if key==MOUSE_BUTTON_LEFT and (NOTE_CLOSE.has_point(p) or not NOTE_BOX.has_point(p)):
		notes_open = false
		return
	if not NOTE_BOX.has_point(p):
		return
	if key==MOUSE_BUTTON_WHEEL_DOWN or (key==MOUSE_BUTTON_LEFT and NOTE_NEXT.has_point(p)):
		scroll_notes(1 if key==MOUSE_BUTTON_WHEEL_DOWN else (SCROLL_ROWS if viewing_manuals else NOTE_ROWS))
	elif key==MOUSE_BUTTON_WHEEL_UP or (key==MOUSE_BUTTON_LEFT and NOTE_PREV.has_point(p)):
		scroll_notes(-1 if key==MOUSE_BUTTON_WHEEL_UP else -(SCROLL_ROWS if viewing_manuals else NOTE_ROWS))

func scroll_notes(step: int) -> void:
	var limit := manual_drops.size()-SCROLL_ROWS if viewing_manuals else note_titles.size()-NOTE_ROWS
	note_offset = clampi(note_offset+step,0,maxi(0,limit))

func _draw() -> void:
	if game == null or not game.inventory_open:
		return
	var mouse: Vector2 = game.touch_point if game.touch_controls else get_global_mouse_position()
	draw_rect(PhoneFrame.bounds, Color(0.019, 0.042, 0.045, 0.86))
	box(0, 0, 480, 36, Color("#1c3430"))
	box(8, 10, 3, 18, GOLD)
	label("战局状态", 17, 25, 17)
	label("实时战局", 94, 23, 9, EMBER)
	var slot:=inspected_clock()
	if game.clock_candidate(slot):
		var role:String=game.clock_role()
		end_button(CLOCK,"已设为"+role if game.clock_slot==slot else "设为"+role,GOLD)
	panel(CLOSE.position.x, CLOSE.position.y, CLOSE.size.x, CLOSE.size.y, GOLD if CLOSE.has_point(mouse) else LINE)
	center("关闭" if game.touch_controls else "关闭  [Tab]", 438, 24, 9, SOFT)
	if game.touch_controls:
		end_button(MORE,"刻印详情",MINT)
	draw_status_card()
	panel(126, 42, 207, 192)
	label("技能刻印", 134, 61, 9)
	label("战局背包  %d/3" % game.bag_count(), 134, 121, 9)
	label("封存槽" if game.touch_controls else "封存槽  [R]", 134, 183, 9, MINT)
	label("被动槽", 233, 183, 9, GOLD)
	for i in range(game.PASSIVE_SLOT + 1):
		draw_slot(i, mouse)
	draw_details()
	draw_nearby(ground_rect())
	panel(8, 240, 464, 22)
	var message := "点选查看 · 拖动换位" if game.touch_controls else "拖动刻印换位  ·  按住 Shift 查看详解"
	if not feedback.is_empty():
		message = feedback
	elif game.swap_left > 0:
		message = "换装冷却 %d 秒" % ceili(game.swap_left)
	label(message, 16, 254, 9, EMBER if not feedback.is_empty() else SOFT)
	var books: int = game.raid_scrolls.size()
	panel(CULTIVATION.position.x,CULTIVATION.position.y,CULTIVATION.size.x,CULTIVATION.size.y,MINT if books>0 else LINE)
	center("功法 %d  >"%books,CULTIVATION.get_center().x,254,8,MINT if books>0 else SOFT)
	panel(NOTES.position.x,NOTES.position.y,NOTES.size.x,NOTES.size.y,GOLD if not game.recipe_notes.is_empty() else LINE)
	center("残页 %d  >"%game.recipe_notes.size() if not game.recipe_notes.is_empty() else "残页 0",NOTES.get_center().x,254,8,GOLD if not game.recipe_notes.is_empty() else SOFT)
	var total := 0
	for count in game.raid_shards.values():
		total += int(count)
	label("碎片 %d" % total, 415, 254, 8, GOLD)
	if notes_open:
		if viewing_manuals:
			draw_manual_pouch()
		else:
			draw_notes()
		return
	if Rect2(405,240,62,22).has_point(mouse):
		panel(298,157,169,80,GOLD)
		label("待撤离碎片",306,171,9,GOLD)
		for i in Catalog.ELEMENTS.size():
			var tag: String = Catalog.ELEMENTS[i]
			var n: int = game.raid_shards.get(tag,0)
			label("%s %d" % [tag,n],306+(i%3)*52,185+floori(i/3.0)*14,8,WHITE if n else SOFT)
	if drag_from >= 0 and mouse.distance_to(drag_origin) > 3.0:
		var item: Dictionary = game.item_at(drag_from)
		var spec: Dictionary = game.Catalog.describe(item)
		var p := (mouse + Vector2(6, 6)).clamp(Vector2.ZERO, Vector2(414, 246)).round()
		panel(p.x, p.y, 65, 22, spec.color)
		label(spec.name, p.x + 8, p.y + 15, 9, spec.color)
	draw_pickup_drag()
	if mobile_info and not game.item_at(inspected).is_empty():
		draw_skill_detail(game.item_at(inspected),Vector2(240,134))
	elif Input.is_key_pressed(KEY_SHIFT) and mouse.y < 240 and drag_from < 0 and game.pickup_drag.is_empty() and game.nearby_at(mouse).is_empty():
		var index := hit_slot(mouse)
		var detail: Dictionary = game.item_at(index if index >= 0 else inspected)
		if not detail.is_empty():
			draw_skill_detail(detail, mouse)

func ground_rect() -> Rect2:
	return Rect2(348, 199, 116, 32)

func draw_manual_pouch() -> void:
	box(0,0,480,270,Color(INK,0.82))
	panel(NOTE_BOX.position.x,NOTE_BOX.position.y,NOTE_BOX.size.x,NOTE_BOX.size.y,MINT)
	label("出战功法与待撤离书卷",82,76,13,MINT)
	panel(NOTE_CLOSE.position.x,61,46,17,LINE)
	center("返回",377,73,9,WHITE)
	var stock: Dictionary = game.profile.data.get("manuals",{})
	var key: String = game.profile.data.get("manual","")
	var study: Dictionary = game.Cultivation.study(stock,key,game.raid_scrolls,game.kills)
	manual_drops = study.drops
	scroll_notes(0)
	if key!="":
		var rule: Dictionary = game.Cultivation.BOOKS[key]
		var picks: Array = game.profile.manual_choices(key)
		var names := PackedStringArray()
		if game.Cultivation.INNATE_MODS.has(key):
			names.append(game.Cultivation.ADVANCED[game.Cultivation.INNATE_MODS[key]][0])
		for pick in picks:
			if pick!="":
				names.append(game.Cultivation.ADVANCED[pick][0])
		label("修习中 · "+rule.name+"   %d转  "%game.Cultivation.level(stock[key],picks)+" · ".join(names),82,95,10,WHITE)
		label("%s · %s    %s"%[" / ".join(rule.tags),game.Cultivation.affinity_label(key,stock[key],picks),rule.note],82,111,9,SOFT)
	else:
		label("未携带功法",82,96,10,SOFT)
	box(82,118,316,1,LINE)
	label("待撤离书卷  %d"%game.raid_scrolls.size(),82,133,10,GOLD)
	var row := 0
	for id in manual_drops.keys().slice(note_offset,note_offset+SCROLL_ROWS):
		var entry: Dictionary = study.drops[id]
		var note := "撤离后习得" if entry.new else "已圆满"
		if entry.xp>0:
			note = ("习得 · " if entry.new else "重复书卷 · ")+"经验 +%d"%entry.xp
		label("%s  × %d"%[game.Cultivation.BOOKS[id].name,entry.copies],82,149+row*15,9,WHITE)
		label(note,245,149+row*15,9,MINT)
		row += 1
	if row==0:
		label("尚未找到书卷",82,150,9,SOFT)
	label("成功撤离：出战功法修炼经验 +%d"%study.training if key!="" else "成功撤离后收录书卷",82,201,9,SOFT)
	if manual_drops.size()>SCROLL_ROWS:
		label("%d–%d / %d"%[note_offset+1,mini(note_offset+SCROLL_ROWS,manual_drops.size()),manual_drops.size()],253,199,8,SOFT)
		note_arrows(manual_drops.size(),SCROLL_ROWS,MINT)

func draw_notes() -> void:
	box(0,0,480,270,Color(INK,0.82))
	panel(NOTE_BOX.position.x,NOTE_BOX.position.y,NOTE_BOX.size.x,NOTE_BOX.size.y,GOLD)
	label("待撤离残页",82,76,13,GOLD)
	label("成功撤离后收录",183,76,9,SOFT)
	panel(NOTE_CLOSE.position.x,61,46,17,LINE)
	center("返回",377,73,9,WHITE)
	for i in range(note_offset,mini(note_titles.size(),note_offset+NOTE_ROWS)):
		var y := 98+(i-note_offset)*19
		label(note_titles[i],82,y,9,WHITE)
		box(82,y+5,316,1,LINE)
	label("%d–%d / %d"%[note_offset+1,mini(note_titles.size(),note_offset+NOTE_ROWS),note_titles.size()],82,199,9,SOFT)
	if note_titles.size()>NOTE_ROWS:
		note_arrows(note_titles.size(),NOTE_ROWS,GOLD)

func note_arrows(count: int, rows: int, color: Color) -> void:
	for rect in [NOTE_PREV,NOTE_NEXT]:
		var back: bool = rect==NOTE_PREV
		var enabled: bool = note_offset>0 if back else note_offset+rows<count
		panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,color if enabled else LINE)
		center("<" if back else ">",rect.get_center().x,198,10,WHITE if enabled else SOFT)

func draw_status_card() -> void:
	panel(8, 42, 112, 192)
	label("角色状态", 16, 61, 9, WHITE)
	draw_meter("生命", game.health, 77, EMBER, game.max_health())
	draw_meter("法力", game.energy, 101, MINT, game.max_energy())
	if game.legend_load>0:label("传奇负担：法力上限 -%d%%"%game.legend_load,16,119,8,GOLD)
	var seconds := maxi(0, ceili(game.remaining))
	label("剩余时间  %02d:%02d" % [floori(seconds / 60.0), seconds % 60], 16, 130, 9)
	label("回能 %.2f / 秒" % game.regen_rate(), 16, 139, 9, SOFT)
	label("移速 %d" % int(game.movement_speed()), 16, 153, 9, SOFT)
	box(16, 164, 96, 1, LINE)
	for i in Catalog.ATTRIBUTES.size():
		label("%s %d" % [Catalog.ATTRIBUTES[i], game.attributes[i]], 16 + (i % 2) * 49, 180 + floori(i / 2.0) * 15, 9, WHITE)

func draw_meter(title: String, value: float, y: int, color: Color, maximum: float) -> void:
	label(title, 16, y, 9, SOFT)
	label("%d / %d" % [ceili(value), ceili(maximum)], 71, y, 8, WHITE)
	box(16, y + 5, 96, 4, INK.lightened(0.13))
	box(16, y + 5, roundf(96 * value / maximum), 4, color)

func draw_slot(index: int, mouse: Vector2) -> void:
	var rect := slot_rect(index)
	var item: Dictionary = game.item_at(index)
	var color := MINT if index == 6 else LINE
	if index == inspected or (drag_from >= 0 and rect.has_point(mouse)):
		color = GOLD
	if index in [3,4,5] and not game.pickup_drag.is_empty() and rect.has_point(mouse):
		color = MINT if item.is_empty() else GOLD
	panel(rect.position.x, rect.position.y, rect.size.x, rect.size.y, color)
	if item.is_empty():
		center("空", rect.get_center().x, rect.get_center().y + 3, 9, SOFT)
		return
	var spec: Dictionary = game.Catalog.describe(item)
	box(rect.position.x + 6, rect.position.y + 6, 12, 12, Color(spec.color, 0.19))
	center(spec.tag.left(1), rect.position.x + 12, rect.position.y + 15, 8, spec.color)
	label(spec.name, rect.position.x + 22, rect.position.y + 16, 9, spec.color)
	var origin := "基础" if item.id < 3 else ("战备" if index == 6 or game.profile.is_carried(item.uid) else "本局拾取")
	if game.coop.active and game.coop.foreign(item):origin="代带"
	label(origin if item.id < 3 else "%s · %s" % [game.rank_name(item), origin], rect.position.x + 6, rect.position.y + 31, 8, SOFT)

func draw_details() -> void:
	panel(339, 42, 133, 192)
	var item: Dictionary = game.item_at(inspected)
	if item.is_empty():
		label("空槽位", 348, 68, 13, SOFT)
		return
	var spec: Dictionary = game.Catalog.describe(item)
	label(spec.name, 348, 66, 15, spec.color)
	if game.coop.active and game.coop.foreign(item):
		bounded_label("撤离后归还："+str(item.net_owner),348,185,115,9,GOLD)
	box(348, 77, 115, 1, LINE)
	var heading:String=ABILITY[item.id][0] if item.id < ABILITY.size() else Catalog.ITEMS[item.id].hint
	if spec.program.has("grove"):heading="借活木破土"
	if spec.program.has("passage"):heading="站定后迁跃"
	if spec.program.has("curtain"):heading="遮断敌人视线"
	if spec.program.has("bolt"):heading="借雷点接力移动"
	if spec.program.has("sap"):heading="借根取回法力球"
	if spec.program.has("spring_rank"):heading="分配泉中存水"
	if spec.program.has("draft"):heading="避开落击后借风"
	label(heading, 348, 94, 9)
	bounded_label(spec.hint if spec.has("form") else (ABILITY[item.id][1] if item.id < ABILITY.size() else "按住 Shift 查看机制"),348,109,115,9,SOFT)
	label(spec.element_name + "  ·  " + game.rank_name(item), 348, 122, 8, spec.color)
	var wear: String = game.legend_status(item)
	if not wear.is_empty():
		label(wear, 407, 122, 8, GOLD)
	var equipped: bool = inspected < 3 or inspected in [game.SEALED_SLOT,game.PASSIVE_SLOT]
	label(game.attribute_text(item), 348, 135, 8, MINT if equipped else SOFT)
	if spec.type == "passive":
		label("被动生效" if equipped else "装备后自动生效", 348, 160, 9, MINT if equipped else SOFT)
		return
	label("耗法 %d  基础冷却 %.2fs" % [game.cast_cost(spec),spec.program.cooldown/game.cooldown_rate(game.passive_totals)], 348, 152, 9, SOFT)
	if inspected < 3:
		var remaining: float = game.cast_wait(inspected)
		label("当前冷却  %.1f 秒" % remaining if remaining > 0.0 else "当前可用", 348, 169, 9, GOLD if remaining > 0.0 else MINT)
	elif inspected == 6:
		var remaining: float = game.cast_wait(3)
		label("当前冷却  %.1f 秒" % remaining if remaining > 0.0 else ("当前可用" if game.touch_controls else "当前可用  [R]"), 348, 169, 9, GOLD if remaining > 0.0 else MINT)
