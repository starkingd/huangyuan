extends Node2D

const INK := Color("#111d21")
const PANEL := Color(0.048, 0.088, 0.102, 0.95)
const LINE := Color("#49615d")
const WHITE := Color("#e8e8ce")
const SOFT := Color("#abc2b1")
const MINT := Color("#87eac2")
const GOLD := Color("#efc86f")
const EMBER := Color("#ed8b79")
const BASE_SETTINGS := Rect2(342,8,65,22)
const RAID_SETTINGS := Rect2(339,8,44,19)
const PAUSE_SETTINGS := Rect2(183,142,114,24)
const PAUSE_RESUME := Rect2(133,183,104,23)
const PAUSE_EXIT := Rect2(246,183,101,23)
const RETRY := Rect2(174,161,132,21)
const EXIT_KEEP := Rect2(65,219,129,22)
const EXIT_CONFIRM := Rect2(286,219,129,22)
const EXIT_ROWS := Rect2(65,91,350,95)
const EXIT_COUNT := 5
const PASSIVE_BELT := Rect2(198, 234, 44, 28)
const TOUCH_BAG := Rect2(126,234,66,28)
const THUMB_CENTERS := [Vector2(441,238),Vector2(390,240),Vector2(381,195),Vector2(433,186)]
const THUMB_RADII := [24,20,19,17]
const FOE_NAMES := ["巡刃","斥候","焰术师","药师","重盾卫","阵枪手","汲能使","棘阵师","隙行者","巡光镜卫","织甲师","拾辉者","回刃哨卫","裂岩匠"]
const FOE_ROLE := ["扇面斩击","近身快刺","延时轰击","治疗友军","重击推离","直线冲锋","吸取法力","地面减速","迁跃震击","扇区扫光","为同伴织甲","吞元素点自疗","沿原路回刃","定点凿穿岩墙"]
const FIELD_NOTES := {"缠根":"缠根 · 减速，不能冲锋或开隙","封招":"封招 · 可移动，不能出招","冻结":"冻结 · 移动与出招暂停","缓时":"缓时 · 出招与冷却变慢","减速":"减速 · 出招速度不变"}
var game
var type: Font = preload("res://fonts/game-ui.ttf") if OS.has_feature("web") else SystemFont.new()
var detail_key := []
var detail_cache := {}

func _ready() -> void:
	if type is SystemFont:
		(type as SystemFont).font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])

func box(x: float, y: float, w: float, h: float, color: Color) -> void:
	if PhoneFrame.active and x==0 and w==480:
		x = PhoneFrame.bounds.position.x
		w = PhoneFrame.bounds.size.x
		if y==0 and h==270:
			y = PhoneFrame.bounds.position.y
			h = PhoneFrame.bounds.size.y
	draw_rect(Rect2(x, y, w, h), color)

func panel(x: float, y: float, w: float, h: float, accent := LINE) -> void:
	box(x + 2, y + 2, w, h, Color(0.024, 0.052, 0.055, 0.65))
	box(x, y, w, h, INK)
	box(x + 1, y + 1, w - 2, h - 2, PANEL)
	box(x + 1, y + 1, w - 2, 1, accent)
	box(x + 1, y + h - 2, w - 2, 1, Color(accent, 0.4))

