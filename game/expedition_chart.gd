extends "res://hud.gd"

const MAP_RECT := Rect2(22,74,222,146)
const APPLY := Rect2(373,232,88,23)
const CANCEL := Rect2(301,232,65,23)
const PARTY := Rect2(218,232,76,23)
const BACKDROP := Color("#101f1d")
const CHOICE := Color("#203631")
const OVER := Color("#2b4740")
const SELECTED := Color("#1b5042")
const DOSSIERS := [
	["西路穿过中央营地","先用震地重击，半血后与断层震环交替。"],
	["内圈直穿，外环绕行","砂脊沿锁定方向连续喷发，向两侧躲避。"],
	["三条岔路连通上下游","先避开外圈，再移出内圈。半血后还有一轮外圈。"]
]
const LEGEND := [
	["spawn","起点",21],["relic","遗物箱",54],["archive","书架",95],
	["crystal","晶簇",128],["pool","回能泉",161],["gate","撤离门",203]
]
var index := 0
var difficulty := 0
var departing := false
var equipment := 0
var departure_mana := ""
var layout := {}
var sites: Array[Dictionary] = []
var objective := {}
var inspected := {}
var surface := StyleBoxFlat.new()
var pen := Transform2D.IDENTITY

func _ready() -> void:
	super._ready()
	surface.set_corner_radius_all(3)
	surface.corner_detail = 8
	surface.anti_aliasing = true

func weapon_rect(i: int) -> Rect2:
	return Rect2(258+i*52,155,48,20)

func tab(i: int) -> Rect2:
	return Rect2(16+i*150,40,146,24)

func point(world: Vector2) -> Vector2:
	return (MAP_RECT.position + world/game.MAP*MAP_RECT.size).round()

func marker(kind: String, world: Vector2, title: String, slot := -1) -> Dictionary:
	return {"kind":kind,"at":point(world),"title":title,"slot":slot}

func select(i: int) -> void:
	index = i
	layout = game.map_layout(i)
	inspected = {}
	sites.clear()
	sites.append(marker("spawn",layout.spawn,"出发点"))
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
	equipment = game.basic.kind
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
		game.basic.kind = equipment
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

func can_party() -> bool:
	return departing and not OS.has_feature("huangyuan_3d") and not OS.has_feature("bili_toy")

func has_weapons() -> bool:
	return departing and not game.touch_controls

func hit(rect: Rect2, p: Vector2) -> bool:
	# Use the gaps between controls as extra touch area without moving mouse targets.
	return rect.grow_individual(2,3,2,3).has_point(p) if game.touch_controls else rect.has_point(p)

func click(p: Vector2, key: int) -> void:
	if key!=MOUSE_BUTTON_LEFT:
		return
	inspected = {}
	if has_weapons():
		for i in game.basic.NAMES.size():
			if hit(weapon_rect(i),p):
				equipment = i
				queue_redraw()
				return
	for i in game.Maps.DIFFICULTIES.size():
		if hit(difficulty_rect(i),p):
			difficulty = i
			return
	for i in game.Maps.NAMES.size():
		if hit(tab(i),p):
			if i!=index:
				select(i)
			return
	if hit(APPLY,p) or hit(CANCEL,p):
		close(hit(APPLY,p))
		return
	if can_party() and hit(PARTY,p):
		game.chosen_map = index
		game.chosen_difficulty = difficulty
		hide()
		game.coop.open()
		return
	var site := hover(p)
	if not site.is_empty() and site.slot>=0:
		var pick := target(site)
		objective = {} if pick==objective else pick
		queue_redraw()
	elif game.touch_controls:
		inspected = site

func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

# Antialias the edges in screen pixels, not in the 480 x 270 design grid.
func stroke(points: PackedVector2Array, ink: Color, width := 1.1, origin := Vector2.ZERO) -> void:
	draw_set_transform(origin,0,Vector2.ONE/pen.x.x)
	draw_polyline(pen*points,ink,width*pen.x.x,true)
	draw_set_transform(Vector2.ZERO)

func arc(p: Vector2, radius: float, start: float, end: float, ink: Color, width := 1.1) -> void:
	draw_set_transform(p,0,Vector2.ONE/pen.x.x)
	draw_arc(Vector2.ZERO,radius*pen.x.x,start,end,32,ink,width*pen.x.x,true)
	draw_set_transform(Vector2.ZERO)

