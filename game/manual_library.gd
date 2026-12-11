extends "res://hud.gd"

const SEARCH := Rect2(112,10,115,22)
const OWNED := Rect2(237,12,77,19)
const SCOPE := Rect2(320,12,88,19)
const TRAIT_TERMS := {"repeat":"重复施法 复施 双发","homing":"自动寻敌 追踪弹","intensity":"增伤"}
const CLOSE := Rect2(416,12,51,19)
const ROWS := Rect2(13,75,454,125)
const PER_PAGE := 5
const PREV := Rect2(369,238,40,19)
const NEXT := Rect2(423,238,40,19)
const ACTION_X := 413
const TRAIN_X := 365
const PROMOTE := Rect2(342,234,105,23)
const STAT_TAB := Rect2(313,12,95,19)
const RESTART := Rect2(22,232,72,23)
const RESET_NO := Rect2(119,158,100,22)
const RESET_YES := Rect2(254,158,104,22)
var practice := ""
var stat_page := false
var reset_confirm := false
var draft := [0,0,0,0,0]
var stat_source := {}
var stat_book := ""
var stat_draft := []
var stat_rows := []
var gate := {}
var choice := -1
var query: LineEdit
var affinity := ""
var owned_only := false
var include_future := false
var evidence := {}
var page := 0
var selected := ""
var notice := ""
var cache_key := []
var cache_stock := {}
var ids := []

func setup(source: LineEdit) -> void:
	query = source.duplicate(0)
	# LineEdit resolves its themed minimum height only after entering the tree.
	add_child(query)
	query.position = SEARCH.position
	query.size = SEARCH.size
	query.placeholder_text = "书名 / 元素 / 特性"
	query.tooltip_text = "按书名、元素或特性搜索，可用空格组合"
	query.show()
	query.text_changed.connect(func(_s): reset_list())
	query.text_submitted.connect(func(_s): query.release_focus())

func open() -> void:
	practice = ""
	query.show()
	affinity = ""
	include_future = false
	owned_only = not game.profile.data.get("manuals",{}).is_empty()
	query.clear()
	reset_list()
	selected = game.profile.data.get("manual","")
	if selected!="":
		page = maxi(0,floori(filtered().find(selected)/float(PER_PAGE)))
	show()

func reset_list() -> void:
	selected = ""
	notice = ""
	page = 0
	queue_redraw()

func remaining_words(words: Array, text: String) -> Array:
	return words.filter(func(word): return not text.contains(word))

func trait_text(id: String) -> String:
	return " ".join(game.Cultivation.ADVANCED[id])+" "+str(TRAIT_TERMS.get(id,""))

# Search only compatible choices: two alternatives from one gate cannot coexist.
func future_path(book: String, stage: int, words: Array) -> Variant:
	if words.is_empty():
		return []
	if stage>=game.Cultivation.GATES.size():
		return null
	var picks: Array = game.profile.manual_choices(book)
	if stage<picks.size() and picks[stage]!="":
		return future_path(book,stage+1,words)
	for id in game.Cultivation.offered(book,stage):
		var rest := remaining_words(words,trait_text(id))
		if rest.size()==words.size():
			continue
		var tail = future_path(book,stage+1,rest)
		if tail!=null:
			return [[id,"%d转可选"%game.Cultivation.GATES[stage]]]+tail
	return future_path(book,stage+1,words)

