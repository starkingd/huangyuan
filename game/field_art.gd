extends Node2D

const INK := Color("#131f23")
const SHADE := Color(0.036, 0.072, 0.076, 0.55)
const GOLD := Color("#f5cd84")
const TEAL := Color("#77e4c0")
const HERO := [
	"......tt........",
	".....ottoo......",
	"....oTTttToo....",
	"...oTTTTTTTTo...",
	"....oTooosSSo...",
	".....oTTSSoo....",
	"...ooRRrrRRo....",
	"..osSsRRRTooo...",
	"..ossTTTTTtTo...",
	"...oTTRTtToo....",
	"....oSsSso......",
	"...oTTRRTTo.....",
	"..oTToRTTTo.....",
	"...oTTo.oTTo....",
	"....oso..oTo....",
	"...ooo...oooo...",
]
const WARDEN := [
	"...o........o...",
	"...oo......oo...",
	"....oobbboo.....",
	"...obbBBBbbo....",
	"..obbbBBbbBbo...",
	"..obYbBBbYBbo...",
	"..obbbbbBBbbo...",
	"...obBbbbboo....",
	"..oObOoooObOo...",
	".oOOObRROOOOoo..",
	".oOOOBRrBOOOo...",
	"..oOOOBBOOOo....",
	"...oOOoOOo......",
	"...ooo.ooo......",
]
const LURE_SHADE := [
	"....ooo....","...odddo...","..odlDdDo..",".odDDddDlo.",
	".oDDooDDDo.","..ooLLoo...","...oDDo....","..odDdDo...",
	".oDddDdDo..","oDodDDdoDo.",".o.odDo..o.","...odDo....",
	"..odooDo...","..oo..o...."]

const MEDIC := [
	".....oooooo.....","....oBBBBBBo....","...oBBbBBbBBo...","..oooooooooooo..",
	"....obYYbbbo....","....obbbBbbo....",".....obbbbo.....","...ooBBBBBooo...",
	"..oOObBRRbBBOo..","..oOObBRrbbBOo..","...oObbRbbBOo...","...oObbbBbbOo...",
	"....ooooooo.....","....ooo..ooo...."]
const SCOUT := [
	"........oo......","......ooBBo.....",".....obBBBBo....","....obbBBBbbo...",
	"....oobYYbbo....",".....oobbbbo....","...oooRrRoo.....","..oobRrRbboo....",
	".oOobBbbbBOoo...","..oObbbbbboo....","...ooObbboo.....","....ooooo.......",
	"...ooo..ooo....."]
const LORD := [
	"...oo...oo...oo...","...oBo.oBBo.oBo...","...oBboBBBBobBo...","....obBBBBBBbo....",
	"...oObYYYYYYbOo...","....ObbBBbbOoo....","..oooRrRRRRrRooo..",".oBBboRrRRrRobBBo.",
	"oBBBbboRrRRobbBBBo","oObBbbbRRRRbbbBbOo",".oOObbBbbbbBbbOOo.",".oOObbBbbBbBbbOOo.",
	"..oObbOOooOObbOo..","...obBOOooOOBbo...","...ooOOo..oOOoo...","..oooooo..oooooo.."]
const BULWARK := [
	".....oooooo.....","....oBBBBBBo....","...obBBBBBBbo...","...oOOYYYOOOo...",
	"...obbbbbbbbo...","..ooObBBBBbOoo..",".oBBboRrrRobBBo.",".oBBBbRRRRbBBBo.",
	".oObBbbbbbbBbOo.",".oOobbBbbBbooOo.","..oobbbOObbboo..","...oObbOObbOo...",
	"...oOOo..oOOo...","..ooooo..ooooo.."]
const CASTER := [
	".....oo.........",".....oBo........","....obBBo.......","...obbBBBo......",
	".oooooBBBoooo...","....oYYbbbbbo...","....obbBbbbo....",".....oRrRoo.....",
	"....obRrRbboo...","...obbbBbbbbo...","...obBbbBbbbo...","..obbbbBbbbbbo..",
	".oBBbbbbbbbBBbo.","..ooooo..ooooo.."]
const SOWER := [
	"..o......o...o..","..oo.o..oo..oo..","...oboooooboo...","....oBBbbBBo....",
	"....oBYYbbbo....",".....obbbbo.....","...ooRrrRRoo....","..obBBBbBBBbo...",
	".obBoBbbbBobBo..","..obBbbbBbbBo...","...obbObbObbo...","..obboObbOobbo..",
	".obbo.oooo.obbo.",".....oo..oo....."]
const LANCER := [
	".....oooo.......","....oRrRooo.....",".....oBBBBboo...","....obbbBBBBoo..",
	"...oOOOYYYYoo...","....obbbbbbo....","....oBBBBBoo....","..oooBRrrRBOoo..",
	".oOBBBRrRbbbBBo.","..oOobBRbbBBOo..",".....obBBboo....",".....oOObBOo....",
	"....oOOooOBOo...","...oooo..ooooo.."]
const SIPHONER := [
	"....o.....o.....","...oBo...oBo....","...obBoooBbo....","....obBBBbo.....",
	"...obOOYOOBo....","....oBBbBBo.....",".....obBbo......","...ooBBYBBo.....",
	"..obBOBYBBOo....",".obbooBYBbboo...","...oobBBBbo.....","....obOOOBbo....",
	"...obbo.obBbo...","...obo...obo...."]
const RIFTER := [
	".......ooo......","......obBBo.....","....oooBBBBo....","...oBBbOYYBOo...",
	"....oBboOBbo....",".....obBBbo.....","...ooBBooBBo....","..oBBOBYbOBBo...",
	".obBOobBBooBBo..","..oo.obBbo.obBo.","....obBOObo.oo..","...obBOoOBOo....",
	"..obBo...oBBo...","..ooo.....ooo..."]
const PRISM := [
	".......oo.......",".....ooYYoo.....","....oBYrrYBo....","...oBYRrrRYBo...",
	"..oBYRrrrrRYBo..","...oBYRrrRYBo...","....oBYrrYBo....","...ooobYYbooo...",
	"..oBBOOYYOOBBo..",".oBBooBbbBooBBo.","..oo.oBYYBo.oo..","....oBBoOBBo....",
	"...oBBo..oBBo...","..oooo....oooo.."]
const WEAVER := [
	"..oooo....oooo..","..oYYooooooYYo..","..oBbBBBBBBbBo..","..ooOBBbbBBOoo..",
	"...obbOYYObbo...","....oBBBBBBo....","..oooRrrrrRooo..",".oYBoBYYYYBoBYo.",
	".oBBoBBBBBBoBBo.",".oYBoBYYBYYoBYo.","..ooOBBBBBBOoo..","...oOBBooBBOo...",
	"...obbo..obbo...","..ooooo..ooooo.."]
const GLEANER := [
	".....ooooo......","....obYYYBoo....","...oBbbbBBYBo...","..obBBBOYYOOBo..",
	".oBBBBbbbbbooo..","..oooBYBOBo.....","..oRRRBBbBBo....",".oRrrRBbbYYBoo..",
	".oRrrRoBBbbBYBo.",".oRrRRoBbbBbooo.","..oooobBYYBBo...","....oBBbobbBo...",
	"...oBBbo..obBo..","..ooooo...oooo.."]
const DISC_GUARD := [
	".....ooooooo....","...ooBBYYBBBo...","..oBbBYBBBBBBo..","...obbOYYOObo...",
	"....oBBbbBBo....","...ooRRRRROoo...","..oBBBYYBBRrBo..",".obBOBBbbBBRbBo.",
	".oBo.BOYYBBOoBo.","..oo.oBBBbBoooo.","....obOOBboo....","...oBBboobBBo...",
	"...obbo...oBbo..","..ooooo...oooo.."]
const BREAKER_BODY := [
	".....oooooo.....","...ooBbYYbBoo...","..oBBBBYYBBBBo..",".ooYYYYYYYYYYoo.",
	"...obOOYYOObo...","...oobbbbbbOo...","..oRRBBBBBBRRo..",".oBrrRBBBBRrrBo.",
	".obbbRYBBYRbbbo.",".oBBoRbbbbRoBBo.","..ooobBOOBbooo..","...oBBOooOBBo...",
	"...obbo..obbo...","..ooooo..ooooo.."]
const FOE_BODIES := [WARDEN,SCOUT,CASTER,MEDIC,BULWARK,LANCER,SIPHONER,SOWER,RIFTER,PRISM,WEAVER,GLEANER,DISC_GUARD,BREAKER_BODY]
const FOE_COLORS := [Color("#a76a75"),Color("#8a7ab8"),Color("#d38954"),Color("#6eab89"),Color("#758892"),Color("#b9974b"),Color("#527fad"),Color("#b39369"),Color("#a38bd3"),Color("#d9ac66"),Color("#4fa898"),Color("#bb875c"),Color("#849ca3"),Color("#ac835d")]

var game
var shard_colors := {}
var stage
var floor_material:ShaderMaterial
var floor_rect:ColorRect

func refresh_stage()->void:
	if DisplayServer.get_name()=="headless" or OS.has_feature("web"):return
	if stage==null:
		# The lightweight Toy export omits the desktop 3D renderer and textures.
		stage=load("res://art/battle_stage.gd").new()
		add_child(stage)
		stage.setup(self)
		floor_rect=ColorRect.new()
		floor_rect.show_behind_parent=true
		floor_rect.mouse_filter=Control.MOUSE_FILTER_IGNORE
		floor_material=ShaderMaterial.new()
		floor_material.shader=load("res://art/valley.gdshader")
		floor_material.set_shader_parameter("stone",load("res://art/gravel.png"))
		floor_rect.material=floor_material
		add_child(floor_rect)
	var area:=PhoneFrame.bounds
	floor_rect.position=area.position
	floor_rect.size=area.size
	floor_material.set_shader_parameter("terrain",game.terrain)
	floor_material.set_shader_parameter("origin",game.camera.round()+area.position)
	floor_material.set_shader_parameter("extent",area.size)
	floor_material.set_shader_parameter("region",game.active_map)
	floor_material.set_shader_parameter("clock",game.clock)
	stage.refresh()

func _ready() -> void:
	for spec in preload("res://seal_catalog.gd").ITEMS:
		if not shard_colors.has(spec.tag):
			shard_colors[spec.tag] = spec.color

func at(p: Vector2) -> Vector2:
	return game.screen_point(p)

func px(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(Vector2(floorf(x), floorf(y)), Vector2(w, h)), color)

func oval(pos: Vector2, rx: float, ry: float, color: Color) -> void:
	for y in range(-ceili(ry), ceili(ry) + 1, 2):
		var k := float(y) / ry
		if absf(k) < 1:
			var span := maxf(1, floorf(rx * sqrt(1.0 - k * k)))
			px(pos.x - span, pos.y + y, 2 * span, 2, color)

func sprite(rows: Array, palette: Dictionary, foot: Vector2, face := 1, scale_px := 1) -> void:
	var left := foot.x - floorf(rows[0].length() * scale_px / 2.0)
	var top := foot.y - rows.size() * scale_px
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var key := row[x]
			if key != ".":
				var column := x if face == 1 else row.length() - x - 1
				px(left + column * scale_px, top + y * scale_px, scale_px, scale_px, palette[key])