func symbol(kind: String, p: Vector2) -> void:
	match kind:
		"spawn":
			var arrow := PackedVector2Array([Vector2(0,-4.5),Vector2(3.8,3.5),Vector2(0,2),Vector2(-3.8,3.5),Vector2(0,-4.5)])
			draw_set_transform(p)
			draw_colored_polygon(arrow.slice(0,4),WHITE)
			stroke(arrow,WHITE,0.65,p)
		"pool":
			var water := Color("#90dff1")
			arc(p+Vector2(0,1),3,-0.62,PI+0.62,water)
			stroke([Vector2(-2.45,-0.75),Vector2(0,-4.3),Vector2(2.45,-0.75)],water,1.1,p)
		"gate":
			arc(p+Vector2(0,-0.7),3.4,PI,TAU,MINT,1.2)
			for side in [-1,1]:
				stroke([Vector2(side*3.4,-0.7),Vector2(side*3.4,3.8),Vector2(side*1.8,3.8)],MINT,1.2,p)
			stroke([Vector2(0,1.8),Vector2(0,-1.4)],MINT,1.2,p)
		"archive":
			for side in [-1,1]:
				stroke([Vector2(0,-2),Vector2(side*3.8,-3.2),Vector2(side*3.8,2.4),Vector2(0,3.5),Vector2(0,-2)],game.SITE_STYLE.archive.color,1,p)
		"crystal":
			var gem: Color = game.SITE_STYLE.crystal.color
			stroke([Vector2(0,-4.3),Vector2(3.1,0),Vector2(0,4.3),Vector2(-3.1,0),Vector2(0,-4.3)],gem,1,p)
			stroke([Vector2(0,-3.6),Vector2(0,3.6)],gem,0.9,p)
		"relic":
			stroke([Vector2(-4,-0.4),Vector2(-4,-1.6),Vector2(-2.6,-3),Vector2(2.6,-3),Vector2(4,-1.6),Vector2(4,3),Vector2(-4,3),Vector2(-4,-0.4),Vector2(4,-0.4)],GOLD,1,p)
			stroke([Vector2.ZERO,Vector2(0,1.6)],GOLD,1.4,p)

func boss_name() -> String:
	return "遗迹领主" if index==0 else game.BiomeFoes.FORMS[game.BiomeFoes.species(index,0,true)].name

func fill(rect: Rect2, color: Color) -> void:
	surface.bg_color = color
	draw_style_box(surface,rect)

func over(rect: Rect2) -> bool:
	return not game.touch_controls and rect.has_point(get_global_mouse_position())

func choice(rect: Rect2, selected: bool) -> void:
	fill(rect,SELECTED if selected else (OVER if over(rect) else CHOICE))
	if selected:
		var p := rect.position+Vector2(9,rect.size.y/2)
		stroke([p+Vector2(-3,0),p+Vector2(-1,2.2),p+Vector2(3.6,-2.6)],MINT,1.5)

func right_label(value: String, x: float, y: float, size: int, ink: Color) -> void:
	var width := type.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	label(value,x-width,y,size,ink)

func draw_picker() -> void:
	label("出发准备" if departing else "战区勘察",16,25,15,WHITE)
	label("难度",99,23,9,SOFT)
	for i in game.Maps.DIFFICULTIES.size():
		var r := difficulty_rect(i)
		choice(r,i==difficulty)
		center(game.Maps.DIFFICULTIES[i].name,r.get_center().x+2,23,10,MINT if i==difficulty else WHITE)
	arc(Vector2(377,19),4.5,0,TAU,SOFT,1)
	stroke([Vector2(377,16),Vector2(377,19),Vector2(379,20)],SOFT,0.9)
	label("撤离时限",386,23,9,SOFT)
	right_label("%02d:%02d"%[int(game.ROUND/60),int(game.ROUND)%60],461,24,12,WHITE)
	for i in game.Maps.NAMES.size():
		var r := tab(i)
		choice(r,i==index)
		label(game.Maps.NAMES[i],r.position.x+17,56,10,MINT if i==index else WHITE)
		label(DOSSIERS[i][0],r.position.x+65,55,8,WHITE if i==index else SOFT)

func draw_routes() -> void:
	var biome: Dictionary = game.Maps.BIOMES[index]
	var ground: Color = biome.ground[0].lerp(BACKDROP,0.3)
	var road: Color = biome.road[2].lightened(0.25)
	fill(Rect2(16,73,228,144),ground)
	for path in layout.paths:
		var route := PackedVector2Array()
		for p in path:
			route.append(point(p))
		stroke(route,road,1.4)
	var pinned := {}
	var hovered: Dictionary = inspected if game.touch_controls else hover(get_global_mouse_position())
	if not objective.is_empty():
		for site in sites:
			if site.slot>=0 and target(site)==objective:
				pinned = site
				break
	if not pinned.is_empty():
		var start := point(layout.spawn)
		var dir := start.direction_to(pinned.at)
		var length := start.distance_to(pinned.at)
		for d in range(6,int(length)-8,6):
			stroke([start+dir*d,start+dir*minf(d+3,length-8)],MINT,1)
	for site in sites:
		var p: Vector2 = site.at
		draw_circle(p,5.6,ground,true,-1,true)
		symbol(site.kind,p)
		if is_same(site,pinned) or is_same(site,hovered):
			arc(p,7.2,0,TAU,MINT if is_same(site,pinned) else WHITE,1.25)
		if site.kind=="relic" and site.slot==layout.camps.size()-1:
			center("首领",p.x+15 if index==0 else p.x,p.y-10,8,EMBER)
	for entry in LEGEND:
		symbol(entry[0],Vector2(entry[2],225))
		label(entry[1],entry[2]+7,228,8,SOFT)
	draw_stop(hovered if not hovered.is_empty() else pinned,pinned)