func filtered() -> Array:
	var options := [affinity,owned_only,query.text.strip_edges(),include_future]
	if is_same(cache_stock,game.profile.data) and cache_key==options:
		return ids
	var words := Array(options[2].replace("　"," ").split(" ",false))
	var stock: Dictionary = game.profile.data.get("manuals",{})
	var list := []
	var future_list := []
	evidence.clear()
	for id in game.Cultivation.ALL_IDS:
		var rule: Dictionary = game.Cultivation.BOOKS[id]
		if (owned_only and not stock.has(id)) or (affinity!="" and affinity not in rule.tags):
			continue
		if not words.is_empty():
			var haystack: String = rule.name+" "+" ".join(rule.tags)
			if not rule.note.begins_with("先天 · "):
				haystack += " "+rule.note
			if id in game.Cultivation.POWER_BOOKS:
				haystack += " 直伤 增伤"
			var rest := remaining_words(words,haystack)
			var found := []
			var picks: Array = game.profile.manual_choices(id)
			for i in range(-1,picks.size()):
				var perk: String = game.Cultivation.INNATE_MODS.get(id,"") if i<0 else picks[i]
				if perk=="" or rest.is_empty():
					continue
				var after := remaining_words(rest,trait_text(perk))
				if after.size()<rest.size():
					found.append([perk,"先天" if i<0 else "%d转已选"%game.Cultivation.GATES[i]])
				rest = after
			if not rest.is_empty():
				var future = future_path(id,0,rest) if include_future else null
				if future==null:
					continue
				evidence[id] = future+found
				future_list.append(id)
				continue
			if not found.is_empty():
				evidence[id] = found
		list.append(id)
	list.append_array(future_list)
	page = mini(page,maxi(0,ceili(list.size()/float(PER_PAGE))-1))
	if selected!="" and selected not in list:
		selected = ""
	cache_stock = game.profile.data
	cache_key = options
	ids = list
	return ids

func turn(delta: int) -> void:
	page = clampi(page+delta,0,maxi(0,ceili(filtered().size()/float(PER_PAGE))-1))
	selected = ""
	notice = ""
	queue_redraw()

func tag_rect(i: int) -> Rect2:
	return Rect2(13+35*i,38,34,16)

func row_rect(i: int) -> Rect2:
	return Rect2(ROWS.position+Vector2(0,25*i),Vector2(ROWS.size.x,24))

func keypress(key: Key) -> void:
	if practice!="":
		if key==KEY_ESCAPE:
			if reset_confirm:
				reset_confirm = false
			elif stat_page:
				open_practice(practice)
			else:
				close_practice()
		return
	if query.has_focus():
		if key==KEY_ESCAPE:
			query.release_focus()
		return
	match key:
		KEY_ESCAPE,KEY_ENTER: game.logistics.set_manual_open(false)
		KEY_LEFT,KEY_PAGEUP: turn(-1)
		KEY_RIGHT,KEY_PAGEDOWN: turn(1)

func click(p: Vector2, key: int) -> void:
	if practice!="":
		if key==MOUSE_BUTTON_LEFT:
			practice_click(p)
		return
	if key in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN] and ROWS.has_point(p):
		turn(1 if key==MOUSE_BUTTON_WHEEL_DOWN else -1)
		return
	if key!=MOUSE_BUTTON_LEFT or SEARCH.has_point(p):
		return
	query.release_focus()
	if CLOSE.has_point(p):
		game.logistics.set_manual_open(false)
	elif OWNED.has_point(p):
		owned_only = not owned_only
		reset_list()
	elif SCOPE.has_point(p) and not query.text.strip_edges().is_empty():
		include_future = not include_future
		reset_list()
	elif PREV.has_point(p) or NEXT.has_point(p):
		turn(-1 if PREV.has_point(p) else 1)
	elif ROWS.has_point(p):
		var list := filtered()
		var i := page*PER_PAGE+floori((p.y-ROWS.position.y)/25)
		if i>=list.size():
			return
		selected = list[i]
		notice = ""
		if p.x>=ACTION_X and game.profile.data.get("manuals",{}).has(selected):
			if game.profile.equip_manual("" if game.profile.data.get("manual","")==selected else selected)!=OK:
				notice = "未能保存，修习的功法没有改变"
		elif p.x>=TRAIN_X and game.profile.data.get("manuals",{}).has(selected):
			open_practice(selected)
	else:
		for i in game.Catalog.ELEMENTS.size()+1:
			if tag_rect(i).has_point(p):
				affinity = "" if i==0 else game.Catalog.ELEMENTS[i-1]
				reset_list()
				return