func label(value: String, x: float, y: float, size := 9, color := WHITE) -> void:
	draw_string(type, Vector2(x, y), value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func center(value: String, x: float, y: float, size := 9, color := WHITE) -> void:
	var w := type.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	label(value, roundf(x - w / 2.0), y, size, color)

func field_label(value: String, x: float, y: float, size := 9, color := WHITE) -> void:
	draw_string_outline(type,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,3,INK)
	label(value,x,y,size,color)

func bounded_label(value: String, x: float, y: float, width: float, size := 9, color := WHITE, over_field := false) -> void:
	if type.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		var low := 0
		var high := value.length()
		while low<high:
			var mid := ceili((low+high)*0.5)
			if type.get_string_size(value.left(mid)+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=width:
				low = mid
			else:
				high = mid-1
		value = value.left(low)+"…"
	if over_field:field_label(value,x,y,size,color)
	else:label(value,x,y,size,color)

func settings_button(rect: Rect2) -> void:
	var middle := rect.get_center().round()
	var p := middle-Vector2(12,0)
	panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,MINT if rect.has_point(get_global_mouse_position()) else LINE)
	for i in 8:
		var d := Vector2.from_angle(i*TAU/8)
		draw_line(p+d*3,p+d*6,MINT,2)
	draw_arc(p,3.5,0,TAU,12,MINT,2)
	center("设置",middle.x+6,middle.y+4,9)

# Opt in only from the battle HUD and its settings. Other screens inherit panel().
const _MATTE := Color("#0b1e1bf2")
const _CONTROL := Color("#203933")
const _SELECTED := Color("#18473b")
const _TRACK := Color("#354d45")
const _LIFE_Y := 31
const _MANA_Y := 44
var _surfaces := {}
var _to_display := Transform2D.IDENTITY
var _from_display := Transform2D.IDENTITY

func _prepare_hud_text() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_to_display = get_viewport_transform()*global_transform
	_from_display = _to_display.affine_inverse()

func _hud_label(value: String, x: float, y: float, size := 9, color := WHITE) -> void:
	# Snap only the baseline origin, not the font or advances, at fractional zoom.
	var origin := _from_display*(_to_display*Vector2(x,y)).round()
	draw_string(type,origin,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,color)

func _hud_center(value: String, x: float, y: float, size := 9, color := WHITE) -> void:
	var width := type.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	_hud_label(value,x-width*0.5,y,size,color)

func _matte(rect: Rect2, tint := _MATTE, radius := 3) -> void:
	if not _surfaces.has(tint):
		_surfaces[tint] = {}
	if not _surfaces[tint].has(radius):
		var style := StyleBoxFlat.new()
		style.bg_color = tint
		style.set_corner_radius_all(radius)
		style.corner_detail = 8
		style.anti_aliasing = true
		style.anti_aliasing_size = 0.5
		_surfaces[tint][radius] = style
	draw_style_box(_surfaces[tint][radius],rect)

func _right_text(value: String, end_x: float, baseline: float, size: int, color: Color) -> void:
	var width := type.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	_hud_label(value,end_x-width,baseline,size,color)

func _hud_action(rect: Rect2, caption: String, ink := WHITE, primary := false) -> void:
	var hover: bool = not game.touch_controls and rect.has_point(get_global_mouse_position())
	var fill := MINT if primary else _CONTROL
	_matte(rect,fill.lightened(0.08) if hover else fill)
	_hud_center(caption,rect.get_center().x,rect.get_center().y+3.5,9,INK if primary else ink)

func _track(rect: Rect2, ratio: float, tint: Color) -> void:
	_matte(rect,_TRACK,2)
	if ratio>0:
		_matte(Rect2(rect.position,Vector2(rect.size.x*minf(1,ratio),rect.size.y)),tint,2)

# Keep Godot's one-unit antialias fringe narrower than the small HUD strokes.
const _VECTOR_SCALE := 3.0
func _stroke(points: PackedVector2Array, color: Color, width := 1.0) -> void:
	draw_set_transform(Vector2.ZERO,0,Vector2.ONE/_VECTOR_SCALE)
	draw_polyline(Transform2D.IDENTITY.scaled(Vector2.ONE*_VECTOR_SCALE)*points,color,width*_VECTOR_SCALE,true)
	draw_set_transform(Vector2.ZERO)

func _disc(at: Vector2, radius: float, color: Color) -> void:
	draw_set_transform(at,0,Vector2.ONE/_VECTOR_SCALE)
	draw_circle(Vector2.ZERO,radius*_VECTOR_SCALE,color,true,-1,true)
	draw_set_transform(Vector2.ZERO)

func _ring(at: Vector2, radius: float, color: Color, width := 1.0, progress := 1.0) -> void:
	if progress<=0:
		return
	draw_set_transform(at,0,Vector2.ONE/_VECTOR_SCALE)
	draw_arc(Vector2.ZERO,radius*_VECTOR_SCALE,-PI/2,TAU*minf(progress,1)-PI/2,64,color,width*_VECTOR_SCALE,true)
	draw_set_transform(Vector2.ZERO)

func _raid_menu() -> void:
	var hover: bool = not game.touch_controls and RAID_SETTINGS.has_point(get_global_mouse_position())
	_matte(RAID_SETTINGS,_SELECTED if hover else _MATTE)
	var p := RAID_SETTINGS.get_center()-Vector2(12,0)
	if game.touch_controls:
		for x in [-1.8,1.8]:
			_stroke([p+Vector2(x,-3.5),p+Vector2(x,3.5)],WHITE,1.6)
	else:
		for i in 3:
			var at := p+Vector2(0,(i-1)*3.4)
			_stroke([at-Vector2(5,0),at+Vector2(5,0)],MINT,0.8)
			_disc(at+Vector2(1.8 if i==1 else -1.8,0),1.25,MINT)
	_hud_center("暂停" if game.touch_controls else "设置",367,21,9,WHITE)

func _draw() -> void:
	if game == null or game.slots.is_empty():
		return
	_prepare_hud_text()
	if game.hurt > 0.4:
		var flashed := (Color("#ffabb6") if game.blood_flared else GOLD) if game.shield_flash>0 and game.flinch<=0 else EMBER
		draw_rect(Rect2(1, 1, 478, 268), Color(flashed,game.hurt*0.31), false, 4)
	draw_status()
	draw_map()
	if game.state=="play" and not game.inventory_open:
		_raid_menu()
	draw_belt()
	draw_prompt()
	if game.state == "play" and not game.inventory_open:
		var target := foe_at(get_global_mouse_position())
		if target.is_empty():
			var mote := mote_at(get_global_mouse_position())
			if not mote.is_empty():
				draw_mote_hint(mote)
		target = card_target(target)
		if not target.is_empty():
			draw_target(target)
		draw_nearby(ground_rect())
		draw_pickup_drag()
		if Input.is_key_pressed(KEY_SHIFT) and game.pickup_drag.is_empty():
			var mouse := get_global_mouse_position()
			var item := belt_item_at(mouse)
			if not item.is_empty():
				draw_skill_detail(item, mouse)
	if game.state != "play" and not game.mix_panel.visible:
		draw_end()

func foe_at(mouse: Vector2) -> Dictionary:
	if game.state != "play" or game.inventory_open or game.extraction > 0 or not game.pickup_drag.is_empty():
		return {}
	if not game.world_pointer_at(mouse):
		return {}
	var best := {}
	var front_y := -INF
	for foe in game.enemies:
		var large: bool = foe.get("boss",false)
		var p: Vector2 = game.screen_point(foe.p)
		var half := 25 if large else 13
		var h := 48 if large else 28
		if foe.hp > 0 and p.y >= front_y and Rect2(p-Vector2(half,h),Vector2(half*2,h+3)).has_point(mouse):
			best = foe
			front_y = p.y
	return best

func card_target(hovered: Dictionary) -> Dictionary:
	if hovered.is_empty() and game.state=="play" and not game.inventory_open and game.extraction<=0 and game.pickup_drag.is_empty() and game.music.current=="lord":
		for foe in game.enemies:
			if foe.get("boss",false) and foe.hp>0:
				return foe
	return hovered

func mote_at(mouse: Vector2) -> Dictionary:
	if game.motes.is_empty() or not game.world_pointer_at(mouse) or game.extraction>0:
		return {}
	var best := {}
	var closest := 42.0
	for mote in game.motes:
		var p: Vector2 = game.screen_point(mote.p)
		if absf(p.x-mouse.x)>7 or absf(p.y-mouse.y)>22:
			continue
		var d := mouse.distance_squared_to(p-Vector2(0,game.art.mote_lift(mote)))
		if d<closest or (is_equal_approx(d,closest) and mote.tag!=""):
			best = mote
			closest = d
	return best

func draw_mote_hint(mote: Dictionary) -> void:
	var energy: bool = mote.tag==""
	var value := ("元素点 +%d" % mote.amount) if energy else ("%s碎片 +1" % mote.tag)
	if energy and game.energy>=game.max_energy():
		value += " · 已满"
	var ink: Color = game.art.shard_colors.get(mote.tag,Color("#63d8ff"))
	var width := ceilf(type.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x)+10
	var p: Vector2 = game.screen_point(mote.p)-Vector2(0,game.art.mote_lift(mote))
	var x := clampf(roundf(p.x-width/2),4,476-width)
	var y := clampf(p.y-22,4,209)
	_matte(Rect2(x,y,width,15))
	_hud_center(value,x+width/2,y+11,8,ink)

func foe_windup(foe: Dictionary) -> Dictionary:
	var left := 0.0
	var span := 0.0
	if foe.has("pattern"):
		left = foe.pattern.left
		span = foe.pattern.span
	elif foe.get("boss",false) and foe.charge>0:
		left = foe.charge
		span = game.lord_attack(foe).wind
	elif foe.has("prism") and foe.prism.t<0:
		left = -foe.prism.t
		span = game.PRISM_WIND
	elif foe.has("lob"):
		left = foe.lob.left
		span = game.EMBER_WIND
	elif foe.has("rift"):
		left = foe.rift.left
		span = game.RIFT_STRIKE if foe.rift.arrived else game.RIFT_WIND
	elif foe.has("swing") and not foe.swing.struck:
		left = foe.swing.left
		span = foe.swing.rule.wind
	elif foe.has("lance"):
		left = foe.lance.wind
		span = game.LANCE_WINDUP
	elif foe.has("mend"):
		left = foe.mend.left
		span = game.MEND_WIND
	elif foe.has("weave"):
		left = -foe.weave.t
		span = game.WEAVE_WIND
	elif foe.has("glean"):
		left = foe.glean.left
		span = game.GLEAN_WIND
	elif foe.has("throw_disc"):
		left = foe.throw_disc.left
		span = game.DISC.wind
	elif foe.has("breach"):
		left = foe.breach.left
		span = game.BREACH.wind
	elif foe.has("sow"):
		left = foe.sow.left
		span = game.BRIAR_WIND
	elif foe.has("siphon"):
		left = foe.siphon.wind if foe.siphon.wind>0 else foe.siphon.tick
		span = game.SIPHON_WINDUP if foe.siphon.wind>0 else game.SIPHON_INTERVAL
	if left<=0 or span<=0:
		return {}
	var rate: float = foe.get("field_clock",1.0)
	return {"progress":clampf(1-left/span,0,1),"seconds":left/rate if rate>0 else INF}

func target_bounds(foe: Dictionary, wind: Dictionary) -> Rect2:
	var note: bool = FIELD_NOTES.has(foe.get("field_status","")) or foe.has("siphon") or (foe.get("boss",false) and foe.charge>0)
	return Rect2(165,36,150,(42 if note else 30)+(12 if not wind.is_empty() else 0))

func draw_target(foe: Dictionary) -> void:
	var boss: bool = foe.get("boss",false)
	var title: String = game.foe_name(foe)
	var action: String = ("震环阶段" if foe.get("awakened",false) else "镇守阶段") if boss else FOE_ROLE[foe.kind]
	var warning := false
	if foe.has("species"):
		action = game.BiomeFoes.FORMS[foe.species].move
		warning = foe.has("pattern")
	if boss and foe.charge > 0:
		action = game.lord_attack(foe).title
		warning = true
	elif boss and foe.get("recovery",0.0)>0:
		action = "落地收招"
	elif foe.has("lob"):
		action = "举杖聚火"
		warning = true
	elif foe.has("glean"):
		action = "举灯收辉"
		warning = true
	elif foe.has("throw_disc"):
		action = "锁线掷刃"
		warning = true
	elif foe.has("breach"):
		action = "举锤凿墙"
		warning = true
	elif foe.has("weave"):
		action = "牵丝织甲" if foe.weave.t<0 else "护甲剩余 %d"%ceili(foe.weave.armor)
		warning = foe.weave.t<0
	elif foe.has("prism"):
		action = "镜面聚光" if foe.prism.t<0 else "扫光中"
		warning = true
	elif foe.has("rift"):
		action = "落点震击" if foe.rift.arrived else "正在开隙"
		warning = true
	elif foe.has("siphon"):
		action = "汲能 · 余%d跳"%foe.siphon.remaining if foe.siphon.wind <= 0 else "汲能蓄力"
		warning = true
	elif foe.has("sow") or foe.has("mend"):
		action = "播种棘阵" if foe.has("sow") else "正在调药"
		warning = true
	elif foe.has("lance") or foe.has("swing"):
		action = "架盾 · 盾击蓄力" if game.raised_shield(foe) else (foe.swing.rule.title if foe.has("swing") else "冲锋")+" · 出招"
		warning = true
	var status: String = foe.get("field_status","")
	if status=="冻结" and warning:
		action = "蓄力暂停" if foe.get("charge",0)>0 or foe.has("swing") else "动作暂停"
		warning = false
	elif not warning and foe.get("interrupt_until",0.0)>game.clock:
		action = "出招被打断"
	elif not warning and not game.enemy_lure(foe).is_empty():
		action = "被假影吸引"
	var maximum: float = foe.get("max_hp",42.0)
	var wind := foe_windup(foe)
	var extra := 12 if not wind.is_empty() else 0
	var note: String = FIELD_NOTES.get(status,"")
	var note_color := MINT
	if boss and foe.charge>0 and note=="":
		var escape: int = game.lord_escape(foe,game.player)
		if escape==0:
			note = "当前站位在震区外"
		else:
			note = ("向内" if escape<0 else "向外")+"再移 %d · 可避开震击"%absi(escape)
			note_color = GOLD
	if foe.has("siphon") and note=="":
		var step := maxi(0,1+floori(game.SIPHON_BREAK-game.player.distance_to(foe.p)))
		note = "向外再移 %d · 岩墙可断线"%step
	var bounds := target_bounds(foe,wind)
	_matte(bounds)
	_hud_label(title,172,48,10,GOLD if boss else WHITE)
	_hud_label(action,234,48,8,EMBER if warning else SOFT)
	_track(Rect2(172,55,93,3),foe.hp/maximum,EMBER)
	if boss:
		box(218,54,1,5,GOLD)
	_hud_label("%d/%d" % [ceili(foe.hp),ceili(maximum)],269,60,8,SOFT)
	if not wind.is_empty():
		_track(Rect2(172,68,93,2),wind.progress,GOLD if warning else MINT)
		_hud_label("暂停" if is_inf(wind.seconds) else ("<0.1s" if wind.seconds<0.1 else "约%.1fs"%wind.seconds),269,73,8,GOLD if warning else MINT)
	if note!="":
		_hud_label(note,172,73+extra,8,note_color)

func draw_status() -> void:
	_matte(Rect2(8,8,115,46))
	var map_name: String = game.Maps.NAMES[game.active_map]
	var show_map: bool = game.touch_controls or game.coop.active
	if show_map:
		_hud_label(map_name,14,21,10,WHITE)
	else:
		var skill = game.basic
		_hud_label(skill.NAMES[skill.kind],14,21,10,WHITE)
		_track(Rect2(39,16,29,2.5),1.0-skill.remaining/skill.DELAY[skill.kind],MINT)
	if game.mountain.rank>0:
		var rock=game.mountain
		_right_text(rock.status(game),117,20,8,GOLD)
		var wait:float=rock.RULES[rock.rank].get("wait",0.0)
		if wait>0:
			_track(Rect2(85,22,32,1.5),rock.held/wait,GOLD)
	else:
		_right_text(game.Maps.DIFFICULTIES[game.raid_difficulty].name if show_map else map_name,117,21,8,SOFT)
	meters("生命",game.health,_LIFE_Y,EMBER,game.max_health())
	if game.afterlight.amount>0:
		_meter_segment(_LIFE_Y,game.health,game.health+game.afterlight.amount,game.max_health(),GOLD if game.afterlight.flowing else Color("#a88657"))
	meters("法力",game.energy,_MANA_Y,MINT,game.max_energy())
	if game.in_briars():
		_matte(Rect2(127,8,46,18))
		_hud_center("棘阵减速",150,20,9,EMBER)
	var stone: Dictionary = game.covering_stone()
	if not stone.is_empty() or game.blood_shield > 0:
		_matte(Rect2(8,55,115,15))
		_hud_label("石盾 "+shield_amount(stone.get("stone_hp",0)), 15, 66, 8, GOLD)
		_hud_label("血盾 "+shield_amount(game.blood_shield), 69, 66, 8, EMBER)
	if game.state=="play" and not game.inventory_open:
		var y := 82 if not stone.is_empty() or game.blood_shield>0 else 65
		for line in game.forest.shade_readout(game):
			_matte(Rect2(8,y-10,115,14))
			_hud_label(line,13,y+1,8,MINT);y+=15
		if game.sap.rank==9:
			_matte(Rect2(8,y-10,115,15))
			var note:="已接根" if game.sap.linked else "靠近活木"
			if game.fly_left>0:note="落地取球"
			elif game.sap.linked and game.sap.stock>0:note="法力充足" if game.max_energy()-game.energy<5 else "正在取球"
			_hud_label("林下 %d 球 · %s"%[game.sap.stock,note],13,y+1,8,MINT)
			y+=17
		if game.afterlight.amount>0:
			_matte(Rect2(8,y-10,115,15))
			_hud_label("余光 %d · %s"%[ceili(snappedf(game.afterlight.amount,0.001)),game.afterlight.cue()],13,y+1,8,GOLD)
			y+=17
		for line in game.shard_notices:
			var remaining: float = line.until-game.clock
			if remaining<=0:
				continue
			var fade := clampf(remaining/0.35,0,1)
			var ink: Color = game.art.shard_colors.get(line.tag,GOLD)
			var pos := Vector2(12,y)
			var text := "%s碎片 +%d" % [line.tag,line.count]
			draw_string_outline(type,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,8,3,Color(INK,fade))
			draw_string(type,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,8,Color(ink.lightened(0.35),fade))
			y += 11
	var seconds := maxi(0, ceili(game.remaining))
	var time := "%02d:%02d" % [floori(seconds / 60.0), seconds % 60]
	_matte(Rect2(210,8,60,24))
	var time_ink := EMBER if seconds<30 else WHITE
	var dial := Vector2(220,20)
	_ring(dial,4.6,EMBER if seconds<30 else SOFT,0.85)
	_stroke([dial+Vector2(0,-2.7),dial,dial+Vector2(2,1.3)],time_ink,0.85)
	_hud_center(time,246,25,13,time_ink)
	if game.extraction>0 and game.extract_gate>=0:
		_matte(Rect2(191,38,98,24))
		_hud_center("%s撤离  %.1f 秒" % [game.GATE_NAMES[game.extract_gate],ceilf(game.extraction*10)/10],240,50,9,MINT)
		_track(Rect2(198,55,84,2.5),1.0-game.extraction/game.EXTRACT_TIME,MINT)

func shield_amount(value: float) -> String:
	var text := String.num(value,1).trim_suffix(".0")
	return "<0.1" if text=="0" and value>0 else text

func _meter_rect(y: int) -> Rect2:
	return Rect2(36,y-2,58,4)

# Recovery and cost previews share the exact scale of the resource they modify.
func _meter_segment(y: int, start: float, finish: float, maximum: float, tint: Color, below := false) -> void:
	var rect := _meter_rect(y)
	var left := clampf(start/maximum,0,1)*rect.size.x
	var right := clampf(finish/maximum,0,1)*rect.size.x
	if right>left:
		_matte(Rect2(rect.position.x+left,y+2.5 if below else y-2,right-left,1.6 if below else 4),tint,1)

func meters(title: String, value: float, y: int, color: Color, maximum := 100.0) -> void:
	_hud_label(title,14,y+3,8,SOFT)
	_track(_meter_rect(y),value/maximum,color)
	_right_text(str(ceili(value)),117,y+3,9,WHITE)

const MAP_AREA := Rect2(394,15,72,57)

func map_point(world: Vector2) -> Vector2:
	return (MAP_AREA.position+world*MAP_AREA.size/game.MAP).round()

func gate_at(mouse: Vector2) -> int:
	if not MAP_AREA.has_point(mouse):
		return -1
	for i in game.GATES.size():
		if mouse.distance_squared_to(map_point(game.GATES[i]))<=20:
			return i
	return -1

func site_at(mouse: Vector2) -> Dictionary:
	var nearest := {}
	var best := 16.0
	if MAP_AREA.has_point(mouse):
		for site in game.chests:
			var d := mouse.distance_squared_to(map_point(site.p))
			if d<=best:
				best = d
				nearest = site
	return nearest

func _lord_marker(p: Vector2) -> void:
	var top := p-Vector2(0,2.7)
	var left := p+Vector2(-2.5,2)
	var right := p+Vector2(2.5,2)
	draw_colored_polygon(PackedVector2Array([top,left,right]),EMBER)
	_stroke([top,left,right,top],EMBER,0.45)

func draw_map() -> void:
	_matte(Rect2(388,8,84,77))
	_matte(MAP_AREA,Color("#213832"),2)
	for route in game.PATHS:
		var path := PackedVector2Array()
		for point in route:
			path.append(map_point(point))
		if path.size()>1:
			_stroke(path,Color("#78816b"),0.7)
	var mouse := get_global_mouse_position()
	var interactive: bool = game.state=="play" and not game.inventory_open and game.pickup_drag.is_empty() and game.armed_item.is_empty() and game.extraction<=0
	var hovered := gate_at(mouse) if interactive else -1
	var hovered_site := site_at(mouse) if interactive and hovered<0 else {}
	for i in game.GATES.size():
		var p := map_point(game.GATES[i])
		_ring(p,2.35,MINT,0.85)
		if i==game.pinned_gate or i==hovered:
			_ring(p,4.5,GOLD if i==hovered else MINT,0.75)
	for pool in game.POOLS:
		var p := map_point(pool)
		_disc(p,1.15,Color("#65ceeb"))
	for ally in game.coop.teammates.values():
		var p := map_point(ally)
		_disc(p,3,INK)
		draw_colored_polygon(PackedVector2Array([p+Vector2(0,-3),p+Vector2(3,0),p+Vector2(0,3),p+Vector2(-3,0)]),Color("#72cdff"))
	for chest in game.chests:
		var p := map_point(chest.p)
		var tint: Color = Color("#756952") if chest.open else game.SITE_STYLE[chest.kind].color
		if chest.kind=="archive":
			_stroke([p+Vector2(-1.8,-1.4),p+Vector2(-1.8,1.1),p+Vector2(0,1.7),p+Vector2(1.8,1.1),p+Vector2(1.8,-1.4)],tint,0.9)
		elif chest.kind=="crystal":
			if not chest.open:
				tint = game.art.shard_colors.get(chest.tag,tint)
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-2.5),p+Vector2(1.7,0),p+Vector2(0,2.5),p-Vector2(1.7,0)]),tint)
		else:
			_disc(p,1.8,tint)
		if is_same(chest,game.pinned_site) or (is_same(chest,hovered_site) and not chest.open):
			_ring(p,4.5,GOLD,0.8)
	for e in game.enemies:
		if e.get("boss", false):
			_lord_marker(map_point(e.p))
	for anchor in game.anchors.values():
		if anchor.get("fold","")=="home_fold":
			var door:=map_point(anchor.p)
			_stroke([door+Vector2(-3,2),door+Vector2(-3,-2),door+Vector2(0,-4),door+Vector2(3,-2),door+Vector2(3,2)],Color("#d5baff"))
	var hero := map_point(game.player)
	var chanting:bool=game.tree_chant(game.armed_item)
	if chanting:
		var extent:float=game.forest.radius(game.focus_amount())
		var prev:=map_point(game.player+Vector2.RIGHT*extent)
		for i in range(1,97):
			var point:=map_point(game.player+Vector2.from_angle(TAU*i/96.0)*extent)
			if MAP_AREA.has_point(prev) and MAP_AREA.has_point(point) and prev!=point:draw_line(prev,point,Color("#c9ff92"),1)
			prev=point
		for t in game.forest.eligible(game,extent):
			var mark:=map_point(t.p)
			_disc(mark,0.9,Color("#c9ff92"))
	for w in game.forest.walkers:
		var mark:=map_point(w.p)
		_disc(mark,1.1,Color("#89d86c"))
	for source:Vector2 in game.sap.sources:
		var p:=map_point(source)
		_stroke([p+Vector2(-3,-2),p,p+Vector2(3,-3)],Color("#a5ebbe"))
		_stroke([p,p+Vector2(0,3)],Color("#86e8ff"))
	for v in game.coop.ally_passages:
		var start:=map_point(v.origin)
		var shore:=map_point(v.point)
		var ally_ink:=Color("#72cdff")
		if start!=shore:draw_dashed_line(start,shore,ally_ink,1,3)
		draw_arc(shore,4,0,TAU,4,ally_ink,1)
	_disc(hero,2.9,INK)
	_disc(hero,1.85,WHITE)
	if chanting:
		var r:float=game.forest.radius(game.focus_amount())
		_hud_center("唤林 %d · %d 棵"%[roundi(r),game.forest.eligible(game,r).size()],430,81,7,MINT)
		return
	if not game.voyage.is_empty():
		var v:Dictionary=game.voyage
		var shore:=map_point(v.point)
		if shore!=hero:draw_dashed_line(hero,shore,Color("#c1c0f2"),1,3)
		draw_arc(shore,5.5,0,TAU,4,Color("#eee6ff"),1)
		_hud_center("渡往 "+v.title,430,81,7,WHITE)
		return
	if hovered>=0:
		_hud_center(game.GATE_NAMES[hovered]+(" · 取消标记" if hovered==game.pinned_gate and game.pinned_site.is_empty() else " · 标记"),430,81,7,GOLD)
		return
	if not hovered_site.is_empty():
		var style: Dictionary = game.SITE_STYLE[hovered_site.kind]
		var action := "已搜" if hovered_site.open else ("取消" if is_same(hovered_site,game.pinned_site) else "标记")
		_hud_center(game.site_title(hovered_site)+" · "+action,430,81,7,style.color)
		return
	if game.pinned_gate>=0 or not game.pinned_site.is_empty():
		var site: bool = not game.pinned_site.is_empty()
		var tint := GOLD if site else MINT
		var target: Vector2 = game.pin_destination()
		var dir: Vector2 = (game.project(target)-game.project(game.player)).normalized()
		var middle := Vector2(399,78)
		if game.player.distance_to(target)>=game.LOOT_RADIUS:
			_stroke([middle-dir*4,middle+dir*4],tint)
			_stroke([middle+dir.orthogonal()*2,middle+dir*4,middle-dir.orthogonal()*2],tint)
		else:
			_disc(middle,2,tint)
		_hud_label(game.site_title(game.pinned_site) if site else game.GATE_NAMES[game.pinned_gate],406,81,7,tint)
		_right_text("已到达" if game.player.distance_to(target)<game.LOOT_RADIUS else "距 %d" % ceili(game.player.distance_to(target)),467,81,7,SOFT)
		return
	_disc(Vector2(395,78.5),1.7,GOLD)
	_hud_label("物资",400,81,7,WHITE)
	_lord_marker(Vector2(420,78.5))
	_hud_label("领主",425,81,7,WHITE)
	_ring(Vector2(445,78.5),2.1,MINT,0.8)
	_hud_label("撤离",450,81,7,WHITE)