func site_note(kind: String) -> String:
	match kind:
		"spawn": return "进入战区时在这里集结。"
		"gate": return "在阵圈内停留 %.1f 秒即可撤离。"%game.EXTRACT_TIME
		"pool": return "在泉水范围内，每秒额外恢复 %d 法力。"%int(game.spring_bonus())
		"archive": return "搜寻配方残页，还有机会找到功法。"
		"crystal": return "采集元素碎片，成功撤离后带回。"
		"relic": return "可找到一至五转刻印。"
	return ""

func draw_stop(detail: Dictionary, pinned: Dictionary) -> void:
	if detail.is_empty():
		label("首站未标记",16,245,10,WHITE)
		label("可选营地或撤离门",16,258,8,SOFT)
		return
	var marked := is_same(detail,pinned)
	var title: String = detail.title
	if detail.kind=="relic" and detail.slot==layout.camps.size()-1:
		title += " · 首领驻守"
	label(title,16,245,10,WHITE)
	if detail.slot>=0:
		right_label("已设为首站" if marked else "可设为首站",201,245,8,MINT if marked else SOFT)
	label(site_note(detail.kind),16,258,8,SOFT)

func draw_briefing() -> void:
	var rule: Dictionary = game.Maps.DIFFICULTIES[difficulty]
	label("敌方生命",258,83,9,SOFT)
	label("敌方伤害",258,100,9,SOFT)
	right_label("×%.2f"%rule.hp,342,83,10,WHITE)
	right_label("×%.2f"%rule.damage,342,100,10,WHITE)
	label("书架藏有功法",359,83,9,SOFT)
	label("首领多掉 1 件",359,100,9,SOFT)
	right_label("%d%%"%roundi(rule.scroll*100),461,83,10,GOLD)
	right_label("%d%%"%roundi(rule.bonus*100),461,100,10,GOLD)
	label("本地书系",258,117,9,SOFT)
	label("、".join(game.Cultivation.REGIONS[index]),305,117,9,WHITE)
	if departure_mana.is_empty():
		stroke([Vector2(258,129),Vector2(461,129)],Color(LINE,0.65),0.6)
	else:
		label(departure_mana,258,131,8,EMBER)
	var armed := has_weapons()
	if armed:
		label("武器",258,147,9,SOFT)
		label(game.basic.HINTS[equipment],286,147,9,WHITE)
		for i in game.basic.NAMES.size():
			var r := weapon_rect(i)
			choice(r,i==equipment)
			center(game.basic.NAMES[i],r.get_center().x+2,169,10,MINT if i==equipment else WHITE)
	var guards := "巡刃、裂岩匠" if index==0 else "%s、%s"%[game.BiomeFoes.FORMS[game.BiomeFoes.species(index,0,false)].name,game.BiomeFoes.FORMS[game.BiomeFoes.species(index,1,false)].name]
	var y := 195 if armed else 151
	label("首领",258,y,9,SOFT)
	label(boss_name(),286,y,11,EMBER)
	label(DOSSIERS[index][1],258,y+17,9,WHITE)
	if armed:
		label("守军",359,y,9,SOFT)
		label(guards,385,y,9,WHITE)
	else:
		label("营地守军",258,190,9,SOFT)
		label(guards,305,190,9,WHITE)
		label("撤离条件",258,211,9,SOFT)
		label("在阵圈内停留 %.1f 秒"%game.EXTRACT_TIME,305,211,9,WHITE)

func draw_actions() -> void:
	if can_party():
		fill(PARTY,OVER if over(PARTY) else CHOICE)
		center("联机组队",PARTY.get_center().x,247,9,WHITE)
	fill(CANCEL,OVER if over(CANCEL) else CHOICE)
	center("取消",CANCEL.get_center().x,247,10,WHITE)
	fill(APPLY,MINT.lightened(0.18) if over(APPLY) else MINT)
	center("单人出发" if departing else "选定战区",APPLY.get_center().x-6,247,10,BACKDROP)
	stroke([Vector2(436,243.5),Vector2(444,243.5)],BACKDROP,1.25)
	stroke([Vector2(440,239.5),Vector2(444,243.5),Vector2(440,247.5)],BACKDROP,1.25)

func _draw() -> void:
	if layout.is_empty():
		return
	pen = Transform2D.IDENTITY.scaled(Vector2.ONE*maxf(2.5,get_screen_transform().x.length()))
	box(0,0,480,270,BACKDROP)
	draw_picker()
	draw_routes()
	draw_briefing()
	draw_actions()