func _draw() -> void:
	if game == null or game.terrain == null:
		return
	var origin: Vector2 = game.project(Vector2.ZERO)
	var axis_x: Vector2 = game.project(Vector2.RIGHT) - origin
	var axis_y: Vector2 = (game.project(Vector2.DOWN) - origin) / game.FLAT.y
	draw_set_transform_matrix(Transform2D(axis_x, axis_y, origin - game.camera.round()))
	if stage==null:draw_texture(game.terrain, Vector2.ZERO)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if game.sap.stock>0 and game.sap.guide!=Vector2.INF:
		var guide:Vector2=game.sap.guide
		var radius:float=game.Catalog.Program.Sap.FORMS[9][1]
		for j in 8:
			var branch:=PackedVector2Array()
			for k in 5:branch.append(at(guide+radius*Vector2.from_angle(TAU*(j+k/10.0)/8)))
			draw_polyline(branch,Color("#89d4a9bb"),1)
	for pool in game.POOLS:
		draw_pool(at(pool), false)
		if game.player.distance_to(pool) < game.SPRING_RADIUS + 50 and game.hud != null:
			var caption := "回能泉 · 法力 +%d/秒" % int(game.spring_bonus())
			var anchor := at(pool) + Vector2(-48,32)
			draw_string_outline(game.hud.type,anchor,caption,HORIZONTAL_ALIGNMENT_CENTER,96,9,3,INK)
			draw_string(game.hud.type,anchor,caption,HORIZONTAL_ALIGNMENT_CENTER,96,9,TEAL)
	for mark in game.wind_prints:
		var life: float = clampf(1-(game.gait_clock-mark.born)/game.WIND_PRINT_TIME,0,1)
		var heel: Vector2 = mark.p+mark.dir.orthogonal()*mark.foot*3
		var toe: Vector2 = heel+mark.dir*4
		var sole := PackedVector2Array([at(heel-mark.dir*2+mark.dir.orthogonal()*mark.foot*2).round(),at(heel).round(),at(toe).round()])
		draw_polyline(sole,Color(INK,life*0.85),4)
		draw_polyline(sole,Color(Color("#c7f1a0"),sqrt(life)),2)
		var slip: Vector2 = heel-mark.dir*(4+(1-life)*5)
		draw_line(at(slip).round(),at(slip-mark.dir*3).round(),Color(Color("#e0f2b8"),life),1)
	var layers: Array[Dictionary] = []
	var now:=Time.get_ticks_msec()
	for w in game.coop.warnings.values():
		if now>w.end+150:continue
		aim_ring(w.p,w.r,Color("#ed966f"),w.inner==0)
		if w.inner>0:aim_ring(w.p,w.inner,TEAL)
		ground_timer(w.p,w.r,1.0-(w.end-now)/w.ms,Color("#ffcd77"))
		draw_draft(w)
	for flash in game.coop.flashes:
		if flash.end<=now:continue
		draw_line(at(flash.a),at(flash.b),Color(flash.color,(flash.end-now)/250.0),1)
	var confluences:Dictionary={}
	for v in game.coop.room_curtains:
		if v.end>now:draw_sight_cloth(v.edges,v.rank)
	for well in game.coop.room_springs:draw_reservoir(well)
	for river in game.coop.room_channels:draw_channel(river)
	for flood in game.floods:
		draw_draft(flood)
		if flood.has("spring_rank"):
			draw_reservoir(flood)
			continue
		if flood.has("curtain"):
			draw_sight_cloth(game.Catalog.Program.Curtain.span(game,flood),flood.curtain)
			continue
		if flood.get("rank",0)==8:confluences[flood.shore]=true
		elif flood.has("confluence"):confluences[flood.confluence]=true
		if not PhoneFrame.bounds.grow(maxf(flood.r+16,100 if flood.has("wicks") else 0)).has_point(at(flood.p)):
			continue
		if flood.has("lanes"):
			draw_wave(flood)
		elif flood.has("color"):
			draw_zone(flood)
			if flood.get("deployable","") in ["lure","beacon"]:
				var foot := at(flood.p)
				layers.append({"y":foot.y,"kind":flood.deployable,"p":foot,"item":flood})
		else:
			draw_pool(at(flood.p), true, flood.r)
	for foot:Vector2 in confluences:
		aim_ring(foot,8+fmod(game.clock*11,7),Color("#8be4d7",.72))
		aim_ring(foot,6,Color("#cff9ef"))
	for i in game.GATES.size():
		draw_gate(at(game.GATES[i]),i)
	for foe in game.enemies:
		draw_draft(foe)
		if foe.has("lob"):draw_draft(foe.lob)
		if foe.has("pattern"):
			var cast: Dictionary = foe.pattern
			draw_draft(cast)
			var tone: Color = game.BiomeFoes.FORMS[foe.species].color
			for area in cast.stages[cast.stage]:
				aim_ring(area.p,area.outer,tone,area.inner==0)
				if area.inner>0:
					aim_ring(area.p,area.inner,tone)
				aim_ring(area.p,lerpf(area.outer,maxf(1,area.inner),1.0-cast.left/cast.span),Color(tone,0.6))
		if foe.has("lob"):
			draw_ember_warning(foe.lob.target,game.EMBER_RADIUS,(foe.lob.left+game.EMBER_AIR)/(game.EMBER_WIND+game.EMBER_AIR))
		if foe.get("boss",false) and (foe.charge>0 or foe.get("recovery",0.0)>0):
			draw_lord_strike(foe)
		if foe.has("swing") and PhoneFrame.bounds.grow(48).has_point(at(foe.p)):
			draw_swing(foe)
		if foe.has("sow"):
			draw_briars(foe.sow.target,game.BRIAR_RADIUS,clampf(1.0-foe.sow.left/game.BRIAR_WIND,0,1),false)
		if foe.has("rift"):
			draw_rift(foe)
		if foe.has("prism"):
			draw_prism(foe.prism)
		if foe.has("throw_disc"):
			draw_disc_lane(foe.throw_disc.origin,foe.throw_disc.dir,game.DISC.reach,1.0-foe.throw_disc.left/game.DISC.wind)
	for disc in game.discs:
		draw_disc_lane(disc.p,disc.dir,disc.left,0.45 if disc.back else 0.18,disc.back)
	draw_waystone(at(game.SPAWN + Vector2(-30, -19)))
	var chain_order: Array = []
	var overlay_aim := {}
	for other in game.coop.ally_passages:draw_passage(other)
	if not game.voyage.is_empty():
		draw_passage(game.voyage)
	elif game.state == "play" and not game.inventory_open and game.pickup_drag.is_empty() and game.extraction<=0:
		draw_aim(chain_order,overlay_aim)
	if game.tree_chant(game.armed_item):
		var r:float=game.forest.radius(game.focus_amount())
		aim_ring(game.player,r,Color("#c3f28c",.9))
		for t in game.forest.eligible(game,r):
			if not PhoneFrame.bounds.grow(45).has_point(at(t.p)):continue
			aim_ring(t.p,13,Color("#e6f5a2",.87))
			var edge:=at(t.p)
			for j in 3:
				var life:=fposmod(game.clock*.93+j/3.0+float(t.prop_id)*.187,1)
				var leaf:=edge+Vector2(sin(life*TAU+j*2)*13,-4-30*life)
				px(leaf.x,leaf.y,3,1,Color("#e5f4a3",sin(life*PI)))
	for t in game.forest.planted:
		if PhoneFrame.bounds.grow(100).has_point(at(t.p)):
			aim_ring(t.p,game.forest.forms[t.plant_rank][3],Color("#9bdb83",.42))
	for w in game.forest.walkers:
		var pos:=at(w.p)
		if PhoneFrame.bounds.grow(70).has_point(pos):layers.append({"y":pos.y,"p":pos,"kind":"walking_tree","item":w})
	for prop in game.props:
		var p := at(prop.p)
		if PhoneFrame.extend(Rect2(-65,-20,610,375)).has_point(p):
			if prop.kind > 1:
				if stage==null:draw_prop(p, prop)
			else:
				layers.append({"y": p.y, "p": p, "kind": "prop", "item": prop})
	for chest in game.chests:
		var p := at(chest.p)
		layers.append({"y": p.y, "p": p, "kind": "chest", "item": chest})
	for drop in game.drops:
		var p := at(drop.p)
		layers.append({"y": p.y+0.1, "p": p, "kind": "drop", "item": drop})
	for mote in game.motes:
		var p := at(mote.p)
		if PhoneFrame.bounds.grow(12).has_point(p):
			layers.append({"y":p.y,"p":p,"kind":"mote","item":mote})
	for wall in game.walls:
		var p := at(wall.box.get_center())
		layers.append({"y": p.y, "p": p, "kind": "wall", "item": wall})
	for enemy in game.enemies:
		var p := at(enemy.p)
		if PhoneFrame.bounds.grow(25).has_point(p):
			layers.append({"y": p.y, "p": p, "kind": "enemy", "item": enemy})
		if enemy.has("rift") and enemy.rift.arrived and enemy.rift.left>0:
			var from := at(enemy.rift.origin)
			layers.append({"y":from.y,"p":from,"kind":"rift_echo","item":enemy})
	for fallen in game.defeats:
		var p := at(fallen.p)
		if PhoneFrame.bounds.grow(60).has_point(p):
			layers.append({"y":p.y-1,"p":p,"kind":"defeat","item":fallen})
	var hero := at(game.player)
	for member in game.coop.teammates:
		var foot := at(game.coop.teammates[member])
		layers.append({"y":foot.y,"p":foot,"kind":"ally","item":{"name":member}})
	if game.gesture > 0 and game.gesture_kind == "fold":
		var gate := at(game.gesture_origin)
		layers.append({"y":gate.y,"p":gate,"kind":"fold","item":{}})
	for anchor in game.anchors.values():
		var shade := at(anchor.p)
		layers.append({"y": shade.y, "p": shade, "kind": "shadow", "item": anchor})
	layers.append({"y": hero.y+flight_height(game.wing_pose_time())*2.25, "p": hero, "kind": "hero", "item": {}})
	layers.sort_custom(func(a, b): return a.y < b.y)
	var medicine: Dictionary = game.pending_mends()
	if stage!=null:
		for entry in layers:
			if entry.kind in ["prop","walking_tree","hero","enemy","chest","wall"]:
				var span:=21. if entry.kind=="prop" else (18. if entry.item.get("boss",false) else 11.)
				for i in 4:
					draw_set_transform(entry.p+Vector2(-2-i*1.6,1),-.18,Vector2(1,.48))
					draw_circle(Vector2.ZERO,span*(.78+i*.24),Color("#0c162737"),true,-1,true)
				draw_set_transform(Vector2.ZERO)
		draw_texture_rect(stage.get_texture(),PhoneFrame.bounds,false)
	for entry in layers:
		if stage!=null and entry.kind in ["walking_tree","chest","drop","mote","defeat","ally"]:continue
		match entry.kind:
			"walking_tree":draw_walking_tree(entry.p,entry.item)
			"prop":
				if stage==null:draw_prop(entry.p,entry.item)
				if entry.item.has("plant_rank"):
					var k:Vector2=entry.p-Vector2(0,29)
					draw_polyline(PackedVector2Array([k+Vector2(-4,-2),k,k+Vector2(4,-5)]),Color("#dbf9a9"),2)
				if entry.item.has("hp") and (entry.item.hp<entry.item.max_hp or is_same(game.interact.get("target"),entry.item)):
					var top:Vector2=entry.p-Vector2(10,45+entry.item.v*5 if entry.item.kind==0 else 24+entry.item.v*2)
					draw_rect(Rect2(top,Vector2(20,3)),INK)
					draw_rect(Rect2(top+Vector2.ONE,Vector2(ceilf(18*entry.item.hp/entry.item.max_hp),1)),GOLD)
			"chest": draw_chest(entry.p, entry.item)
			"drop": draw_drop(entry.p, entry.item.item)
			"mote": draw_mote(entry.p,entry.item)
			"defeat": draw_defeat(entry.p,entry.item)
			"wall": draw_wall(entry.p, entry.item)
			"enemy": draw_enemy(entry.p, entry.item, medicine)
			"rift_echo":
				var enemy: Dictionary = entry.item
				var fade := clampf(enemy.rift.left/game.RIFT_STRIKE,0,1)
				var pal := foe_palette(Color("#9585c5"),Color("#d6cdff"))
				for key in pal:
					pal[key] = Color(pal[key],0.48*fade)
				sprite(RIFTER,pal,entry.p-Vector2(0,roundf(6*(1-fade))),enemy.rift.face,2)
			"hero":
				if game.guise.is_empty():draw_hero(entry.p)
				else:draw_guise(entry.p,game.guise,game.facing,game.walking)
			"ally":
				var pose_data:Array=game.coop.ally_pose.get(entry.item.name,[1,false])
				var direction:int=int(pose_data[0])
				var moving:bool=pose_data[1]
				var lift:float=pose_data[2] if pose_data.size()>2 else 0.0
				if lift>0:
					oval(entry.p,9,3,SHADE)
					entry.p-=Vector2(0,lift)
					if pose_data.size()>3 and pose_data[3]:draw_wind_wings(entry.p,direction,game.clock,lift)
				if game.coop.ally_forms.has(entry.item.name):draw_guise(entry.p,game.coop.ally_forms[entry.item.name],direction,moving)
				else:
					draw_mantle(entry.p,direction,game.clock,moving)
					sprite(strider_pose(moving,game.clock*10,lift,false),{"o":INK,"T":Color("#264e72"),"t":Color("#7cd8f4"),"S":Color("#fff2b0"),"s":Color("#b28858"),"R":Color("#397c9f"),"r":Color("#83e6de")},entry.p,direction,2)
				var text_pos:Vector2=entry.p+Vector2(-48,-34)
				draw_string_outline(game.hud.type,text_pos,entry.item.name,HORIZONTAL_ALIGNMENT_CENTER,96,8,2,INK)
				draw_string(game.hud.type,text_pos,entry.item.name,HORIZONTAL_ALIGNMENT_CENTER,96,8,Color("#9de0ff"))
			"beacon": draw_candelabrum(entry.p,entry.item)
			"lure":
				var field: Dictionary = entry.item
				var fade := clampf(field.ttl/0.38,0,1)
				var body: Vector2 = entry.p-Vector2(0,4+roundf(2*sin(game.clock*5)))
				sprite(LURE_SHADE,{"o":Color(INK,0.82*fade),"D":Color("#675380",fade*0.9),"d":Color("#514069",fade*0.92),"l":Color("#ad8ccb",fade),"L":Color("#f2d8ff",fade)},body,1,2)
			"fold": draw_fold(entry.p,true)
			"shadow":
				if entry.item.get("fold","") in ["book_fold","mirror_fold","home_fold","stride_fold"]:
					var tint:=Color("#c2b5fa")
					var foot:Vector2=entry.p
					if entry.item.fold=="mirror_fold":
						draw_polyline(PackedVector2Array([foot+Vector2(0,-24),foot+Vector2(7,-12),foot,foot+Vector2(-7,-12),foot+Vector2(0,-24)]),tint,2)
					elif entry.item.fold!="stride_fold":
						draw_polyline(PackedVector2Array([foot+Vector2(-7,0),foot+Vector2(-7,-17),foot+Vector2(0,-23),foot+Vector2(7,-17),foot+Vector2(7,0)]),tint,2)
					continue
				var tint := Color("#b0a2f5",0.4) if game.blink_clear(entry.item.p) else Color("#f48d7b",0.42)
				sprite(HERO, {"o": tint.darkened(0.42), "T": tint, "t": tint.lightened(0.2), "S": tint, "s": tint, "R": tint, "r": tint}, entry.p, entry.item.face, 2)
	game.swords.draw(self)
	game.forest.draw_order(self)
	game.basic.draw(self)
	if game.void_ball.rank>0:
		if stage==null:game.void_ball.paint(self,game.void_ball.pos,game.void_ball.reach(),game.clock)
		else:aim_ring(game.void_ball.pos,game.void_ball.reach(),Color("#a3aaff99"))
	for v in game.void_ball.allies.values():
		if game.clock<v.until:game.void_ball.paint(self,v.p,v.r,game.clock)
	for who in game.vigils:
		var v:Dictionary=game.vigils[who]
		var left:float=v.until-game.clock
		if left<=0:continue
		var me:String=game.coop.account if game.coop.active else ""
		if who!=me and not game.coop.teammates.has(who):continue
		var foot:Vector2=game.player if who==me else game.coop.teammates[who]
		draw_vigil(foot,v,left)
	if game.chest_notice_left>0:
		draw_chest_prize()
	for caster in game.enemies:
		if caster.has("breach") and caster.hp>0:
			var stone := at(caster.breach.tile.box.get_center())
			var wind := clampf(1-caster.breach.left/game.BREACH.wind,0,1)
			var ink := Color("#ffd38a").lerp(Color("#ff9468"),wind)
			draw_rect(Rect2(stone-Vector2(6,14),Vector2(12,18)),ink,false)
			var crack := PackedVector2Array([stone+Vector2(-2,-13),stone+Vector2(2,-10),stone+Vector2(-1,-7)])
			if wind>0.5:
				crack.append(stone+Vector2(2,-3))
			draw_polyline(crack,ink,2)
		if caster.has("weave") and caster.hp>0 and caster.weave.ally.hp>0:
			draw_weave(caster)
	for field in game.floods:
		if stage==null and field.get("hostile",false) and not field.get("blast",false):
			draw_ember_flight(field)
	for shot in game.shots:
		if stage!=null:break
		var p := at(shot.p) - Vector2(0, 8)
		var color: Color = shot.color
		var dir: Vector2 = (game.project(shot.p+shot.dir)-game.project(shot.p)).normalized()
		var side := dir.orthogonal()
		if shot.get("blade",false):
			var tip := (p+dir*6).round()
			var tail := (p-dir*9).round()
			draw_colored_polygon(PackedVector2Array([tip,(p+side*3).round(),tail,(p-side*2).round()]),color.darkened(0.25))
			draw_line(tail,tip,color.lightened(0.65),1)
		else:
			var heat:float=shot.get("heat",0.0)
			if heat>0.25:
				var tail:Vector2=(p-dir*(7+16*heat)).round()
				draw_line(tail,p+dir*4,color.lightened(0.12),2+heat*2)
				draw_line(tail.lerp(p,0.35),p+dir*5,Color("#fff8d6"),1+heat)
			oval(p, 6, 4, Color(color, 0.22))
			for n in [-1,1]:
				var end: Vector2 = (p-dir*(8+2*n)+side*n*2).round()
				draw_line(p,end,color.darkened(0.22),2)
			px(p.x-2,p.y-2,5,4,color)
			px(p.x-1,p.y-1,3,2,Color("#fff0ac"))
	for disc in game.discs:
		var p := at(disc.p)
		var dir := (at(disc.p+disc.dir*8)-p).normalized()
		var center := p-Vector2(0,8)
		var ink := Color("#ffb772") if not disc.back else Color("#ff807b")
		oval(p,5,2,SHADE)
		for side in [-1,1]:
			var tail: Vector2 = center+dir.orthogonal()*side*3
			draw_line(tail.round(),(tail-dir*13).round(),Color(ink,0.63),1)
		if stage==null:draw_disc(center,game.clock*18,ink)
	for arc in game.arcs:
		if arc.has("feather"):
			draw_wind_ribbon(arc.points,arc.ttl/.48)
			var t:float=1-arc.ttl/.48
			for j in 3:
				var sweep:=PackedVector2Array()
				for k in 9:
					var u:=k/8.0
					var point:Vector2=arc.foot+Vector2.from_angle(j*TAU/3+u+t*3)*(5+13*t+3*u)
					sweep.append(at(point)-Vector2(0,4+t*13+u*5))
				draw_polyline(sweep,Color("#c6f4db",1-t),2)
			continue
		if arc.has("wick"):
			draw_wick(arc.points[0],arc.points[1],arc.ttl,arc.wick)
			continue
		if arc.has("turn_light"):
			var t:=clampf(1-arc.ttl/.65,0,1)
			var p:=at(arc.points[0])-Vector2(0,13)
			var fade:=minf(1,(1-t)*2.5)
			var tint:=Color("#ffe7a4",fade)
			for i in 8:
				var dir:=Vector2.from_angle(float(i)*PI/4)
				var head:=p+dir*(9+21*sqrt(t))
				var tail:=p+dir*(4+23*t)
				draw_line(tail,head,Color("#ad804e",fade),3)
				draw_line(tail,head,tint,1)
				if i%2==0:draw_circle(head,1.5,Color("#fff9d6",fade))
			for side in [-1,1]:
				var base:=p+Vector2(side*(4+12*t),-2-16*t)
				draw_polyline(PackedVector2Array([base+Vector2(-side*7,9),base,base+Vector2(side*5,-13)]),tint,2)
			continue
		if arc.has("unforge"):
			var t:=clampf(1-arc.ttl/.50,0,1)
			for foot:Vector2 in arc.points:
				var p:=at(foot)
				if not PhoneFrame.bounds.grow(36).has_point(p):continue
				for side in [-1,1]:
					var hinge:=p+Vector2(side*(3+5*t),-1-7*sin(PI*t))
					var top:=hinge+Vector2(side*8*t,-12*(1-t))
					draw_line(hinge,top,Color("#8c754c",1-t),3)
					draw_line(hinge+Vector2.UP,top+Vector2.UP,Color("#ffdc8d",1-t),1)
				draw_line(p+Vector2(0,-3),p+Vector2(5*t,-6-24*sin(PI*t)),Color("#fff9d8",1-t),1)
			continue
		if arc.has("spring"):
			var t:=clampf(1-arc.ttl/.4,0,1)
			var a:=at(arc.points[0])
			var b:=at(arc.points[1])-Vector2(0,10)
			var path:=PackedVector2Array()
			var channel:=PackedVector2Array()
			for i in 9:
				var v:=i/8.0
				channel.append((a.lerp(b,v)-Vector2(0,9*sin(PI*v))).round())
				var u:=clampf(t*1.5-(8-i)*.055,0,1)
				path.append((a.lerp(b,u)-Vector2(0,9*sin(PI*u))).round())
			draw_polyline(channel,Color("#91dadb",.48*(1-t)),1)
			draw_polyline(path,Color("#81c6de",1-t),2)
			draw_circle(path[-1],2,Color("#d2fff1",1-t))
			continue
		if arc.has("bolt"):
			draw_bolt(arc.points[0],arc.points[1],arc.ttl/.32)
			continue
		if arc.has("sap"):
			var t:=clampf(1-arc.ttl/game.Catalog.Program.Sap.BEAT,0,1)
			draw_sap(arc.points,t)
			continue
		if arc.has("seat"):
			var t:=clampf(1-arc.ttl/.48,0,1)
			var src:Vector2=arc.points[0]
			var dest:Vector2=arc.points[1]
			var ink:=Color("#a6f5ed",1-t)
			var echo:=Color("#dda9f2",1-t)
			seat_frame(src,14-9*t,echo)
			seat_frame(dest,6+10*t,ink)
			for j in 3:
				var foot:=at(dest)+Vector2((j-1)*5,0)
				draw_line(foot+Vector2(0,-4),foot+Vector2(0,-26-7*sin(PI*t+j)),Color(ink,.6*(1-t)),1)
			continue
		if arc.has("mountain"):
			var t:=clampf(1-arc.ttl/0.48,0,1)
			var p:Vector2=arc.points[0]
			mountain_ridge(p,p.direction_to(arc.points[1]),0.75,19+4*t,2+10*sin(PI*t),1-t)
			continue
		if arc.has("needle"):
			var t:=clampf(1-arc.ttl/0.55,0,1)
			var hit:bool=arc.needle>0
			var c:=at(arc.points[0])-Vector2(0,17 if hit else 0)
			var ink:=Color(Color("#a5ede4") if hit else Color("#ce958f"),minf(1,(1-t)*3))
			var offset:=0.0 if arc.needle==6 else 2+7*t
			for side in [-1,1]:
				var hub:=c+Vector2(side*offset,-side*offset/2)
				var start:=PI/2 if side<0 else -PI/2
				draw_arc(hub,10,start,start+PI,12,ink,1)
				for i in 3:
					var tick_dir:=Vector2.from_angle(start+(i+1)*PI/4)
					draw_line((hub+7*tick_dir).round(),(hub+10*tick_dir).round(),ink,1)
				var hand:=Vector2.from_angle(-PI/2+side*(PI*t if hit else 0.0))
				draw_line(hub.round(),(hub+6*hand).round(),ink,1)
			continue
		if arc.get("afterlight",false):
			var t:=clampf(1-arc.ttl/0.7,0,1)
			var center:=at(arc.points[0])+Vector2(0,-10-3*t)
			var ink:=Color(Color("#ffda85"),minf(1,(1-t)*3))
			var r:=8+12*t
			draw_arc(center,r,PI,TAU,20,ink,1)
			draw_line(center-Vector2(r+3,0),center+Vector2(r+3,0),ink)
			for j in 7:
				var dir:=Vector2.from_angle(PI+PI*(j+1)/8)
				draw_line((center+dir*(r+2)).round(),(center+dir*(r+5)).round(),ink)
			continue
		if arc.get("stoop",false):
			var t:=clampf(1-arc.ttl/0.45,0,1)
			for j in 6:
				var edge:=PackedVector2Array()
				for k in 6:
					var a:=j*TAU/6+k*0.12+t*0.7
					edge.append(at(arc.points[0]+Vector2.from_angle(a)*(5+31*sqrt(t))))
				draw_polyline(edge,Color("#c0edd5",1-t),2)
			continue
		if arc.get("wood_strike",false):
			var a:=at(arc.points[0])-Vector2(0,9)
			var b:=at(arc.points[1])-Vector2(0,7)
			draw_polyline(PackedVector2Array([a,a.lerp(b,.5)-Vector2(0,5),b]),Color("#deeaa6",minf(1,arc.ttl/.16)),2)
			continue
		if arc.get("wind_bend",false):
			var pts:PackedVector2Array=arc.points
			var life:=clampf(arc.ttl/.45,0,1)
			var middle:=at(pts[1])
			var peg:=at(pts[3])
			for offset in [-2.0,2.0]:
				var lane:=PackedVector2Array()
				for k in 12:
					var t:=k/11.0
					var curve:=at(pts[0]).lerp(middle,t).lerp(middle.lerp(at(pts[2]),t),t)
					lane.append(curve+middle.direction_to(peg)*offset)
				draw_polyline(lane,Color("#cbffe9",life),1)
			draw_line(peg,peg.lerp(middle,.45*life),Color("#f5dfa5",life),2)
			continue
		if arc.get("circuit",false):
			var poly:=PackedVector2Array()
			for corner in arc.points:poly.append(at(corner))
			var fade:=clampf(arc.ttl/0.6,0,1)
			var rank:int=arc.get("coil_rank",9)
			if rank!=6:draw_colored_polygon(poly,Color(arc.color,(0.40 if rank==7 else 0.24)*fade))
			if rank==9:
				# The sweep stays inside the two live poles. It never marks a second hit.
				for k in 3:
					var t:=1.0-fade+(k-1)*0.12
					if t<=0 or t>=1:continue
					var a:=poly[1].lerp(poly[0],t)
					var b:=poly[2].lerp(poly[0],t)
					var spine:=a.lerp(b,.48).lerp(poly[0],.10)
					var bolt:=PackedVector2Array([a,a.lerp(b,.32),spine,a.lerp(b,.62),b])
					draw_polyline(bolt,Color("#8982eb",fade*.78),3)
					draw_polyline(bolt,Color("#edf9ff",fade),1)
			for j in 3:
				var a:=poly[j]
				var b:=poly[(j+1)%3]
				var normal:=a.direction_to(b).orthogonal()
				var wire:=PackedVector2Array([a])
				for k in range(1,8):
					wire.append(a.lerp(b,k/8.0)+normal*sin(k*9+j*3+floorf(fade*14))*3*fade)
				wire.append(b)
				draw_polyline(wire,Color("#ba9a49",fade),7 if rank==6 else 3)
				draw_polyline(wire,Color("#fff7b6",fade*(.42 if rank==7 else 1.0)),1)
				var strike:=PackedVector2Array([a-Vector2(-6,44),a-Vector2(4,21),a-Vector2(-3,24),a])
				draw_polyline(strike,Color("#fff7b6",fade),2)
			continue
		if arc.has("grove"):
			draw_living_roots(arc.grove,clampf(1-arc.ttl/0.7,0,1))
			continue
		if arc.get("clockface",false):
			var center:=at(arc.points[0])-Vector2(0,12)
			var phase:=clampf(1-arc.ttl/0.8,0,1)
			var count:=maxi(1,arc.get("count",1))
			var radius:=15.0+5*count+5*sin(phase*PI)
			var ink:=Color(arc.color,1.0-phase*phase)
			draw_arc(center,radius,0,TAU,48,ink,1)
			for j in 12:
				var dir:=Vector2.from_angle(TAU*j/12)
				draw_line(center+dir*(radius-(5 if j%3==0 else 2)),center+dir*radius,ink)
			for j in count:
				var slot:int=arc.hands[j] if arc.has("hands") else j
				var stop:float=game.Catalog.Program.Hours.DIRS[slot].angle()
				var angle:=stop-TAU*pow(1-phase,2)
				var span:=radius-4-3*j
				draw_arc(center,span,angle-minf(1.5,4*(1-phase)),angle,16,Color(ink,ink.a*.55),2)
				draw_line(center,center+Vector2.from_angle(angle)*span,ink,1)
			draw_circle(center,2,ink)
			continue
		if arc.get("mana_packet",false):
			var t := clampf(1-arc.ttl/game.SIPHON_PACKET,0,1)
			var start := at(arc.points[0])-Vector2(0,15+flight_height(arc.fly))
			var end := at(arc.points[1])+Vector2(arc.face*11,-21)
			var bead := start.lerp(end,smoothstep(0,1,t)).round()
			var tail := start.lerp(end,smoothstep(0,1,maxf(0,t-0.18))).round()
			var r := 2 if arc.amount>=5 else 1
			draw_line(tail,bead,Color("#4196ba"),3)
			draw_circle(bead,r+1,INK)
			draw_circle(bead,r,Color("#b4f5ff"))
			continue
		if arc.get("blood",false):
			draw_blood_return(arc)
			continue
		if arc.get("sunbeam",false):
			draw_sunbeam(arc)
			continue
		if arc.has("span"):
			draw_lightning(arc)
			continue
		for i in range(arc.points.size() - 1):
			var start := at(arc.points[i]) - Vector2(0, 10)
			var end := at(arc.points[i + 1]) - Vector2(0, 10)
			var middle := start.lerp(end, 0.5).round() + Vector2(2, -5)
			draw_polyline(PackedVector2Array([start, middle, end]), arc.color, 2)
	for mark in game.shot_marks:
		draw_impact(mark)
	for bit in game.particles:
		var p := at(bit.p) - Vector2(0, 4 + sin(bit.age / bit.max * PI) * 9)
		var width := 2 if bit.age > 0.19 else 1
		px(p.x, p.y, width, width, Color(bit.color, minf(1.0, bit.age * 5)))
	if game.state == "play" and not game.inventory_open:
		draw_movement_marks()
		draw_pin_bearing()
		if game.pickup_drag.is_empty():
			draw_move_order()
		draw_combat_labels()
		if game.extraction>0:
			return
		if not overlay_aim.is_empty():
			if overlay_aim.op=="blink":
				draw_blink_exit(overlay_aim)
			elif overlay_aim.op=="seats":
				draw_seat_plan(overlay_aim.plan,overlay_aim.rank,overlay_aim.color)
			elif overlay_aim.op=="unforge":
				var forge:Dictionary=overlay_aim.plan
				for w in overlay_aim.own:
					if not forge.cells.has(w):aim_ring(w.box.get_center(),5,Color("#9cb2ae"))
				for w in forge.cells:
					var pos:=at(w.box.get_center())-Vector2(0,9)
					draw_line(pos+Vector2(-2,2),pos+Vector2(2,-7),INK,3)
					draw_line(pos+Vector2(-2,2),pos+Vector2(2,-7),Color.WHITE,1)
					draw_line(pos+Vector2(-3,-1),pos+Vector2(2,1),GOLD,2)
					aim_ring(w.box.get_center(),5,GOLD)
			elif overlay_aim.op=="hours":
				draw_hour_dial(overlay_aim.plan,overlay_aim.rank,overlay_aim.color)
			elif overlay_aim.op=="wall":
				draw_wall_marks(overlay_aim.plan)
			elif overlay_aim.op=="shutter":
				var plan:Dictionary=overlay_aim.plan
				var ink:=Color("#88e2ba") if plan.error=="" else Color("#f28478")
				for j in 2:aim_ring(plan.gap+plan.axis*game.WALL_CELL*j,5,ink)
				for plate in plan.pair:aim_ring(plate.box.get_center(),6,GOLD)
				if plan.error=="":aim_arrow(plan.src,plan.gap,ink,true)
				else:aim_cross(overlay_aim.target,ink)
			elif overlay_aim.op=="guard":
				var point: Vector2 = overlay_aim.point
				draw_rect(Rect2(point+Vector2(-12,4),Vector2(24,12)),INK)
				draw_string(game.hud.type,point+Vector2(-8,13),"盾挡",HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color("#a7e2f2"))
			else:
				draw_shift_paths(overlay_aim)
		draw_cursor()
		for i in chain_order.size():
			var pos := at(chain_order[i].p) - Vector2(4, 45 if chain_order[i].get("boss", false) else 36)
			var badge:String=chain_order[i].get("badge",str(i+1))
			var width:float=game.hud.type.get_string_size(badge,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x
			draw_rect(Rect2(pos - Vector2(1,8), Vector2(width+3,10)), INK)
			draw_string(game.hud.type,pos,badge,HORIZONTAL_ALIGNMENT_LEFT,-1,9,GOLD)

func conductor_hand(dir: Vector2, face: int, t: float) -> Vector2:
	return Vector2(3*face,-18)+dir*(13-6*t)+Vector2(0,-3*sin(t*PI))

func draw_living_roots(f:Dictionary,t:float) -> void:
	var fade:=1.0-smoothstep(0.64,1.0,t)
	var bark:=Color("#3b593b",fade)
	var sap:=Color("#dddf8e",fade)
	var curl:=sin(PI*(0.10+0.90*t))
	for i in range(2,f.edges.size(),2):
		var a:=at(f.edges[i])
		var b:=at(f.edges[i+1])
		var mid:=a.lerp(b,0.5)+a.direction_to(b).orthogonal()*3
		draw_polyline(PackedVector2Array([a,mid,b]),Color("#74904d",fade*.75),2)
		var bead:=a.lerp(b,t).round()
		draw_rect(Rect2(bead-Vector2.ONE,Vector2(3,2)),sap)
	for pos:Vector2 in f.disks:
		var twist:=fposmod(pos.x*.031+pos.y*.019,TAU)
		for j in 10:
			var dir:=Vector2.from_angle(twist+TAU*j/10)
			var foot:=at(pos+dir*f.r*lerpf(.52,1.0,t))
			var tip:=foot+Vector2(dir.x*5,-3-(10+j%3*3)*curl)
			var elbow:=foot.lerp(tip,.55)+Vector2(-dir.x*4,1)
			draw_line(foot-dir*4,foot+dir*3,Color("#423e2b",fade),2)
			draw_colored_polygon(PackedVector2Array([foot-Vector2(3,0),elbow-Vector2(2,0),tip,elbow+Vector2(2,0),foot+Vector2(3,0)]),bark)
			draw_polyline(PackedVector2Array([foot,elbow,tip]),Color("#a7c775",fade),1)
			draw_line(elbow,(elbow+Vector2(dir.x*6,-4)*curl).round(),sap,2)
	for i in range(0,f.lines.size(),2):
		var a:Vector2=f.lines[i]
		var b:Vector2=f.lines[i+1]
		var normal:=a.direction_to(b).orthogonal()
		draw_line(at(a),at(b),bark,3)
		var steps:=maxi(2,ceili(a.distance_to(b)/10))
		for k in steps+1:
			var side:=1 if k%2 else -1
			var foot:=at(a.lerp(b,float(k)/steps))
			var tip:=at(a.lerp(b,float(k)/steps)+normal*f.r*side)-Vector2(0,7*curl)
			draw_line(foot,tip,bark,3)
			draw_line(foot,tip,sap,1)

func draw_bolt(start:Vector2,end:Vector2,fade:float)->void:
	var a:=at(start)-Vector2(0,5)
	var b:=at(end)-Vector2(0,5)
	var normal:=(b-a).normalized().orthogonal()
	var dist:=a.distance_to(b)
	if dist<1:return
	var count:=clampi(ceili(dist/9),3,18)
	var path:=PackedVector2Array([a])
	for j in range(1,count):
		var u:=float(j)/count
		var tip:=(a.lerp(b,u)+normal*(1 if j%2 else -1)*minf(dist*.12,3.5)*sin(PI*u)).round()
		path.append(tip)
		if j%3==2:
			var fork:=tip+normal*(5 if j%2 else -5)-(b-a).normalized()*6
			draw_line(tip,fork.round(),Color("#a3a3ff",fade*.8))
	path.append(b)
	draw_polyline(path,Color("#8967cb",fade*.65),4)
	draw_polyline(path,Color("#c4daff",fade),2)
	draw_polyline(path,Color("#fff6bc",fade),1)
	for k in 4:
		var ray:=Vector2.from_angle(PI/4+k*PI/2)
		draw_line((b+ray*2).round(),(b+ray*(4+5*fade)).round(),Color("#fff6bc",fade),1)

func draw_reservoir(w:Dictionary)->void:
	var c:=at(w.p)
	if not PhoneFrame.bounds.grow(w.r+15).has_point(c):return
	var r:Dictionary=game.Catalog.Program.Spring.forms[str(w.spring_rank)]
	var level:=clampf(w.water/r.cap,0,1)
	var inner:float=r.get("inner",0)
	# A dry middle must remain visible for the shore-only spring.
	for i in 36:
		var a:=TAU*i/36
		var b:=TAU*(i+1)/36
		var d:=Vector2.from_angle(a)
		var e:=Vector2.from_angle(b)
		var edge1:=at(w.p+w.r*d)
		var edge2:=at(w.p+w.r*e)
		var tint:=Color("#52bbca",.1+.15*level)
		if inner>0:draw_colored_polygon(PackedVector2Array([edge1,edge2,at(w.p+inner*e),at(w.p+inner*d)]),tint)
		else:draw_colored_polygon(PackedVector2Array([edge1,edge2,c]),tint)
		if i%3!=2:draw_line(edge1,edge2,Color("#93dbdf",.5+.3*level),1)
	if inner>0:aim_ring(w.p,inner,Color("#99d7ddaa"))
	if w.spring_rank==9:
		# The dashed rim is the reach; the bright waterline inside is the stored volume.
		for j in 2:
			var shore:=PackedVector2Array()
			var reach:float=w.r*(.30+.57*sqrt(level))*(1-.19*j)
			for k in 41:
				var angle:=TAU*k/40
				var offset:=Vector2.from_angle(angle)*reach*(.93+.05*sin(3*angle)+.04*cos(5*angle))
				shore.append(at(w.p+offset))
			draw_colored_polygon(shore.slice(0,40),Color("#24759a",.22+.18*level))
			draw_polyline(shore,Color("#83dfdf",.32+level*.46),1)
		oval(c,7,3,Color("#344f57"))
		oval(c-Vector2(0,2),5,2,Color("#73adb3"))
		for side in [-1,1]:
			var jet:=PackedVector2Array()
			for k in 9:
				var u:=k/8.0
				jet.append((c+Vector2(side*(1+u*(3+7*level)),-2-(2+10*level)*sin(PI*u))).round())
			draw_polyline(jet,Color("#c6f3ee",.7+.3*level),1)
	for j in 3:
		var path:=PackedVector2Array()
		var radius:=lerpf(maxf(4,inner),w.r-3,fmod(game.clock*.32+float(j)/3,1))
		for k in 10:path.append(at(w.p+radius*Vector2.from_angle(j*TAU/3+k*.12+game.clock*.23)))
		draw_polyline(path,Color("#a4e8e1",.32+.5*level),1)
	var bank:=c+Vector2(-8,7 if w.spring_rank==9 else -3)
	draw_rect(Rect2(bank-Vector2.ONE,Vector2(18,5)),INK)
	draw_rect(Rect2(bank,Vector2(16,3)),Color("#365768"))
	if level>0:draw_rect(Rect2(bank,Vector2(maxf(1,roundf(16*level)),2)),Color("#aaefe9"))

func draw_draft(owner:Dictionary)->void:
	var t:Dictionary=owner.get("draft",{})
	if not t.is_empty() and t.serial==game.feather.serial and t.has("trail"):
		draw_wind_ribbon(t.trail,.65)

func draw_wind_ribbon(trail:PackedVector2Array,fade:float)->void:
	for i in range(0,trail.size()-1,2):
		var a:=at(trail[i])
		var b:=at(trail[i+1])
		if a.distance_squared_to(b)<1:continue
		draw_line(a,b,Color("#456f6c",fade),3)
		draw_line(a,b,Color("#c6f4db",fade),1)
		var dir:=a.direction_to(b)
		for j in range(5,floori(a.distance_to(b)),10):
			var spine:=a+dir*j
			draw_line(spine,spine-dir*3+dir.orthogonal()*3,Color("#a9e7cb",fade))

func draw_wick(start:Vector2,finish:Vector2,left:float,span:float)->void:
	if span<=0:return
	var a:=at(start)
	var b:=at(finish)
	var head:=a.lerp(b,clampf(1-left/span,0,1)).round()
	var dir:=a.direction_to(b)
	var tail:=head.move_toward(a,11)
	draw_dashed_line(head,b,Color("#f4a15a99"),1,3)
	draw_line(a,head,Color("#503e31aa"),2)
	draw_line(tail,head,Color("#ae4d35"),4)
	draw_line(tail,head,Color("#ffc86b"),2)
	fire_tongue(head,8+2*sin(left*26),3,-dir.x*4,1)
	for s in [-1,1]:
		var spark:Vector2=(head-dir*4+dir.orthogonal()*s*3).round()
		px(spark.x,spark.y-2,2,2,Color("#ffc86b"))

func fire_tongue(base:Vector2,h:float,w:float,lean:float,alpha:float)->void:
	if h<1 or alpha<=0:return
	var tip:=base+Vector2(lean,-h)
	var edge:=base+Vector2(w,-h*.42)
	draw_colored_polygon(PackedVector2Array([base-Vector2(w,0),base+Vector2(-w*.45,-h*.56),tip,edge,base+Vector2(w,0)]),Color("#fc7538",alpha))
	draw_colored_polygon(PackedVector2Array([base-Vector2(w*.62,0),base.lerp(tip,.7),base+Vector2(w*.6,0)]),Color("#ffe196",alpha))

func draw_lightning(arc: Dictionary) -> void:
	var age: float = arc.span-arc.ttl
	for i in range(arc.points.size()-1):
		var t: float = (age-i*game.ARC_HOP_DELAY)/game.ARC_AFTERGLOW
		if t<0 or t>=1:
			continue
		var a := at(arc.points[i])-Vector2(0,12)
		var b := at(arc.points[i+1])-Vector2(0,12)
		if i==0 and arc.hand and a.distance_to(b)>17:
			var dir := (b-a).normalized()
			a = at(arc.points[0])+conductor_hand(dir,1 if dir.x>=0 else -1,0)-Vector2(0,flight_height(arc.flight))
		var ray := b-a
		var side := ray.normalized().orthogonal()
		var bend := minf(6.0,ray.length()*0.12)*(1-t*0.55)
		var line := PackedVector2Array([a])
		for j in range(1,5):
			var v := float(j)/5.0
			var sign_x := 1 if (i+j)%2==0 else -1
			line.append((a+ray*v+side*bend*sign_x).round())
		line.append(b)
		var alpha := 1.0-smoothstep(0.25,1.0,t)
		var load_value:float=arc.loads[i] if arc.has("loads") else 24.0
		if load_value<=0:
			if ray.length_squared()>3:draw_polyline(line,Color(arc.color,alpha*0.55),1)
			continue
		var weight:=clampf(load_value/32.0,0.7,3.0)
		if ray.length_squared()>3:
			draw_polyline(line,Color(arc.color,alpha*0.72),2+weight)
			draw_polyline(line,Color(Color("#fffbd6"),alpha),1)
		var tint := Color(arc.color,alpha)
		for j in 4:
			var spur := Vector2.from_angle(PI*0.25+j*PI/2)
			draw_line((b+spur*(2+4*t)).round(),(b+spur*(4+2*weight+5*t)).round(),tint,1)

func draw_impact(mark: Dictionary) -> void:
	var p := at(mark.p)-Vector2(0,8)
	var dir: Vector2 = (game.project(mark.p+mark.dir)-game.project(mark.p)).normalized()
	var t := clampf(mark.age/0.20,0,1)
	var ink := Color(mark.color,1-t*t)
	if mark.get("guarded",false):
		var side := dir.orthogonal()
		for signum in [-1,1]:
			var ray: Vector2 = (side*signum-dir*0.45).normalized()
			draw_line((p+ray*(2+7*t)).round(),(p+ray*(7+11*t)).round(),ink,2)
		if t<0.55:
			draw_line(p-side*3,p+side*3,Color.WHITE,2)
	elif mark.blade:
		var cut := dir.rotated(-0.92)
		var span := 4+8*sin(PI*t)
		draw_line((p-cut*span).round(),(p+cut*span).round(),ink,2)
		draw_line((p-cut*span*0.75).round(),(p+cut*span*0.75).round(),Color(Color.WHITE,1-t),1)
	else:
		for i in 5:
			var ray := dir.rotated(i*TAU/5)
			draw_line((p+ray*(1+6*t)).round(),(p+ray*(5+6*t)).round(),ink,2)
		if t<0.55:
			px(p.x-2,p.y-2,4,4,Color("#fff1ca"))

func draw_move_order() -> void:
	var active: bool = game.waypoint<game.waypoints.size()
	var life: float = game.order_flash/game.ORDER_PULSE
	if not active and life<=0:
		return
	var has_end: bool = not game.waypoints.is_empty()
	var asked := at(game.move_goal)
	var end: Vector2 = at(game.waypoints[-1]) if has_end else asked
	var adjusted: bool = not has_end or game.move_goal.distance_squared_to(game.waypoints[-1])>0.25
	var color := GOLD if adjusted else TEAL
	if adjusted and life>0:
		var red := Color("#ec997e",life)
		draw_line(asked-Vector2(3,3),asked+Vector2(3,3),red,2)
		draw_line(asked+Vector2(-3,3),asked+Vector2(3,-3),red,2)
		if has_end and end.distance_to(asked)>10:
			draw_dashed_line(asked,end,Color(GOLD,life*0.65),1,3)
	if has_end:
		var pulse := roundf(5*life)
		for i in 4:
			var d := Vector2.from_angle(PI*0.5*i)
			var mid: Vector2 = end+d*(3+pulse)*game.FLAT
			var wing := d.orthogonal()*3
			draw_polyline(PackedVector2Array([(mid+(d*3+wing)*game.FLAT).round(),mid.round(),(mid+(d*3-wing)*game.FLAT).round()]),Color(color,maxf(life,0.67 if active else 0.0)),1)

func draw_disc_lane(origin: Vector2, dir: Vector2, reach: float, signal_strength: float, returning := false) -> void:
	var trace: Dictionary = game.trace_ray(origin,dir,reach,0,game.DISC.edge)
	var a := at(origin)
	var b := at(trace.end)
	if a.distance_squared_to(b)<9:
		return
	var along := a.direction_to(b)
	var side := along.orthogonal()
	var ink := Color(Color("#ff9d78"),0.45+0.5*signal_strength)
	draw_dashed_line(a,b,ink,1,4)
	if trace.blocked or returning:
		draw_line(b-side*4,b+side*4,ink,2)
	else:
		var tip := b-along*9+side*6
		draw_polyline(PackedVector2Array([(b-along*7).round(),b.round(),(b+side*6).round(),tip.round()]),ink,2)
		draw_polyline(PackedVector2Array([(tip+along*3-side*3).round(),tip.round(),(tip+along*3+side*3).round()]),ink,1)

func draw_disc(p: Vector2, spin: float, color: Color) -> void:
	for i in 3:
		var axis := Vector2.from_angle(spin+TAU*i/3)
		var rim := p+axis*7
		var hook := rim-axis.orthogonal()*4-axis*2
		draw_polyline(PackedVector2Array([p.round(),rim.round(),hook.round()]),INK,4)
		draw_polyline(PackedVector2Array([p.round(),rim.round(),hook.round()]),color,2)
	px(p.x-1,p.y-1,3,3,Color("#fff3cd"))

func draw_prism(beam: Dictionary) -> void:
	var origin := at(beam.origin)
	var rim := PackedVector2Array()
	var gold := Color("#ffc775")
	for i in 13:
		var angle: float = lerpf(-game.PRISM_ARC,game.PRISM_ARC,i/12.0)
		rim.append(at(game.prism_tip(beam,angle)))
	draw_polyline(rim,Color(gold,0.40),1)
	draw_dashed_line(origin,rim[-1],Color(gold,0.55),1,4)
	var tip := at(game.prism_tip(beam,game.prism_angle(beam.t)))
	if beam.t<0:
		draw_dashed_line(origin,tip,gold,1,4)
		var pulse := origin.lerp(tip,clampf(1+beam.t/game.PRISM_WIND,0,1))
		draw_circle(pulse,2,gold)
		var turn := PackedVector2Array()
		for i in 5:
			turn.append(origin.lerp(rim[i],0.38).round())
		draw_polyline(turn,gold,1)
		var forward := turn[2].direction_to(turn[-1])
		for side in [-1,1]:
			draw_line(turn[-1],(turn[-1]-forward*4+forward.orthogonal()*side*2).round(),gold)
	else:
		draw_line(origin,tip,Color("#e98852"),4)
		draw_line(origin,tip,Color("#fff8cd"),2)
		draw_line(tip-Vector2(0,3),tip+Vector2(0,3),gold,2)

func draw_swing(foe: Dictionary) -> void:
	var swing: Dictionary = foe.swing
	var rule: Dictionary = swing.rule
	var origin := at(foe.p)
	var rim := PackedVector2Array()
	var advancing := PackedVector2Array()
	var progress := 1.0-clampf(swing.left/rule.wind,0,1)
	var room := false
	for tip in game.swing_rim(foe):
		rim.append(at(tip))
		room = room or origin.distance_squared_to(at(tip))>0.5
		advancing.append(at(Vector2(foe.p).move_toward(tip,rule.reach*maxf(0.15,progress))))
	if not room:
		return
	var c := Color("#ffae69") if not swing.struck else Color("#ffe3b1")
	var fill := Color(c,0.10 if not swing.struck else 0.27)
	# Screen-space rounding or a point-blank obstruction can collapse adjacent spokes.
	for i in range(1,rim.size()):
		if absf((rim[i-1]-origin).cross(rim[i]-origin))>0.01:
			draw_primitive(PackedVector2Array([origin,rim[i-1],rim[i]]),PackedColorArray([fill]),PackedVector2Array())
	draw_line(origin,rim[0],Color(c,0.52))
	draw_line(origin,rim[-1],Color(c,0.52))
	draw_polyline(rim,Color(c,0.78))
	draw_polyline(advancing,c,2 if swing.struck else 1)

func combat_label_layout(pointer := get_global_mouse_position()) -> Array:
	var labels := []
	var nameplates:Array[Rect2]=[]
	var area := Rect2(2,2,476,222)
	var avoid := Rect2()
	if not game.hit_labels.is_empty() and game.state=="play" and not game.inventory_open:
		for member in game.coop.teammates:
			var pose:Array=game.coop.ally_pose.get(member,[])
			var lift:float=pose[2] if pose.size()>2 else 0.0
			var foot:=at(game.coop.teammates[member])-Vector2(0,lift)
			var width:=minf(96,ceilf(game.hud.type.get_string_size(member,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x))+4
			nameplates.append(Rect2(foot-Vector2(width/2,44),Vector2(width,13)))
		var foe: Dictionary = game.hud.card_target(game.hud.foe_at(pointer))
		if not foe.is_empty():
			avoid = game.hud.target_bounds(foe,game.hud.foe_windup(foe)).grow(2)
	for entry in game.hit_labels:
		var pos := at(entry.p) - Vector2(0,35+roundf(entry.age*18))
		if not PhoneFrame.extend(Rect2(-20,-12,520,294)).has_point(pos):
			continue
		var amount := String.num(snappedf(entry.amount,0.1),1).trim_suffix(".0")
		var value := str(entry.prefix)+("<0.1" if amount=="0" and entry.amount>0 else amount)
		var w := ceilf(game.hud.type.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x)+4
		var base := Rect2(clampf(roundf(pos.x-w/2),area.position.x,area.end.x-w),clampf(pos.y-10,area.position.y,area.end.y-13),w,13)
		var rect := base
		# Stack upward first so shield overflow doesn't put HP loss over the hero's face.
		for side in [-1,1]:
			rect = base
			for i in labels.size()+nameplates.size()+2:
				var blocked := false
				if avoid.has_area() and avoid.intersects(rect):
					var to_x := avoid.position.x-w if rect.get_center().x<avoid.get_center().x else avoid.end.x
					var below := Rect2(Vector2(rect.position.x,avoid.end.y),rect.size)
					if avoid.end.y-rect.position.y<absf(to_x-rect.position.x) and not labels.any(func(prior): return prior.rect.intersects(below)):
						rect.position.y = avoid.end.y
					else:
						rect.position.x = to_x
					blocked = true
				for prior in labels:
					if prior.rect.intersects(rect):
						rect.position.y = prior.rect.position.y-rect.size.y if side<0 else prior.rect.end.y
						blocked = true
				for nameplate in nameplates:
					if nameplate.intersects(rect):
						rect.position.y=nameplate.position.y-rect.size.y if side<0 else nameplate.end.y
						blocked=true
				if not blocked or not area.encloses(rect):
					break
			if area.encloses(rect):
				break
		if not area.encloses(rect):
			rect = base
			rect.position.x = clampf(base.position.x+w+3,area.position.x,area.end.x-w)
		labels.append({"rect":rect,"value":value,"entry":entry})
	return labels

func draw_combat_labels() -> void:
	if not game.blood_book.wounds.is_empty() and game.equipped_seals().any(func(item):return item.get("id",-1)==12 and item.get("rank",1)>=6):
		for e in game.enemies:
			if e.hp<=0:continue
			var amount:float=game.blood_book.account(e.id,game.clock)
			if amount<=0:continue
			var mark:=at(e.p)+Vector2(13,-19)
			draw_colored_polygon(PackedVector2Array([mark+Vector2.UP*6,mark+Vector2(3,0),mark+Vector2(0,3),mark+Vector2(-3,0)]),Color("#a83b57"))
			px(mark.x,mark.y-2,1,2,Color("#ffc9c4"))
			draw_string(game.hud.type,mark+Vector2(4,2),String.num(amount,1).trim_suffix(".0"),HORIZONTAL_ALIGNMENT_LEFT,-1,7,Color("#ffd2c6"))
	for label in combat_label_layout():
		var entry: Dictionary = label.entry
		var value: String = label.value
		var pos: Vector2 = label.rect.position+Vector2(2,10)
		var fade := clampf((game.HIT_TIME-entry.age)/0.21,0,1)
		draw_string_outline(game.hud.type,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,9,3,Color(INK,fade))
		draw_string(game.hud.type,pos,value,HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color(entry.color,fade))

func draw_pool(p: Vector2, fresh: bool, radius := 36.0) -> void:
	var dark := Color(0.096, 0.28, 0.31, 0.74) if fresh else Color("#182e36")
	var fill := Color(0.22, 0.5, 0.53, 0.64) if fresh else Color("#29525a")
	oval(p, radius, radius * 0.70, dark)
	oval(p - Vector2(0, 1), radius - 4, radius * 0.62, fill)
	for i in range(12):
		var x := sin(float(i) * 3.24) * radius * 0.8
		var y := sin(float(i) * 6.13 + game.clock * 0.8) * radius * 0.45
		px(p.x + x, p.y + y, 4 + i % 5, 1, Color(0.57, 0.86, 0.84, 0.32))
	if not fresh:
		px(p.x - 2, p.y - 9, 4, 15, Color("#7ecebf"))
		px(p.x - 5, p.y - 4, 10, 5, TEAL)

func draw_wave(field: Dictionary) -> void:
	var facing: Vector2 = field.dir
	var side: Vector2 = facing.orthogonal()*field.r/game.WAVE_LANES
	var rank:int=field.get("rank",0)
	var quiet:bool=rank in [5,8] or (rank==4 and field.p.distance_to(field.shore)<field.depth)
	for i in game.WAVE_LANES:
		if not (int(field.lanes) & (1<<i)):
			continue
		var p: Vector2 = field.p+game.wave_offset(facing,field.r,i)
		var nose := p+facing*(1.2+sin(game.clock*10+i*1.5))
		var tail := p-facing*(8+2*cos(i*2.1+game.clock*7))
		if quiet:
			draw_line(at(p-side*.8),at(p+side*.8),Color("#76bbb9",.68),1)
			continue
		if field.get("returning",false):
			var wake:=p-facing*(20+4*sin(i+game.clock*8))
			draw_colored_polygon(PackedVector2Array([at(wake),at(tail-side*.75),at(nose-side),at(nose+side),at(tail+side*.75)]),Color("#3387ac",.68))
			draw_line(at(tail-facing*4),at(tail+side*.6),Color("#8beddf"),1)
		draw_colored_polygon(PackedVector2Array([at(tail-side*0.65),at(nose-side),at(nose+side),at(tail+side*0.65)]),Color("#519bbf",0.83))
		draw_line(at(nose-side),at(nose+side),Color("#f6ffff") if field.get("returning",false) else Color("#c0f5ff"),3 if field.get("returning",false) else 2)
		var foam := at(tail)
		px(foam.x-1,foam.y-1,2,2,Color("#84dbe5"))

func draw_ember_warning(center: Vector2, radius: float, fraction: float) -> void:
	var p := at(center)
	oval(p,radius,radius*game.FLAT.y,Color("#d65e45",0.19))
	aim_ring(center,radius,Color("#ffb279"))
	aim_ring(center,maxf(1,radius*clampf(fraction,0,1)),Color("#ff624a"))
	draw_line(p-Vector2(3,0),p+Vector2(3,0),Color("#ffd9a6"))
	draw_line(p-Vector2(0,2),p+Vector2(0,2),Color("#ffd9a6"))

func ember_position(field: Dictionary, t: float) -> Vector2:
	var start := at(field.origin)+Vector2(field.face*11,-31)
	return (start.lerp(at(field.p),t)-Vector2(0,sin(PI*t)*28)).round()

func draw_ember_flight(field: Dictionary) -> void:
	var t := clampf(1-field.ttl/game.EMBER_AIR,0,1)
	var head := ember_position(field,t)
	for i in range(3,0,-1):
		var tail := ember_position(field,maxf(0,t-i*0.045))
		draw_circle(tail,4-i,Color("#ff924f",0.83-0.12*i))
	draw_circle(head,4,INK)
	draw_circle(head,3,Color("#ff7d43"))
	px(head.x-1,head.y-2,3,3,Color("#fff1a6"))

func draw_sight_cloth(edges:PackedVector2Array,rank:int,preview:=false) -> void:
	var accent:=Color("#d5c5ff") if not preview else Color("#b7eedb")
	var area:=PhoneFrame.bounds.grow(40)
	for i in range(0,edges.size(),2):
		var a:=at(edges[i])
		var b:=at(edges[i+1])
		if not area.intersects(Rect2(a,Vector2.ZERO).expand(b).grow(2)):continue
		if preview:
			draw_dashed_line(a,b,accent,1,3)
			for p in [a,b]:
				draw_rect(Rect2(p-Vector2(2,2),Vector2(5,5)),accent,false,1)
		var size:=maxi(2,ceili(a.distance_to(b)/9))
		var last_top:=Vector2.ZERO
		var last_low:=Vector2.ZERO
		var lean:=5.0*signf((b.x-a.x)*(b.y-a.y)) if absf(b.x-a.x)<absf(b.y-a.y)*.6 else 0.0
		if b.x==a.x:lean=5.0
		for k in size+1:
			var u:=float(k)/size
			var p:=a.lerp(b,u)
			var ripple:=sin(PI*u)
			var top:=p+Vector2(lean,-(19 if rank==9 else 13)+ripple*(3+1.7*sin(game.clock*3+u*8)))
			var low:=p+Vector2(0,-1-(k%3)*.7)
			if k>0:
				var shade:=Color("#342747") if k%3 else Color("#544064")
				draw_colored_polygon(PackedVector2Array([last_low,last_top,top,low]),Color(shade,0.27 if preview else .78))
				draw_line(last_top,top,Color(accent,.7),1)
				if not preview:
					draw_line(last_low,low,Color("#261c37",.85),2)
					if k%2:draw_line(top,top.lerp(low,.55),Color("#957aa9",.60),1)
			if k==0 or k==size:
				draw_line(low,top,accent,1)
				draw_rect(Rect2(top-Vector2(1,2),Vector2(3,3)),accent)
			last_top=top
			last_low=low
		if rank==4:
			var middle:Vector2=edges[i].lerp(edges[i+1],.5)
			var forward:Vector2=(edges[i+1]-edges[i]).normalized().orthogonal()
			aim_arrow(middle+forward*14,middle,accent,true)

func earth_outline(rank:int,p:Vector2,axis:Vector2,color:Color)->void:
	var radius:float=game.Catalog.Program.Earth.forms[str(rank)].r
	aim_ring(p,radius,Color(color,.75),rank!=5)
	if rank==5:
		aim_ring(p,22,Color(color,.9))
		for j in 16:
			var v:=Vector2.from_angle(TAU*j/16)
			draw_line(at(p+v*(radius-4)),at(p+v*radius),color)
	elif rank==2:
		for angle in [-PI/3,PI/3]:
			aim_arrow(p,p+axis.rotated(angle)*radius,Color(color,.78),true)
	elif rank==7:
		aim_ring(p,10,color)

func draw_earth(w:Dictionary)->void:
	var p:=at(w.p)
	var color:Color=w.color
	earth_outline(w.earth_rank,w.p,w.axis,color)
	var ratio:float=w.reserve/game.Catalog.Program.Earth.forms[str(w.earth_rank)].hp
	var stones:=4 if w.earth_rank>=6 else 3
	for j in stones:
		var width:=14-j*2
		var shift:=int(j%2)
		px(p.x-width/2+shift,p.y-2-j*4,width,5,INK)
		px(p.x-width/2+shift+1,p.y-2-j*4,width-2,2,color.lightened(.22) if j==stones-1 else color)
		px(p.x-width/2+shift+2,p.y-j*4,width-4,1,color.darkened(.40))
	if ratio<.75:
		draw_polyline(PackedVector2Array([p+Vector2(1,-stones*4+3),p+Vector2(-2,-7),p+Vector2(1,-6),p+Vector2(-1,-2)]),INK,1)
	if w.earth_rank==8 and w.foe>=0:
		for e in game.enemies:
			if e.id==w.foe and e.hp>0:
				aim_arrow(w.p,Vector2(w.p).move_toward(e.p,18),Color("#e7c2a2"))
				break
	px(p.x-12,p.y+4,24,4,INK)
	px(p.x-11,p.y+5,22*clampf(ratio,0,1),2,color)

func draw_zone(field: Dictionary) -> void:
	if field.has("earth_rank"):
		draw_earth(field)
		return
	if field.has("channel"):
		draw_channel(field)
		return
	if field.get("briar",false):
		draw_briars(field.p,field.r,minf(1,field.ttl/0.35),true)
		return
	var p := at(field.p)
	var radius: float = field.r
	var color: Color = field.color
	if field.has("picked"):
		draw_bud_lamp(p,field)
		return
	if field.get("scorch",false):
		var t := clampf(1-field.ttl/game.SCORCH_SPAN,0,1)
		var front := radius*(1.0-(1-t)**3)
		if field.has("kiln"):
			var heat:float=field.kiln
			for i in 14:
				var angle:=TAU*(i+.25)/14
				var ray:=Vector2.from_angle(angle)
				var toe:=at(field.p+ray*front*.87)
				var root_pos:=at(field.p+ray*(3+front*.45))
				var joint:=root_pos.lerp(toe,.56)+ray.orthogonal()*(2+i%3)
				var path:=PackedVector2Array([root_pos,joint.round(),toe])
				draw_polyline(path,Color("#a4492b",1-t*.78),3)
				draw_polyline(path,Color("#ffbd62",1-t*.85),1)
				fire_tongue(toe,(6+i%4+7*heat)*sin(PI*t),2.5,ray.x*(3+i%3),1-t*.75)
			for i in 3:
				fire_tongue(p+Vector2(7*(i-1),1),(11+16*heat)*(1-t)*(1-.3*absi(i-1)),4,(i-1)*4,.95*(1-t))
		oval(p,maxf(2,front),maxf(1,front*game.FLAT.y),Color(color,0.20*(1-t)))
		for i in 12:
			var ray := Vector2.from_angle(TAU*i/12.0)
			var tip := at(field.p+ray*front)
			var tail := at(field.p+ray*(front*(0.45+0.52*t)))
			draw_line(tail,tip,Color(color,1-t),2)
			var spark := tip-Vector2(0,(6+i%3)*sin(PI*t))
			px(spark.x-1,spark.y-1,3,2,Color(Color("#ffdf9d"),1-t*t))
		return
	if field.get("hostile",false):
		if not field.get("blast",false):
			draw_ember_warning(field.p,radius,field.ttl/(game.EMBER_WIND+game.EMBER_AIR))
		else:
			var life := clampf(field.ttl/game.EMBER_FLASH,0,1)
			var front := radius*(1-0.48*life*life)
			oval(p,radius,radius*game.FLAT.y,Color("#b75736",life*0.34))
			oval(p,front,front*game.FLAT.y,Color("#ff824d",life*0.40))
			aim_ring(field.p,maxf(1,front),Color(Color("#ffe1a1"),life))
			for j in 5:
				var base := p+Vector2((j-2)*5,2-absi(j-2))
				var flame := base+Vector2(j-2,-(15-absi(j-2)*3)*life)
				draw_colored_polygon(PackedVector2Array([base-Vector2(3,0),flame,base+Vector2(3,0)]),Color(Color("#ff914e"),life))
				draw_line(base,base.lerp(flame,0.50),Color(Color("#ffebad"),life),2)
			for i in 9:
				var end := at(field.p+Vector2.from_angle(TAU*i/9.0)*front)-Vector2(0,sin((1-life)*PI)*(4+i%4))
				px(end.x-1,end.y-2,2,3,Color(Color("#ffbe79"),life))
		return
	if field.has("remote_coil") or field.has("remote_coal") or field.get("ember",0) in [2,8]:
		if field.has("remote_coal") and field.remote_rank not in [2,8]:aim_ring(field.p,radius,Color(color,.45),true)
		draw_device(p,field,color)
		return
	if field.has("lamp_rank"):
		var rank:int=field.lamp_rank
		var axis:Vector2=field.axis if rank in [4,5,8] else Vector2.ZERO
		if rank==9 and field.lock>=0:
			for e in game.enemies:
				if e.id==field.lock and e.hp>0 and game.unobstructed(field.p,e.p,game.Catalog.Program.Lamp.LOCK_REACH):
					axis=field.p.direction_to(e.p)
					break
		if not axis.is_zero_approx():
			var tip:Vector2=game.preview_ray(field.p,axis,field.r,0,0)
			if not tip.is_equal_approx(field.p):draw_dashed_line(p,at(tip),Color(color,.45),1,5)
		elif rank not in [4,5,8]:
			aim_ring(field.p,game.Catalog.Program.Lamp.LOCK_REACH if rank==9 else field.r,Color(color,.24),true)
		ground_timer(field.p,11,field.ttl/game.Details.BEACON.life,color)
		return
	oval(p, radius, radius * 0.72, Color(color, 0.18))
	var ink := Color(color.lightened(0.25),0.52+0.30*minf(1,field.ttl/0.5))
	var time: float = game.clock
	for i in 12:
		var edge := at(field.p+Vector2.from_angle(TAU*i/12.0)*radius)
		px(edge.x-1,edge.y,2,1,ink)
	if field.has("stone_hp"):
		var ratio: float = field.stone_hp/game.Catalog.Program.STONE_SHIELD.capacity
		for i in 6:
			var foot := at(field.p+Vector2.from_angle(TAU*i/6.0)*radius*0.84)
			var height := 3+roundf(7*clampf(ratio*6-i,0,1))
			px(foot.x-3,foot.y-height,7,height,INK)
			px(foot.x-2,foot.y-height,5,2,ink)
			px(foot.x-1,foot.y-height+2,3,height-2,color.darkened(0.20))
	elif field.get("deployable","")!="":
		draw_device(p,field,ink)
	elif field.get("roots",false):
		for i in 7:
			var dir := Vector2.from_angle(TAU*i/7.0)
			var stem := at(field.p+dir*radius*0.83)
			var joint := at(field.p+dir.rotated(0.13)*radius*0.58)
			var tip := at(field.p+dir.rotated(0.21+0.035*sin(time*2+i))*radius*0.31)
			draw_polyline(PackedVector2Array([stem,joint,tip]),ink,2)
			draw_line(joint,at(field.p+dir.rotated(-0.18)*radius*0.50),ink)
	elif field.get("freeze",false) or field.get("stasis",false) or field.get("hold_attack",false):
		draw_time_field(field,ink)
	elif field.get("heal",false):
		for i in 5:
			var mark := at(field.p+Vector2.from_angle(TAU*i/5.0)*radius*0.59)
			mark.y -= roundf(fposmod(time*6+i*2,8))
			px(mark.x-3,mark.y-1,7,2,ink)
			px(mark.x-1,mark.y-3,2,7,ink)
		if field.get("element","")=="水":
			var ripple := fposmod(time*0.85,1)
			aim_ring(field.p,4+22*ripple,Color(ink,0.6*(1-ripple)))
			for i in 3:
				var drop := p+Vector2((i-1)*3,-2-fposmod(time*8+i*3,9))
				px(drop.x,drop.y,2,3,ink)
	elif field.get("veil",false):
		for i in 5:
			var point := p+Vector2(sin(time*1.3+i*1.4)*radius*0.25,(i-2)*radius*0.18)
			var span := radius*(0.38+0.1*cos(i))
			draw_line((point-Vector2(span,0)).round(),(point+Vector2(span*0.7,-2)).round(),Color(INK,0.66),3)
			draw_line(point.round(),(point+Vector2(span,-2)).round(),ink)
	elif field.get("haste",false) or field.has("wake_dir"):
		var dir: Vector2 = field.get("wake_dir",Vector2.RIGHT)
		var side := dir.orthogonal()
		for i in 3:
			var tip: Vector2 = field.p+dir*radius*(i*0.45-0.55+0.14*fmod(time*2,1))
			draw_polyline(PackedVector2Array([at(tip+(side-dir)*6),at(tip),at(tip-(side+dir)*6)]),ink,2)
	else:
		for i in 3:
			var r := radius*(0.15+fposmod(time*0.30+i/3.0,1.0)*0.73)
			draw_set_transform(p,0,game.FLAT)
			draw_arc(Vector2.ZERO,r,0.2+i,3.9+i,18,ink)
			draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_channel(w:Dictionary,preview:=false)->void:
	var depth:float=w.depth
	if depth<2:return
	var width:float=w.rule.width
	var age:float=w.rule.life-w.ttl
	var fade:=.7 if preview else clampf(w.ttl/.4,.2,1)
	var count:=maxi(1,ceili(depth/20))
	var foam:=Color("#c6fffa",fade*.96)
	var scenery: Array=game.props.filter(func(o):return o.r>0 and w.p.distance_to(o.p)<=depth+width+o.r)
	var tiles: Array=game.walls.filter(func(o):return w.p.distance_to(o.box.get_center())<=depth+width+o.box.size.length())
	for bank:int in [-1,1]:
		var prev:=Vector2.ZERO
		var prev_base:=Vector2.ZERO
		var prev_top:=Vector2.ZERO
		for i in count+1:
			var s:=depth*i/count
			var spine:Vector2=w.p+w.axis*s
			var shore:Vector2=game.trace_candidates(spine,w.side*bank,width,0,0,{},scenery,tiles).end
			var extent:=spine.distance_to(shore)
			var foot:=at(shore)
			var base:=at(spine.lerp(shore,.57 if w.channel==9 else 0.0))
			var lift:float=0.0 if preview else minf(1,extent/14)*minf(1,depth/30)*(7+3*sin(i*1.2-age*6+bank))*(1 if w.channel==9 else .4)
			var top:=foot+Vector2.UP*roundf(lift)
			if i>0:
				if not preview:
					var water:=PackedVector2Array([prev_base,base,foot,prev])
					if Geometry2D.triangulate_polygon(water).size()>0:draw_colored_polygon(water,Color("#399ea9",.46*fade))
					if lift>=1:
						var face:=PackedVector2Array([prev,foot,top,prev_top])
						if Geometry2D.triangulate_polygon(face).size()>0:draw_colored_polygon(face,Color("#3ab6c0",.56*fade))
						draw_line(prev,foot,Color("#21585d",.85*fade),2)
						draw_line(prev_top,top,Color("#5ad4cd",.82*fade),3)
						draw_line(prev.lerp(prev_top,.40),foot.lerp(top,.44),Color("#8ce7d9",.44*fade),1)
					if i%2==(1 if bank>0 else 0) or i%3==0:
						draw_line(prev_top.lerp(top,.28),top,foam,1)
						if w.channel==9:
							var crest:=prev_top.lerp(top,clampf(.45+.20*sin(age*5+i),.25,.65))
							var tangent:=prev_top.direction_to(top)
							draw_polyline(PackedVector2Array([(crest-tangent*5).round(),(crest-Vector2(0,3)).round(),(crest+tangent*3-Vector2(0,4)).round(),(crest+tangent*4-Vector2(0,2)).round()]),foam,1)
				elif prev!=foot:draw_dashed_line(prev,foot,foam,1,4)
				if i%2==1 and extent>=8:
					var z:=bank*extent*.55
					var flow:Vector2=game.Catalog.Program.Channel.drift(w,s-4,z,age)
					var spot:Vector2=spine-w.axis*4+w.side*z
					if not flow.is_zero_approx():
						var tip:=at(spot+flow.normalized()*5)
						var forward:=at(spot).direction_to(tip)
						if preview:
							draw_polyline(PackedVector2Array([tip-forward.rotated(.62)*4,tip,tip-forward.rotated(-.62)*4]),foam,1)
						else:
							var slip:=fposmod(age*1.4+i*.38,1)
							tip+=forward*((slip-.5)*10)
							var across:=forward.orthogonal()
							draw_polyline(PackedVector2Array([(tip-across*3-forward*2).round(),(tip-across).round(),(tip+across*2).round()]),Color("#c1f9ea",fade*sin(slip*PI)*.88),1)
			prev_base=base
			prev=foot
			prev_top=top
			if i==count:draw_line(base,top,foam,1)

func draw_time_field(field: Dictionary, ink: Color) -> void:
	var p := at(field.p)
	if field.get("hold_attack",false):
		draw_line(p+Vector2(-8,7),p+Vector2(-1,0),ink,3)
		draw_line(p+Vector2(-7,1),p+Vector2(-2,6),ink,2)
		draw_line(p+Vector2(3,-2),p+Vector2(9,-9),ink,3)
		draw_line(p+Vector2(-4,-4),p+Vector2(4,2),Color(INK,0.8),2)
	elif field.get("freeze",false):
		for i in 6:
			var dir := Vector2.from_angle(TAU*i/6.0)
			var joint := p+dir*7
			draw_line(p,(p+dir*12).round(),ink,2)
			draw_line(joint.round(),(joint+dir.rotated(0.84)*4).round(),ink)
	else:
		var dial: float = field.r*0.6
		for i in 12:
			var dir := Vector2.from_angle(TAU*i/12.0)
			draw_line(at(field.p+dir*(dial-3)),at(field.p+dir*dial),ink,2 if i%3==0 else 1)
		var hand := Vector2.from_angle(floorf(game.clock*3)*TAU/36.0)
		draw_line(p,at(field.p+hand*dial*0.8),ink,2)
		draw_line(p,at(field.p+hand.rotated(2.2)*dial*0.4),ink)

func draw_bud_lamp(p: Vector2, lamp: Dictionary) -> void:
	if lamp.get("crop",1)>1:
		draw_grafted_fruit(p,lamp)
		return
	var rule: Dictionary = game.Crop.rule(1)
	var age: float = rule.life-lamp.ttl
	var mature: int = game.ripe_buds(lamp)
	var stem := p-Vector2(0,4+roundf(8*clampf(age/rule.ripe,0,1)))
	oval(p,8,3,SHADE)
	draw_line(p,stem,INK,4)
	draw_line(p,stem,Color("#80b979"),2)
	for i in 2:
		var side := -1 if i==0 else 1
		var branch := stem+Vector2(side*7,-2-i*3)
		draw_line(stem+Vector2(0,3),branch,Color("#779657"),2)
		px(branch.x,branch.y-2,4,2,Color("#bcde8c"))
		if i<lamp.picked:
			continue
		var fruit := branch+Vector2(0,3)
		if i<mature:
			px(fruit.x-3,fruit.y-2,7,5,INK)
			px(fruit.x-2,fruit.y-1,5,4,Color("#efbc66"))
			px(fruit.x-1,fruit.y-1,2,2,Color("#fff1ad"))
		else:
			px(fruit.x-1,fruit.y-1,3,3,Color("#94c983"))
	if mature<2:
		var last: float = 0 if mature==0 else rule.ripe
		var next: float = rule.ripe if mature==0 else rule.second
		ground_timer(lamp.p,11,(age-last)/(next-last),Color("#b5dd87"))
	else:
		ground_timer(lamp.p,11,lamp.ttl/(rule.life-rule.second),Color("#f4c479"))

func draw_grafted_fruit(p:Vector2,lamp:Dictionary) -> void:
	var rank:int=lamp.crop
	var r:Dictionary=game.Crop.rule(rank)
	var age:float=game.Crop.age(lamp)
	var ripe:bool=game.ripe_buds(lamp)>lamp.picked
	var open:=ripe
	if rank==4 and game.nearest_living(lamp.p,r.threat,[]).is_empty():open=false
	var year:=rank==9
	var growth:=minf(1,age/float(r.peak)) if year else (1.0 if open else 0.2)
	var fruit:=p+Vector2(0,-13-roundf(growth*4) if year else -10)
	var size:=2+roundi(6*growth) if year else (4 if open else 2)
	var honey:=Color("#9bc67d").lerp(Color("#f9b45c"),growth)
	var crown:=12+roundi(8*growth) if year else 9
	oval(p,10 if year else 7,3,SHADE)
	for side in [-1,1]:
		var fork:=p+Vector2(side*(crown-3),-7)
		var tip:=p+Vector2(side*crown,-17 if year else -12)
		var inward:=tip+Vector2(-side*7,-5)
		var twig:=PackedVector2Array([p,fork,tip,inward])
		draw_polyline(twig,INK,4)
		draw_polyline(twig,Color("#87a06b"),2)
		draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(side*5,-2),tip+Vector2(side*7,-7),tip+Vector2(side*2,-5)]),Color("#a4d39b"))
		if year:
			var stem:=inward+Vector2(-side*5,1)
			draw_line(inward,stem,Color("#f1e8ba"))
			draw_line(stem,fruit,Color("#bca56d"))
	if not year:draw_line(p,fruit,Color("#91ac78"),2)
	var outline:=PackedVector2Array()
	for offset in [Vector2(0,-1),Vector2(.8,-.8),Vector2(1,0),Vector2(.7,.7),Vector2(0,1.25),Vector2(-.7,.7),Vector2(-1,0),Vector2(-.8,-.8)]:
		outline.append((fruit+offset*size).round())
	draw_colored_polygon(outline,honey.darkened(.24))
	oval(fruit-Vector2(0,1),maxf(1,size-1),maxf(1,size-1),honey)
	px(fruit.x-size*.4,fruit.y-size*.65,2,2,Color("#fff1bf"))
	if year and growth>=1:
		for j in 4:
			var a:float=game.clock*.9+j*PI/2
			var speck:=fruit+Vector2(cos(a)*14,sin(a)*8)
			px(speck.x,speck.y,2,1,Color("#ffe3a2"))
	var fraction:float=lamp.ttl/float(r.life)
	if year and growth<1:fraction=growth
	elif rank==7:fraction=game.Crop.yield_now(lamp)/float(r.heal)
	elif not ripe:
		var start:float=lamp.get("cut",0.0)
		fraction=(age-start)/maxf(.01,float(r.get("regrow",r.ripe)) if lamp.has("cut") else float(r.ripe))
	ground_timer(lamp.p,crown+2,fraction,honey if open else Color("#93b88c"))