func belt_name_size(title: String, width: int) -> int:
	for size in [9,8]:
		if type.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=width:
			return size
	return 7

func belt_name(title: String, x: int, baseline: int, width: int, color: Color) -> void:
	var size := belt_name_size(title,width)
	var used := type.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if used<=width:
		_hud_label(title,x+roundf((width-used)/2),baseline,size,color)
	else:
		bounded_label(title,x,baseline,width,size,color)

func belt_cast_hint() -> String:
	var key: String = "QWER"[game.selected]
	var item: Dictionary = game.active_item()
	if item.is_empty():
		return key+" · 空槽"
	if game.Catalog.describe(item).type=="passive":
		return key+" 被动 · 自动生效"
	if game.night.get("slot",-1)==game.selected:return key+" 再按 · 收步"
	if game.bolt.get("slot",-1)==game.selected:return key+" 再按 · 截雷"
	if game.wing_recast(game.selected,item):
		if game.wing.mode=="stoop":return key+" 再按 · 俯冲"
		return key+(" 松键 · 落地" if game.wing.has("hold") else " 再按 · 落地")
	if game.Catalog.describe(item).program.get("wing","")=="upkeep" and not game.normal_cast(game.selected):return key+" 按住 · 御风"
	if game.charged_cast(item) and not game.normal_cast(game.selected):return key+" 蓄势 · 松键释放"
	return key+(" 常规 · 左键释放" if game.normal_cast(game.selected) else " 快捷 · 按键释放")