func command(rect: Rect2, title: String, active: bool) -> void:
	panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,MINT if active else LINE)
	center(title,rect.get_center().x,rect.get_center().y+3,9,WHITE if active else SOFT)

func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	if practice!="":
		draw_practice()
		return
	var list := filtered()
	var books: Dictionary = game.profile.data.get("manuals",{})
	var equipped: String = game.profile.data.get("manual","")
	box(0,0,480,270,Color("#142623"))
	label("功法修炼",13,27,16,GOLD)
	command(OWNED,"已习得 %d"%books.size() if owned_only else "全部书目",owned_only)
	if query.text.strip_edges().is_empty():
		label("收录 %d/%d"%[books.size(),game.Cultivation.BOOKS.size()],324,26,9,SOFT)
	else:
		command(SCOPE,"含进阶可选" if include_future else "仅先天及已选",include_future)
	command(CLOSE,"返回",false)
	for i in game.Catalog.ELEMENTS.size()+1:
		var tag: String = "" if i==0 else game.Catalog.ELEMENTS[i-1]
		command(tag_rect(i),"全系" if i==0 else tag,tag==affinity)
	label("功法 / 元素",19,68,9,SOFT)
	label("修为",162,68,9,SOFT)
	label("亲和 / 特性",266,68,9,SOFT)
	var inspect := selected
	var mouse := get_global_mouse_position()
	for i in mini(PER_PAGE,list.size()-page*PER_PAGE):
		var key: String = list[page*PER_PAGE+i]
		var rule: Dictionary = game.Cultivation.BOOKS[key]
		var r := row_rect(i)
		var xp: int = books.get(key,0)
		var owned := books.has(key)
		draw_rect(r,Color("#294239") if key==equipped else (Color("#223736") if i%2==0 else Color("#1b302e")))
		if r.has_point(mouse):
			inspect = key
			draw_rect(r,GOLD,false,1)
		label(rule.name,19,r.position.y+11,10,WHITE if owned else SOFT)
		label(" · ".join(rule.tags),19,r.position.y+21,8,SOFT)
		var picks: Array = game.profile.manual_choices(key)
		var rank: int = game.Cultivation.level(xp,picks)
		var ready: bool = rank<9 and xp>=game.Cultivation.threshold(rank+1)
		label(("%d转 · "%rank)+("有待选特性" if "" in picks else ("可进阶" if ready else ("圆满" if rank==9 else "修炼中"))) if owned else "未习得",162,r.position.y+14,9,GOLD if ready or "" in picks else (MINT if owned else SOFT))
		var modifier: String = game.Cultivation.INNATE_MODS.get(key,"")
		label(game.Cultivation.affinity_label(key,xp,picks),266,r.position.y+11,9,MINT)
		var detail: String = game.Cultivation.ADVANCED[modifier][0] if modifier!="" else rule.note.get_slice(" · ",0)
		if evidence.has(key):
			var hit: Array = evidence[key][0]
			detail = hit[1]+" · "+game.Cultivation.ADVANCED[hit[0]][0]
		label(detail,266,r.position.y+21,8,SOFT)
		if owned:
			command(Rect2(TRAIN_X,r.position.y+3,45,18),"选特性" if "" in picks else ("进阶" if ready else "修为"),ready or "" in picks)
			command(Rect2(ACTION_X,r.position.y+3,50,18),"卸下" if key==equipped else "修习",key==equipped)
	if list.is_empty():
		center("没有符合筛选条件的功法",240,137,11,SOFT)
	if inspect=="" and not list.is_empty():
		inspect = list[page*PER_PAGE]
	if inspect!="":
		var rule: Dictionary = game.Cultivation.BOOKS[inspect]
		var heading: String = rule.name+"    "+rule.note
		var modifier: String = game.Cultivation.INNATE_MODS.get(inspect,"")
		var note: String = "同元素攻击的基础伤害提高，不减法力消耗。" if inspect in game.Cultivation.POWER_BOOKS else "一转耗法 -%d%%   每转 +%d 个百分点"%[rule.base,rule.get("growth",2)]
		if modifier!="":
			note = game.Cultivation.ADVANCED[modifier][1]
		if evidence.has(inspect):
			var parts := PackedStringArray()
			for hit in evidence[inspect]:
				parts.append(hit[1]+"·"+game.Cultivation.ADVANCED[hit[0]][0])
			heading = rule.name+"    "+"  /  ".join(parts)
			note = game.Cultivation.ADVANCED[evidence[inspect][0][0]][1]
		bounded_label(heading,15,216,450,10,WHITE)
		bounded_label(note,15,232,450,9,SOFT)
	if notice!="":
		label(notice,15,251,9,EMBER)
	else:
		label("当前修习："+("无" if equipped=="" else game.Cultivation.BOOKS[equipped].name),15,251,9,MINT)
	label("%d 部    %d / %d 页"%[list.size(),0 if list.is_empty() else page+1,ceili(list.size()/float(PER_PAGE))],230,251,9,SOFT)
	command(PREV,"<",page>0)
	command(NEXT,">",(page+1)*PER_PAGE<list.size())