func draw_device(p: Vector2, field: Dictionary, ink: Color) -> void:
	match field.get("deployable","mine"):
		"mine":
			var life:float=field.get("life",field.get("seal_spec",{}).get("program",{}).get("life",game.Details.MINE_LIFE))
			for wick in field.get("wicks",[]):draw_wick(wick.from,field.p,wick.left,wick.span)
			ground_timer(field.p,10,field.ttl/life,ink)
			if field.get("element","")=="雷":
				for side in [-1,1]:
					px(p.x+5*side-1,p.y-6,3,8,INK)
					px(p.x+5*side-1,p.y-7,3,3,ink)
				draw_polyline(PackedVector2Array([p+Vector2(-5,-5),p+Vector2(1,-8),p+Vector2(-1,-4),p+Vector2(5,-6)]),ink)
			else:
				draw_colored_polygon(PackedVector2Array([p+Vector2(-6,2),p+Vector2(-3,-4),p+Vector2(1,-7),p+Vector2(5,1)]),INK)
				px(p.x-2,p.y-4,4,4,ink)
				px(p.x,p.y-6,2,2,Color.WHITE)
				var rank:int=field.get("ember",field.get("remote_rank",0))
				if rank==4 and not field.get("inside",{}).is_empty():aim_ring(field.p,field.r,Color("#fdd393"))
				if rank==5 and not field.get("inside",{}).is_empty():
					var held:float=field.inside.values().max()
					ground_timer(field.p,14,clampf(held/game.Catalog.Program.Cinder.HOLD,0,1),Color("#ffe8a3"))
				if rank>=8:
					var heat:=clampf((life-field.ttl)/3,0,1)
					oval(p,7,2,Color("#4e3c37"))
					for side in [-1,1]:
						var seam:=PackedVector2Array([p+Vector2(2*side,-2),p+Vector2(4*side,-4),p+Vector2(8*side,-2),p+Vector2(11*side,-3)])
						draw_polyline(seam,Color("#de8753",.52+.48*heat),1)
					fire_tongue(p-Vector2(0,2),3+heat*(5+sin(game.clock*6)),2+heat,-1,.62+.38*heat)
		"beacon":
			ground_timer(field.p,11,field.ttl/game.Details.BEACON.life,ink)
			if field.timer<0.35:
				var foe: Dictionary = game.nearest_living(field.p,field.r,[])
				if not foe.is_empty():
					aim_ring(foe.p,7,ink)
		"lure":
			oval(p,8,3,Color(INK,0.62))
			ground_timer(field.p,11,field.ttl/game.LURE_TIME,ink)
			for foe in game.enemies:
				if not is_same(game.enemy_lure(foe),field):
					continue
				var from := at(foe.p)
				var dir := from.direction_to(p)
				if from.distance_squared_to(p)>20*20:
					var start := from+dir*7
					var end := p-dir*9
					draw_dashed_line(start,end,Color(ink,0.48),1,3)
					var bead := start.lerp(end,fposmod(game.clock*1.4+foe.phase,1)).round()
					draw_polyline(PackedVector2Array([bead-dir.rotated(0.65)*4,bead,bead-dir.rotated(-0.65)*4]),ink,2)
				aim_ring(foe.p,9,ink)

