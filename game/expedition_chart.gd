extends "res://hud.gd"

const MAP_RECT := Rect2(22,74,222,146)
const APPLY := Rect2(373,232,88,23)
const CANCEL := Rect2(301,232,65,23)
const PARTY := Rect2(218,232,76,23)
const DOSSIERS := [
	["西路古道穿过中央营地","镇守震地；半血后交替释放震环。"],
	["内圈横穿，外环绕行","砂脊沿锁定方向连续喷发，横移躲避。"],
	["上下游以三处岔路相连","外环先至，内圈后发，注意换位。"]
]
const NOTES := {
	"spawn":"出发时在此集结", "pool":"范围内每秒额外恢复 4 法力",
	"gate":"留在阵圈 2.6 秒完成撤离", "archive":"配方残页，有机会发现功法",
	"crystal":"采集元素碎片，需成功撤离", "relic":"可寻获一至五转刻印"
}
var index := 0
var difficulty := 0
var departing := false
var equipment:=0

func weapon_rect(i:int)->Rect2:
	return Rect2(258+i*52,155,48,20)
var departure_mana := ""
var layout := {}
var sites: Array[Dictionary] = []
var objective := {}

func tab(i: int) -> Rect2:
	return Rect2(16+i*150,40,146,24)

func point(world: Vector2) -> Vector2:
	return (MAP_RECT.position + world/game.MAP*MAP_RECT.size).round()

func marker(kind: String, world: Vector2, title: String, slot := -1) -> Dictionary:
	return {"kind":kind,"at":point(world),"title":title,"slot":slot}

func select(i: int) -> void:
	index = i
	layout = game.map_layout(i)
	sites.clear()
	sites.append(marker("spawn",layout.spawn,"出生点"))
	for p in layout.pools:
		sites.append(marker("pool",p,"回能泉"))
	for n in layout.camps.size():
		var kind: String = game.CAMP_SITES[n]
		sites.append(marker(kind,layout.camps[n],game.SITE_STYLE[kind].title,n))
	for n in layout.gates.size():
		sites.append(marker("gate",layout.gates[n],layout.names[n],n))
	objective = game.map_objective.duplicate() if i==game.chosen_map else {}
	queue_redraw()

func open(deploy_after := false) -> void:
	departing = deploy_after
	equipment=game.basic.kind
	departure_mana = ""
	if departing:
		var kit: Dictionary = game.prepared_traits()
		if kit.legends > 0:
			var full := int(game.energy_limit(kit.stats))
			var usable := int(game.energy_limit(kit.stats,game.equipped_manual(),kit.burden))
			departure_mana = "传奇 %d 枚 · 法力上限 %d 降至 %d（-%d%%）" % [kit.legends,full,usable,kit.burden]
	difficulty = game.chosen_difficulty
	select(game.chosen_map)
	show()

func close(apply: bool) -> void:
	if apply:
		game.chosen_map = index
		game.chosen_difficulty = difficulty
		game.map_objective = objective.duplicate()
	hide()
	game.logistics.search.visible = true
	if apply and departing:
		game.basic.kind=equipment
		game.deploy()

func difficulty_rect(i: int) -> Rect2:
	return Rect2(129+54*i,9,49,21)

func keypress(key: Key) -> void:
	match key:
		KEY_ESCAPE: close(false)
		KEY_ENTER: close(true)
		KEY_LEFT: select(posmod(index-1,game.Maps.NAMES.size()))
		KEY_RIGHT: select(posmod(index+1,game.Maps.NAMES.size()))
		KEY_UP: difficulty = mini(game.Maps.DIFFICULTIES.size()-1,difficulty+1)
		KEY_DOWN: difficulty = maxi(0,difficulty-1)

func hover(p: Vector2) -> Dictionary:
	var best := {}
	var nearest := 11.0 if game.touch_controls else 7.0
	for site in sites:
		var d := p.distance_to(site.at)
		if d<=nearest:
			nearest = d
			best = site
	return best

func target(site: Dictionary) -> Dictionary:
	return {"gate":site.slot} if site.kind=="gate" else {"camp":site.slot}

func click(p: Vector2, key: int) -> void:
	if key!=MOUSE_BUTTON_LEFT:
		return
	if departing and not game.touch_controls:
		for i in game.basic.NAMES.size():
			if weapon_rect(i).has_point(p):
				equipment=i
				queue_redraw()
				return
	for i in game.Maps.DIFFICULTIES.size():
		if difficulty_rect(i).has_point(p):
			difficulty = i
			return
	for i in game.Maps.NAMES.size():
		if tab(i).has_point(p):
			if i!=index:
				select(i)
			return
	if APPLY.has_point(p) or CANCEL.has_point(p):
		close(APPLY.has_point(p))
		return
	if departing and not OS.has_feature("huangyuan_3d") and not OS.has_feature("bili_toy") and PARTY.has_point(p):
		game.chosen_map=index
		game.chosen_difficulty=difficulty
		hide()
		game.coop.open()
		return
	var site := hover(p)
	if not site.is_empty() and site.slot>=0:
		var pick := target(site)
		objective = {} if pick==objective else pick
		queue_redraw()

func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func symbol(kind: String, p: Vector2) -> void:
	match kind:
		"spawn":
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-4),p+Vector2(4,3),p+Vector2(-4,3)]),WHITE)
		"pool":
			draw_arc(p,2.5,0,TAU,9,Color("#88dce3"),1)
		"gate":
			draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),MINT,false,1)
		"archive":
			var col: Color = game.SITE_STYLE.archive.color
			draw_line(p+Vector2(-2,-2),p+Vector2(-2,2),col,2)
			draw_line(p+Vector2(1,-2),p+Vector2(1,2),col,2)
		"crystal":
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-3),p+Vector2(2,0),p+Vector2(0,3),p+Vector2(-2,0)]),game.SITE_STYLE.crystal.color)
		"relic":
			draw_rect(Rect2(p-Vector2(2,2),Vector2(5,4)),GOLD)