func open_practice(id: String) -> void:
	practice = id
	stat_page = false
	reset_confirm = false
	draft = game.Cultivation.EMPTY_STATS.duplicate()
	gate = game.profile.manual_gate(id,game.logistics.material_slots)
	choice = -1
	notice = ""
	query.hide()

func close_practice() -> void:
	practice = ""
	notice = ""
	query.show()

func trait_rect(i: int) -> Rect2:
	return Rect2(25,145+i*25,422,22)

func practice_click(p: Vector2) -> void:
	if stat_page:
		stats_click(p)
		return
	if CLOSE.has_point(p):
		close_practice()
		return
	if STAT_TAB.has_point(p):
		stat_page = true
		notice = ""
		return
	if gate.is_empty():
		return
	for i in 3:
		if trait_rect(i).has_point(p):
			choice = i
			notice = ""
			return
	if PROMOTE.has_point(p):
		if choice<0:
			notice = "请先选择一条特性"
			return
		var uid: String = "" if gate.get("candidates",[]).is_empty() else gate.candidates.front()
		var deferred: bool = gate.get("deferred",false)
		var note: String = game.profile.promote_manual(practice,gate.rank,uid,gate.choices[choice],game.logistics.material_slots)
		if note=="":
			open_practice(practice)
			notice = "特性已保存" if deferred else "进阶成功，特性已保存"
		else:
			notice = note