func draw_candelabrum(p: Vector2, lamp: Dictionary) -> void:
	var bronze := Color("#bb8a55")
	oval(p,8,3,SHADE)
	px(p.x-5,p.y-2,11,3,INK)
	px(p.x-4,p.y-2,9,1,bronze)
	draw_line(p-Vector2(0,2),p-Vector2(0,14),INK,4)
	draw_line(p-Vector2(0,2),p-Vector2(0,14),bronze,2)
	var rank:int=lamp.get("lamp_rank",1)
	var period:float=game.Catalog.Program.Lamp.FORMS[rank][4] if rank>1 else game.Details.BEACON.period
	var ready := clampf(1-lamp.timer/period,0,1)
	if rank==9:
		var crown:=p-Vector2(0,23)
		var ray:=6+int(lamp.stack)
		for i in 8:
			var axis:=Vector2.RIGHT.rotated(TAU*i/8)
			draw_line((crown+axis*ray).round(),(crown+axis*(ray+2)).round(),Color("#ffd878"),1)
		draw_circle(crown,4,INK)
		draw_circle(crown,3,Color("#ffefb5"))
	for i in 3:
		var wick := p+Vector2((i-1)*7,-14 if i==1 else -10)
		var arm := PackedVector2Array([p-Vector2(0,6),wick+Vector2(0,3),wick])
		draw_polyline(arm,INK,4)
		draw_polyline(arm,bronze,2)
		px(wick.x-2,wick.y-1,5,2,Color("#ead097"))
		if i>=lamp.charges:
			px(wick.x,wick.y-3,1,2,INK)
			continue
		var height := 4+roundf(ready*2+sin(game.clock*8+i))
		px(wick.x-2,wick.y-height,5,height-1,Color("#eba750"))
		px(wick.x-1,wick.y-height-2,2,height-1,Color("#fff2b9"))

func draw_blood_return(arc: Dictionary) -> void:
	var t := clampf(1-arc.ttl/float(arc.get("span",game.BLOOD_RETURN)),0,1)
	var end := at(arc.get("receiver",game.player))-Vector2(0,14 if arc.has("receiver") else 14+flight_height(game.wing_pose_time()))
	if arc.get("contract",0)==9:
		var radius:=7+roundf((1-t)*12)
		var ink:=Color("#e45976",sin(t*PI))
		for quadrant in 4:
			var angle:=quadrant*PI/2+t*.6
			draw_arc(end,radius,angle,angle+1.05,5,ink,2)
			var pin:=end+Vector2.from_angle(angle)*radius
			draw_line(pin.round(),(pin+Vector2.from_angle(angle)*4).round(),Color("#ffd2bd",ink.a),1)
	for i in arc.points.size():
		var start := at(arc.points[i])-Vector2(0,12)
		var bend := start.lerp(end,0.5)-Vector2(0,clampf(start.distance_to(end)*0.32,10,28))
		if arc.get("contract",0)>=6:
			var strand:=PackedVector2Array()
			for j in 13:
				var h:=j/12.0
				strand.append(start.lerp(bend,h).lerp(bend.lerp(end,h),h).round())
			if arc.contract==9:
				draw_polyline(strand,Color("#501e37",(1-t)*.93),4)
			draw_polyline(strand,Color("#e35172",(1-t)*.9),2 if arc.contract==9 else 1)
			var spread:=4+roundf(t*9)
			draw_polyline(PackedVector2Array([start+Vector2(0,-spread),start+Vector2(spread*.6,0),start+Vector2(0,spread),start-Vector2(spread*.6,0),start+Vector2(0,-spread)]),Color("#ffb7ad",1-t),1)
		var tail := PackedVector2Array()
		for j in 7:
			var u := clampf(t*1.26-0.24+j*0.04,0,1)
			tail.append(start.lerp(bend,u).lerp(bend.lerp(end,u),u).round())
		var alpha := minf(1,(1-t)*8)
		draw_polyline(tail,Color(Color("#94394e"),alpha),3)
		draw_polyline(tail,Color(arc.color,alpha),1)
		var bead: Vector2 = tail[-1]
		px(bead.x-1,bead.y-1,3,3,Color(Color("#ffe0d4"),alpha))

func draw_sunbeam(arc: Dictionary) -> void:
	var life := clampf(arc.ttl/game.Details.BEACON.flash,0,1)
	var start := at(arc.points[0])-Vector2(0,14)
	var end := at(arc.points[1])-Vector2(0,12)
	if start.distance_squared_to(end)>1:
		if arc.get("stack",0)>=2:
			var side:=(end-start).normalized().orthogonal()
			for s in [-1,1]:
				var edge:Vector2=side*s*4*life
				draw_line(start+edge,end+edge,Color("#ffc758",life*.8),1)
		draw_line(start.lerp(end,(1-life)**2),end,Color("#e7a645",life*0.82),1+(3+arc.get("stack",0))*life)
		draw_line(start.lerp(end,1-life),end,Color("#fffbd5",life),1)
	for pos:Vector2 in arc.get("lit",[]):
		var mark:=at(pos)-Vector2(0,12)
		draw_polyline(PackedVector2Array([mark+Vector2.UP*5,mark+Vector2.RIGHT*3,mark+Vector2.DOWN*5,mark+Vector2.LEFT*3,mark+Vector2.UP*5]),Color("#ffea9a",life),1)
	for ray in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
		var reach: float = (9 if ray.y!=0 else 6)*(0.6+0.6*life)
		draw_line(end+ray*2,end+ray*reach,Color("#fff3c0",life),2)

func ground_timer(world: Vector2, radius: float, fraction: float, ink: Color) -> void:
	var base := PackedVector2Array()
	var fill := PackedVector2Array()
	for i in 25:
		var angle := TAU*i/24.0
		base.append(at(world+Vector2.UP.rotated(angle)*radius))
		fill.append(at(world+Vector2.UP.rotated(angle*clampf(fraction,0,1))*radius))
	draw_polyline(base,Color(INK,0.82),2)
	if fraction>0.002:
		draw_polyline(fill,ink,1)

func mountain_ridge(p:Vector2,axis:Vector2,half_angle:float,radius:float,height:float,alpha:float) -> void:
	for i in 5:
		var a:=axis.rotated(half_angle*(-1+i*0.4+0.025))
		var b:=axis.rotated(half_angle*(-1+(i+1)*0.4-0.025))
		var foot:=at(p+a*radius)
		var end:=at(p+b*radius)
		var lift:=Vector2.UP*roundf(height*(1-absf(i-2)*0.15))
		var top:=PackedVector2Array([(foot+lift).round(),(end+lift).round(),at(p+b*(radius+3))+lift,at(p+a*(radius+3))+lift])
		if foot.x!=end.x and lift.y!=0:
			draw_colored_polygon(PackedVector2Array([foot,end,end+lift,foot+lift]),Color(Color("#895e43"),alpha))
		draw_colored_polygon(top,Color(Color("#c69865"),alpha))
		draw_line(top[0],top[1],Color(Color("#ffe3a3"),alpha),1)

func shade_steps(p:Vector2,dir:Vector2) -> void:
	var tail:=(at(p-dir*12)-at(p)).normalized()
	if tail.is_zero_approx():return
	for i in 4:
		var k:=fmod(game.clock*5+i,4.0)
		var a:=at(p)+tail*(2+k*4)+tail.orthogonal()*(2 if i%2==0 else -2)
		var b:=a+tail*(7-k)
		draw_line(a.round(),b.round(),Color(Color("#201b36"),1-k*0.18),3)
		draw_line(a.round(),b.round(),Color(Color("#c5a0df"),0.85-k*0.17),1)

func draw_movement_marks() -> void:
	var prey:Dictionary=game.hunt.quarry
	if not prey.is_empty() and prey.hp>0 and prey.hp<prey.max_hp and game.walking:
		var dir:Vector2=game.player.direction_to(prey.p)
		var length:float=game.player.distance_to(prey.p)
		var ink:=Color("#ff9591")
		for i in range(0,int(length-12),16):
			var gap:=8+i+fmod(game.gait_clock*36,16)
			if gap>=length-8:break
			var tip:Vector2=game.player+dir*gap
			for side in [-1,1]:
				draw_line(at(tip-dir*4+dir.orthogonal()*side*2),at(tip),Color(ink,.85),1)
		aim_ring(prey.p,9,ink)
		if game.hunt.rank==9:
			var text:="可多追 %d"%ceili(game.hunt.reserve(prey))
			var foot:=at(prey.p)+Vector2(-36,17)
			draw_string_outline(game.hud.type,foot,text,HORIZONTAL_ALIGNMENT_CENTER,72,9,3,INK)
			draw_string(game.hud.type,foot,text,HORIZONTAL_ALIGNMENT_CENTER,72,9,ink)
	if not game.night.is_empty():shade_steps(game.player,game.player.direction_to(game.night.goal))
	if not game.bolt.is_empty():
		var run:Dictionary=game.bolt
		var next:Vector2=game.player
		var ahead:=Color("#c0d4eba0")
		if run.back:
			for i in range(run.stops.size()-1,-1,-1):
				aim_arrow(next,run.stops[i],ahead,true)
				next=run.stops[i]
		else:
			for i in range(run.leg,run.nodes.size()):
				var pole:Dictionary=run.nodes[i]
				var end:Vector2=game.Catalog.Program.Bolt.landing(run.from if i==run.leg else next,pole.p,run.rank,run.side,i==run.nodes.size()-1,not pole.has("hp"))
				aim_arrow(next,end,ahead,true)
				next=end
		aim_ring(next,5,ahead)
		draw_bolt(run.from,game.player,1)
	for name_tag in game.coop.shade_headings:
		if game.coop.teammates.has(name_tag):shade_steps(game.coop.teammates[name_tag],Vector2.from_angle(game.coop.shade_headings[name_tag]))
	for fog in game.coop.foreign_veils:
		if fog.end>Time.get_ticks_msec():aim_ring(fog.p,fog.r,Color("#a780cb88"),true)
	for name_tag in game.coop.teammates:
		var pose:Array=game.coop.ally_pose.get(name_tag,[])
		if pose.size()>4 and not game.coop.ally_forms.has(name_tag):
			var fill:float=pose[4][1]*0.25
			mountain_ridge(game.coop.teammates[name_tag],Vector2.from_angle(deg_to_rad(pose[4][0])),PI/4,15,1+3*fill,0.42+0.48*fill)
	if game.mountain.rank!=0 and game.fly_left<=0 and game.guise.is_empty():
		var rock=game.mountain
		var r:Dictionary=rock.RULES[rock.rank]
		var fill:=clampf(rock.held/maxf(0.001,r.get("wait",0.0)),0,1) if r.has("wait") else 1.0
		mountain_ridge(game.player,rock.axis,deg_to_rad(r.half),15,1+3*fill,0.42+0.48*fill)
	if game.fly_left>0 and not game.collision(game.safe_landing,7):
		var fallback: bool = not game.player.is_equal_approx(game.safe_landing)
		var ink := GOLD if fallback else Color("#b8ecae")
		if fallback:
			draw_dashed_line(at(game.player),at(game.safe_landing),Color(ink,0.85),1,3)
			aim_cross(game.player,Color("#e99a7d"))
		var fraction:float=game.fly_left/game.FLIGHT_TIME
		var mode:String=game.wing.get("mode","")
		if mode!="":
			if mode=="upkeep":fraction=game.energy/game.max_energy()
			else:fraction=game.fly_left/(float(game.Catalog.Program.WINGS[mode][2])+(1.5 if game.wing.renewed else 0.0))
			if mode=="stoop":aim_ring(game.player,36,Color("#ed8b70") if fallback else ink)
			if mode=="tether_wing":aim_ring(game.wing.origin,game.Catalog.Program.SKY_LEASH,Color(ink,0.55))
		ground_timer(game.safe_landing,13,fraction,ink)
	if game.afterlight.amount>0 and game.afterlight.rank in [5,7]:
		aim_ring(game.afterlight.wound,20 if game.afterlight.rank==5 else 72,Color("#e4bd76aa"))
	for anchor in game.anchors.values():
		var span:float=anchor.get("span",game.ANCHOR_TIME)
		var blocked:bool=not game.blink_clear(anchor.p) if anchor.get("fold","") not in ["mirror_fold","stride_fold"] else false
		ground_timer(anchor.p,12,anchor.ttl/span if span>0 else 1.0,Color("#f38a78") if blocked else Color("#cbbcff"))
		if blocked:
			aim_cross(anchor.p,Color("#f38a78"))

func draw_pin_bearing() -> void:
	if (game.pinned_gate<0 and game.pinned_site.is_empty()) or game.extraction>0:
		return
	var target: Vector2 = game.pin_destination()
	var dest := at(target)
	if Rect2(8,33,464,189).has_point(dest):
		return
	var hero := at(game.player)
	if game.player.distance_to(target)<game.LOOT_RADIUS:
		return
	var dir := hero.direction_to(dest)
	# Keep the sign inside the battlefield, clear of the clock, ground list and belt.
	var limits := Rect2(15,72,358,122)
	var origin := hero.clamp(limits.position+Vector2.ONE,limits.end-Vector2.ONE)
	var corner := Vector2(limits.end.x if dir.x>=0 else limits.position.x,limits.end.y if dir.y>=0 else limits.position.y)
	var dx := (corner.x-origin.x)/dir.x if absf(dir.x)>0.001 else INF
	var dy := (corner.y-origin.y)/dir.y if absf(dir.y)>0.001 else INF
	var tip := origin+dir*minf(dx,dy)
	var side := dir.orthogonal()*4
	var arrow := PackedVector2Array([(tip-dir*6+side).round(),tip.round(),(tip-dir*6-side).round()])
	draw_polyline(arrow,INK,4)
	draw_polyline(arrow,TEAL if game.pinned_site.is_empty() else GOLD,2)

func draw_gate(p: Vector2, index: int) -> void:
	if not PhoneFrame.extend(Rect2(-45,-48,570,366)).has_point(p):
		return
	var channel: bool = game.extract_gate==index and game.extraction>0
	var progress: float = clampf(1-game.extraction/game.EXTRACT_TIME,0,1) if channel else 0.0
	oval(p, 32, 19, Color("#142e2e"))
	oval(p, 29, 16, Color("#39685e"))
	oval(p, 26, 13, Color("#254743"))
	for x in [-22, 19]:
		px(p.x + x, p.y - 22, 5, 26, INK)
		px(p.x + x + 1, p.y - 22, 3, 21, Color("#6b8c79"))
		px(p.x + x + 1, p.y - 27, 3, 5, TEAL)
	for k in 16:
		var a := k * TAU / 16
		var pulse := 0.6 + 0.4 * sin(game.clock * 3 + a)
		px(p.x + cos(a) * 26, p.y + sin(a) * 13, 2, 2, Color(TEAL, pulse))
	var w := 1 + int((1 + sin(game.clock * 3)) * 2)
	px(p.x - w, p.y - 11, w * 2, 10, Color(TEAL, 0.55))
	px(p.x - 1, p.y - 13, 2, 14, TEAL)
	if index<0 or game.pinned_gate!=index:
		return
	var gate: Vector2 = game.GATES[index]
	aim_ring(gate,game.LOOT_RADIUS,Color(TEAL,0.45))
	if not channel:
		var tip := p-Vector2(0,30+roundf(sin(game.clock*3)))
		draw_polyline(PackedVector2Array([tip-Vector2(4,4),tip,tip+Vector2(4,-4)]),TEAL,2)
		return
	var ring := PackedVector2Array()
	var count := maxi(1,ceili(progress*48))
	for i in count+1:
		ring.append(at(gate+Vector2.from_angle(-PI/2+TAU*progress*i/count)*game.LOOT_RADIUS))
	if progress>0.001:
		draw_polyline(ring,Color("#b3ffe1"),2)
	for side in [-1,1]:
		var height := roundf(8+16*progress)
		px(p.x+side*21,p.y-height,2,height,Color("#acffe2"))
		for j in 3:
			var t := fposmod(game.clock*(1+progress)+j/3.0,1)
			var spark := p+Vector2(side*(16+4*t),-4-t*(25+10*progress))
			px(spark.x,spark.y,2,3,Color(TEAL,1-t))

func draw_waystone(p: Vector2) -> void:
	oval(p, 15, 6, SHADE)
	px(p.x - 6, p.y - 18, 12, 18, INK)
	px(p.x - 4, p.y - 23, 8, 23, Color("#536d61"))
	px(p.x - 3, p.y - 23, 5, 2, Color("#abc4a0"))
	px(p.x - 1, p.y - 18, 2, 11, TEAL)
	px(p.x - 3, p.y - 15, 6, 2, TEAL)