func skill_rect(index: int) -> Rect2:
	if not game.touch_controls:return Rect2(8+47*index,234,44,28)
	var p:Vector2=THUMB_CENTERS[index]+Vector2(PhoneFrame.thumb_margin(),0)
	var r:float=THUMB_RADII[index]
	return Rect2(p-Vector2.ONE*r,Vector2.ONE*2*r)

func skill_at(p:Vector2)->int:
	for i in 4:
		var b:=skill_rect(i)
		if game.touch_controls:
			if p.distance_squared_to(b.get_center())<=THUMB_RADII[i]*THUMB_RADII[i]:return i
		elif b.has_point(p):return i
	return -1

func action_rect()->Rect2:
	return Rect2(296+PhoneFrame.thumb_margin(),230,67,29)

func basic_center()->Vector2:
	return Vector2(334+PhoneFrame.thumb_margin(),198)

func draw_thumb_basic()->void:
	var skill=game.basic
	var p:=basic_center()
	_disc(p,18,_SELECTED if skill.thumb else _MATTE)
	_ring(p,17.25,_TRACK,1.25)
	_ring(p,17.25,MINT,1.25,1.0-skill.remaining/skill.DELAY[skill.kind])
	_hud_center(skill.NAMES[skill.kind],p.x,p.y+3,9,WHITE)

func thumb_skill(i:int,chosen:Dictionary,forecast:Dictionary,rate:float)->void:
	var p:=skill_rect(i).get_center()
	var r:float=THUMB_RADII[i]
	var item:Dictionary=game.sealed if i==3 else game.slots[i]
	var c:=SOFT
	var top:="封存槽" if i==3 else str(i+1)
	var bottom:="空"
	var line:=LINE
	var wait:float=0
	var progress:=0.0
	if not item.is_empty():
		var s:Dictionary=game.Catalog.describe(item)
		c=s.color
		var cost: int = game.cast_cost(s)
		top="%s %d"%[s.tag.left(1),cost]
		bottom=s.name
		line=Color(c,.72)
		var again:=""
		if game.wing_recast(i,item):again="俯冲" if game.wing.mode=="stoop" else "落地"
		elif game.can_return(i,item):again="续步" if game.anchors[i].get("fold","")=="stride_fold" else "再按"
		elif s.program.get("coil",0)>=8 and not game.coil_at(item).is_empty():again="合阵"
		elif s.program.has("unforge") and not game.forge_cells(item).is_empty():again="化剑"
		elif not game.door_cells(item).is_empty():again="移门"
		elif s.program.get("earth_rank",0)==9 and not game.Catalog.Program.Earth.own(game,item.uid).is_empty():again="移阵"
		if s.type=="passive":top="被动"
		elif again!="":top=again
		elif game.casts[i]>0:
			wait=float(forecast.eta[i] if not forecast.is_empty() else game.casts[i])/rate
			top="待放" if game.queued_cast.get("slot",-1)==i else ("让时" if not forecast.is_empty() and forecast.rate[i]==0 else "%.1fs"%(ceilf(wait*10)/10))
			progress=clampf(1-game.casts[i]/maxf(.01,s.program.cooldown),0,1)
		elif game.energy<cost:
			top="缺%d"%ceili(cost-game.energy)
			c=EMBER
			line=EMBER
	var current := is_same(chosen,item) and not item.is_empty()
	_disc(p,r,_SELECTED if current else _MATTE)
	if wait>0:
		_ring(p,r-0.9,_TRACK,1.6)
		_ring(p,r-0.9,GOLD,1.6,progress)
	else:
		_ring(p,r-0.9,MINT if current else line,1.6 if current else 1.0)
	_hud_center(top,p.x,p.y-1,9 if i==0 else 8,GOLD if wait>0 else c)
	belt_name(bottom,int(p.x-r+3),int(p.y+9),int(2*r-6),WHITE if wait<=0 else SOFT)
	if i==3 and not item.is_empty():
		var badge := p+Vector2(11,-12)
		_disc(badge,5.3,MINT)
		_hud_center("封",badge.x,badge.y+2.5,7,INK)

func skill_label(i: int) -> String:
	return (["一","二","三","封"][i] if game.touch_controls else "QWER"[i])

func _skill_value(x: int, text: String, tint: Color) -> void:
	var size := 7 if type.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,7).x<=22 else 6
	_right_text(text,x+41,258,size,tint)

func _belt_row(x: int, slots: int, width: int, step: int) -> void:
	_matte(Rect2(x,234,(slots-1)*step+width,28))
	for i in range(1,slots):
		var edge := x+i*step-(step-width)*0.5
		_stroke([Vector2(edge,239),Vector2(edge,257)],Color(LINE,0.65),0.5)

func _belt_hint(text: String, tint := WHITE, progress := false) -> void:
	var limit := 276 if game.touch_controls else 330
	var size := 8
	var width := type.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if width>limit:
		size = 7
		width = type.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var y := 228 if progress else 229
	_matte(Rect2(8,y-10,minf(width,limit)+10,13),_MATTE,2)
	if width>limit:
		draw_set_transform(Vector2(13,y),0,Vector2(limit/width,1))
		_hud_label(text,0,0,size,tint)
		draw_set_transform(Vector2.ZERO)
	else:
		_hud_label(text,13,y,size,tint)