func boss_name() -> String:
	return "遗迹领主" if index==0 else game.BiomeFoes.FORMS[game.BiomeFoes.species(index,0,true)].name

func _draw() -> void:
	if layout.is_empty():
		return
	box(0,0,480,270,Color("#142623"))
	label("战区部署" if departing else "战区勘察",16,26,15,GOLD)
	label("难度",99,23,9,SOFT)
	for i in game.Maps.DIFFICULTIES.size():
		var r := difficulty_rect(i)
		panel(r.position.x,r.position.y,r.size.x,r.size.y,GOLD if i==difficulty else LINE)
		center(game.Maps.DIFFICULTIES[i].name,r.get_center().x,23,9,WHITE if i==difficulty else SOFT)
	label("撤离时限  %02d:00"%int(game.ROUND/60),369,25,10,SOFT)
	for i in game.Maps.NAMES.size():
		var rect := tab(i)
		panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,MINT if index==i else LINE)
		center(game.Maps.NAMES[i],rect.get_center().x,rect.position.y+16,10,WHITE if index==i else SOFT)
	var biome: Dictionary = game.Maps.BIOMES[index]
	draw_rect(MAP_RECT.grow(2),LINE)
	draw_rect(MAP_RECT,biome.ground[0])
	for path in layout.paths:
		var route := PackedVector2Array()
		for p in path:
			route.append(point(p))
		draw_polyline(route,biome.road[2].lightened(0.18),2)
	var hovered := hover(get_global_mouse_position())
	var pinned := {}
	for site in sites:
		var p: Vector2 = site.at
		if site.slot>=0 and target(site)==objective:
			pinned = site
			draw_dashed_line(point(layout.spawn),p,Color(GOLD,0.65),1,3)
			draw_arc(p,6,0,TAU,12,GOLD,1)
		symbol(site.kind,p)
		if site.kind=="relic" and site.slot==layout.camps.size()-1:
			label("首领",p.x-8,p.y-5,7,EMBER)
		if is_same(hovered,site):
			draw_arc(p,8,0,TAU,12,WHITE,1)
	label(game.Maps.NAMES[index],258,88,14,WHITE)
	label(DOSSIERS[index][0],259,105,9,SOFT)
	label("守区首领  /  "+boss_name(),259,126,10,EMBER)
	label(DOSSIERS[index][1],259,141,9,WHITE)
	var guards := "巡刃 · 裂岩匠" if index==0 else "%s · %s"%[game.BiomeFoes.FORMS[game.BiomeFoes.species(index,0,false)].name,game.BiomeFoes.FORMS[game.BiomeFoes.species(index,1,false)].name]
	if departing and not game.touch_controls:
		for i in game.basic.NAMES.size():
			var slot:=weapon_rect(i)
			var ink:Color=game.basic.COLORS[i] if equipment==i else SOFT
			panel(slot.position.x,slot.position.y,slot.size.x,slot.size.y,ink if equipment==i else LINE)
			center(game.basic.NAMES[i],slot.get_center().x,169,9,ink)
		label(game.basic.HINTS[equipment],259,190,8,GOLD)
	else:
		label("营地守军  /  "+guards,259,162,9,SOFT)
	var rule: Dictionary = game.Maps.DIFFICULTIES[difficulty]
	label("敌方生命 ×%.2f   伤害 ×%.2f"%[rule.hp,rule.damage],259,211,8,SOFT)
	label("书架功法 %d%%   首领额外掉宝 %d%%"%[roundi(rule.scroll*100),roundi(rule.bonus*100)],259,223,8,GOLD)
	if departure_mana.is_empty():
		label("本地书系  "+" · ".join(game.Cultivation.REGIONS[index]),22,229,7,SOFT)
	else:
		label(departure_mana,22,229,8,GOLD)
	var kinds := ["spawn","relic","archive","gate","pool","crystal"]
	for i in (0 if departing and not game.touch_controls else kinds.size()):
		var p := Vector2(263+(i%3)*70,181+floori(i/3.0)*16)
		symbol(kinds[i],p)
		label(["出生","遗物箱","书架","撤离门","回能泉","晶簇"][i],p.x+7,p.y+3,8,SOFT)
	var detail: Dictionary = pinned if hovered.is_empty() else hovered
	if not detail.is_empty():
		var suffix: String = " · 首领驻守" if detail.kind=="relic" and detail.slot==layout.camps.size()-1 else ""
		label(detail.title+suffix+"   "+NOTES[detail.kind],19,243,9,WHITE)
		label("首站已标记" if not pinned.is_empty() and is_same(detail,pinned) else ("点选设为首站" if detail.slot>=0 else ""),19,255,8,GOLD)
	else:
		label("首站未标记",19,244,9,SOFT)
	for rect in [CANCEL,APPLY]:
		panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,MINT if rect==APPLY else LINE)
		center(("单人出发" if departing else "选定战区") if rect==APPLY else "取消",rect.get_center().x,247,9)
	if departing and not OS.has_feature("huangyuan_3d") and not OS.has_feature("bili_toy"):
		panel(PARTY.position.x,PARTY.position.y,PARTY.size.x,PARTY.size.y,GOLD)
		center("联机组队",PARTY.get_center().x,247,9,GOLD)