func draw_walking_tree(p:Vector2,w:Dictionary)->void:
	var swing:=roundf(3*sin(w.stride*.16))
	var emerging:=clampf((game.clock-w.awoke)/.62,0,1)
	var crown:=p-Vector2(0,4+absf(swing)*.5+3*sin(emerging*PI))
	if emerging<1:
		var root:=at(w.rooted_at)
		for i in 6:
			var spoke:=Vector2.from_angle(i*TAU/6+.2)
			var clod:=root+spoke*Vector2(17,9)*emerging-Vector2(0,8*sin(emerging*PI))
			px(clod.x,clod.y,3,2,Color("#c9ae78",1-emerging))
	oval(p,16,5,SHADE)
	var veil:=1.0
	var overlap:=Rect2(p-Vector2(23,44),Vector2(46,47))
	var hero:=at(game.player)
	if hero.y<=p.y and overlap.has_point(hero-Vector2(0,10)):veil=.23
	if veil>0.3:
		for enemy in game.enemies:
			var foe:=at(enemy.p)
			if enemy.hp>0 and foe.y<=p.y and overlap.has_point(foe-Vector2(0,9)):
				veil=.23 if enemy.get("boss",false) else .38;break
	var reach:=sin(clampf((w.get("swing_end",0.0)-game.clock)/.32,0,1)*PI)
	px(crown.x-5,crown.y-21,11,21,INK)
	px(crown.x-4,crown.y-21,8,17,Color("#7a684b"))
	px(crown.x-2,crown.y-19,2,16,Color("#bba16b"))
	draw_prop(crown-Vector2(0,6*emerging),w,veil,true)
	for side in [-1,1]:
		var shoulder:=crown+Vector2(side*5,-16)
		var elbow:=crown+Vector2(side*(10-side*swing),-21)
		var claw:=crown+Vector2(side*(17-side*swing),-16-swing*side)
		if side==w.face:
			elbow+=Vector2(side*4,2)*reach;claw+=Vector2(side*9,3)*reach
		draw_polyline(PackedVector2Array([shoulder,elbow,claw,claw+Vector2(side*2,-3)]),INK,4)
		draw_polyline(PackedVector2Array([shoulder,elbow,claw]),Color("#a49165"),2)
		px(claw.x-2,claw.y-4,3,2,Color("#c5df83"))
		var hip:=crown+Vector2(side*3,-3)
		var knee:=p+Vector2(side*(5+swing),-4)
		var heel:=p+Vector2(side*(8+swing),1-absf(maxf(0,side*swing)))
		draw_polyline(PackedVector2Array([hip,knee,heel,heel+Vector2(side*3,0)]),INK,4)
		draw_polyline(PackedVector2Array([hip,knee,heel]),Color("#ad905c"),2)
	var eye:=crown+Vector2(int(w.face)*2,-11)
	px(eye.x-5,eye.y-1,10,5,Color("#584d36"))
	px(eye.x-4,eye.y,3,2,Color("#e0f59d"));px(eye.x+2,eye.y,2,2,Color("#e0f59d"))
	px(p.x-8,p.y+4,16,3,INK);px(p.x-7,p.y+5,14*w.hp/w.max_hp,1,Color("#a4df78"))

func draw_prop(p: Vector2, prop: Dictionary,foliage_alpha:=1.0,canopy_only:=false) -> void:
	var x := p.x
	var y := p.y
	var v: int = prop.v
	match prop.kind:
		0:
			if not canopy_only:
				oval(p + Vector2(5, 0), 18, 8, SHADE)
				px(x - 4, y - 21, 8, 23, Color("#252c2a"))
				px(x - 2, y - 20, 3, 19, Color("#75604a"))
				px(x + 3, y - 5, 5, 4, Color("#393b30"))
			var height := 38 + v * 5
			var greens := [Color("#254537"), Color("#375a42"), Color("#4a7051"), Color("#66845a")]
			if canopy_only:greens=[Color("#3e624a"),Color("#4f7855"),Color("#719165"),Color("#a6bd7d")]
			for i in 4:greens[i].a=foliage_alpha
			var outline:=Color("#1a302a",foliage_alpha)
			for level in 4:
				var yy := y - height + level * 8
				var width := 3 + level * 5 + v
				for j in 7:
					var w := width + j
					px(x - w, yy + j * 2, w * 2 + 1, 2, outline)
					if j > 0 and j < 6:
						px(x - w + 2, yy + j * 2, w * 2 - 4, 2, greens[1 if j > 3 else 2])
						px(x - w + 3, yy + j * 2, maxi(2, w - 5), 1, greens[3])
				px(x + width + 1, yy + 10, 3, 3, greens[0])
		1:
			oval(p, 12, 6, SHADE)
			px(x - 9, y - 12, 18, 13, INK)
			px(x - 7, y - 16 - v * 2, 12, 16 + v * 2, Color("#536563"))
			px(x - 5, y - 17 - v * 2, 8, 3, Color("#78897c"))
			px(x + 4, y - 10, 5, 9, Color("#394d4a"))
			px(x - 7, y - 6, 5, 2, Color("#6d856a"))
			px(x - 1, y - 11, 2, 4, Color("#303d3e"))
		2:
			var grass := Color("#6e8d60") if v >= 2 else Color("#526f50")
			px(x - 3, y - 5, 1, 4, grass)
			px(x - 2, y - 3, 2, 2, grass)
			px(x, y - 7, 1, 6, grass)
			px(x + 2, y - 4, 1, 3, grass)
		3:
			var cap := Color("#dca369") if v >= 2 else Color("#9688b1")
			px(x - 1, y - 5, 1, 5, Color("#b1a98d"))
			px(x - 3, y - 8, 5, 3, cap)
			px(x - 2, y - 9, 3, 1, cap.lightened(0.27))
			px(x + 4, y - 4, 3, 2, cap.darkened(0.22))

func draw_chest(p: Vector2, chest: Dictionary) -> void:
	if not PhoneFrame.bounds.grow(20).has_point(p):
		return
	oval(p, 13, 6, SHADE)
	if is_same(chest,game.pinned_site):
		var tip := p+Vector2(0,-26+roundf(sin(game.clock*4)))
		var marker := PackedVector2Array([tip+Vector2(-4,-4),tip,tip+Vector2(4,-4)])
		draw_polyline(marker,INK,4)
		draw_polyline(marker,GOLD,2)
	if chest.kind=="archive":
		var searched: bool = chest.open and game.site_phase(chest)>=0.28
		px(p.x-10,p.y-18,20,17,INK)
		px(p.x-8,p.y-16,16,13,Color("#62464d"))
		for y in [-17,-9,-2]:
			px(p.x-11,p.y+y,22,2,Color("#a6795f"))
		for i in (2 if searched else 5):
			var x := p.x-7+i*3
			var y := p.y-15+(i%2)
			px(x,y,2,5,Color("#b3949f") if searched else game.SITE_STYLE.archive.color)
			px(x,y+1,2,1,Color("#efddb9"))
		if not searched:
			px(p.x-6,p.y-6,10,3,Color("#efd8af"))
			px(p.x-2,p.y-7,2,5,Color("#ac648c"))
		return
	if chest.kind=="crystal":
		var tint: Color = shard_colors.get(chest.tag,game.SITE_STYLE.crystal.color)
		var broken: bool = chest.open and game.site_phase(chest)>=game.QUARRY_STRIKE
		px(p.x-9,p.y-4,18,5,INK)
		for i in 3:
			var x := p.x-8+i*6
			var h := (4+i%2) if broken else [12,19,10][i] as int
			var y := p.y-h
			px(x+1,y,3,h-2,INK)
			px(x,y+3,5,maxi(2,h-5),INK)
			px(x+1,y+2,3,maxi(1,h-5),tint.darkened(0.55) if broken else tint)
			if not broken:
				px(x+1,y+3,1,h-7,tint.lightened(0.65))
		return
	if not chest.open:
		oval(p, 22, 11, Color(0.93, 0.57, 0.21, 0.17))
		px(p.x - 9, p.y - 13, 18, 15, INK)
		px(p.x - 8, p.y - 12, 16, 5, Color("#b97846"))
		px(p.x - 8, p.y - 6, 16, 6, Color("#77523b"))
		for x in [-6, 5]:
			px(p.x + x, p.y - 12, 2, 12, GOLD)
		px(p.x - 2, p.y - 7, 4, 4, Color("#ffedb3"))
		var bob := roundf(sin(game.clock * 3) * 2)
		px(p.x - 1, p.y - 22 + bob, 3, 3, GOLD)
	else:
		var t := 1.0
		if game.chest_notice_left>0 and is_same(chest,game.chest_receipt.chest):
			t = clampf((game.CHEST_NOTICE-game.chest_notice_left)/0.18,0,1)
		var lid := p.y-12-roundf(5*sin(t*PI/2))
		px(p.x-9,lid,18,7,INK)
		px(p.x-8,lid+1,16,4,Color("#957350"))
		for x in [-6,5]:
			px(p.x+x,lid+1,2,4,GOLD)
		px(p.x - 10, p.y - 10, 20, 11, INK)
		px(p.x - 8, p.y - 9, 16, 3, Color("#443a31"))
		px(p.x - 8, p.y - 4, 16, 4, Color("#827051"))

func draw_chest_prize() -> void:
	var receipt: Dictionary = game.chest_receipt
	var chest: Dictionary = receipt.chest
	var t: float = game.site_phase(chest)
	if t>=1:
		return
	var lid := at(chest.p)-Vector2(0,12)
	var pouch := at(game.player if game.player.distance_to(receipt.hand)<game.LOOT_RADIUS else receipt.hand)-Vector2(0,11)
	if chest.shards>0:
		var start: float = game.QUARRY_STRIKE if chest.kind=="crystal" else 0.28
		if t>=start:
			var progress := smoothstep(start,1,t)
			var ink: Color = shard_colors[chest.tag]
			for i in chest.shards:
				var fan: float = (i-(chest.shards-1)*0.5)*8
				var chip := (lid.lerp(pouch,progress)+Vector2(fan,-14-i%2*4)*sin(progress*PI)).round()
				draw_line(chip-Vector2(2,-2),chip+Vector2(2,-2),INK,4)
				draw_line(chip-Vector2(1,-1),chip+Vector2(2,-2),ink,2)
	if receipt.slot>=0 and is_same(game.bag[receipt.slot],chest.item):
		var hand := at(receipt.hand)-Vector2(0,15)
		var token := (lid.lerp(hand,smoothstep(0,1,t))-Vector2(0,13*sin(t*PI))).round()
		draw_seal_token(token,game.BLUEPRINTS[chest.item.id].color)
	if chest.recipe!="":
		var note := (lid+Vector2(7+t*4,-7-13*sin(t*PI/2))).round()
		if chest.kind=="archive":
			if t<0.28:
				return
			var slide := smoothstep(0.28,1,t)
			note = ((lid+Vector2(0,6)).lerp(pouch,slide)-Vector2(0,12*sin(PI*slide))).round()
		px(note.x-3,note.y-4,7,8,INK)
		px(note.x-2,note.y-3,5,6,Color("#f8d997"))
		px(note.x-1,note.y,3,1,Color("#83674f"))

func draw_sap(points:PackedVector2Array,t:float)->void:
	var juice:=Color("#84e5ed",minf(1,(1-t)*4))
	var bark:=Color("#639471",juice.a)
	for i in [0,2]:
		var a:=at(points[i])
		var b:=at(points[i+1])
		var dir:=(b-a).normalized()
		if dir==Vector2.ZERO:dir=Vector2.RIGHT
		var mid:=(a.lerp(b,.5)+dir.orthogonal()*4).round()
		var twig:=PackedVector2Array([a.round(),mid,b.round()])
		draw_polyline(twig,bark,2)
		for side in [-1,1]:
			var base:Vector2=mid-dir*side*2
			draw_line(base.round(),(base-dir*5+dir.orthogonal()*side*6).round(),bark)
		var bead:=a.lerp(mid,t*2) if t<.5 else mid.lerp(b,t*2-1)
		draw_rect(Rect2(bead.round()-Vector2.ONE,Vector2(3,2)),juice)
		var stem:=at(points[1 if i==0 else 2])
		for side in [-1,1]:
			var leaf:=stem+Vector2(7*side,-4)
			draw_colored_polygon(PackedVector2Array([stem,leaf+Vector2(-2*side,-3),leaf+Vector2(3*side,-2),leaf]),bark.lightened(.25))
	var tip:=at(points[3])-Vector2(0,4+13*t)
	draw_line(tip.round(),(tip+Vector2(0,5)).round(),juice,2)

func mote_lift(mote: Dictionary) -> float:
	var age := clampf((game.clock-float(mote.get("born",-1.0)))/0.32,0,1)
	return 6-roundf(sin(game.clock*4.8+mote.p.x*0.09)-sin(age*PI)*8)

func draw_mote(p: Vector2, mote: Dictionary) -> void:
	var shard: bool = mote.tag!=""
	var c: Color = shard_colors.get(mote.tag,Color("#63d8ff"))
	oval(p,5,2,Color(c,0.22))
	var y := p.y-mote_lift(mote)
	if mote.has("pull_dir"):
		var tail: Vector2 = (game.project(mote.p)-game.project(mote.p+mote.pull_dir)).normalized()
		var center := Vector2(p.x,y)
		draw_line((center+tail*3).round(),(center+tail*9).round(),Color(c,0.6),2)
		draw_circle((center+tail*12).round(),1,Color(c,0.4))
	if shard:
		var a := Vector2(p.x,y)
		draw_colored_polygon(PackedVector2Array([a+Vector2(-5,5),a+Vector2(-3,-2),a+Vector2(5,-6),a+Vector2(3,2)]),INK)
		draw_colored_polygon(PackedVector2Array([a+Vector2(-3,3),a+Vector2(-2,-1),a+Vector2(3,-4),a+Vector2(2,1)]),c)
		draw_line(a+Vector2(-2,2),a+Vector2(2,-2),c.lightened(0.65),1)
		px(p.x+5,y-6,2,1,GOLD)
	else:
		var r := 2+floori((mote.amount-3)/3.0)
		px(p.x-r-1,y-r+1,2*r+3,2*r-1,INK)
		px(p.x-r+1,y-r-1,2*r-1,2*r+3,INK)
		px(p.x-r,y-r+1,2*r+1,2*r-1,c)
		px(p.x-r+1,y-r,2*r-1,2*r+1,c)
		px(p.x-1,y-1,2,1,Color.WHITE)

func draw_drop(p: Vector2, item: Dictionary) -> void:
	var c: Color = game.BLUEPRINTS[item.id].color
	oval(p, 11, 5, Color(c, 0.18))
	var y := p.y-7+roundf(2*sin(game.clock*4))
	if game.recent_chest_item(item) and game.chest_receipt.slot<0:
		var t := clampf((game.CHEST_NOTICE-game.chest_notice_left)/game.CHEST_LIFT,0,1)
		y -= roundf(14*sin(t*PI)+5*(1-t))
	draw_seal_token(Vector2(p.x,y),c)

func draw_seal_token(center: Vector2, c: Color) -> void:
	px(center.x-3,center.y-3,7,7,INK)
	px(center.x-2,center.y-2,5,5,c)
	px(center.x-1,center.y-2,1,2,Color("#fff1bb"))

func draw_wall(p: Vector2, item: Dictionary) -> void:
	if stage!=null:
		draw_rect(Rect2(p-Vector2(6,24),Vector2(12,3)),INK)
		draw_rect(Rect2(p-Vector2(5,23),Vector2(10*clampf(item.hp/item.max_hp,0.,1.),1)),GOLD)
		return
	var w := 12.0
	var h := 9.0
	var x := p.x - w / 2
	var y := p.y - h / 2
	var age:float=game.clock-item.born if item.has("born") else game.WALL_LIFE-item.ttl
	var rise := roundf(2+11*smoothstep(0,0.22,age))
	var top := y-rise
	px(x + 2, y + 1, w + 3, h + 2, SHADE)
	if item.get("metal",false):
		px(x,top,w,h+rise,Color("#293638"))
		px(x+1,top+1,w-2,h+rise-2,Color("#777d72"))
		px(x+2,top+1,w-4,3,Color("#c6ccb4"))
		px(x+1,top+4,2,h+rise-5,Color("#a8aea2"))
		px(x+1,y+h-4,w-2,2,Color("#424f51"))
		for side in [2,8]:
			px(x+side,top+5,2,2,item.color)
	else:
		px(x,top,w,h+rise,Color("#342e29"))
		px(x+1,top+1,w-2,h-1,Color("#b79a6d"))
		px(x+1,top+h,w-2,maxf(1,rise-1),Color("#866247"))
		px(x+2,top+2,w-4,1,item.color)
		px(x+4,top+6,2,minf(8,rise),Color("#5c4b3d"))
	if item.hp < item.max_hp * 0.55:
		px(x+w-5,top+6,2,minf(10,rise),INK)
	px(p.x-5,top-5,10,3,INK)
	var ratio := clampf(item.hp / item.max_hp, 0, 1)
	px(p.x-4,top-4,ceilf(8*ratio),1,TEAL if ratio>=0.55 else GOLD)

func flight_height(left: float) -> float:
	return roundf(10*smoothstep(0,0.16,game.FLIGHT_TIME-left)*smoothstep(0,0.22,left))

func draw_veil_sight(world: Vector2, ink: Color) -> void:
	for i in 16:
		var a := TAU*i/16
		var b := a+TAU/42
		draw_line(at(world+Vector2.from_angle(a)*game.Details.VEIL_SIGHT),at(world+Vector2.from_angle(b)*game.Details.VEIL_SIGHT),ink)

func draw_mantle(p:Vector2,face:int,t:float,moving:bool) -> void:
	var neck:=p+Vector2(-2*face,-19)
	for j in 2:
		var strip:=PackedVector2Array()
		for i in 7:
			var x:=i*(2.7 if moving else 1.6)
			var y:=i*(0.3 if moving else 0.85)+sin(t*6.4-i*0.86+j)*i*.52+j*1.5
			strip.append((neck+Vector2(-face*x,y)).round())
		draw_polyline(strip,INK,4 if j==0 else 3)
		draw_polyline(strip,Color("#d45941") if j==0 else Color("#8d3d57"),2)
	var flick:=int(t*9)%4
	var crest:=p+Vector2(-face*2,-30)
	draw_polyline(PackedVector2Array([crest,crest+Vector2(-face*(2+flick),-3),crest+Vector2(-face*(4+flick),-4-flick)]),Color("#78e8cf"),2)

func strider_pose(moving:bool,cycle:float,lift:float,running:bool) -> Array:
	var pose:=HERO.duplicate()
	if lift>2:
		pose[13]="..oTTTo..oTTo..."
		pose[14]=".osso....oTo...."
		pose[15]=".ooo.....oo....."
	elif moving:
		var frame:=posmod(floori(cycle*1.27),8)
		var shin:=["...oTo...oTo....","..oso....oTTo...","..oso.....oso...","...oso...oTo....","....oTo.oTo.....",".....ososo......",".....oTTToo.....","....oTo..oTo...."]
		var boot:=["..oooo...oooo...",".oooo.....ooo...",".ooo......oooo..","..oooo...ooo....","...ooo..oooo....","....ooooo.......","....ooo.ooo.....","...ooo...oooo..."]
		pose[14]=shin[frame]
		pose[15]=boot[frame]
		if running:pose[12]=".oTTTRRRTTo....."
	return pose

func draw_wind_wings(body:Vector2,face:int,clock:float,lift:float) -> void:
	var back:=body-Vector2(face*2,20)
	var beat:=sin(clock*5.5)
	for side in [-1,1]:
		var shoulder:=back+Vector2(side*4,0)
		for k in 3:
			var reach:float=(32-k*6)*(0.70+0.30*lift/10)
			var base:=shoulder+Vector2(side*(2+k),k*2)
			var bend:=base+Vector2(side*(10-k),-7+k*1.5)
			var tip:=base+Vector2(side*reach,-12-8*beat+5*k)
			var lower:=bend+Vector2(side*2,3)
			draw_colored_polygon(PackedVector2Array([base,bend,tip,lower]),Color("#64aa9c") if k==0 else Color("#a4dbc0"))
			draw_line(bend,tip,Color("#effbd9"),1)

func draw_master_clock(p:Vector2) -> void:
	var focus:int=game.clock_slot
	if game.casts[focus]<=0 or not game.clock_candidate(focus):return
	var live:Array[int]=[]
	for i in 4:
		if game.casts[i]<=0 or not game.clock_candidate(i):continue
		var item:Dictionary=game.sealed if i==3 else game.slots[i]
		if not game.coop.field_pending.has(item.get("uid","")):live.append(i)
	if live.size()<2 or focus not in live:return
	var ink:=Color("#92dfda")
	var rim:=Vector2(28,12)
	var chosen:Dictionary=game.Catalog.describe(game.sealed if focus==3 else game.slots[focus])
	var angle:float=-TAU*game.casts[focus]/maxf(0.01,chosen.cd)-PI/2
	for k in 12:
		var dir:=Vector2.from_angle(TAU*k/12.0-PI/2)
		var edge:=p+dir*rim
		draw_line(edge.round(),(edge-dir*Vector2(3,2)).round(),ink if k%3==0 else Color(ink,0.7),1)
		draw_line((p+dir.rotated(0.07)*rim).round(),(p+dir.rotated(0.43)*rim).round(),Color(ink,0.35),1)
	for i in live:
		var pin:=(p+Vector2.from_angle(TAU*i/4.0-PI/2)*rim).round()
		draw_rect(Rect2(pin-Vector2(2,2),Vector2(4,4)),chosen.color if i==focus else ink,i==focus,-1 if i==focus else 1)
	for offset in 4:
		var a:=angle-offset*0.14
		var end:=p+Vector2.from_angle(a)*(rim-Vector2(4,2))
		draw_line(p.round(),end.round(),Color(chosen.color,1.0-offset*.24),2 if offset==0 else 1)

func draw_hero(p: Vector2) -> void:
	var lift := flight_height(game.wing_pose_time())
	if stage==null:oval(p + Vector2(0, 1), 12-lift*0.3, 5-lift*0.10, SHADE)
	if game.passive_totals.get("clock_rank",0)==9:draw_master_clock(p)
	var bob := int(game.walking and sin(game.stride*2) > 0)
	var hit: float = game.flinch/game.FLINCH_SPAN
	var light := Color("#95ddd0").lerp(Color("#ffe0bd"),hit)
	var covered: bool = game.veil_left()>0
	var revealed := false
	if covered:
		for foe in game.enemies:
			if game.sees_player(foe,true) and game.enemy_lure(foe).is_empty():
				revealed = true
				var dir_to: Vector2 = game.player.direction_to(foe.p)
				var tip: Vector2 = game.player+dir_to*game.Details.VEIL_SIGHT
				draw_polyline(PackedVector2Array([at(tip-dir_to.rotated(0.7)*6),at(tip),at(tip-dir_to.rotated(-0.7)*6)]),Color("#ffd29b"),2)
		draw_veil_sight(game.player,Color("#f19a71") if revealed else Color("#b7a5d8aa"))
	var running: bool = game.walking and game.sprint_left>0 and game.fly_left<=0
	var pose := strider_pose(game.walking,game.stride,lift,running)
	var t: float = 1.0-game.gesture/game.gesture_span
	var accent := sin(PI*t)
	var face: int = game.gesture_face if game.gesture > 0 else game.facing
	var dir: Vector2 = game.gesture_dir
	var body := p - Vector2(0,bob+lift)
	var site := {}
	var phase := 1.0
	if game.chest_notice_left>0 and game.gesture<=0 and hit<=0 and game.extraction<=0 and not game.walking and lift==0:
		site = game.chest_receipt.chest
		phase = game.site_phase(site)
		if phase<1 and game.player.distance_to(site.p)<game.LOOT_RADIUS:
			var dx: float = at(site.p).x-p.x
			if absf(dx)>1:
				face = 1 if dx>0 else -1
			body += Vector2(face*2,2)*sin(PI*phase)
		else:
			site = {}
	if hit>0:
		var recoil := sin((1-hit)*PI)
		body += (game.impact_dir*4*recoil+Vector2(0,2*recoil)).round()
	if game.gesture > 0 and game.gesture_kind!="basic":
		match game.gesture_kind:
			"shot": body -= (dir * (1.0-t)*3).round()
			"plant": body.y += roundf(4*accent)
			"gather": body.y -= roundf(2*accent)
			"conduct": body.y -= roundf(2*accent)
			"launch": body += (dir*accent*4).round()
			"fold": draw_fold(p,false)
	if running:
		body += (game.walk_heading*3).round()
	if lift>0:
		if game.wing.get("mode","")=="upkeep":draw_wind_wings(body,face,game.clock,lift)
		var spread := 6+lift*0.8
		var center := body-Vector2(0,2)
		for side in [-1,1]:
			var thread := PackedVector2Array()
			for k in 7:
				var a: float = game.gait_clock*7+side*PI/2+k*0.25
				thread.append((center+Vector2(cos(a)*spread,sin(a)*3-k*0.45)).round())
			draw_polyline(thread,Color("#a9e1db") if side==1 else Color("#70b8c1"),1)
	if game.shield_flash > 0:
		var life: float = game.shield_flash/0.24
		if game.stone_flared:
			draw_arc(body-Vector2(0,14),17,0,TAU,7,Color(Color("#f3cc94"),life),2)
		if game.blood_flared:
			for i in 3:
				var a := TAU*i/3.0+life
				draw_arc(body-Vector2(0,14),15+(1-life)*3,a,a+1.3,8,Color(Color("#ff99ab"),life),2)
	if stage==null:draw_mantle(body,face,game.gait_clock,running or game.walking)
	var coat := Color("#334a64")
	if covered:
		coat = Color("#604968") if revealed else Color("#494364")
		light = Color("#ccbbec").lerp(light,hit)
	if stage==null:sprite(pose, {"o": INK, "T": coat.lerp(Color("#e2a49b"),hit*0.65), "t": light, "S": Color("#eecc9d"), "s": Color("#bf875e"), "R": Color("#ad4e39"), "r": Color("#f39254")}, body, face, 2)
	if covered:
		var eye := body-Vector2(0,38)
		var lid := PackedVector2Array([eye+Vector2(-6,0),eye+Vector2(-3,2),eye+Vector2(3,2),eye+Vector2(6,0)])
		draw_polyline(lid,INK,4)
		draw_polyline(lid,Color("#ffc78c") if revealed else Color("#d8c8f7"),2)
		if revealed:
			draw_polyline(PackedVector2Array([eye+Vector2(-6,0),eye+Vector2(-2,-3),eye+Vector2(2,-3),eye+Vector2(6,0)]),Color("#ffc78c"),2)
			px(eye.x-1,eye.y-1,3,3,Color("#ff8567"))
	if not site.is_empty():
		draw_site_hand(body,site,phase,face)
	if game.extraction>0:
		var progress: float = 1-game.extraction/game.EXTRACT_TIME
		var center := body-Vector2(0,17+roundf(4*progress))
		for side in [-1,1]:
			var palm := center+Vector2(side*(8-3*progress),0)
			draw_cast_hand(body+Vector2(side*5,-11),palm)
		draw_arc(center,3+2*progress,game.clock*3,game.clock*3+PI*1.6,9,TEAL,1)
	if hit>0 and game.impact_dir!=Vector2.ZERO:
		var ray: Vector2 = -game.impact_dir
		var rim := body-Vector2(0,15)+ray*(15+3*(1-hit))
		var side := ray.orthogonal()
		draw_polyline(PackedVector2Array([(rim+ray*4-side*5).round(),rim.round(),(rim+ray*4+side*5).round()]),Color(Color("#ff9a84"),hit),2)
	if game.recovery_glow>0:
		draw_recovery(body)
	if game.well_glow>0:
		var alpha: float = game.well_glow/game.RECOVER_SPAN
		for i in 3:
			var s := fposmod(game.clock*1.6+i/3.0,1)
			var drop := body+Vector2((i-1)*(9-4*s),-3-s*14)
			px(drop.x,drop.y,2,3,Color(Color("#a6eff7"),alpha*sin(PI*s)))
		var ripples := PackedVector2Array()
		for i in 13:
			var angle := PI*(0.12+i/16.0)
			ripples.append((p+Vector2(cos(angle)*12,sin(angle)*4)).round())
		draw_polyline(ripples,Color(Color("#a6eff7"),alpha*0.8),1)
	if game.blood_shield>0:
		var beads := ceili(4.0*game.blood_shield/game.Catalog.Program.BLOOD_SHIELD.capacity)
		for i in beads:
			var angle: float = game.clock*2+TAU*i/maxi(4,beads)
			var bead := body+Vector2(cos(angle)*14,-12+sin(angle)*6)
			px(bead.x-2,bead.y-1,4,4,Color("#af4058"))
			px(bead.x-1,bead.y-2,2,3,Color("#ffc1b4"))
	if game.gesture > 0 and game.gesture_kind!="basic":
		var elbow := body+Vector2(3*face,-14)
		var palm := elbow+dir*(6+9*(1-t))
		match game.gesture_kind:
			"plant":
				palm = elbow+Vector2(face*(5+accent*3),-9+15*accent)
				if t < 0.8:
					var foot := p+Vector2(face*7,-1)
					draw_line(foot,foot+Vector2(face*(3+10*t),0),Color(game.gesture_color,1-t),2)
			"gather":
				for side in [-1,1]:
					var tip := body+Vector2(side*(10-6*accent),-14-4*accent)
					draw_cast_hand(body+Vector2(side*5,-12),tip)
				draw_arc(body-Vector2(0,18),3+5*(1-t),-PI*t,PI*(1.6-t),12,game.gesture_color)
			"sweep":
				var turn := dir.rotated(lerpf(-1.1,0.7,t)*face)
				palm = elbow + turn*13
				draw_arc(elbow,13,turn.angle()-0.5,turn.angle(),5,game.gesture_color)
			"conduct":
				palm = body+conductor_hand(dir,face,t)
				var back := body+Vector2(-face*8,-15+4*accent)
				draw_cast_hand(body+Vector2(-face*4,-12),back)
				var spark := dir.orthogonal()
				for side in [-1,1]:
					var tip: Vector2 = palm+spark*side*6*(1-t)
					draw_line(tip.round(),(tip+dir*3-spark*side*2).round(),game.gesture_color)
			"launch": palm = elbow-dir*(5+accent*5)
		if game.gesture_kind not in ["gather","fold"]:
			draw_cast_hand(elbow,palm)
	px(p.x - 1, p.y - 39 - lift, 3, 2, TEAL)