func draw_belt() -> void:
	var chosen: Dictionary = game.active_item()
	var active: Dictionary = game.Catalog.describe(chosen)
	var feedback: Dictionary = game.cast_feedback
	var empty_r: bool = feedback.get("slot",-1)==3 and game.sealed.is_empty() and feedback.item.is_empty() and feedback.until>game.clock
	var rejected: bool = feedback.get("slot",-1)==game.selected and feedback.until>game.clock and feedback.item==chosen
	var forge_count:int=game.forge_cells(chosen).size()
	var gate_cells:Array=game.door_cells(chosen)
	var coil:Dictionary=game.coil_at(chosen)
	var pulling_coil:bool=not coil.is_empty() and not game.coil_at(chosen,game.thumb_target(game.touch_point) if game.touch_aim_drag else game.mouse_world()).is_empty()
	var moving_gate:bool=game.aiming_door(game.thumb_target(game.touch_point) if game.touch_aim_drag else game.mouse_world(),gate_cells)
	var charging:bool=active.type=="sword_dragon" and not game.armed_item.is_empty() and is_same(chosen,game.armed_item)
	var show_mode: bool = not game.touch_controls and not game.armed_item.is_empty() and game.forest.walkers.is_empty()
	var muster:Dictionary={}
	var cloth:Dictionary={}
	var spring:Dictionary={}
	if active.program.has("spring_rank"):
		for v in (game.coop.room_springs if game.coop.active else game.floods):
			if v.get("spring_rank",0)==active.program.spring_rank and v.get("owner",game.coop.account)==game.coop.account:spring=v
	if active.program.has("curtain"):
		for v in game.Catalog.Program.Curtain.screens(game):
			if v.rank==active.program.curtain and v.get("own",false):cloth=v
	var forecast:Dictionary=game.clock_forecast() if game.passive_totals.get("clock_rank",0)>0 and game.casts.max()>0 else {}
	if charging:
		var f:float=game.focus_amount()
		muster=game.swords.summon_plan(game.energy,game.swords.planted.size(),f)
		draw_muster(muster,f)
	if empty_r:
		_belt_hint("封存槽为空" if game.touch_controls else "R · 封存槽为空",EMBER)
	elif rejected:
		_belt_hint("%s · %s · %s" % [skill_label(game.selected),active.name,feedback.message],EMBER)
	elif not game.bolt.is_empty():
		var run:Dictionary=game.bolt
		var worn:Dictionary=game.sealed if run.slot==3 else game.slots[run.slot]
		var note:="原路折返" if run.back else "第 %d 段 · %s"%[run.leg+1,"借敌" if run.nodes[run.leg].has("hp") else "踏剑"]
		_belt_hint("%s · %s"%[game.seal_name(worn),note],GOLD)
	elif active.program.get("bolt",0)==9:
		var verb:="松手出发" if game.touch_aim_drag else "自动接雷"
		_belt_hint("%s · %s · 每段选最远雷点"%[active.name,verb],MINT)
	elif game.void_ball.slot==game.selected:
		var s=game.void_ball
		_belt_hint("虚空球 · 范围 %d · 每秒耗法力 %.1f"%[roundi(s.reach()),s.upkeep()],MINT)
	elif not game.voyage.is_empty():
		var v:Dictionary=game.voyage
		var left:=maxf(0,v.hold-v.elapsed)
		var verb:="等候敌袭" if v.rank==6 else "起渡"
		if v.rank==5 and v.elapsed>=v.hold:
			left=maxf(0,v.hold+game.Catalog.Program.Passage.rules["5"].grace-v.elapsed)
			verb="等候落点腾空"
		var status:="等待房间确认" if v.phase!="hold" else "%s %.1f 秒"%[verb,ceilf(left*10)/10]
		_belt_hint("%s · %s    %s"%[game.seal_name(game.sealed if v.slot==3 else game.slots[v.slot]),v.title,status],WHITE,true)
		box(8,230,139,2,LINE)
		box(8,230,roundi(139*clampf(v.elapsed/v.hold,0,1)),2,Color("#b6c1f3"))
	elif charging:
		_belt_hint("万剑归宗 · "+("松手释放" if game.touch_controls else belt_cast_hint()+" · 右键取消"),MINT)
		show_mode = false
	elif game.feather.available(game.clock)>.01:
		_belt_hint("%s · 可再移动 %d   剩余 %.1f 秒"%[game.feather.FORMS[game.feather.rank][0],ceili(game.feather.reserve),game.feather.until-game.clock],MINT,true)
		box(8,231,96,2,LINE)
		box(8,231,ceili(game.feather.reserve),2,MINT)
	elif not game.wing.is_empty():
		var w:Dictionary=game.wing
		var note:="余量 %.1f 秒"%game.fly_left
		if w.mode=="upkeep":
			note="余法约 %.1f 秒 · %s落地"%[game.energy/game.Catalog.Program.AIR_DRAIN,"松手" if w.has("hold") or w.has("finger") else "再按"+skill_label(w.slot)]
		elif w.mode=="stoop":note+=" · "+("脚下受阻" if game.collision(game.player,7) else "再按%s俯冲 · 基础伤害 %d"%[skill_label(w.slot),roundi(24+0.8*minf(150,w.distance))])
		elif w.mode=="ridge":note+=" · "+("本次已续航" if w.renewed else "可借岭续航")
		_belt_hint("御风 · "+note,MINT)
	elif not coil.is_empty():
		_belt_hint("瞄准原雷再按 · 合阵不耗法力",GOLD)
	elif forge_count>0:
		var where:Vector2=game.thumb_target(game.touch_point if game.touch_aim_drag else game.aim_origin) if game.touch_controls else game.mouse_world()
		var draw_plan:Dictionary=game.Catalog.Program.Forge.plan(game,active.program.unforge,game.forge_cells(chosen),where)
		_belt_hint("%s · %s"%[active.name,draw_plan.error if draw_plan.error!="" else "此处化 %d 剑 · 再按不耗法力"%draw_plan.cells.size()],GOLD)
	elif not gate_cells.is_empty():
		_belt_hint("一线关 · 瞄准墙板移门不耗法力，瞄准远处空地另立新关",GOLD)
	elif active.program.get("earth_rank",0)==9 and not game.Catalog.Program.Earth.own(game,chosen.uid).is_empty():
		var ward:Dictionary=game.Catalog.Program.Earth.own(game,chosen.uid)
		_belt_hint("石力 %s · 剩余 %.1f 秒 · 瞄自己或队友移阵"%[shield_amount(ward.reserve),ward.ttl],GOLD)
	elif not game.guise.is_empty():
		var face:Dictionary=game.guise
		var seen:String=(" · 无人识破" if face.seen.is_empty() else " · %d 人识破"%face.seen.size()) if face.rank>=8 else ""
		_belt_hint("伪装 · %s    剩余 %.1f 秒%s"%[game.guise_name(face),maxf(0,face.until-game.clock),seen],MINT)
	elif active.program.get("stride_rank",-1)==game.wind_stride.rank:
		var pace:float=game.wind_stride.read(game,game.player,Vector2.ZERO).factor
		_belt_hint("%s · 当前步法 %.2f 倍    剩余 %.1f 秒"%[active.name,pace,game.sprint_left],MINT)
	elif active.type=="sacrifice" and (not game.armed_item.is_empty() or Input.is_key_pressed(KEY_SHIFT)):
		var target:Vector2=game.thumb_target(game.touch_point) if game.touch_aim_drag else game.mouse_world()
		var trade:Dictionary=game.blood_offer(active.program,target)
		var cost:float=trade.pay
		var offer:="生命 -%s   血盾 +%s"%[shield_amount(cost),shield_amount(trade.shield)] if trade.shield>0 else "生命 -%s   血盾续时"%shield_amount(cost)
		if trade.heal>0:offer="拆盾 %s   回血 +%s"%[shield_amount(-trade.shield),shield_amount(trade.heal)]
		_belt_hint(active.name+" · "+(trade.error if trade.error!="" else offer),GOLD if trade.error=="" else EMBER)
		if trade.error=="" and cost>0:
			_meter_segment(_LIFE_Y,game.health-cost,game.health,game.max_health(),EMBER,true)
	elif game.tree_chant(game.armed_item):
		var t:float=game.focus_amount()
		_belt_hint("万木行军 · 吟唱 %.1f / 3 秒 · %s唤醒"%[t*3,"点击" if not game.touch_controls and game.normal_cast(game.selected) else "松手"],MINT,true)
		box(8,231,132,3,LINE);box(8,231,132*t,3,MINT)
	elif active.program.get("plant_rank",0)==9:
		_belt_hint("万木行军 · 随从 %d   按住扩大唤林范围"%game.forest.walkers.filter(func(w):return w.owner==game.coop.account).size(),MINT)
	elif game.focus_fan(game.armed_item):
		_belt_hint("束薪成炬 · 收束 %d%%   %s"%[roundi(game.focus_amount()*100),"左键释放" if not game.touch_controls and game.normal_cast(game.selected) else "松手释放"],GOLD)
	elif active.type=="sword_dragon" and game.swords.dragons.has(game.coop.account if game.coop.active else ""):
		var dragon=game.swords.dragons[game.coop.account if game.coop.active else ""]
		_belt_hint("万剑归宗 · 余剑 %d    剑速 %.1f（当前移速 × %.1f）"%[dragon.count,game.movement_speed()*dragon.SPEED_RATIO,dragon.SPEED_RATIO],GOLD)
	elif chosen.get("id",-1) in [0,3,22] and game.passive_totals.get("fuel_rank",0)>=2:
		var multi:float=game.fuel_multiplier(chosen.id)
		var cycle:String="   积薪 %d/2"%(game.fire_count%3) if game.passive_totals.fuel_rank in [5,9] else ""
		_belt_hint("%s · 此次火伤 ×%.2f%s"%[active.name,multi,cycle],GOLD if multi>1 else SOFT)
	elif not game.armed_item.is_empty():
		_belt_hint(active.name+" · "+("滑动瞄准，松手施放" if game.touch_controls else belt_cast_hint()+" · 右键取消"),MINT)
		show_mode = false
	elif not spring.is_empty():
		var r:Dictionary=game.Catalog.Program.Spring.forms[str(spring.spring_rank)]
		_belt_hint("%s · 存水 %s / %d    余 %.1f 秒"%[active.name,shield_amount(spring.water),r.cap,spring.ttl],Color("#97e9e1"))
	elif not cloth.is_empty():
		var edges:int=cloth.edges.size()/2
		var timer:float=maxf(0,(cloth.end-Time.get_ticks_msec())/1000.0) if cloth.has("end") else cloth.ttl
		_belt_hint(active.name+" · "+("余 %d 面帘    %.1f 秒"%[edges,timer] if edges>0 else "支点已毁，帘已消失"),active.color)
	elif game.passive_totals.get("clock_rank",0)==9 and not forecast.is_empty() and forecast.rate[game.clock_slot]>1.0:
		var donors:=PackedStringArray()
		for i in 4:
			if forecast.rate[i]==0:donors.append(skill_label(i))
		_belt_hint("主钟 %s · %d 倍走时    %s 让时"%[skill_label(game.clock_slot),int(forecast.rate[game.clock_slot]),"、".join(donors)],MINT)
	elif game.touch_controls or Input.is_key_pressed(KEY_SHIFT):
		if not chosen.is_empty():
			_belt_hint(active.name+" · "+active.hint)
	if show_mode and game.state=="play" and not game.inventory_open:
		var hint := belt_cast_hint()
		var w := ceilf(type.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x)+10
		_matte(Rect2(299-w*0.5,240,w,16))
		_hud_center(hint,299,251,8,WHITE)
	if (Input.is_key_pressed(KEY_SHIFT) or not game.armed_item.is_empty()) and game.state=="play" and not game.inventory_open and game.extraction<=0 and game.hot_swap<0 and not chosen.is_empty() and active.type!="passive" and not game.can_return(game.selected,chosen):
		if not pulling_coil and forge_count==0 and not moving_gate and not game.wing_recast(game.selected,chosen):draw_mana_preview(muster.cost if charging and muster.can else game.cast_cost(active))
	var common_rate:float=game.cooldown_rate(game.passive_totals)
	if game.touch_controls and OS.has_feature("bili_toy"):draw_thumb_basic()
	if not game.touch_controls:
		_belt_row(8,4,44,47)
	for i in 4:
		if game.touch_controls:
			thumb_skill(i,chosen,forecast,common_rate)
			continue
		var rect := skill_rect(i)
		var x := int(rect.position.x)
		var item: Dictionary = game.sealed if i == 3 else game.slots[i]
		var current: bool = game.selected==i
		var failed: bool = (current and rejected) or (i==3 and empty_r)
		if current or failed:
			_matte(rect,Color("#492a25") if failed else _SELECTED)
			_matte(Rect2(x+3,250,9,10),EMBER if failed else MINT,2)
		_hud_center(skill_label(i),x+7,258,8,INK if current or failed else SOFT)
		if item.is_empty():
			_hud_center("封存槽" if i==3 else "技能槽",x+22,246,8,SOFT)
			_skill_value(x,"空",EMBER if failed else SOFT)
			continue
		var spec: Dictionary = game.Catalog.describe(item)
		if i==game.clock_slot and game.clock_candidate(i):
			_disc(Vector2(x+3,237),1.5,GOLD)
		var debt:float=game.borrowed_time.get(item.get("uid",item.id),0.0)
		if debt>0:
			_hud_center("欠时 %.1f 秒"%debt,x+22,241,7,GOLD)
			_hud_center(spec.name,x+22,249,belt_name_size(spec.name,39),WHITE)
		else:
			belt_name(spec.name,x+2,246,40,WHITE)
		_hud_center(spec.tag.left(1),x+17,258,7,spec.color)
		if spec.type == "passive":
			_skill_value(x,"被动",SOFT)
		elif game.wing_recast(i,item):
			_skill_value(x,"俯冲" if game.wing.mode=="stoop" else "落地",MINT)
		elif spec.program.get("coil",0)>=8 and not game.coil_at(item).is_empty():
			_skill_value(x,"合阵",MINT)
		elif spec.program.get("unforge",false) and not game.forge_cells(item).is_empty():
			_skill_value(x,"化剑",MINT)
		elif not game.door_cells(item).is_empty():
			_skill_value(x,"移门",MINT)
		elif game.can_return(i,item):
			var fold:String=game.anchors[i].get("fold","")
			var blocked:bool=fold!="stride_fold" and game.blink_landing(i,item,game.player).blocker!=""
			var verb:String={"book_fold":"赴","stride_fold":"续","mirror_fold":"镜","home_fold":"回门"}.get(fold,"归")
			var time:float=game.anchors[i].ttl
			_skill_value(x,("阻" if blocked else verb)+("%.1f"%(ceilf(time*10)/10) if time>=0 else ""),EMBER if blocked else MINT)
		elif game.casts[i] > 0:
			var buffered: bool = game.queued_cast.get("slot",-1)==i
			var eta:float=(forecast.eta[i] if not forecast.is_empty() else game.casts[i])/common_rate
			var held:bool=not forecast.is_empty() and forecast.rate[i]==0.0
			_skill_value(x,"待放" if buffered else ("让时" if held else "%.1fs" % (ceilf(eta*10)/10)), SOFT if held else GOLD)
			var progress := clampf(1.0-float(game.casts[i])/maxf(0.01,spec.program.cooldown),0,1)
			_track(Rect2(x+3,260.5,38,1.3),progress,GOLD if buffered else MINT)
		else:
			var cost: int = game.cast_cost(spec)
			var lack := ceili(cost-game.energy)
			_skill_value(x,"缺%d"%lack if lack>0 else str(cost),EMBER if lack>0 else WHITE)
	_matte(PASSIVE_BELT)
	_hud_center("被动槽",220,246,8,SOFT)
	if game.passive.is_empty():
		_hud_center("空",220,258,7,SOFT)
	else:
		var spec: Dictionary = game.Catalog.describe(game.passive)
		belt_name(spec.name,200,258,40,spec.color)
	if not game.touch_controls:
		_matte(Rect2(356,219,45,13),_MATTE,2)
		_hud_center("背包  %d/3" % game.bag_count(),378,229,8,WHITE)
	_belt_row(8 if game.touch_controls else 356,3,36,38)
	for i in 3:
		var x := (8 if game.touch_controls else 356) + 38 * i
		var hovered: bool = not game.pickup_drag.is_empty() and bag_at(get_global_mouse_position())==i
		if hovered or game.hot_swap==i or not game.touch_replace.is_empty():
			_matte(Rect2(x,234,36,28),_SELECTED if game.bag[i].is_empty() else Color("#463b24"))
			_stroke([Vector2(x+7,260),Vector2(x+29,260)],MINT if game.bag[i].is_empty() else GOLD)
		if not game.bag[i].is_empty():
			draw_inventory_item(game.bag[i], x)
			if game.recent_chest_item(game.bag[i]):
				draw_reward_mark(Vector2(x+32,237))
		else:
			_stroke([Vector2(x+15,248),Vector2(x+21,248)],LINE,0.9)