func draw_practice() -> void:
	if stat_page:
		draw_stats()
		return
	var stock: Dictionary = game.profile.data
	var xp: int = stock.manuals[practice]
	var picks: Array = game.profile.manual_choices(practice)
	var rank: int = game.Cultivation.level(xp,picks)
	box(0,0,480,270,Color("#142623"))
	label(game.Cultivation.BOOKS[practice].name+" · %d转"%rank,20,29,15,GOLD)
	command(CLOSE,"返回",false)
	command(STAT_TAB,"属性 · 余 %d"%game.profile.free_points(practice),game.profile.free_points(practice)>0)
	var learned := PackedStringArray()
	for id in picks:
		if id!="":
			learned.append(game.Cultivation.ADVANCED[id][0])
	label("已选特性："+("暂无" if learned.is_empty() else "、".join(learned)),23,49,10,MINT)
	if gate.is_empty():
		label("九转圆满",23,78,12,GOLD)
		for i in picks.size():
			var trait_info: Array = game.Cultivation.ADVANCED[picks[i]]
			label("%d转 · %s   %s"%[game.Cultivation.GATES[i],trait_info[0],trait_info[1]],23,107+i*23,10,WHITE)
		return
	if gate.get("deferred",false):
		label("选择 %d 转特性"%gate.rank,23,83,13,GOLD)
		label("这次进阶已解锁，不消耗材料。还有 %d 项特性待选。"%picks.count(""),23,104,10,WHITE)
		draw_trait_choices()
		label(notice if notice!="" else "也可以稍后再选。",24,249,9,SOFT)
		command(PROMOTE,"确认选择",choice>=0)
		return
	var next_xp: int = game.Cultivation.threshold(rank+1)
	var start: int = game.Cultivation.threshold(rank)
	var step := next_xp-start
	label("本转经验已满" if xp>=next_xp else "升到 %d 转还需 %d 经验"%[rank+1,step-mini(xp-start,step)],23,69,10,WHITE)
	var xp_need: int = maxi(0,gate.xp-xp)
	label("晋升 %d 转：经验已足，需以下材料"%gate.rank if xp_need==0 else "晋升 %d 转：还需 %d 经验和以下材料"%[gate.rank,xp_need],23,87,10,GOLD)
	var balance: int = stock.shards.get(gate.tag,0)
	var shortfall := maxi(0,gate.count-balance)
	label("%s碎片：消耗 %d 片，已有 %d 片"%[gate.tag,gate.count,balance],23,103,10,WHITE)
	label("还差 %d 片"%shortfall if shortfall else "足够",348,103,10,EMBER if shortfall else MINT)
	var name: String = game.Catalog.describe(gate.form).name
	label("%d转「%s」：消耗 1 枚，仓库可用 %d 枚"%[gate.form.rank,name,gate.candidates.size()],23,121,10,WHITE)
	label("缺 1 枚" if gate.candidates.is_empty() else "足够",348,121,10,EMBER if gate.candidates.is_empty() else MINT)
	draw_trait_choices()
	var ready: bool = xp>=gate.xp and balance>=gate.count and not gate.candidates.is_empty() and choice>=0
	label(notice if notice!="" else "确认时自动取 1 枚闲置刻印，不动出战、预设或合成材料。",24,249,9,SOFT)
	command(PROMOTE,"确认进阶",ready)

func draw_trait_choices() -> void:
	label("选一项新特性，仅在修习本书时生效。重修后才能改选。",24,140,9,SOFT)
	for i in 3:
		var info: Array = game.Cultivation.ADVANCED[gate.choices[i]]
		var r := trait_rect(i)
		draw_rect(r,Color("#2e473d") if choice==i else Color("#1b302e"))
		label(("● " if choice==i else "○ ")+info[0]+"    "+info[1],32,r.position.y+15,10,GOLD if choice==i else WHITE)

func adjust_rect(i: int, plus: bool) -> Rect2:
	return Rect2(397 if plus else 348,75+i*28,34,20)

func draft_total() -> int:
	var total := 0
	for n in draft:
		total += n
	return total

func stats_click(p: Vector2) -> void:
	if reset_confirm:
		if RESET_NO.has_point(p) or CLOSE.has_point(p):
			reset_confirm = false
		elif RESET_YES.has_point(p):
			reset_confirm = false
			if game.profile.restart_manual(practice)==OK:
				open_practice(practice)
				stat_page = true
				notice = "已重修，一转可分配 5 点"
			else:
				notice = "保存失败，修为未改变"
		return
	if CLOSE.has_point(p):
		open_practice(practice)
	elif RESTART.has_point(p):
		reset_confirm = true
	elif PROMOTE.has_point(p) and draft_total()>0:
		if game.profile.assign_points(practice,draft)==OK:
			draft = game.Cultivation.EMPTY_STATS.duplicate()
			notice = "属性已锁定"
		else:
			notice = "未保存，请核对剩余点数"
	else:
		for i in draft.size():
			if adjust_rect(i,true).has_point(p) and draft_total()<game.profile.free_points(practice):
				draft[i] += 1
				notice = ""
			elif adjust_rect(i,false).has_point(p) and draft[i]>0:
				draft[i] -= 1
				notice = ""