func draw_recovery(body: Vector2) -> void:
	var t: float = clampf(1-game.recovery_glow/game.RECOVER_SPAN,0,1)
	for i in 3:
		var side := -1 if i%2==0 else 1
		if game.recovery_kind=="blood":
			var chest := body+Vector2(0,-14)
			var tip := chest+Vector2(side*(16-12*t),(i-1)*9-4*sin(PI*t))
			var tail := tip+Vector2(side*4,(i-1)*3)
			draw_line(tail.round(),tip.round(),Color(Color("#f2879d"),1-t),2)
			px(tip.x-1,tip.y-1,2,2,Color(Color("#ffe2d9"),1-t))
		elif game.recovery_kind=="bud":
			var leaf := body+Vector2(side*((13+i*2)*(1-t)), -5-13*t-i*2)
			var c := Color(Color("#b9df84"),1-t*t)
			draw_line(leaf.round(),(leaf+Vector2(side*4,-3)).round(),c,2)
			px(leaf.x,leaf.y,2,2,Color(Color("#ffe4a2"),1-t))
		else:
			var cross := body+Vector2((i-1)*12,-9-15*t-(5 if i==1 else 0))
			var c := Color(Color("#acf5b9"),1-t*t)
			px(cross.x-1,cross.y-3,2,6,c)
			px(cross.x-3,cross.y-1,6,2,c)

func draw_site_hand(body: Vector2, site: Dictionary, t: float, face: int) -> void:
	var shoulder := body+Vector2(face*4,-15)
	var contact := at(site.p)-Vector2(0,11)
	var palm := shoulder.move_toward(contact,5+9*sin(PI*t)).round()
	if site.kind=="crystal":
		var high := shoulder+Vector2(face*10,-18)
		var parked := shoulder+Vector2(face*8,-6)
		var head := parked.lerp(high,smoothstep(0,0.24,t))
		head = head.lerp(contact,smoothstep(0.24,game.QUARRY_STRIKE,t))
		head = head.lerp(parked,smoothstep(0.54,0.96,t)).round()
		palm = shoulder.lerp(head,0.46).round()
		var axis := palm.direction_to(head)
		var cross := axis.orthogonal()*5
		draw_line(palm-axis*3,head,INK,4)
		draw_line(palm-axis*3,head,Color("#b68a5c"),2)
		draw_polyline(PackedVector2Array([head-cross-axis*2,head,head+cross-axis*2,head+cross*1.3-axis*4]),Color("#ced8d0"),3)
	elif site.kind=="archive":
		palm = shoulder.lerp(contact,0.86*smoothstep(0,0.28,t)*(1-smoothstep(0.30,0.82,t))).round()
	draw_line(shoulder,palm,INK,5)
	draw_line(shoulder,palm,Color("#478d80"),3)
	px(palm.x-1,palm.y-1,3,3,Color("#eecc9d"))

func draw_cast_hand(elbow: Vector2, palm: Vector2) -> void:
	draw_line(elbow.round(),palm.round(),INK,5)
	draw_line(elbow.round(),palm.round(),game.gesture_color.darkened(0.28),3)
	draw_rect(Rect2(palm.round()-Vector2(2,2),Vector2(4,4)),game.gesture_color.lightened(0.4))

func draw_fold(foot: Vector2, departing: bool) -> void:
	var life: float = game.gesture/game.gesture_span
	var half := roundf(2+7*(life if departing else 1-life))
	var center := foot-Vector2(0,16)
	var tint := Color(game.gesture_color, minf(1,life*2))
	if not departing:
		var radius := 5+14*(1-life)
		draw_line(foot-Vector2(radius,0),foot-Vector2(radius*0.55,0),tint,2)
		draw_line(foot+Vector2(radius*0.55,0),foot+Vector2(radius,0),tint,2)
	for side in [-1,1]:
		var x: float = side*half
		draw_polyline(PackedVector2Array([center+Vector2(0,-17),center+Vector2(x,-8),center+Vector2(x,8),center+Vector2(0,16)]),tint,2)

func draw_briars(world: Vector2, radius: float, stage: float, grown: bool) -> void:
	var tint := Color("#d6a17f") if grown else Color("#edba72")
	var center := at(world)
	oval(center,radius,radius*game.FLAT.y,Color(tint,0.12))
	aim_ring(world,radius,Color(tint,0.80))
	for i in 12:
		var angle := i*TAU/12.0
		var foot := at(world+Vector2.from_angle(angle)*radius*(0.78 if grown else 1.0-0.68*stage))
		if grown:
			var tip := foot+Vector2(3 if i%2 else -3,-7)*stage
			draw_polyline(PackedVector2Array([foot-Vector2(3,0),tip.round(),foot+Vector2(1,0)]),tint,2)
		else:
			px(foot.x-1,foot.y-1,3,3,tint)

func draw_rift(foe: Dictionary) -> void:
	var fold: Dictionary = foe.rift
	var p := at(fold.exit)
	var source := at(fold.origin)
	var t := clampf(1.0-fold.left/(game.RIFT_STRIKE if fold.arrived else game.RIFT_WIND),0,1)
	var ink := Color("#ffc18c") if fold.arrived else Color("#b6a1f1")
	var radius: float = game.RIFT_RADIUS
	aim_ring(fold.exit,radius,ink,fold.arrived)
	if not fold.arrived:
		draw_dashed_line(source,p,Color(ink,0.46),1,3)
		oval(source,10,4,Color(ink,0.42))
	else:
		aim_ring(fold.exit,maxf(2,radius*(1-t)),Color("#ffdec6"))
	for i in 4:
		var ray := Vector2.from_angle(i*TAU/4)
		var rim := at(fold.exit+ray*radius)
		draw_line(rim,at(fold.exit+ray*(radius-4)),ink,2)
	var w := 2+4*t if not fold.arrived else 6*(1-t)
	var h := 8+13*t if not fold.arrived else 21*(1-t)
	var points := PackedVector2Array([p,p+Vector2(-w,-h*0.5),p+Vector2(1,-h),p+Vector2(w,-h*0.5)])
	if h>1:
		draw_colored_polygon(points,Color(INK,0.90))
		points.append(p)
		draw_polyline(points,ink,2)

func draw_lord_strike(foe: Dictionary) -> void:
	var rule: Dictionary = game.lord_attack(foe)
	var middle: float = (rule.inner+rule.outer)*0.5
	var t := clampf(1.0-foe.charge/rule.wind,0,1)
	var c := Color("#ffb561") if rule.inner==0 else Color("#ed8d88")
	var center: Vector2 = foe.get("strike_center",foe.p)
	var pos := at(center)
	draw_set_transform(pos,0,Vector2(1,game.FLAT.y))
	if foe.charge<=0:
		var left := clampf(foe.get("recovery",0.0)/game.LORD_RECOVERY,0,1)
		var tip: float = lerpf(middle,rule.outer,1-left*left)
		for i in 12:
			var dir := Vector2.from_angle(TAU*i/12)
			var heel: Vector2 = dir*(rule.inner+5+(i%3)*3)
			var knee := dir*((heel.length()+tip)*0.5)+dir.orthogonal()*(3 if i%2==0 else -3)
			var crack := PackedVector2Array([heel,knee,dir*tip])
			draw_polyline(crack,Color(INK,left),3)
			draw_polyline(crack,Color(c.lightened(0.25),left*left),1)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		return
	if rule.inner==0:
		draw_circle(Vector2.ZERO,rule.outer,Color(c,0.12+0.20*t))
	else:
		draw_arc(Vector2.ZERO,middle,0,TAU,73,Color(c,0.12+0.20*t),rule.outer-rule.inner)
		draw_arc(Vector2.ZERO,rule.inner,0,TAU,65,c,1)
	draw_arc(Vector2.ZERO,rule.outer,0,TAU,65,c,2)
	var rim: float = lerpf(rule.inner+2,rule.outer-2,t)
	draw_arc(Vector2.ZERO,rim,0,TAU,65,Color(c.lightened(0.5),0.9),2)
	for i in 12:
		var dir := Vector2.from_angle(TAU*i/12)
		draw_line(dir*(rule.outer-4-3*t),dir*(rule.outer-1),c,2)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var escape: int = game.lord_escape(foe,game.player)
	if escape!=0:
		var hero := at(game.player)
		var dir := pos.direction_to(hero)*signf(escape)
		if dir.is_zero_approx():
			dir = Vector2.RIGHT
		var tip := hero+dir*19
		var tail := tip-dir*7
		var arrow := PackedVector2Array([tail+dir.orthogonal()*4,tip,tail-dir.orthogonal()*4])
		draw_polyline(arrow,INK,4)
		draw_polyline(arrow,Color("#ffe4a1"),2)

func foe_color(enemy: Dictionary) -> Color:
	if enemy.has("species"):
		return game.BiomeFoes.FORMS[enemy.species].color
	if enemy.get("boss",false):
		return Color("#cc605c") if enemy.get("awakened",false) else Color("#bc6548")
	return FOE_COLORS[enemy.kind]

func foe_palette(color: Color, bright: Color) -> Dictionary:
	return {"o":INK,"b":color,"B":bright,"R":Color("#8c404c"),"r":Color("#e79779"),"Y":Color("#ffe388"),"O":Color("#543e55")}

func draw_defeat(p: Vector2, fallen: Dictionary) -> void:
	var t := clampf(fallen.age/fallen.span,0,1)
	var fade := 1.0-smoothstep(0.50,1.0,t)
	var color := foe_color(fallen)
	var palette := foe_palette(color,color.lightened(0.36))
	for key in palette:
		palette[key] = Color(palette[key].lerp(GOLD,0.4*(1-smoothstep(0,0.22,t))),fade)
	var rows: Array = game.BiomeFoes.FORMS[fallen.species].rows if fallen.has("species") else (LORD if fallen.boss else FOE_BODIES[fallen.kind])
	var s := 3 if fallen.boss else 2
	var face: int = fallen.face
	var fall := smoothstep(0.0,0.68,t)
	oval(p,12+3*fall,4,Color(SHADE,0.45*fade))
	if fallen.boss or fallen.kind==4:
		draw_set_transform(p,0,Vector2(1+0.18*fall,1-0.72*fall))
		sprite(rows,palette,Vector2.ZERO,face,s)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		for i in 6:
			var x := (-1 if i%2 else 1)*(7+(i+1)*4*fall)
			px(p.x+x,p.y-2-(3+i)*sin(t*PI),3,2,Color(color.lightened(0.3),fade))
	elif fallen.kind in [2,3,6,7,8]:
		# Bands lift at different speeds so the original silhouette separates from the ground.
		for band in 3:
			var start := floori(rows.size()*band/3.0)
			var end := floori(rows.size()*(band+1)/3.0)
			var drift := Vector2(face*(1 if band%2 else -1)*fall*(2+band),-(rows.size()-end)*s-(3-band)*fall*5)
			sprite(rows.slice(start,end),palette,p+drift.round(),face,s)
	else:
		draw_set_transform(p-Vector2(face*5*fall,0),-face*fall*1.20,Vector2(1,1-0.22*fall))
		sprite(rows,palette,Vector2.ZERO,face,s)
		draw_set_transform_matrix(Transform2D.IDENTITY)

func draw_guise(p:Vector2,form:Dictionary,face:int,moving:bool) -> void:
	var world:Vector2=game.unproject(p+game.camera.round())
	match form.get("aspect","foe"):
		"prop":draw_prop(p,form);return
		"chest":draw_chest(p,form);return
		"gate":draw_gate(p,-2);return
		"pool":draw_pool(p,false);return
		"stone":draw_waystone(p);return
		"drop":draw_drop(p,form);return
		"mote":draw_mote(p,{"tag":form.tag,"amount":5,"p":world});return
		"wall":draw_wall(p,{"hp":18,"max_hp":18,"metal":form.metal,"color":GOLD,"ttl":1});return
		"ally":draw_mantle(p,face,game.clock,moving);sprite(strider_pose(moving,game.clock*10,0,false),{"o":INK,"T":Color("#264e72"),"t":Color("#7cd8f4"),"S":GOLD,"s":GOLD,"R":TEAL,"r":TEAL},p,face,2);return
		"sword":game.swords.draw_blade(self,p,1.0);return
		"device":
			match form.device:
				"beacon":draw_candelabrum(p,{"timer":0.0,"charges":3})
				"budlamp":draw_bud_lamp(p,{"p":world,"ttl":3.0,"picked":0})
				"shield":draw_zone({"p":world,"ttl":3.0,"r":game.Catalog.Program.STONE_SHIELD.radius,"stone_hp":game.Catalog.Program.STONE_SHIELD.capacity,"color":Color("#deb077")})
				"mine":draw_device(p,{"p":world,"ttl":1.0,"deployable":"mine"},GOLD)
				"lure":sprite(LURE_SHADE,{"o":INK,"D":Color("#675380"),"d":Color("#514069"),"l":Color("#ad8ccb"),"L":Color("#f2d8ff")},p,1,2)
			return
	var skin:={"kind":form.kind,"boss":form.get("boss",false),"charge":0.0,"phase":0.0,"stride":game.clock*11 if moving else 0.0,"face":face,"flash":0.0,"attack":0.0}
	if form.has("species"):skin.species=form.species
	draw_enemy(p,skin,{},true)

func draw_enemy(p: Vector2, enemy: Dictionary, medicine: Dictionary, disguised:=false) -> void:
	if stage!=null and not disguised:
		var chief:bool=enemy.get("boss",false)
		var condition:String=enemy.get("field_status","")
		if condition!="":draw_unit_control(p,condition,chief)
		if enemy.has("lance"):draw_lance_lane(enemy)
		if game.raised_shield(enemy):draw_guard_arc(enemy)
		var source:=p-Vector2(0,16)
		if enemy.has("siphon"):
			draw_dashed_line(source,at(game.player)-Vector2(0,15),Color("#91ddf2"),1,4)
		if enemy.has("glean"):
			var pickup:=at(enemy.glean.mote.p)-Vector2(0,mote_lift(enemy.glean.mote))
			draw_dashed_line(source,pickup,Color("#9acbc4"),1,3)
		if medicine.has(enemy.id):
			var target:=at(medicine[enemy.id].p)-Vector2(0,12)
			draw_dashed_line(source,target,TEAL,1,3)
		draw_foe_bars(p-Vector2(0,18 if chief else 1),enemy,medicine)
		return
	oval(p + Vector2(1, 1), 12, 5, SHADE)
	var bob := roundf(sin(game.clock * 4 + enemy.phase)*0.55 + absf(sin(enemy.get("stride",0.0)))*0.65)
	var color := foe_color(enemy)
	var boss: bool = enemy.get("boss", false)
	if boss:
		if enemy.charge > 0:
			bob = -roundf(4*(1-enemy.charge/game.lord_attack(enemy).wind))
		elif enemy.get("recovery",0.0)>0:
			bob = roundf(3*enemy.recovery/game.LORD_RECOVERY)
	var status: String = enemy.get("field_status","")
	if status=="冻结":
		bob = 0
		color = color.lerp(Color("#bad8fa"),0.6)
	var bright := color.lightened(0.32) if enemy.flash <= 0 else Color("#ffe0ab")
	if enemy.has("swing"):
		var swing: Dictionary = enemy.swing
		var facing: Vector2 = (at(enemy.p+swing.dir*5)-at(enemy.p)).normalized()
		var reach: float = 4.0 if swing.struck else -2.0*(1.0-swing.left/swing.rule.wind)
		p += (facing*reach).round()
	var body: Array = game.BiomeFoes.FORMS[enemy.species].rows if enemy.has("species") else (LORD if boss else FOE_BODIES[enemy.kind])
	sprite(body,foe_palette(color,bright),p+Vector2(0,bob),enemy.face,3 if boss else 2)
	match enemy.kind:
		13:
			var wind := clampf(1-enemy.breach.left/game.BREACH.wind,0,1) if enemy.has("breach") else 0.0
			var grip := p+Vector2(enemy.face*8,bob-11)
			var head := grip+Vector2(enemy.face*(6-9*wind),-9-10*wind)
			var follow := clampf((enemy.get("breach_impact",0.0)-game.clock)/0.20,0,1)
			head += Vector2(enemy.face*7,12)*follow
			draw_line(grip,head,INK,4)
			draw_line(grip,head,Color("#d5a66e"),2)
			px(head.x-6,head.y-3,13,6,INK)
			px(head.x-5,head.y-2,11,3,Color("#bdcad0"))
		12:
			var wind: float = 1-enemy.throw_disc.left/game.DISC.wind if enemy.has("throw_disc") else 0.0
			var hand := (p+Vector2(enemy.face*(11-4*wind),bob-12-13*wind)).round()
			draw_line(p+Vector2(enemy.face*6,-14+bob),hand,INK,4)
			if enemy.has("throw_disc") or enemy.attack<2.0:
				draw_disc(hand,wind*PI*1.7,Color("#ffbc7d"))
		11:
			var lift := 0.0
			if enemy.has("glean"):
				lift = clampf((1.0-enemy.glean.left/game.GLEAN_WIND)*5,0,1)
			var lamp := (p+Vector2(enemy.face*(12+2*lift),bob-9-12*lift)).round()
			draw_line(p+Vector2(enemy.face*6,-13+bob),lamp-Vector2(0,4),INK,3)
			px(lamp.x-4,lamp.y-4,9,9,INK)
			px(lamp.x-3,lamp.y-3,7,6,Color("#5b9c9c"))
			px(lamp.x-1,lamp.y-2,3,4,Color("#c9ffff") if enemy.has("glean") else Color("#9acbc4"))
			for y in [-5,4]:
				px(lamp.x-4,lamp.y+y,9,2,GOLD)
			if enemy.has("glean"):
				var mote: Dictionary = enemy.glean.mote
				var source := at(mote.p)-Vector2(0,mote_lift(mote))
				draw_arc(source,6,0,TAU,8,Color("#a1f2e9"),1)
				var progress: float = 1-enemy.glean.left/game.GLEAN_WIND
				for j in 4:
					var t := fmod(progress*1.8+j*0.25,1)
					var bead := (source.lerp(lamp,t)-Vector2(0,sin(PI*t)*9)).round()
					px(bead.x,bead.y,2,2,Color("#bbefdf"))
		10:
			var spindle := p+Vector2(enemy.face*11,-18+bob)
			if not enemy.has("weave"):
				spindle.y += 5
			draw_line(spindle-Vector2(0,5),spindle+Vector2(0,5),INK,4)
			for dy in [-4,4]:
				px(spindle.x-3,spindle.y+dy,7,2,GOLD)
			for dy in [-2,0,2]:
				px(spindle.x-2,spindle.y+dy,5,1,Color("#adf6da"))
		9:
			var lens := p+Vector2(0,-20+bob)
			var pupil := Vector2(enemy.face*2,0)
			if enemy.has("prism"):
				var dir: Vector2 = enemy.prism.dir.rotated(game.prism_angle(enemy.prism.t))
				pupil = (at(enemy.p+dir*6)-p).limit_length(4).round()
				if enemy.prism.t>=0:
					var tip := at(game.prism_tip(enemy.prism,game.prism_angle(enemy.prism.t)))
					var joint := p.move_toward(tip,12).round()
					draw_line(lens+pupil,joint,Color("#e9a367"),3)
					draw_line(lens+pupil,joint,Color("#fff5d2"),1)
			draw_circle(lens,5,INK)
			draw_circle(lens,4,color.lightened(0.18))
			draw_circle(lens+pupil,2,Color("#fff5d2"))
		8:
			var lift := 4 if enemy.has("rift") else 0
			for side in [-1,1]:
				var hand := p+Vector2(side*(11+lift),-12+bob-lift)
				draw_polyline(PackedVector2Array([hand+Vector2(-side*2,3),hand+Vector2(side*3,-1),hand+Vector2(side*4,-8)]),INK,4)
				draw_line(hand,hand+Vector2(side*4,-8),Color("#d6cdff"),2)
		0,1:
			if not boss:
				var blade := p+Vector2(enemy.face*8,-11+bob)
				var tip := blade+Vector2(enemy.face*(5 if enemy.kind==1 else 8),-6 if enemy.kind==1 else -11)
				if enemy.has("swing"):
					var swing: Dictionary = enemy.swing
					var fwd: Vector2 = (at(enemy.p+swing.dir*10)-at(enemy.p)).normalized()
					tip = blade+(fwd*17 if swing.struck else Vector2(-enemy.face*5,-14))
				draw_line(blade,tip.round(),INK,4)
				draw_line(blade,tip.round(),bright.lightened(0.26),2)
		2:
			var charge := clampf(1-enemy.lob.left/game.EMBER_WIND,0,1) if enemy.has("lob") else 0.0
			var gem := p+Vector2(11*enemy.face,-22+bob-roundf(charge*9))
			px(gem.x-1,gem.y,3,20,INK)
			px(gem.x,gem.y+2,1,17,Color("#a97952"))
			px(gem.x-2,gem.y-2,5,5,GOLD)
			if enemy.has("lob"):
				draw_circle(gem,2+3*charge,Color("#ff8d4b"))
				draw_circle(gem,1+charge,Color("#fff1a6"))
		3:
			var patient: Dictionary = medicine.get(enemy.get("id",-1),{})
			var mix := clampf(1-enemy.mend.left/game.MEND_WIND,0,1) if not patient.is_empty() else 0.0
			var flask := p+Vector2(enemy.face*(10+roundf(2*mix)),-10+bob-roundf(9*mix))
			px(flask.x-1,flask.y-4,3,3,INK)
			px(flask.x-3,flask.y-1,7,6,INK)
			px(flask.x-2,flask.y+2-roundf(2*mix),5,2+roundf(2*mix),TEAL)
			if not patient.is_empty():
				var dest := at(patient.p)-Vector2(0,12)
				draw_dashed_line(flask,dest,Color(TEAL,0.65),1,3)
				var bead := flask.lerp(dest,mix)-Vector2(0,roundf(sin(mix*PI)*4))
				px(bead.x-3,bead.y-1,7,2,TEAL)
				px(bead.x-1,bead.y-3,2,7,TEAL)
		7:
			var stem := p+Vector2(10*enemy.face,-16+bob)
			draw_line(stem+Vector2(-2,12),stem+Vector2(2,-6),INK,3)
			px(stem.x,stem.y-7,5,5,GOLD if enemy.has("sow") else bright)
		4:
			var shield := p+Vector2(enemy.face*(16 if enemy.has("swing") and enemy.swing.struck else 10),-16+bob)
			if game.raised_shield(enemy):
				var front := (at(enemy.p+enemy.swing.dir*20)-at(enemy.p)).normalized()
				shield = p+Vector2(0,-14+bob)+front*12
			px(shield.x-6,shield.y-6,12,15,INK)
			px(shield.x-4,shield.y-4,8,10,color.lightened(0.3))
			px(shield.x-1,shield.y-3,2,8,color.darkened(0.35))
			if game.raised_shield(enemy):draw_guard_arc(enemy)
		5:
			var tip := p+Vector2(enemy.face*18,-19)
			draw_line(p+Vector2(-enemy.face*5,-7),tip,INK,3)
			draw_line(tip-Vector2(enemy.face*5,-3),tip,GOLD,2)
			if enemy.has("lance"):draw_lance_lane(enemy)
		6:
			var focus := p+Vector2(enemy.face*11,-21+bob)
			draw_line(focus+Vector2(0,14),focus,INK,3)
			draw_polyline(PackedVector2Array([focus+Vector2(-4,-2),focus+Vector2(-3,2),focus,focus+Vector2(3,2),focus+Vector2(4,-2)]),Color("#9be7fa"),2)
			if enemy.has("siphon"):
				var channel: Dictionary = enemy.siphon
				var dest := at(game.player)-Vector2(0,15+flight_height(game.wing_pose_time()))
				var tint := Color("#91ddf2")
				if channel.wind > 0:
					draw_dashed_line(focus,dest,Color(tint,0.65),1,4)
					draw_arc(focus,4+6*channel.wind/game.SIPHON_WINDUP,0,TAU,10,tint)
				else:
					draw_line(focus,dest,Color(tint,0.48))
				for j in 3:
					px(focus.x-5+j*4,focus.y-7,3,2,tint if j<channel.remaining else INK)
	if status!="":
		draw_unit_control(p,status,boss)
	if boss:
		var hand := p+Vector2(enemy.face*21,-17+bob)
		var rise: float = 1.0-enemy.charge/game.lord_attack(enemy).wind if enemy.charge>0 else 0.0
		hand.y -= roundf(10*rise)
		if enemy.get("recovery",0.0)>0:
			hand += Vector2(enemy.face*4,12)*(enemy.recovery/game.LORD_RECOVERY)
		px(hand.x-5,hand.y-4,11,10,INK)
		px(hand.x-4,hand.y-3,9,7,color.darkened(0.28))
		px(hand.x-3,hand.y-3,7,2,GOLD)
		if enemy.get("awakened",false):
			var chest := p+Vector2(0,-23+bob)
			draw_polyline(PackedVector2Array([chest+Vector2(-2,-6),chest+Vector2(1,-2),chest+Vector2(-1,0),chest+Vector2(2,5)]),GOLD,2)
			if enemy.get("phase_glow",0.0)>0:
				var glow: float = enemy.phase_glow/0.8
				for i in 8:
					var dir := Vector2.from_angle(i*TAU/8)
					draw_line(chest+dir*(25-12*glow),chest+dir*(28-9*glow),Color(GOLD,glow),2)
		p.y -= 23
	if disguised:return
	draw_foe_bars(p,enemy,medicine)

func draw_guard_arc(enemy:Dictionary)->void:
	var rim:=PackedVector2Array()
	for i in 13:
		var ray:Vector2=enemy.swing.dir.rotated(lerpf(-game.BASH.arc,game.BASH.arc,i/12.0))
		rim.append(at(enemy.p+ray*14)-Vector2(0,9))
	draw_polyline(rim,INK,4)
	draw_polyline(rim,Color("#a7e2f2"),2)