func draw_muster(plan:Dictionary,f:float) -> void:
	var x:=13
	var w:=144
	_matte(Rect2(x-5,184,w+10,33))
	var text:="收 %d  ·  铸 %d  ·  耗法 %s"%[plan.take,plan.fresh,shield_amount(plan.cost)]
	if not plan.can:text="法力不足，起手九剑需 %d 点"%plan.min
	_hud_label(text,x,195,9,WHITE if plan.can else EMBER)
	_track(Rect2(x,199,w,3),f,MINT if plan.can else EMBER)
	var note:="场上无留剑"
	if plan.stock>0:
		if plan.mark<=1.0 and plan.can:
			var tick:=roundi(x+clampf(plan.mark,0,1)*(w-1))
			_stroke([Vector2(tick,197),Vector2(tick,204)],GOLD,1.2)
			note="轻点即可收齐 %d 把"%plan.stock if plan.mark<=0 else "全收 %d 把 · %.2f 秒"%[plan.stock,plan.mark*game.swords.CHARGE_TIME]
		else:note="留剑 %d 把 · 当前法力不足以全收"%plan.stock
	_hud_label(note,x,213,8,GOLD if plan.mark<=1 else EMBER)

func draw_mana_preview(cost: float) -> void:
	_meter_segment(_MANA_Y,game.energy-cost,game.energy,game.max_energy(),GOLD)
	if game.energy<cost:
		_meter_segment(_MANA_Y,game.energy,cost,game.max_energy(),EMBER)

func bag_at(p: Vector2) -> int:
	var x := 8 if game.touch_controls else 356
	if not Rect2(x, 234, 112, 28).has_point(p):
		return -1
	return int((p.x - x) / 38.0) if fmod(p.x-x,38.0)<36 else -1