func stat_change(before: float, after: float, decimals: int, suffix := "") -> String:
	var value := String.num(before,decimals)
	if not is_equal_approx(before,after):
		value += " → "+String.num(after,decimals)
	return value+suffix

func stat_preview() -> Array:
	if is_same(stat_source,game.profile.data) and stat_book==practice and stat_draft==draft:
		return stat_rows
	var kit: Dictionary = game.prepared_traits([],practice)
	var a: Array = kit.stats
	var b := a.duplicate()
	for i in draft.size():
		b[i] += draft[i]
	stat_rows = [
		["地面移速  "+stat_change(game.ground_speed(a,kit.passives,practice),game.ground_speed(b,kit.passives,practice),2)],
		["生命上限  "+stat_change(game.life_limit(a,practice),game.life_limit(b,practice),0)],
		["力量伤害系数  "+stat_change(game.Details.strength_factor(a[2])*100,game.Details.strength_factor(b[2])*100,1,"%")],
		["法力上限  "+stat_change(game.energy_limit(a,practice,kit.burden),game.energy_limit(b,practice,kit.burden),0),
		"自然回能  "+stat_change(game.base_regen(a,kit.passives,practice),game.base_regen(b,kit.passives,practice),2,"/秒")],
		["小怪掉碎片  "+stat_change(game.mob_shard_chance(a[4])*100,game.mob_shard_chance(b[4])*100,1,"%"),
		"遗物箱抽配方  "+stat_change(game.relic_page_chance(a[4])*100,game.relic_page_chance(b[4])*100,1,"%")]
	]
	stat_source = game.profile.data
	stat_book = practice
	stat_draft = draft.duplicate()
	return stat_rows

func draw_stats() -> void:
	var locked: Array = game.profile.manual_stats(practice)
	var left: int = game.profile.free_points(practice)-draft_total()
	var preview := stat_preview()
	box(0,0,480,270,Color("#142623"))
	label(game.Cultivation.BOOKS[practice].name+" · 属性",20,29,15,GOLD)
	command(CLOSE,"返回",false)
	label("每转 5 点。按当前出战刻印修习本书时预估；锁定后仅可重修。",23,50,10,SOFT)
	label("基础属性",26,68,9,SOFT)
	label("锁定 / 待加",91,68,9,SOFT)
	label("出战效果",166,68,9,SOFT)
	label("可用 %d"%left,365,68,9,MINT)
	for i in draft.size():
		var y := 74+i*28
		box(23,y,424,23,Color("#223736") if i%2==0 else Color("#1b302e"))
		label(game.Catalog.ATTRIBUTES[i],29,y+16,11,WHITE)
		label("%d / +%d"%[locked[i],draft[i]],93,y+16,10,MINT if draft[i]>0 else SOFT)
		for j in preview[i].size():
			label(preview[i][j],166,y+(15 if preview[i].size()==1 else 10+11*j),9,MINT if draft[i]>0 else WHITE)
		command(adjust_rect(i,false),"−",draft[i]>0)
		command(adjust_rect(i,true),"+",left>0)
	command(RESTART,"重修本书",false)
	label(notice,103,248,9,SOFT)
	command(PROMOTE,"锁定 %d 点"%draft_total(),draft_total()>0)
	if reset_confirm:
		draw_rect(Rect2(0,0,480,270),Color(0,0,0,0.72))
		panel(50,64,380,132,GOLD)
		label("重修「%s」？"%game.Cultivation.BOOKS[practice].name,68,88,13,GOLD)
		label("本书回到一转、经验归零，清除已选词条与属性分配。",68,111,10,WHITE)
		label("保留书籍与先天特性；已用进阶材料不返还。",68,132,10,SOFT)
		command(RESET_NO,"取消",true)
		command(RESET_YES,"确认重修",false)