func draw_lance_lane(enemy:Dictionary)->void:
	var lance:Dictionary=enemy.lance
	var dest:Vector2=enemy.p+lance.dir*lance.left
	var shade:=Color("#ff9457") if lance.wind>0 else Color("#fff2c8")
	for s in [-1,1]:
		var side:Vector2=lance.dir.orthogonal()*s*12
		draw_line(at(enemy.p+side),at(dest+side),Color(shade,.65))
	aim_arrow(enemy.p,dest,shade,true)

func draw_foe_bars(p:Vector2,enemy:Dictionary,medicine:Dictionary)->void:
	if game.guise.get("rank",0)>=8 and game.guise.seen.has(enemy.get("id",-1)):
		var eye:=p+Vector2(19,-32)
		var eyelid:=PackedVector2Array([eye+Vector2(-5,0),eye+Vector2(-2,-3),eye+Vector2(2,-3),eye+Vector2(5,0),eye+Vector2(2,3),eye+Vector2(-2,3),eye+Vector2(-5,0)])
		draw_colored_polygon(eyelid.slice(0,6),INK)
		draw_polyline(eyelid,Color("#ff927b"),1)
		px(eye.x-1,eye.y-1,2,3,Color("#ffe8ad"))
	var maximum: float = enemy.get("max_hp", 42.0)
	if enemy.has("legend"):
		px(p.x - 1, p.y - 42, 3, 5, GOLD)
	if enemy.hp < maximum or game.player.distance_to(enemy.p) < 100:
		px(p.x - 10, p.y - 34, 20, 3, INK)
		var filled := ceilf(clampf(enemy.hp / maximum, 0, 1) * 18)
		px(p.x - 9, p.y - 33, filled, 1, Color("#ee967e"))
		var incoming: float = game.incoming_mend(enemy,medicine)
		if incoming>0:
			var after := ceilf(18*(enemy.hp+incoming)/maximum)
			if after>filled:
				px(p.x-9+filled,p.y-33,after-filled,1,TEAL)
			px(p.x+12,p.y-35,1,5,TEAL)
			px(p.x+10,p.y-33,5,1,TEAL)
	var flash_left: float = enemy.get("interrupt_until",0.0)-game.clock
	if flash_left>0:
		var t := clampf(1-flash_left/game.INTERRUPT_FLASH,0,1)
		var center := p-Vector2(0,43+roundf(t*5))
		var alpha := minf(1,(1-t)*4)
		for side in [-1,1]:
			var edge := center+Vector2(side*roundf(1+5*t),side*roundf(2*t))
			var shard := PackedVector2Array([edge+Vector2(0,-4),edge+Vector2(side*4,0),edge+Vector2(0,4)])
			draw_polyline(shard,Color(INK,alpha),3)
			draw_polyline(shard,Color(Color("#ffdb93"),alpha),1)

func draw_weave(caster: Dictionary) -> void:
	var ward: Dictionary = caster.weave
	var start := at(caster.p)+Vector2(caster.face*11,-18)
	var end := at(ward.ally.p)-Vector2(0,14)
	var ink := Color("#8ce8cd")
	if ward.t<0:
		draw_dashed_line(start,end,Color(ink,0.72),1,4)
		var shuttle := start.lerp(end,clampf(1+ward.t/game.WEAVE_WIND,0,1)).round()
		draw_rect(Rect2(shuttle-Vector2.ONE,Vector2(3,3)),GOLD)
		return
	var normal := start.direction_to(end).orthogonal()*2
	for side in [-1,1]:
		var thread := PackedVector2Array()
		for i in 13:
			thread.append((start.lerp(end,i/12.0)+normal*side*sin(i*PI/3-game.clock*8)).round())
		draw_polyline(thread,ink if side==1 else Color("#52988d"),1)
	for i in 3:
		var plate := end+Vector2((i-1)*9,10-abs(i-1)*3)
		var full: float = clampf(ward.armor/(game.WEAVE_ARMOR/3)-i,0,1)
		var verts := PackedVector2Array([plate+Vector2(-4,-3),plate+Vector2(4,-3),plate+Vector2(3,2),plate+Vector2(0,4),plate+Vector2(-3,2)])
		draw_colored_polygon(verts,INK)
		if full>0:
			draw_line(plate-Vector2(2,1),plate+Vector2(2,-1),Color("#baffdc"),2)
			px(plate.x-1,plate.y,3,ceilf(3*full),ink)

func draw_unit_control(foot: Vector2, status: String, boss: bool) -> void:
	var r := 20 if boss else 12
	match status:
		"缠根":
			var ink := Color("#a7d584")
			for side in [-1,1]:
				var root := foot+Vector2(side*r,1)
				draw_polyline(PackedVector2Array([root+Vector2(side*3,1),root-Vector2(side*4,5),root-Vector2(side*9,2),root-Vector2(side*6,9)]),ink,2)
		"冻结":
			var ink := Color("#b5e9ff")
			for side in [-1,1]:
				var base := foot+Vector2(side*r*0.62,0)
				var tip := base+Vector2(side*4,-r-4)
				draw_colored_polygon(PackedVector2Array([base-Vector2(4,1),tip,base+Vector2(4,1)]),Color(ink,0.50))
				draw_line(base,tip,ink,1)
		"封招":
			var mark := foot+Vector2(r,-r-4)
			draw_line(mark-Vector2(3,3),mark+Vector2(3,3),INK,4)
			draw_line(mark-Vector2(3,-3),mark+Vector2(3,-3),INK,4)
			draw_line(mark-Vector2(3,3),mark+Vector2(3,3),Color("#f4cea1"),2)
			draw_line(mark-Vector2(3,-3),mark+Vector2(3,-3),Color("#f4cea1"),2)
		"缓时":
			var dial := foot+Vector2(r,-r-4)
			draw_circle(dial,5,INK)
			draw_arc(dial,4,0,TAU,13,Color("#a7d7cf"),1)
			draw_line(dial,(dial+Vector2.from_angle(game.clock*1.5)*3).round(),Color.WHITE,1)
		"减速":
			for side in [-1,1]:
				var mark := foot+Vector2(side*(r-2),0)
				draw_polyline(PackedVector2Array([mark+Vector2(-3,-2),mark,mark+Vector2(3,-2)]),Color("#99cdd4"),1)

func draw_cursor() -> void:
	var mouse := get_global_mouse_position().round()
	if not game.world_pointer_at(mouse) or game.hot_swap>=0:
		return
	var color: Color = game.BLUEPRINTS[game.active_item().id].color
	var x := mouse.x
	var y := mouse.y
	px(x - 6, y, 4, 1, color)
	px(x + 3, y, 4, 1, color)
	px(x, y - 6, 1, 4, color)
	px(x, y + 3, 1, 4, color)

func aim_ring(world: Vector2, radius: float, color: Color, fill := false) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		pts.append(at(world + Vector2.from_angle(TAU * i / 40.0) * radius))
	if fill:
		oval(at(world), radius, radius * game.FLAT.y, Color(color, 0.10))
	draw_polyline(pts, color, 1)

func aim_arrow(start: Vector2, end: Vector2, color: Color, dotted := false) -> void:
	var a := at(start)
	var b := at(end)
	if a.distance_to(b) < 2:
		return
	if dotted:
		draw_dashed_line(a, b, color, 1, 4)
	else:
		draw_line(a, b, color, 1)
	var back := b.direction_to(a)
	var head := b
	var field_view := PhoneFrame.extend(Rect2(4,4,game.SIZE.x-8,222))
	if field_view.has_point(a) and not field_view.has_point(b):
		head = a.move_toward(b,24)
		if not field_view.has_point(head):
			head = a
	for angle in [-0.52, 0.52]:
		draw_line(head, head + back.rotated(angle) * 5, color, 1)

func aim_cross(world: Vector2, color: Color) -> void:
	var p := at(world)
	draw_line(p - Vector2(4, 4), p + Vector2(4, 4), color, 2)
	draw_line(p - Vector2(4, -4), p + Vector2(4, -4), color, 2)

func draw_area_mark(op: String, world: Vector2, c: Color) -> void:
	var p := at(world)
	var strokes := []
	match op:
		"stasis", "stopattack":
			strokes = [[-4,-4,4,-4], [4,-4,-4,4], [-4,4,4,4], [4,4,-4,-4]] if op == "stasis" else [[-2,-4,-2,4], [2,-4,2,4]]
		"springwell": strokes = [[-5,0,5,0], [0,-5,0,5]]
		"root": strokes = [[0,-5,0,4], [-5,-3,0,1], [0,1,5,-3], [-3,5,0,3], [0,3,3,5]]
		"drain": strokes = [[0,-5,4,1], [4,1,2,4], [2,4,-2,4], [-2,4,-4,1], [-4,1,0,-5]]
		"bulwark": strokes = [[-4,-4,4,-4], [-4,-4,-4,1], [4,-4,4,1], [-4,1,0,5], [0,5,4,1]]
		"mine": strokes = [[-4,1,0,-3], [0,-3,4,1], [4,1,0,4], [0,4,-4,1], [0,-3,2,-6]]
		"lure", "beacon": strokes = [[0,-5,0,4], [0,-5,5,-3], [5,-3,0,-1]] if op == "lure" else [[0,-4,0,4], [-4,-1,0,-5], [0,-5,4,-1]]
		"water": strokes = [[-5,0,-2,-2], [-2,-2,2,1], [2,1,5,-1]]
	for s in strokes:
		draw_line(p + Vector2(s[0],s[1]), p + Vector2(s[2],s[3]), c)

func draw_vigil(foot:Vector2,v:Dictionary,left:float)->void:
	var f:Dictionary=game.Catalog.Program.Vigil.forms[str(v.rank)]
	var p:=at(foot)+Vector2(13,-27)
	var color:=Color("#e7c782") if v.rank!=8 or left<=.4 else Color("#a6b8bc")
	var wind:=sin(game.clock*8)*1.4
	var flame:=PackedVector2Array([p+Vector2(-3,1),p+Vector2(-2,-3),p+Vector2(wind,-7),p+Vector2(2,-3),p+Vector2(3,1),p+Vector2(0,3)])
	draw_colored_polygon(flame,color)
	draw_line(p+Vector2(0,-2),p+Vector2(0,1),Color("#fff8d8"),2)
	draw_polyline(PackedVector2Array([p+Vector2(-6,2),p+Vector2(-3,5),p+Vector2(3,5),p+Vector2(6,2)]),color,1.5)
	draw_arc(p,10,-PI/2,-PI/2+TAU*clampf(left/f.life,0.001,1),28,color,1)
	if v.rank==4:aim_ring(v.origin,12,Color(color,.65))

func draw_hour_dial(plan:Dictionary,rank:int,color:Color)->void:
	var bad:=Color("#f28478")
	var hub:=at(game.player)
	var note:=PackedStringArray()
	if rank>=5:draw_arc(hub,game.Catalog.Program.Hours.CENTER,0,TAU,32,Color(color,.6))
	for i in 4:
		var selected_hand:bool=i==plan.pointer
		var used:bool=plan.loans.has(i)
		if used:
			var item:Dictionary=game.sealed if i==3 else game.slots[i]
			note.append("%s %.2f秒"%[game.seal_name(item),plan.loans[i]])
		if rank<5 and not used:continue
		var needle:Vector2=game.Catalog.Program.Hours.DIRS[i]
		var tip:=hub+needle*28
		var tint:=GOLD if selected_hand and i in plan.eligible else (color if used else (bad if selected_hand else Color("#a0aaa7")))
		draw_line(hub+needle*15,tip-needle*6,tint,2 if selected_hand else 1)
		draw_circle(tip,6,INK)
		draw_arc(tip,6,0,TAU,16,tint,2 if selected_hand else 1)
		draw_string(game.hud.type,tip+Vector2(-6,3),game.hud.skill_label(i),HORIZONTAL_ALIGNMENT_CENTER,12,8,tint)
	var msg:String=plan.error if plan.error!="" else "预支："+"  ".join(note)
	var w:float=game.hud.type.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x+8
	var tip:Vector2=(hub+Vector2(-w/2,38)).clamp(Vector2(4,4),Vector2(476-w,210))
	draw_rect(Rect2(tip,Vector2(w,14)),Color(INK,.93))
	draw_string(game.hud.type,tip+Vector2(4,10),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,8,bad if plan.error!="" else color)