func ground_rect() -> Rect2:
	return Rect2(388, 101, 84, 64 if game.touch_controls else 112)

static func ground_arrow(rect: Rect2, step: int) -> Rect2:
	return Rect2(rect.end.x-(23 if step<0 else 11),rect.position.y-14,11,13)

func draw_nearby(rect: Rect2) -> void:
	var items: Array = game.nearby_drops()
	var capacity: int = game.ground_window(rect,items.size())
	if items.is_empty():
		return
	var mouse: Vector2 = game.touch_point if game.touch_controls else get_global_mouse_position()
	var preview := ground_preview_at(mouse)
	if items.size()>capacity:
		var end: int = mini(items.size(),game.ground_offset+capacity)
		label("地面 %d-%d/%d"%[game.ground_offset+1,end,items.size()],rect.position.x+1,rect.position.y-4,8,GOLD)
		for step in [-1,1]:
			var arrow := ground_arrow(rect,step)
			var enabled: bool = game.ground_offset>0 if step<0 else end<items.size()
			panel(arrow.position.x,arrow.position.y,arrow.size.x,arrow.size.y,GOLD if enabled and arrow.has_point(mouse) else LINE)
			var mid := arrow.get_center().round()
			draw_polyline(PackedVector2Array([mid+Vector2(-3,-step*2),mid+Vector2(0,step*2),mid+Vector2(3,-step*2)]),WHITE if enabled else SOFT.darkened(0.5),1)
	else:
		label("附近刻印", rect.position.x + 3, rect.position.y - 4, 8, GOLD)
	for i in mini(items.size(), capacity):
		var item: Dictionary = items[game.ground_offset+i].item
		var spec: Dictionary = game.Catalog.describe(item)
		var y := rect.position.y + i * 16.0
		panel(rect.position.x, y, rect.size.x, 15, WHITE if not preview.is_empty() and preview.uid == item.uid else spec.color)
		label(spec.name, rect.position.x + 5, y + 11, 8, spec.color)
		label(game.rank_name(item), rect.end.x-22, y + 11, 8, SOFT)
		if game.recent_chest_item(item):
			draw_reward_mark(Vector2(rect.end.x-4,y+3))
	if not preview.is_empty():
		var row_y := rect.position.y + floorf((mouse.y - rect.position.y) / 16.0) * 16.0
		draw_ground_tooltip(Vector2(rect.position.x - 6, row_y), preview)

func draw_reward_mark(pos: Vector2) -> void:
	box(pos.x-2,pos.y,5,1,GOLD)
	box(pos.x,pos.y-2,1,5,GOLD)
	box(pos.x,pos.y,1,1,WHITE)

func ground_preview_at(point: Vector2) -> Dictionary:
	if game.state != "play" or not game.pickup_drag.is_empty() or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return {}
	if game.touch_controls and game.touch_lists.finger>=0 and game.touch_lists.moved:
		return {}
	return game.nearby_at(point).get("item", {})

func draw_ground_tooltip(anchor: Vector2, item: Dictionary) -> void:
	if Input.is_key_pressed(KEY_SHIFT):
		draw_skill_detail(item, get_global_mouse_position())
		return
	var spec: Dictionary = game.Catalog.describe(item)
	var wear: String = game.legend_status(item)
	var width := 166.0
	var height := 67.0 if wear.is_empty() else 81.0
	var x := anchor.x - width
	var y := clampf(anchor.y, 8.0, 230.0 - height)
	panel(x, y, width, height, spec.color)
	label(spec.name, x + 8, y + 16, 12, spec.color)
	label("%s · %s" % [spec.element_name, game.rank_name(item)], x + 61, y + 15, 9, SOFT)
	box(x + 8, y + 22, width - 16, 1, LINE)
	bounded_label(spec.hint, x + 8, y + 35,width-16,9)
	var use := "被动 · 装备后自动生效" if spec.type == "passive" else "主动 · 消耗 %d · 冷却 %.2f 秒" % [game.cast_cost(spec),spec.program.cooldown/game.cooldown_rate(game.passive_totals)]
	label(use, x + 8, y + 48, 8, SOFT)
	label(game.attribute_text(item), x + 8, y + 61, 8, MINT)
	if not wear.is_empty():
		label("传奇 · " + wear, x + 8, y + 74, 8, GOLD)

func belt_item_at(p: Vector2) -> Dictionary:
	var i:=skill_at(p)
	if i>=0:return game.sealed if i==3 else game.slots[i]
	if PASSIVE_BELT.has_point(p):
		return game.passive
	i = bag_at(p)
	return game.bag[i] if i >= 0 else {}

func draw_skill_detail(item: Dictionary, mouse: Vector2) -> void:
	var traits: Dictionary = game.prepared_traits() if game.state=="logistics" else {"stats":game.attributes,"passives":game.passive_totals}
	render_skill_detail(item,mouse,traits,"当前")