func draw_aim(chain_order: Array, overlay_aim: Dictionary) -> void:
	if game.armed_item.is_empty() and game.queued_cast.is_empty() and not Input.is_key_pressed(KEY_SHIFT):
		if game.basic.remaining>0 or game.basic.pending.is_finite() or game.basic.held:return
	var mouse: Vector2 = game.touch_point if game.touch_controls else get_global_mouse_position()
	if game.touch_controls and game.armed_item.is_empty() and game.queued_cast.is_empty():
		return
	var index: int = game.selected
	var buffered: bool = game.queued_cast.get("slot",-1)==index
	if game.normal_cast(index) and game.armed_item.is_empty() and not buffered and not Input.is_key_pressed(KEY_SHIFT):
		return
	if (not buffered and not game.touch_aim_drag and not game.world_pointer_at(mouse)) or game.hot_swap >= 0:
		return
	if game.touch_aim_drag and mouse.distance_to(game.thumb_cancel_center())<=16:
		return
	var active: Dictionary = game.active_item()
	if active.is_empty():
		return
	var spec: Dictionary = game.Catalog.describe(active)
	var op: String = spec.type
	if op == "passive":
		return
	var p: Vector2 = game.player
	var target: Vector2 = game.queued_cast.target if buffered else (game.thumb_target(mouse) if game.touch_aim_drag else game.cast_pointer(mouse,active))
	var center: Vector2 = game.cast_point(target)
	var dir: Vector2 = game.aim_direction(target)
	var returning: bool = game.can_return(index,active)
	if spec.program.get("bank","")=="door_bank":
		var plates:Array=game.door_cells(active)
		if game.aiming_door(target,plates):
			overlay_aim.merge({"op":"shutter","plan":game.door_slide_plan(target,plates),"target":target})
			return
	if spec.program.get("unforge",false):
		var cells:Array=game.forge_cells(active)
		if not cells.is_empty():
			overlay_aim.merge({"op":"unforge","plan":game.Catalog.Program.Forge.plan(game,spec.program.unforge,cells,target),"own":cells})
			return
	var ready: bool = game.extraction <= 0 and (returning or (game.casts[index] <= 0 and game.energy >= game.cast_cost(spec)))
	var color: Color = Color("#ffda85") if buffered else (Color(spec.color, 0.88) if ready else Color("#828d91"))
	var bad := Color("#f28478")
	if spec.program.has("plant_rank"):
		if spec.program.plant_rank<9:
			var ok:bool=game.forest.site(game,center)==""
			aim_ring(center,game.forest.forms[spec.program.plant_rank][3],color if ok else bad,true)
			if ok:aim_ring(center,game.forest.BODY,color)
			else:aim_cross(center,bad)
		return
	if spec.program.has("coil"):
		var rank:int=spec.program.coil
		var mine:Dictionary=game.coil_at(active,target)
		var pulling:=not mine.is_empty()
		if pulling:
			center=mine.p
			color=spec.color if game.extraction<=0 else bad
		var pattern:Dictionary=game.Catalog.Program.Coil.plan(game.enemies,center,rank,pulling or rank==8)
		if not pulling and rank==9 and pattern.hits.is_empty():pattern=game.Catalog.Program.Coil.plan(game.enemies,center,rank,true)
		var path:PackedVector2Array=pattern.path
		if rank!=8:aim_ring(center,game.Catalog.Program.Coil.TRIP,Color(color,.8),true)
		if rank>=4:aim_ring(center,game.Catalog.Program.Coil.FORMS[rank][3],Color(color,.36))
		for i in range(1,path.size()):aim_arrow(path[i-1],path[i],color,true)
		if rank>=6 and path.size()==3:aim_arrow(path[2],path[0],color,true)
		for e in pattern.hits:aim_ring(e.p,6,color,true)
		if pulling:
			var msg:="合阵 · %d 个目标"%pattern.hits.size() if not pattern.hits.is_empty() else "尚未成阵"
			var w:float=game.hud.type.get_string_size(msg,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x+8
			var tip:Vector2=(at(center)+Vector2(-w/2,12)).clamp(Vector2(4,4),Vector2(476-w,208))
			draw_rect(Rect2(tip,Vector2(w,13)),INK)
			draw_string(game.hud.type,tip+Vector2(4,10),msg,HORIZONTAL_ALIGNMENT_LEFT,-1,8,color if not pattern.hits.is_empty() else bad)
		return
	if spec.program.has("vigil"):
		var lamp:Dictionary=game.Catalog.Program.Vigil.plan(game,target)
		var tint:=color if lamp.error=="" else bad
		aim_ring(lamp.foot,13,tint,true)
		if lamp.foot!=p:aim_arrow(p,lamp.foot,tint,true)
		var text:String=lamp.error if lamp.error!="" else ("为自己留光" if lamp.foot==p else "为 %s 留光"%lamp.who)
		var width:float=game.hud.type.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x+8
		var note:Vector2=(at(lamp.foot)+Vector2(-width/2,12)).clamp(Vector2(4,4),Vector2(476-width,208))
		draw_rect(Rect2(note,Vector2(width,13)),INK)
		draw_string(game.hud.type,note+Vector2(4,10),text,HORIZONTAL_ALIGNMENT_LEFT,-1,8,tint)
		return
	if spec.program.has("hours"):
		var rank:int=spec.program.hours
		overlay_aim.merge({"op":"hours","plan":game.Catalog.Program.Hours.plan(game,index,rank,target),"rank":rank,"color":color})
		return
	if spec.program.has("contract"):
		var rank:int=spec.program.contract
		var f:Dictionary=game.Catalog.Program.Contract.forms[str(rank)]
		var plan:Dictionary=game.blood_book.plan(game,rank,center)
		aim_ring(center,f.r,color if plan.error=="" else bad,true)
		for row in plan.rows:
			aim_ring(row.unit.p,8,color,true)
			if p.distance_squared_to(row.unit.p)>1:draw_dashed_line(at(row.unit.p),at(p),Color(color,.65),1,4)
		var note:String=plan.error if plan.error!="" else "可讨 %d 人"%plan.rows.size() if rank>=6 else "抽血 %d 人"%plan.rows.size()
		draw_string(game.hud.type,at(center)+Vector2(4,14),note,HORIZONTAL_ALIGNMENT_LEFT,-1,8,color if plan.error=="" else bad)
		return
	if spec.program.has("channel"):
		if game.collision(p,2) or game.fly_left>0:
			aim_cross(p,bad)
			return
		var river:Dictionary=game.Catalog.Program.Channel.make(spec.program.channel,p,dir)
		river.depth=p.distance_to(game.preview_ray(p,dir,river.rule.reach,0))
		draw_channel(river,true)
		aim_arrow(p,p+dir*river.depth,color,true)
		return
	if spec.program.has("lamp_rank"):
		var rank:int=spec.program.lamp_rank
		var lamp:Dictionary=game.Catalog.Program.Lamp.make(rank,center,dir,color,1)
		if game.collision(center,2):
			aim_cross(center,bad)
			return
		var pulse:Dictionary=game.Catalog.Program.Lamp.plan(game,lamp)
		if rank not in [4,5,8]:aim_ring(center,game.Catalog.Program.Lamp.LOCK_REACH if rank==9 else lamp.r,Color(color,.65))
		if not center.is_equal_approx(pulse.end):
			aim_arrow(center,pulse.end,color,true)
			if rank in [4,5,8,9]:
				var normal:Vector2=center.direction_to(pulse.end).orthogonal()*game.Catalog.Program.Lamp.HALF_WIDTH
				for s in [-1,1]:draw_dashed_line(at(center+s*normal),at(pulse.end+s*normal),Color(color,.58),1,4)
		for foe in pulse.hits:aim_ring(foe.p,7,color,true)
		return
	if spec.program.has("spring_rank"):
		var w:Dictionary=game.Catalog.Program.Spring.make(spec.program.spring_rank,center)
		var r:Dictionary=game.Catalog.Program.Spring.forms[str(w.spring_rank)]
		if game.collision(center,4):
			aim_cross(center,bad)
			return
		aim_ring(center,r.r,color)
		if r.has("inner"):aim_ring(center,r.inner,color)
		for who:Vector2 in [p]+game.coop.teammates.values():
			if who.distance_squared_to(center)>r.r*r.r:continue
			var connected:bool=game.Catalog.Program.Spring.within(game,w,who)
			aim_arrow(center,who,color if connected else bad,true)
			if not connected:aim_cross(who,bad)
		return
	if spec.program.has("bolt"):
		if not game.bolt.is_empty():return
		var r:int=spec.program.bolt
		var line:Dictionary=game.Catalog.Program.Bolt.plan(game,r,target)
		if r==9:aim_ring(p,game.Catalog.Program.Bolt.FORMS[9][2],Color(color,.38))
		else:aim_ring(line.aim,game.Catalog.Program.Bolt.PICK,Color(color,.52))
		if line.error!="":
			aim_cross(line.aim,bad)
			return
		for j in line.nodes.size():
			var end:Vector2=line.points[j+1]
			aim_arrow(line.points[j],end,color,true)
			var pole:Dictionary=line.nodes[j]
			chain_order.append({"p":pole.p,"boss":pole.get("boss",false),"badge":("%d 踏剑" if not pole.has("hp") else "%d 借敌")%(j+1)})
		aim_ring(p if r==8 else line.points[-1],6,color)
		return
	if spec.program.has("seat"):
		var rank:int=spec.program.seat
		var r:Dictionary=game.Catalog.Program.Seats.rules[str(rank)]
		aim_ring(center,r.r,Color(color,.65))
		if rank==9:aim_ring(p,r.d,Color("#bba5de",.65))
		overlay_aim.merge({"op":"seats","plan":game.Catalog.Program.Seats.plan(game,rank,center),"rank":rank,"color":color})
		return
	if spec.program.has("tide"):
		var rank:int=spec.program.tide
		draw_wave_aim(p,dir,game.Catalog.Program.Tide.FORMS[rank][0],color,rank,game.Catalog.Program.Tide.depth(p.distance_to(target)))
		return
	if spec.program.has("night"):
		var rule=game.Catalog.Program.Night
		var active_run:bool=game.night.get("slot",-1)==index
		var goal:Vector2=game.night.goal if active_run else game.cast_point(target,spec.range)
		var scene:Dictionary=rule.context(game,p,goal)
		var route:Dictionary=game.night.duplicate() if active_run else rule.plan(game,target,spec.program.night,scene)
		var end:Vector2=route.goal
		if route.error!="":
			aim_cross(end,bad)
			return
		var read:Dictionary=rule.trace(game,p,route,p.distance_to(end),scene)
		if active_run:color=Color("#d2a4e3")
		aim_arrow(p,read.p,color,true)
		if read.stop!="":
			draw_dashed_line(at(read.p),at(end),Color(bad,0.65),1,3)
			if read.witness.is_finite():
				draw_dashed_line(at(read.witness),at(read.exposed_at),Color(bad,0.8),1,4)
			aim_cross(read.p,bad)
		else:aim_ring(end,5,color)
		return
	if spec.program.has("needle"):
		var rank:int=spec.program.needle
		if rank==5:center=p
		var picks:Array=game.Catalog.Program.Needle.select(game,center,rank)
		var ink:=bad if picks.is_empty() and ready else color
		aim_ring(center,game.Catalog.Program.Needle.rule(rank).r,ink)
		if picks.is_empty():aim_cross(center,ink)
		for b in picks:
			aim_ring(b.foe.p,9,ink)
			draw_string(game.hud.type,at(b.foe.p)+Vector2(7,-28),"%.2fs"%b.left,HORIZONTAL_ALIGNMENT_LEFT,-1,8,ink)
		return
	var apex:String=spec.program.get("apex","")
	if spec.program.has("curtain"):
		var rank:int=spec.program.curtain
		var f:Dictionary=game.Catalog.Program.Curtain.plan(game,rank,target)
		if f.error!="":
			aim_cross(center,bad)
			draw_string(game.hud.type,at(center)+Vector2(5,-10),f.error,HORIZONTAL_ALIGNMENT_LEFT,-1,8,bad)
			return
		var edges:PackedVector2Array=game.Catalog.Program.Curtain.span(game,f)
		draw_sight_cloth(edges,rank,true)
		var seen:=0
		var cut:=0
		var concealed:bool=game.veil_left()>0
		var candidate:=[{"rank":rank,"edges":edges}]
		for e in game.enemies:
			if not game.sees_player(e,concealed,[]) or not game.enemy_lure(e).is_empty():continue
			if game.Catalog.Program.Curtain.blocked(e.p,p,candidate):
				cut+=1
				aim_ring(e.p,5,color)
			else:seen+=1
		draw_string(game.hud.type,at(center)+Vector2(5,14),"此幕遮住 %d · 未遮 %d"%[cut,seen],HORIZONTAL_ALIGNMENT_LEFT,-1,8,color)
		return
	if spec.program.has("grove"):
		var f:=game.Catalog.Program.Roots.plan(game,center,dir,spec.program.grove) as Dictionary
		for i in range(2,f.edges.size(),2):
			if f.edges[i]!=f.edges[i+1]:draw_dashed_line(at(f.edges[i]),at(f.edges[i+1]),Color(color,.65),1,4)
		if f.error!="":
			aim_cross(center,bad)
			draw_string(game.hud.type,at(center)+Vector2(5,-10),f.error,HORIZONTAL_ALIGNMENT_LEFT,-1,8,bad)
			return
		for pos:Vector2 in f.disks:aim_ring(pos,f.r,color)
		for i in range(0,f.lines.size(),2):
			var a:Vector2=f.lines[i]
			var b:Vector2=f.lines[i+1]
			var angle:float=(b-a).angle()
			var border:=PackedVector2Array()
			for k in 11:border.append(at(a+Vector2.from_angle(angle+PI/2+PI*k/10)*f.r))
			for k in 11:border.append(at(b+Vector2.from_angle(angle-PI/2+PI*k/10)*f.r))
			border.append(border[0])
			draw_polyline(border,color,1)
		var caught:=0
		for e in game.enemies:
			if e.hp>0 and game.Catalog.Program.Roots.hits(f,e.p):
				aim_ring(e.p,5,color,true)
				caught+=1
		if ready:
			draw_string(game.hud.type,at(center)+Vector2(6,16),"接根 %d 株 · 命中 %d"%[int(f.edges.size()/2)-1,caught],HORIZONTAL_ALIGNMENT_LEFT,-1,8,color)
		return
	match apex if apex!="" else op:
		"sword_dragon":
			aim_arrow(p,game.cast_point(target,game.swords.Dragon.REACH),color,true)
			aim_ring(game.cast_point(target,game.swords.Dragon.REACH),10,color)
		"sword_rain","sword_seed":
			aim_ring(center,game.swords.RADIUS if op=="sword_rain" else 25.0,color)
		"drain":
			aim_ring(center,game.AREAS.drain,color,true)
			draw_area_mark(op,center,color)
			var preview: Dictionary = game.preview_contract(center,game.Details.BASE_HIT[active.id]*game.attack_power()*game.affinity_damage(spec))
			for hit in preview.hits:
				var foot := at(hit.unit.p)
				if hit.lost>0:
					aim_ring(hit.unit.p,9,color)
				else:
					draw_polyline(PackedVector2Array([foot+Vector2(-4,-3),foot+Vector2(4,-3),foot+Vector2(3,1),foot+Vector2(0,4),foot+Vector2(-3,1),foot+Vector2(-4,-3)]),Color("#9ad8cb"),2)
			var note := "预计回血 +%s"%String.num(preview.recover,1)
			if preview.hits.is_empty():
				note = "范围内无目标"
			elif game.health>=game.max_health():
				note = "生命已满"
			elif preview.recover<=0:
				note = "护甲阻挡"
			var w: float = game.hud.type.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x+8
			var tip := at(center)+Vector2(-w/2,game.AREAS.drain*game.FLAT.y+4)
			tip = tip.clamp(Vector2(4,5),Vector2(476-w,212)).round()
			draw_rect(Rect2(tip,Vector2(w,13)),Color(INK,0.93))
			draw_string(game.hud.type,tip+Vector2(4,10),note,HORIZONTAL_ALIGNMENT_LEFT,-1,8,color)
		"beacon":
			aim_ring(center,game.AREAS.beacon,color,true)
			draw_area_mark(op,center,color)
			var foe: Dictionary = game.nearest_living(center,game.AREAS.beacon,[])
			if not foe.is_empty():
				aim_ring(foe.p,9,color)
				aim_arrow(center,foe.p,color,true)
		"lure":
			aim_ring(center,game.AREAS.lure,color,true)
			draw_area_mark(op,center,color)
			for foe in game.new_lure_targets(center):
				aim_ring(foe.p,9,color)
				var path: Vector2 = foe.p.direction_to(center)
				if foe.p.distance_squared_to(center)>24*24:
					aim_arrow(foe.p+path*8,center-path*9,color,true)
		"wall":
			var plan: Dictionary = game.wall_plan(target,spec.get("split",false),spec.program.get("bank",""))
			overlay_aim.merge({"op":op,"plan":plan})
			var ink := color if plan.blocked.is_empty() else Color("#919593")
			for tile: Rect2 in plan.tiles:
				var rect := Rect2(at(tile.position), at(tile.end) - at(tile.position)).abs()
				draw_rect(rect,Color(ink,0.16))
				draw_rect(rect,ink,false)
			if spec.program.get("bank","")=="door_bank":
				for j in 2:aim_ring(plan.gap+plan.axis*game.WALL_CELL*j,5,Color("#88e2ba"))
			if plan.error!="":
				aim_cross(center,bad)
				return
		"guise":
			var sample:Dictionary=game.guise_target(target,spec.program.face)
			if sample.is_empty():aim_cross(target,bad)
			else:
				aim_ring(sample.p,12,color)
				aim_arrow(p,sample.p,color,true)
				match int(spec.program.face):
					2:aim_ring(p,12,Color(color,.7),true)
					3:aim_ring(p,40,Color(bad,.7),true)
					7:aim_ring(sample.p,48,Color(color,.7),true)
				if spec.program.face>=8 and ready:
					var witnesses:Array=game.Catalog.Program.Face.witnesses(game,spec.program.face)
					for foe in game.enemies:
						if witnesses.has(foe.id):
							aim_ring(foe.p,9,bad,true)
							draw_dashed_line(at(foe.p),at(p),Color(bad,.7),1,4)
					var note:="此处变形无人识破" if witnesses.is_empty() else "%d 名敌人会认出你"%witnesses.size()
					var w:float=game.hud.type.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x+6
					var label_at:Vector2=(at(p)+Vector2(-w/2,18)).clamp(Vector2(4,4),Vector2(476-w,208))
					draw_rect(Rect2(label_at,Vector2(w,13)),INK)
					draw_string(game.hud.type,label_at+Vector2(3,10),note,HORIZONTAL_ALIGNMENT_LEFT,-1,8,color if witnesses.is_empty() else bad)
		"fire", "pierce":
			var focus:float=game.queued_cast.get("focus",0.0) if buffered else game.focus_amount()
			for spark in game.spark_rays(spec,target,focus):
				var ray:Vector2=spark.dir
				var path: Dictionary = game.preview_spark(p,spark,spec)
				var points: PackedVector2Array = path.points
				var screen := PackedVector2Array()
				var rim := PackedVector2Array()
				var normal := ray.orthogonal()
				for i in points.size():
					if i>0 and points[i].distance_squared_to(points[i-1])>0.01:
						normal = points[i-1].direction_to(points[i]).orthogonal()
					screen.append(at(points[i]))
					if op=="pierce":
						rim.append(at(points[i]+normal*3))
				draw_polyline(screen,color,1)
				if rim.size()>1:
					draw_polyline(rim,Color(color,0.45),1)
				var last := points.size()-1
				var view := PhoneFrame.extend(Rect2(4,4,game.SIZE.x-8,222))
				while last>1 and not view.has_point(screen[last-1]):
					last -= 1
				var tail := last-1
				while tail>0 and screen[tail].distance_squared_to(screen[last])<16:
					tail -= 1
				aim_arrow(points[tail],points[last],color)
				for hit in path.contacts:
					var contact := at(hit.p)
					var side := (at(hit.p+hit.dir*10)-contact).normalized().orthogonal()
					if hit.get("guarded",false):
						overlay_aim.merge({"op":"guard","point":contact},true)
						continue
					draw_line(contact+side*3,contact+side*6,color,2)
					draw_line(contact-side*3,contact-side*6,color,2)
		"dash", "flight":
			var goal: Vector2 = target.clamp(Vector2(10,10), game.MAP - Vector2(11,11))
			if spec.program.has("wing"):
				var mode:String=spec.program.wing
				goal=game.wing_goal(target,mode,dir,spec.program)
				if mode=="tether_wing":aim_ring(p,game.Catalog.Program.SKY_LEASH,Color(color,0.6))
				if mode=="stoop" and game.wing_recast(index,active):
					aim_ring(p,36,bad if game.collision(p,7) else color)
					return
				if mode=="vault" and not game.can_vault(goal):
					aim_arrow(p,goal,bad,true)
					aim_cross(goal,bad)
					return
			var path: PackedVector2Array = game.route_points(goal, op == "flight" or game.fly_left > 0)
			var prev := p
			var heading:=Vector2.ZERO
			match int(spec.program.get("stride_rank",0)):
				2:aim_ring(p,36,Color(color,.55))
				3:
					for sign_dir in [-1,1]:aim_arrow(p,p+dir.rotated(sign_dir*PI/12)*62,Color(color,.65),true)
				4:aim_ring(p,6,color,true)
				5,6:
					for sign_dir in [-1,1]:
						var side:Vector2=dir.orthogonal()*sign_dir
						var reach:=22.0 if spec.program.stride_rank==5 else 32.0
						var peg:Vector2=game.Catalog.Program.Stride.support(game,p,side,reach)
						aim_arrow(p,peg if peg.is_finite() else p+side*reach,TEAL if peg.is_finite() else Color(bad,.55),true)
			for next in path:
				var forward:=prev.direction_to(next)
				if spec.program.get("stride_rank",0)>=7 and not heading.is_zero_approx() and absf(heading.angle_to(forward))>=PI/4:
					var peg:=Vector2.INF
					if spec.program.stride_rank>=8:peg=game.Catalog.Program.Stride.inside_corner(game,prev,heading,forward,deg_to_rad(60) if spec.program.stride_rank==8 else .0001)
					aim_ring(prev,5,TEAL if peg.is_finite() else bad)
					if peg.is_finite():aim_arrow(prev,peg,TEAL,true)
				draw_dashed_line(at(prev), at(next), color, 1, 4)
				heading=forward
				prev = next
			if path.is_empty():
				aim_cross(goal, bad)
			else:
				aim_ring(prev, 8, color)
				if op == "flight":
					aim_arrow(p, prev, color, true)
		"blink":
			if spec.program.has("passage"):
				var v:Dictionary=game.Catalog.Program.Passage.plan(game,spec.program.passage,target)
				var note:String=v.error if v.error!="" else (v.title+" · %.2f 秒"%v.hold)
				var ink:Color=bad if v.error!="" else color
				var shown:Vector2=v.point if Rect2(8,25,464,178).has_point(at(v.point)) else p
				if v.error=="":aim_arrow(p,v.point,ink,true)
				aim_ring(shown,8,ink)
				overlay_aim.merge({"op":"blink","color":ink,"landing":{"point":shown,"note":note,"blocker":"","capped":false}})
				return
			var landing: Dictionary = game.blink_landing(index,active,target)
			center = landing.point
			var ink := color if landing.blocker=="" else bad
			overlay_aim.merge({"op":op,"landing":landing,"color":ink})
			var fold:String=spec.program.get("fold","")
			if returning and fold=="mirror_fold":
				var mirror:Vector2=game.anchors[index].p
				aim_ring(mirror,5,ink)
				draw_dashed_line(at(p),at(mirror),ink,1,3)
				draw_dashed_line(at(mirror),at(center),ink,1,3)
			if returning and fold=="stride_fold":aim_ring(p,game.anchors[index].leg,Color(ink,0.5))
			if not returning and fold=="flank_fold":aim_ring(game.cast_point(target,spec.range),26,Color(ink,0.6))
			aim_ring(p, 9, color)
			aim_arrow(p, center, ink, true)
			aim_ring(center,7,ink)
			if landing.capped and at(center).distance_to(at(target))>3:
				draw_dashed_line(at(center),at(target),Color(ink,0.32),1,2)
			if landing.blocker!="":
				return
		"chain":
			var wire:String=spec.program.get("wire","")
			var plan:Dictionary=game.chain_plan(p,center,wire)
			var targets:Array=plan.targets
			aim_ring(center, game.Details.CHAIN_PICK, color if not targets.is_empty() else bad)
			var prev := p
			for i in targets.size():
				var unit:Dictionary=targets[i]
				aim_arrow(prev, unit.p, color)
				aim_ring(unit.p,6 if plan.hits[i]==0 else 10,color)
				prev = unit.p
				var badge:=str(i+1)
				if wire=="terminal":badge="引" if plan.hits[i]==0 else "落雷"
				elif wire=="isolated":badge="%d份"%int(plan.hits[i]/32)
				elif wire=="return_arc" and targets.size()==3:
					if i==2:continue
					if i==0:badge="1+3"
				chain_order.append({"p":unit.p,"boss":unit.get("boss",false),"badge":badge})
			if targets.is_empty():
				aim_cross(center, bad)
		"heal", "sacrifice":
			aim_ring(p, 15, color)
			var sign := at(p) + Vector2(0, 9)
			draw_line(sign - Vector2(3,0), sign + Vector2(3,0), color)
			if op == "heal":
				draw_line(sign - Vector2(0,3), sign + Vector2(0,3), color)
			else:
				var trade:Dictionary=game.blood_offer(spec.program,target)
				if trade.error!="":aim_cross(p,bad)
				elif spec.program.get("trade","")=="blood_stake":
					var stake_point:Vector2=game.cast_point(target)
					draw_dashed_line(at(p),at(stake_point),color,1,4)
					aim_ring(stake_point,3+trade.pay/4,color)
		"bulwark":
			if spec.program.has("earth_rank"):
				var rank:int=spec.program.earth_rank
				var ward:Dictionary=game.Catalog.Program.Earth.own(game,active.uid) if rank==9 else {}
				if not ward.is_empty():
					var to:Dictionary=game.Catalog.Program.Earth.destination(game,target)
					if to.is_empty() or game.collision(to.p,3) or ward.p.distance_to(to.p)<2:
						aim_cross(target,bad)
					else:
						aim_arrow(ward.p,to.p,Color(spec.color,.85),true)
						earth_outline(rank,to.p,dir,spec.color)
				else:
					earth_outline(rank,center,dir,bad if game.collision(center,3) else color)
					if game.collision(center,3):aim_cross(center,bad)
				return
			var clear: bool = game.stone_site_clear(center)
			aim_ring(center,game.AREAS.bulwark,color if clear else bad,true)
			if clear:
				draw_area_mark(op,center,color)
				if center.distance_to(p)<=game.AREAS.bulwark:
					aim_ring(p,8,color)
			else:
				aim_cross(center,bad)
		"budlamp":
			var clear: bool = not game.collision(center,4.0)
			var rule:Dictionary=game.Crop.rule(spec.program.get("crop",1))
			aim_ring(center,rule.reach,color if clear else bad,true)
			if rule.has("inner"):aim_ring(center,rule.inner,bad)
			if rule.has("threat"):aim_ring(center,rule.threat,Color(color,0.55))
			if rule.has("tree_hop") and clear:
				for tree in game.props:
					if tree.kind==0 and tree.get("hp",0)>0 and center.distance_squared_to(tree.p)<=rule.tree_hop**2:
						aim_arrow(center,tree.p,Color(color,0.65),true)
						aim_ring(tree.p,rule.shade,color)
			if clear:
				var stem := at(center)-Vector2(0,2)
				draw_line(stem,stem-Vector2(0,7),color,2)
				for side in [-1,1]:
					var tip := stem+Vector2(side*5,-8)
					draw_line(stem-Vector2(0,3),tip,color,1)
					px(tip.x-1,tip.y,3,3,color)
			else:
				aim_cross(center,bad)
		"mine":
			var ember:int=spec.program.get("cinder",0)
			if ember>0 and game.collision(center,2):
				aim_cross(center,bad)
				return
			if ember not in [2,8]:aim_ring(center,spec.program.get("trip",game.Details.MINE_TRIGGER),color,true)
			draw_area_mark(op,center,color)
			var targets: Array = game.mine_targets(center,spec.tag,spec.program)
			if spec.tag=="雷":
				chain_order.assign(targets)
				var prev := center
				for foe in targets:
					aim_arrow(prev,foe.p,color,true)
					aim_ring(foe.p,8,color)
					prev = foe.p
			else:
				var radius:float=spec.program.get("blast",game.Details.EMBER_MINE_RADIUS)
				var fire=game.Catalog.Program.Cinder
				for f in game.floods:
					if not f.has("ember") or center.distance_squared_to(f.p)>fire.LINK*fire.LINK:continue
					var outwards:bool=fire.feeds(maxi(1,ember),f.ember)
					var inwards:bool=fire.feeds(f.ember,maxi(1,ember))
					if not outwards and not inwards:continue
					if not fire.clear_line(game,center,f.p):
						aim_cross(center.lerp(f.p,.5),bad)
						continue
					if outwards:aim_arrow(center,f.p,GOLD,true)
					if inwards:aim_arrow(f.p,center,GOLD,true)
				for i in 24:
					var a := at(center+Vector2.from_angle(TAU*i/24.0)*radius)
					var b := at(center+Vector2.from_angle(TAU*(i+0.60)/24.0)*radius)
					draw_line(a,b,Color(color,0.78))
				for foe in targets:
					aim_ring(foe.p,8,color)
		_:
			if spec.get("wave", false):
				draw_wave_aim(p,dir,21,color)
			elif game.AREAS.has(op):
				if op == "veil":
					center = p
				var radius: float = game.AREAS[op]
				aim_ring(center, radius, color, true)
				if op=="veil":
					draw_veil_sight(center,Color("#cebce5"))
				if op in ["pull", "surge", "phasepush"]:
					overlay_aim.plan = game.displacement_plan(op,center,dir,radius)
					overlay_aim.op = op
					overlay_aim.color = color
					if overlay_aim.plan.is_empty() and op!="phasepush":
						for i in 4:
							var ray := Vector2.from_angle(i*PI/2)
							var a := center+ray*radius*0.45
							var b := center+ray*radius*0.88
							aim_arrow(b if op=="pull" else a,a if op=="pull" else b,color)
				else:
					draw_area_mark(op, center, color)
	if not returning and active.get("rank",1)>1:
		var detailed := Input.is_key_pressed(KEY_SHIFT)
		var focus := p if op in ["heal", "veil"] else center
		var origin := focus if spec.program.trigger=="detonate" else p
		var caster := center if op=="blink" else p
		var ink := Color(color,0.65)
		var cover: Array = game.walls
		if detailed and op=="wall":
			cover = cover.filter(func(w): return w.box not in overlay_aim.plan.replaced)
			for tile in overlay_aim.plan.tiles:
				cover.append({"box":tile})
		if detailed:
			draw_signature_aim(spec.program,origin,focus,dir,ink)
		draw_form_aim(spec.program,origin,focus,caster,ink,detailed,cover)
		if not spec.program.weave.is_empty():
			draw_form_aim(spec.program.weave,origin,focus,caster,ink.lerp(Color("#99ddd0"),0.5),detailed,cover)

func draw_wall_marks(plan: Dictionary) -> void:
	var denied: bool = not plan.blocked.is_empty()
	if not denied and plan.replaced.is_empty():
		return
	var ink := Color("#f28478") if denied else TEAL
	for tile: Rect2 in (plan.blocked if denied else plan.replaced):
		var p := at(tile.get_center())
		if denied:
			aim_cross(tile.get_center(),ink)
		else:
			for dy in [0,-4]:
				var tip := p+Vector2(0,dy-4)
				draw_polyline(PackedVector2Array([tip+Vector2(-3,3),tip,tip+Vector2(3,3)]),INK,3)
				draw_polyline(PackedVector2Array([tip+Vector2(-3,3),tip,tip+Vector2(3,3)]),ink,1)
	var first := at(plan.tiles.front().get_center())
	var last := at(plan.tiles.back().get_center())
	var text := "整墙受阻 · %d 格"%plan.blocked.size() if denied else "替换 %d 格"%plan.replaced.size()
	var width: float = game.hud.type.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x+8
	var pos := Vector2((first.x+last.x-width)*0.5,maxf(first.y,last.y)+8).clamp(Vector2(3,3),Vector2(477-width,210)).round()
	draw_rect(Rect2(pos,Vector2(width,13)),Color(INK,0.95))
	draw_string(game.hud.type,pos+Vector2(4,10),text,HORIZONTAL_ALIGNMENT_LEFT,-1,8,ink)

func draw_passage(v:Dictionary) -> void:
	var elapsed:float=v.elapsed+(game.clock-v.observed if v.has("observed") else 0.0)
	var f:=clampf(elapsed/v.hold,0,1)
	var ink:=Color("#72cdff") if v.has("observed") else Color("#c1c0f2")
	var seam:=Color("#97e5d7")
	for world:Vector2 in [v.origin,v.point]:
		var p:=at(world)
		if not PhoneFrame.extend(Rect2(-30,-20,540,290)).has_point(p):continue
		var half:=lerpf(23,5,f) if world==v.origin else lerpf(5,23,f)
		for side in [-1,1]:
			var lip:=PackedVector2Array([p+Vector2(side*(half+7),4),p+Vector2(side*half,-1),p+Vector2(side*half,-19),p+Vector2(side*(half-4),-24)])
			draw_polyline(lip,Color("#333446"),4)
			draw_polyline(lip,ink,2)
			for j in 3:
				var y:=fposmod(elapsed*13+j*8,24)
				draw_line(p+Vector2(side*half,-y),p+Vector2(side*(half+3),-y-2),seam,1)
		draw_dashed_line(p+Vector2(-half,1),p+Vector2(half,1),Color(ink,.65),1,3)

func draw_blink_exit(aim: Dictionary) -> void:
	var landing: Dictionary = aim.landing
	var foot := at(landing.point)
	if not Rect2(3,3,474,220).has_point(foot):
		return
	var ink: Color = aim.color
	for side in [-1,1]:
		var lip := PackedVector2Array([foot+Vector2(side*3,-13),foot+Vector2(side*7,-9),foot+Vector2(side*7,-3),foot+Vector2(side*3,0)])
		draw_polyline(lip,INK,3)
		draw_polyline(lip,ink,1)
	var note:String=landing.get("note","")
	if note=="" and landing.capped:note="射程上限"
	if landing.blocker!="":
		aim_cross(landing.point,ink)
		note = landing.blocker
	if note!="":
		var width: float = game.hud.type.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x+8
		var pos := (foot+Vector2(-width/2,7)).clamp(Vector2(3,3),Vector2(477-width,210)).round()
		draw_rect(Rect2(pos,Vector2(width,13)),Color(INK,0.95))
		draw_string(game.hud.type,pos+Vector2(4,10),note,HORIZONTAL_ALIGNMENT_LEFT,-1,8,ink)

func draw_shift_paths(aim: Dictionary) -> void:
	var ink: Color = aim.color
	for shift in aim.plan:
		var path: PackedVector2Array = shift.path
		var start := at(path[0])
		if aim.op=="phasepush":
			var dest := at(shift.goal)
			draw_dashed_line(start,dest,Color(ink,0.6),1,3)
			for side in [-1,1]:
				var lip := dest+Vector2(side*5,0)
				draw_polyline(PackedVector2Array([lip-Vector2(side*2,4),lip,lip+Vector2(-side*2,4)]),ink,2)
			if shift.blocked:
				aim_cross(shift.goal,Color("#f28478"))
		else:
			for i in range(1,path.size()):
				draw_line(at(path[i-1]),at(path[i]),ink,2)
			if path.size()>1:
				aim_arrow(path[-2],path[-1],ink)
			if shift.blocked:
				aim_cross(path[-1],Color("#f28478"))
		draw_arc(start,5,0,TAU,12,ink,1)

func seat_frame(foot:Vector2,r:float,ink:Color) -> void:
	var c:=at(foot)
	var dx:=Vector2(r,0)
	var dy:=Vector2(0,r*.48)
	var points:=[c+dx,c+dy,c-dx,c-dy]
	for j in 4:
		var a:Vector2=points[j]
		draw_polyline(PackedVector2Array([a.lerp(points[(j+3)%4],.32),a,a.lerp(points[(j+1)%4],.32)]),ink,2)

func draw_seat_plan(plan:Dictionary,rank:int,color:Color) -> void:
	var bad:bool=plan.error!=""
	for i in plan.rows.size():
		var row:Dictionary=plan.rows[i]
		var ink:=Color("#ee978c") if bad else (color if i==0 else Color("#9ce8d4"))
		seat_frame(row.from,11,ink)
		if Vector2(row.from).distance_squared_to(row.to)<1:continue
		var lane:Vector2=Vector2(row.from).direction_to(row.to).orthogonal()*4 if rank==9 else Vector2.ZERO
		aim_arrow(row.from+lane,row.to+lane,ink,true)
		seat_frame(row.to,7,ink)
	if bad:
		var p:=at(plan.center)+Vector2(0,17)
		p.x=clampf(p.x,PhoneFrame.bounds.position.x+75,PhoneFrame.bounds.end.x-75)
		draw_string_outline(game.hud.type,p-Vector2(75,0),plan.error,HORIZONTAL_ALIGNMENT_CENTER,150,8,3,INK)
		draw_string(game.hud.type,p-Vector2(75,0),plan.error,HORIZONTAL_ALIGNMENT_CENTER,150,8,Color("#ffb2a6"))

func draw_wave_aim(origin: Vector2, dir: Vector2, radius: float, color: Color, rank:=0, depth:=144.0) -> void:
	var tide=game.Catalog.Program.Tide
	var mask: int = game.wave_open(origin,dir,radius) & tide.mask_for(rank)
	if mask==0:
		aim_cross(origin,Color("#ed9283"))
		return
	var half: float = radius/game.WAVE_LANES
	var side := dir.orthogonal()*half
	var reach:float=depth if rank==7 else game.WAVE_SPEED*game.WAVE_TIME
	for i in game.WAVE_LANES:
		var start: Vector2 = origin+game.wave_offset(dir,radius,i)
		if not mask & (1<<i):continue
		var trace:Dictionary=game.trace_ray(start,dir,reach,0,half)
		var stop:Vector2=trace.end
		if rank==2:
			var length:=start.distance_to(stop)
			for foe in game.enemies:
				var delta:Vector2=foe.p-start
				var along:=delta.dot(dir)
				if foe.hp>0 and absf(delta.cross(dir))<=half and along>=0 and along<length:length=along
			stop=start+dir*length
		var ink:=Color(color,.4) if rank in [5,8] else color
		if i==0 or not mask & (1<<(i-1)):draw_dashed_line(at(start-side),at(stop-side),ink,1,4)
		if not mask & (1<<(i+1)):draw_dashed_line(at(start+side),at(stop+side),ink,1,4)
		draw_line(at(stop-side),at(stop+side),Color("#f6a582") if trace.blocked else ink,2)
		if rank==4:
			var surface:=start+dir*depth
			if depth<=start.distance_to(stop):
				draw_line(at(surface-side),at(surface+side),color,2)
				if i==3:aim_arrow(surface,stop,color,true)
		elif i==3 and not rank in [5,8] and stop.distance_squared_to(start)>16:aim_arrow(start,stop,ink,true)
		if tide.turns(rank,trace) and stop.distance_squared_to(start)>36:
			var edge:=stop-dir*(.5 if trace.blocked else 0.0)
			var goal:Vector2=tide.return_to(rank,origin,edge,dir)
			var back:Dictionary=game.trace_ray(edge,edge.direction_to(goal),edge.distance_to(goal),0,half)
			if edge.distance_squared_to(back.end)>9:
				aim_arrow(edge,back.end if rank==8 else edge.lerp(back.end,.45),Color("#c2fff0"),true)

func draw_signature_aim(program: Dictionary, origin: Vector2, focus: Vector2, dir: Vector2, color: Color) -> void:
	match program.signature:
		"sparks", "blades":
			var fire: bool = program.signature == "sparks"
			var start := origin if fire else focus
			for angle in ([0.0, PI/2, PI, -PI/2] if fire else [-0.34, 0.34]):
				var ray := dir.rotated(angle)
				aim_arrow(start, game.preview_ray(start, ray, game.SHOT_SPEED * 0.35, 1 if fire else 2), color, true)
		"backwash":
			draw_wave_aim(focus,-dir,19,color)
		"spring", "roots", "smoke", "tempo", "ward", "siphon":
			aim_ring(origin, 44 if program.signature == "siphon" else 38, color)
		"arc":
			var prev := origin
			for unit in game.chain_targets(focus):
				aim_arrow(prev, unit.p, color, true)
				prev = unit.p
func draw_form_aim(program: Dictionary, origin: Vector2, focus: Vector2, caster: Vector2, color: Color, detailed: bool, cover: Array) -> void:
	var sites := PackedVector2Array()
	var radius: float = game.Catalog.Program.PULSE_RADIUS
	match program.shape:
		"trail", "relay", "network":
			sites = game.array_sites(program.shape,origin,focus)
			if program.shape=="trail":
				radius = 30
		"wildfire", "tether":
			if not detailed:
				return
			var unit: Dictionary = game.nearest_living(focus, 50, [])
			if not unit.is_empty():
				aim_ring(unit.p, 11, color)
				aim_arrow(focus, unit.p, color, true)
		"bastion","interrupt":
			if detailed:
				aim_ring(focus,38 if program.shape=="bastion" else 48,color)
		"domain", "echo", "vortex", "orbit", "sanctuary":
			sites.append(caster if program.shape in ["orbit","sanctuary"] else focus)
			radius = {"vortex":50,"orbit":game.Catalog.Program.ORBIT_RADIUS,"sanctuary":64}.get(program.shape,radius)
			if program.shape=="vortex" and detailed:
				aim_ring(focus,90,Color(color,0.36))
		"seek", "cascade":
			if not detailed:
				return
			var targets: Array = game.form_targets(focus, program.shape == "cascade")
			for unit in targets:
				aim_arrow(focus, unit.p, color, true)
				sites.append(unit.p)
	var shields := PackedVector2Array()
	for site in sites:
		var foot := at(site)
		draw_polyline(PackedVector2Array([foot+Vector2(0,-3),foot+Vector2(4,0),foot+Vector2(0,3),foot-Vector2(4,0),foot-Vector2(0,3)]),color,1)
		if not detailed:
			continue
		match program.payload:
			"pierce":
				var blade: Dictionary = game.pulse_blade(caster,site)
				var path: Dictionary = game.preview_flight(blade.p,blade.dir,blade.age,blade.pierce+1,0,cover)
				var points: PackedVector2Array = path.points
				for i in range(1,points.size()):
					if at(points[i-1])!=at(points[i]):
						draw_dashed_line(at(points[i-1]),at(points[i]),color,1,4)
				if points.size()>1:
					aim_arrow(points[-2],points[-1],color,true)
			"guard":
				var reach: float = game.Catalog.Program.STONE_SHIELD.radius
				var clear: bool = game.stone_site_clear(site)
				for placed in shields:
					if placed.distance_to(site)<reach:
						clear = false
				if clear:
					shields.append(site)
					aim_ring(site,reach,color)
				else:
					aim_cross(site,Color("#f28478"))
			"chain":
				var previous := site
				for unit in game.chain_targets(site):
					aim_arrow(previous,unit.p,color,true)
					previous = unit.p
			_:
				aim_ring(site,radius,color)