func detail_wrap(paragraphs: PackedStringArray, width: float) -> PackedStringArray:
	var rows := PackedStringArray()
	for paragraph in paragraphs:
		var line := ""
		for ch in paragraph:
			if type.get_string_size(line + ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x > width:
				rows.append(line)
				line = ""
			line += ch
		rows.append(line)
	return rows

func detail_layout(item: Dictionary, strength: int, extra: int) -> Dictionary:
	var book: String = game.profile.data.get("manual","")
	var key := [item.id,item.get("root",item.id),item.get("rank",1),item.get("node",0),strength,extra,book,game.profile.manual_choices(book),game.profile.data.get("manuals",{}).get(book,0)]
	if detail_key==key:
		return detail_cache
	var spec: Dictionary = game.Catalog.describe(item)
	var paragraphs: PackedStringArray = game.Details.lines(item,strength,game.affinity_damage(spec),game.unconditional_damage_rate())
	if spec.type in game.Cultivation.ATTACK_OPS or spec.type=="beacon":
		var bonuses := PackedStringArray()
		var perk: String = game.manual_perk()
		if perk in ["laststand","execute","siege"]:
			bonuses.append(game.Cultivation.TRAITS[perk].get_slice(" · ",1))
		if game.trained("hunter"):
			bonuses.append("对首领伤害 +15%")
		if not bonuses.is_empty():
			paragraphs.append("条件加成（未计入）："+"；".join(bonuses)+"。")
	if spec.type in game.Cultivation.ATTACK_OPS:
		if game.trained("repeat"):
			paragraphs.append("复诵：本次总耗法 %d。0.25 秒后朝原瞄准点再放一次；不另扣法力、不重置冷却，不重复触发施法被动。"%game.cast_cost(spec))
	if spec.type in ["fire","pierce"] and game.trained("homing"):
		paragraphs.append("寻星："+game.Cultivation.ADVANCED.homing[1])
	var result := {}
	for w in [224,284,354,420,464]:
		var rows := detail_wrap(paragraphs,w-18)
		var spacing := 13 if w<464 else clampi(floori((260.0-70-extra)/maxi(1,rows.size())),10,13)
		result = {"rows":rows,"w":w,"h":70+rows.size()*spacing+extra,"spacing":spacing}
		if result.h<=260:
			break
	detail_key = key
	detail_cache = result
	return detail_cache

func render_skill_detail(item: Dictionary, mouse: Vector2, traits: Dictionary, context: String, sealed := false, baseline := "") -> void:
	var spec: Dictionary = game.Catalog.describe(item)
	var stats: Array = traits.stats
	var extra := 12 if baseline!="" else 0
	var layout := detail_layout(item,stats[2],extra)
	var rows: PackedStringArray = layout.rows
	var w: int = layout.w
	var h: int = layout.h
	var x := clampf(mouse.x - w - 8 if mouse.x >= 240 else mouse.x + 8, 4, 476 - w)
	var y := clampf(mouse.y - h * 0.5, 4, 266 - h)
	panel(x, y, w, h, spec.color)
	label(spec.name, x + 8, y + 17, 13, spec.color)
	var name_width := type.get_string_size(spec.name,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	label("%s · %s · %s" % [spec.element_name, game.rank_name(item), "被动" if spec.type == "passive" else "主动"], x + 18 + name_width, y + 16, 9, SOFT)
	var timing := ("封存槽 · 被动生效" if sealed else "被动刻印") if spec.type=="passive" else "能耗 %d   |   冷却 %.2f 秒"%[game.cast_cost(spec),spec.program.cooldown/game.cooldown_rate(traits.passives)]
	label("%s力量 %d   |   %s"%[context,stats[2],timing], x + 8, y + 32, 9, GOLD)
	if extra:
		label(baseline,x+8,y+44,8,SOFT)
	box(x + 8, y + 38+extra, w - 16, 1, LINE)
	for i in rows.size():
		label(rows[i], x + 8, y + 52 + extra + i * layout.spacing, 9)
	label(game.attribute_text(item) + "   " + game.legend_status(item), x + 8, y + h - 7, 8, MINT)

func draw_pickup_drag() -> void:
	if game.pickup_drag.is_empty():
		return
	var item: Dictionary = game.pickup_drag.item
	var spec: Dictionary = game.Catalog.describe(item)
	var mouse: Vector2 = game.touch_point if game.touch_controls else get_global_mouse_position()
	var slot: int = game.pickup_bag_at(mouse)
	var allowed: bool = game.can_take_drop(game.pickup_drag)
	var h := 34 if slot >= 0 or not allowed else 19
	var p := (mouse+Vector2(8,-h-6)).clamp(Vector2(2,2),Vector2(359,268-h)).round()
	if slot >= 0:
		if game.inventory_open:
			var rect: Rect2 = game.inventory.slot_rect(slot+3)
			p = Vector2(rect.position.x,rect.position.y-h-3)
		else:
			p = Vector2(8 if game.touch_controls else 356-119-6,232-h)
	panel(p.x,p.y,119,h,spec.color)
	label("拾取 %s · %s"%[spec.name,game.rank_name(item)],p.x+5,p.y+13,9,spec.color)
	if not allowed:
		label("当前不可拾取",p.x+5,p.y+27,8,EMBER)
	elif slot>=0:
		var old: Dictionary = game.bag[slot]
		var detail := "放入背包 %d"%(slot+1) if old.is_empty() else "落地 %s · %s"%[game.seal_name(old),game.rank_name(old)]
		label(detail,p.x+5,p.y+27,8,MINT if old.is_empty() else GOLD)

func draw_inventory_item(item: Dictionary, x: int) -> void:
	var spec: Dictionary = game.Catalog.describe(item)
	belt_name(spec.name,x+2,246,32,spec.color)
	_hud_center(game.rank_name(item),x+18,258,7,SOFT)

func draw_prompt() -> void:
	if game.state != "play" or game.inventory_open:
		return
	if not game.interact.is_empty() and game.extraction <= 0.0 and game.pickup_drag.is_empty() and not game.touch_aim_drag:
		var full: bool = game.bag_count()==3 and game.interact.kind=="drop"
		if game.touch_controls:
			var rect := action_rect()
			_matte(rect,_SELECTED)
			var kind:String=game.interact.kind
			var verb:String={"chest":"搜取","gate":"撤离","obstacle":"拆除","fruit":"采收","drop":"替换" if full else "拾取"}.get(kind,"交互")
			var target:String=game.interact.label
			if kind=="chest":target=game.site_title(game.interact.target)
			elif kind=="gate":target=game.GATE_NAMES[game.interact.index]
			elif kind=="drop":target=game.seal_name(game.interact.target.item)
			elif kind=="fruit" and target.contains(" · "):
				verb=target.get_slice(" · ",0)
				target=target.get_slice(" · ",1)
			elif kind=="obstacle" and target.contains("  "):
				verb=target.get_slice("  ",0)
				target=target.get_slice("  ",1)
			if not game.touch_replace.is_empty():verb="取消";target="点背包格替换"
			_hud_center(verb,rect.get_center().x,rect.position.y+12,9,MINT)
			belt_name(target,int(rect.position.x)+3,int(rect.position.y)+24,int(rect.size.x)-6,WHITE)
		else:
			var action: String = "背包已满，拖入背包替换" if full else "[F]  "+game.interact.label
			var w := ceilf(type.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x)+14
			_matte(Rect2(240-w*0.5,164,w,17))
			_hud_center(action,240,176,9,GOLD if full else MINT)
	var text := ""
	if game.chest_notice_left>0 and game.chest_receipt.chest.recipe!="" and game.pickup_drag.is_empty():
		var page := "残页 · %s · 撤离后解锁"%game.chest_receipt.page
		var width := maxi(142,ceili(type.get_string_size(page,HORIZONTAL_ALIGNMENT_LEFT,-1,8).x)+14)
		_matte(Rect2(240-width*0.5,184,width,16))
		_hud_center(page,240,196,8,GOLD)
	if game.notice_time > 0:
		text = game.notice
	elif game.swap_left > 0 and game.extraction<=0:
		text = "换装冷却  %d 秒" % ceili(game.swap_left)
	if not text.is_empty() and game.pickup_drag.is_empty():
		var width := ceilf(type.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,9).x)+14
		var right := basic_center().x-22 if game.touch_controls else 384.0
		var mid := minf(240,right-width*0.5)
		_matte(Rect2(mid-width*0.5,201,width,16))
		_hud_center(text,mid,212,9,WHITE)
	if game.touch_controls:
		if game.stick_finger>=0:
			var stick:Vector2=game.stick_origin
			_disc(stick,26,Color(_MATTE,0.65))
			_ring(stick,25,LINE,1.25)
			_disc(stick+game.stick_axis*16,9,MINT)
		if game.void_ball.finger>=0:
			var s=game.void_ball
			_disc(s.origin,22,Color(_MATTE,0.8))
			_ring(s.origin,21,MINT,1.25)
			_disc(s.origin+s.axis*17,6,WHITE)
		if game.touch_aim_drag:
			var from: Vector2 = game.aim_origin
			var delta: Vector2 = (game.touch_point-from).limit_length(game.THUMB_RANGE)
			var cancel_at: Vector2 = game.thumb_cancel_center()
			var canceling: bool = game.touch_point.distance_to(cancel_at)<=16
			_disc(from,22,Color(_MATTE,0.85))
			_ring(from,21,MINT,1.3)
			if delta.length_squared()>0.01:
				_stroke([from,from+delta],MINT,1.5)
			_disc(from+delta,6,MINT)
			_disc(cancel_at,16,EMBER if canceling else _MATTE)
			_ring(cancel_at,15.4,EMBER,1.2)
			_hud_center("取消",cancel_at.x,cancel_at.y+3,9,INK if canceling else WHITE)
		_matte(TOUCH_BAG,_CONTROL)
		_hud_center("背包与状态",TOUCH_BAG.get_center().x,251,9,WHITE)
		return
	if not game.forest.walkers.is_empty():
		var order:="集火" if not game.forest.focus.is_empty() else ("驻守" if game.forest.destination!=Vector2.INF else "跟随")
		_matte(Rect2(255,239,90,18))
		_hud_center("树精 %d · %s"%[game.forest.walkers.size(),order],300,251,9,MINT)

func draw_end() -> void:
	box(0,0,480,270,Color("#04110fb3"))
	if game.state=="abandon":
		draw_exit_review()
		return
	var heading := "战局暂停"
	var seconds := maxi(0,ceili(game.remaining))
	var subtitle := "剩余 %02d:%02d，计时已暂停"%[floori(seconds/60.0),seconds%60] if game.touch_controls else "Shift + 技能键 预瞄     Tab 查看状态"
	var action := "Esc / Enter  继续"
	var color := WHITE
	match game.state:
		"settlement":
			heading = "结算未保存"
			subtitle = "本局结果尚未写入存档，请重试。"
			action = "重试结算" if game.touch_controls else "Enter  重试结算"
			color = EMBER
	var paused: bool = game.state=="pause"
	_matte(Rect2(115,76,250,143 if paused else 118),Color("#0d211d"))
	_hud_center(heading,240,107,17,color)
	_hud_center(subtitle,240,126 if paused else 132,9,SOFT)
	if paused:
		_hud_action(PAUSE_SETTINGS,"设置")
		_hud_action(PAUSE_RESUME,"继续战局" if game.touch_controls else "继续战局 · Esc",WHITE,true)
		_hud_action(PAUSE_EXIT,"核对离场损失" if game.touch_controls else "核对离场损失 · X")
	else:
		_hud_action(RETRY,action,WHITE,true)

func end_button(rect: Rect2, text: String, ink: Color) -> void:
	var hovered := rect.has_point(get_global_mouse_position())
	panel(rect.position.x,rect.position.y,rect.size.x,rect.size.y,ink if hovered else LINE)
	center(text,rect.get_center().x,rect.get_center().y+4,10,WHITE if hovered else ink)

func draw_exit_review() -> void:
	var review: Dictionary = game.exit_review
	_matte(Rect2(51,21,378,230),Color("#0d211d"))
	_hud_label("结算并退出游戏" if game.quit_after_settle else "中途离场核对",65,46,16,WHITE)
	_hud_label("按撤离失败结算",316,44,10,EMBER)
	_hud_label("丢失刻印 %d     损伤保留 %d"%[review.lost,review.worn],65,66,10,GOLD)
	box(65,71,350,1,LINE)
	_hud_label("刻印",69,86,9,SOFT)
	_hud_label("来源",233,86,9,SOFT)
	_hud_label("离场结果",313,86,9,SOFT)
	var rows: Array = review.rows
	for i in range(game.exit_scroll,mini(rows.size(),game.exit_scroll+EXIT_COUNT)):
		var row: Dictionary = rows[i]
		var y := 104+19*(i-int(game.exit_scroll))
		var spec: Dictionary = game.Catalog.describe(row.item)
		_hud_label("%d转 · %s"%[game.Craft.rank_of(row.item),spec.name],69,y,10,spec.color)
		_hud_label(row.source,233,y,9,SOFT)
		_hud_label(row.effect,313,y,9,EMBER if row.lost else (GOLD if game.Craft.legendary(row.item) else MINT))
		box(65,y+5,346,1,LINE)
	if rows.is_empty():
		_hud_center("没有刻印需要结算",240,136,10,SOFT)
	elif rows.size()>EXIT_COUNT:
		var h := EXIT_ROWS.size.y*EXIT_COUNT/rows.size()
		var offset: float = (EXIT_ROWS.size.y-h)*game.exit_scroll/(rows.size()-EXIT_COUNT)
		box(413,EXIT_ROWS.position.y,2,EXIT_ROWS.size.y,LINE)
		box(413,EXIT_ROWS.position.y+offset,2,h,GOLD)
	_hud_label("不会入库：碎片 %d   未知残页 %d   功法 %d"%[review.shards,review.pages,review.scrolls],65,204,10,GOLD)
	_hud_action(EXIT_KEEP,"返回战局" if game.touch_controls else "返回战局 · Esc",WHITE,true)
	_hud_action(EXIT_CONFIRM,("退出游戏" if game.quit_after_settle else "确认离场")+("" if game.touch_controls else " · Enter"),EMBER)

