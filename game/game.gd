extends Node2D

const Art = preload("res://field_art.gd")
const FoeContact = preload("res://foe_contact.gd")
var basic:=preload("res://basic_attack.gd").new()
const Sound = preload("res://seal_audio.gd")
const Hud = preload("res://hud.gd")
const Coop = preload("res://coop.gd")
const Logistics = preload("res://logistics.gd")
const LogisticsSave = preload("res://logistics_save.gd")
const RaidInventory = preload("res://raid_inventory.gd")
const Craft = preload("res://crafting.gd")
const Catalog = preload("res://seal_catalog.gd")
const Crop=preload("res://bud_crop.gd")
const Details = preload("res://seal_details.gd")
const SIZE := Vector2(480, 270)
const MAP := Vector2(2016, 1440)
const FLAT := Vector2(1, 0.72)
var SPAWN := Vector2(350, 520)
const ROUND := 300.0
const SPRING_RADIUS := 38.0
const SPRING_REGEN := 4.0
const FAN_ANGLE := 0.26
const WAVE_SPEED := 196.0
const WAVE_TIME := 0.92
const WAVE_LANES := 7
const WAVE_SLOW := 0.45
const SEALED_SLOT := 6
const PASSIVE_SLOT := 7
const MOVE_SPEED := 112.0
const STRIDE_RATE := .175
const FLIGHT_TIME := 1.55
const ANCHOR_TIME := 4.0
const NAV_SIZE := 16.0
const LOOT_RADIUS := 35.0
const LURE_TIME := 3.0
const BLOOD_RETURN := 0.42
const CONTRACT_RATIO := 0.55
const WALL_CELL := 12.0
const WALL_LIFE := 11.0
const WATER_RADIUS := 48.0
const CAST_REACH := 148.0
const SHOT_SPEED := 340.0
const MUZZLE_REACH := 12.0
const AREAS := {"mine":Details.MINE_TRIGGER, "lure":68.0, "beacon":Details.BEACON.radius, "pull":56.0, "surge":50.0,
	"bulwark":Catalog.Program.STONE_SHIELD.radius, "springwell":38.0, "phasepush":42.0,
	"stopattack":48.0, "water":WATER_RADIUS, "root":40.0, "veil":40.0, "stasis":40.0, "drain":44.0}
const BLUEPRINTS := Catalog.ITEMS
var CAMPS := [Vector2(526, 435), Vector2(775, 675), Vector2(980, 385), Vector2(1130, 720), Vector2(442, 1070), Vector2(840, 1200), Vector2(1420, 345), Vector2(1730, 535), Vector2(1400, 981), Vector2(1760, 1160)]
const CAMP_SITES := ["relic","relic","archive","crystal","crystal","archive","relic","crystal","archive","relic"]
const SITE_STYLE := {
	"relic":{"title":"遗物箱","action":"开启遗物箱","color":Color("#edbd65")},
	"archive":{"title":"残卷书架","action":"搜寻残卷","color":Color("#dfa6ed")},
	"crystal":{"title":"元素晶簇","action":"采集晶簇","color":Color("#70dfda")},
}
# Indexed by the resulting rank (two through nine), not by individual branch.
const PAGE_WEIGHTS := [32,24,17,12,8,4,2,1]
var GATES := [Vector2(184, 305), Vector2(1160, 882), Vector2(1810, 225), Vector2(686, 1310)]
var GATE_NAMES := ["西北门","中继门","东北门","南境门"]
const EXTRACT_TIME := 2.6
var POOLS := [Vector2(670, 252), Vector2(960, 840), Vector2(592, 1110), Vector2(1540, 430), Vector2(1560, 1100)]
const FOE_HP := [42.0, 42.0, 35.0, 38.0, 76.0, 48.0, 36.0, 43.0, 46.0, 44.0, 38.0, 50.0, 41.0, 56.0]
const FOE_SPEED := [81.0, 101.0, 69.0, 74.0, 55.0, 68.0, 62.0, 61.0, 72.0, 60.0, 64.0, 77.0, 72.0, 65.0]
const BREAKER := 13
const BREACH := {"reach":38.0,"wind":0.86,"damage":26.0,"cooldown":2.8}
const DISC_WARDEN := 12
const DISC := {"wind":0.70,"reach":132.0,"speed":190.0,"edge":3.0,"damage":14.0}
const GLEANER := 11
const GLEAN_REACH := 72.0
const GLEAN_WIND := 1.0
const WEAVER := 10
const CAMP_GUARDS := [[0,1],[1,2,3],[DISC_WARDEN,3],[BREAKER,GLEANER,5],[4,5],[5,6,7],[6,7],[BREAKER,8,9],[8,DISC_WARDEN],[9,WEAVER,GLEANER]]
const WEAVE_WIND := 0.75
const WEAVE_TIME := 3.0
const WEAVE_RANGE := 84.0
const WEAVE_ARMOR := 18.0
const PRISM_WIND := 0.8
const EMBER_WIND := 0.37
const EMBER_AIR := 0.48
const EMBER_RADIUS := 21.0
const EMBER_FLASH := 0.24
const PRISM_SWEEP := 1.1
const PRISM_ARC := 0.72
const PRISM_REACH := 116.0
const RIFT_WIND := 0.78
const RIFT_STRIKE := 0.38
const RIFT_RADIUS := 33.0
const BRIAR_RADIUS := 31.0
const BRIAR_WIND := 0.85
const MEND_WIND := 0.65
const MEND_AMOUNT := 9.0
const MEND_REACH := 75.0
const LORD_SLAM := {"title":"震地重击","inner":0.0,"outer":57.0,"wind":1.1,"damage":30.0}
const LORD_RING := {"title":"断层震环","inner":38.0,"outer":98.0,"wind":1.35,"damage":22.0}
const LORD_RECOVERY := 0.42
const LANCE_REACH := 82.0
const LANCE_SPEED := 250.0
const LANCE_WINDUP := 0.64
const CAST_BUFFER := 0.12
const ARC_HOP_DELAY := 0.065
const ARC_AFTERGLOW := 0.19
const SCORCH_SPAN := 0.31
const SLASH := {"title":"扇斩","wind":0.38,"reach":31.0,"arc":0.92,"damage":17.0,"push":13.0,"recover":0.65}
const JAB := {"title":"快刺","wind":0.24,"reach":35.0,"arc":0.43,"damage":12.0,"push":8.0,"recover":0.60}
const BASH := {"title":"盾击","wind":0.64,"reach":38.0,"arc":0.85,"damage":24.0,"push":32.5,"recover":0.98}
const HIT_TIME := 0.68
const SHARD_NOTICE_TIME := 2.4
const INTERRUPT_FLASH := 0.62
const SIPHON_WINDUP := 0.8
const SIPHON_RANGE := 110.0
const SIPHON_BREAK := 128.0
const SIPHON_INTERVAL := 0.42
const SIPHON_PACKET := 0.30
var PATHS := [
	[Vector2(170, 305), Vector2(330, 400), Vector2(526, 435), Vector2(705, 390), Vector2(980, 385), Vector2(1110, 235)],
	[Vector2(290, 860), Vector2(344, 680), SPAWN, Vector2(526, 435), Vector2(630, 570), Vector2(775, 675), Vector2(956, 684), Vector2(1130, 720), Vector2(1160, 882)],
	[Vector2(980, 385), Vector2(920, 516), Vector2(956, 684), Vector2(960, 840)],
	[SPAWN, Vector2(344,680), CAMPS[4], POOLS[2], CAMPS[5], GATES[3]],
	[CAMPS[2], CAMPS[6], POOLS[3], CAMPS[7], GATES[2]],
	[CAMPS[5], GATES[1], CAMPS[8], POOLS[4], CAMPS[9], CAMPS[7]],
]

const Maps = preload("res://expedition_maps.gd")
const BiomeFoes = preload("res://biome_foes.gd")
const Cultivation = preload("res://cultivation.gd")
var raid_scrolls := []
var repeat_casts: Array[Dictionary] = []
var first_layout: Dictionary
var chosen_map := 0
var chosen_difficulty := 0
var raid_difficulty := 0
var map_objective := {}
var active_map := 0
var rng := RandomNumberGenerator.new()
var art: Node2D
var hud: Node2D
var logistics: Node2D
var inventory: Node2D
var inventory_open := false
var pickup_drag: Dictionary = {}
var touch_replace:Dictionary={}
var ground_offset := 0
var recipe_notes: Array[String] = []
const CHEST_NOTICE := 2.8
const CHEST_LIFT := 0.42
const SITE_SPANS := {"relic":CHEST_LIFT,"archive":0.64,"crystal":0.72}
const QUARRY_STRIKE := 0.44
var chest_receipt := {}
var chest_notice_left := 0.0
var hot_swap := -1
var nav := AStarGrid2D.new()
var static_nav := {}
var wall_nav := {}
var nav_dirty := false
var nav_revision := 0
var route_revision := -1
var waypoints := PackedVector2Array()
var waypoint := 0
var move_goal := Vector2.ZERO
var order_flash := 0.0
const ORDER_PULSE := 0.46
var steering := false
var touch_controls := false
var touch_aim_drag := false
const THUMB_RANGE := 20.0
var aim_origin := Vector2.ZERO
const TOUCH_POINTER := 70
var touch_lists := preload("res://touch_lists.gd").new()
var browser_touch_callback:JavaScriptObject
var browser_touch_active:=false
var stick_finger := -1
var stick_origin:=Vector2.ZERO
var action_finger := -1
var stick_axis := Vector2.ZERO
var touch_point := Vector2.ZERO
var steer_wait := 0.0
var attributes := [0, 0, 0, 0, 0]
var passive_totals := {}
var legend_load := 0
var guise:Dictionary={}
var fire_count:=0
var last_fire_id:=-1
var last_fire_time:=-INF
var fire_kill:=false
var fly_left := 0.0
var wing:Dictionary={}
var sprint_left := 0.0
var wind_stride:=Catalog.Program.Stride.new()
var moving_wake := false
var blood_shield := 0.0
var blood_grace := 0.0
var blood_link := {}
var fire_chains: Array[Dictionary] = []
var wake_position := Vector2.ZERO
var safe_landing := SPAWN
var heal_wait := 0.0
var profile
var profile_path := "user://logistics.cfg"
var profile_session := preload("res://profile_session.gd").new()
var settlement := ""
var quit_after_settle := false
var mountain:=Catalog.Program.Mountain.new()
var player := SPAWN:
	set(value):
		if mountain.rank!=0 and not player.is_equal_approx(value):mountain.uproot()
		player=value
var camera := Vector2.ZERO
var view_turn := 0
var facing := 1
var walking := false
var walk_heading := Vector2.RIGHT
var night:Dictionary={}
var bolt:Dictionary={}
var voyage:Dictionary={}
var voyage_serial:=0
var stride := 0.0
const WIND_STEP := 14.0
const WIND_PRINT_TIME := 0.30
var wind_prints: Array[Dictionary] = []
var gait_clock := 0.0
var wind_step_left := WIND_STEP
var wind_foot := 1
var gesture := 0.0
var gesture_span := 0.22
var gesture_kind := "shot"
var gesture_face := 1
var gesture_origin := SPAWN
var gesture_dir := Vector2.RIGHT
var gesture_color := Color.WHITE
var hit_labels: Array[Dictionary] = []
var recent_hits: Array[Dictionary] = []
var vigils:Dictionary={}
var blood_book:=Catalog.Program.Contract.new()
var afterlight:=preload("res://afterlight.gd").new()
var sap:=Catalog.Program.Sap.new()
var hunt:=Catalog.Program.Hunt.new()
var feather:=Catalog.Program.Feather.new()
var shield_flash := 0.0
const FLINCH_SPAN := 0.22
const RECOVER_SPAN := 0.38
var flinch := 0.0
var impact_dir := Vector2.ZERO
var recovery_glow := 0.0
var well_glow := 0.0
var recovery_kind := ""
var stone_flared := false
var blood_flared := false
var queued_cast := {}
var armed_item := {}
var aim_started:=0.0
var cast_feedback := {}
var health := 100.0
var energy := 100.0
var clock := 0.0
var remaining := ROUND
var hurt := 0.0
var extraction := 0.0
var extract_gate := -1
var pinned_gate := -1
var pinned_site := {}
var state := "":
	set(value):
		if state=="play" and value!="play":
			clear_stick()
			action_finger=-1
			touch_lists.reset()
		state = value
		cancel_pending_input()
		sync_mouse_mode()
var exit_review := {}
var exit_scroll := 0
var notice := ""
var notice_time := 0.0
var selected := 0
var swap_left := 0.0
var kills := 0
var casts := [0.0, 0.0, 0.0, 0.0]
var clock_slot := 0
var slots: Array[Dictionary] = []
var bag: Array[Dictionary] = []
var sealed: Dictionary = {}
var anchors := {}
var borrowed_time := {}
var echoes: Array[Dictionary] = []
var passive_proc_wait := 0.0
var passive: Dictionary = {}
var props: Array[Dictionary] = []
var forest:=Catalog.Program.Forest.new()
var scenery_changed:=false
var dismantle_ready:=0.0
var enemies: Array[Dictionary] = []
var chests: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var motes: Array[Dictionary] = []
var defeats: Array[Dictionary] = []
var shot_marks: Array[Dictionary] = []
var raid_shards := {}
var shard_notices: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var discs: Array[Dictionary] = []
var walls: Array[Dictionary] = []
var floods: Array[Dictionary] = []
var coal_sequence:=0
var particles: Array[Dictionary] = []
var arcs: Array[Dictionary] = []
var interact: Dictionary = {}
var paper_terrain: ImageTexture
var audio_players: Dictionary = {}
var music := preload("res://music_director.gd").new()
var mix_panel := preload("res://sound_settings.gd").new()
var coop: Coop
var swords := preload("res://sword_field.gd").new()
var void_ball:=preload("res://void_spirit.gd").new()

func _ready() -> void:
	touch_controls = DisplayServer.is_touchscreen_available()
	var role: int = get_tree().get_meta("selected_role",-1)
	var toy_cloud=null
	if OS.has_feature("bili_toy"):
		role=-1
		profile_path="user://huangyuan-toy.cfg"
		toy_cloud=JavaScriptBridge.get_interface("window").huangyuanCloud
		if toy_cloud!=null:
			profile_path="user://huangyuan-toy-%s.cfg"%toy_cloud.slot
	if role in range(preload("res://role_slots.gd").PATHS.size()):
		get_tree().remove_meta("selected_role")
		profile_path = preload("res://role_slots.gd").path_for(role,get_tree().get_meta("client_account",{}).get("name",""))
	var access := profile_session.acquire(profile_path)
	if access!=OK:
		reject_profile(role,"已在另一窗口游玩，关闭原窗口后可重试。" if access==ERR_ALREADY_IN_USE else "暂时无法安全打开存档，原文件未修改。")
		return
	profile = LogisticsSave.new(profile_path, BLUEPRINTS.size())
	if OS.has_feature("bili_toy"):
		profile.error=profile.open_toy(toy_cloud)
		if profile.error!=OK:
			reject_profile(-1,"存档未能安全载入，原进度未修改。请检查网络、浏览器存储权限或重新打开。")
			return
	if role>=0:
		profile.error = preload("res://role_slots.gd").initialize(role,profile)
		if profile.error!=OK:
			reject_profile(role,"存档无法载入，原文件未修改。" if FileAccess.file_exists(profile_path) else "未能创建角色，请检查安装文件和可用空间。")
			return
	coop = Coop.new()
	get_window().focus_entered.connect(sync_mouse_mode)
	get_window().focus_exited.connect(release_mouse)
	art = Art.new()
	art.game = self
	add_child(art)
	hud = Hud.new()
	hud.game = self
	add_child(hud)
	logistics = Logistics.new()
	logistics.game = self
	add_child(logistics)
	inventory = RaidInventory.new()
	inventory.game = self
	inventory.hide()
	add_child(inventory)
	add_child(music)
	mix_panel.game = self
	mix_panel.z_index = 8
	add_child(mix_panel)
	mix_panel.setup(preload("res://role_slots.gd").SETTINGS if role>=0 else profile_path+".audio")
	coop.game = self
	add_child(coop)
	first_layout = {"spawn":SPAWN,"camps":CAMPS,"gates":GATES,"names":GATE_NAMES,"pools":POOLS,"paths":PATHS}
	bake_map()
	build_navigation()
	rng.randomize()
	if DisplayServer.get_name() != "headless":
		make_audio()
	state = "logistics"
	if PhoneFrame.active:
		browser_touch_callback=JavaScriptBridge.create_callback(_browser_pointer)
		JavaScriptBridge.get_interface("window").elementalGamePointer=browser_touch_callback
	if profile.error != OK:
		logistics.show_message("仓库存档无法读取")
	elif not profile.data.pending.is_empty() and recover_interrupted():
		logistics.open_report()

func reject_profile(role: int, reason: String) -> void:
	set_process(false)
	set_process_input(false)
	music.free()
	mix_panel.free()
	if role>=0:
		get_tree().set_meta("role_notice",{"slot":role,"text":reason})
		get_tree().change_scene_to_file.call_deferred("res://role_select.tscn")
		return
	if DisplayServer.get_name()=="headless":
		print(reason)
	else:
		OS.alert(reason,"存档未打开")
	get_tree().quit(2)

func _exit_tree() -> void:
	if browser_touch_callback!=null:
		JavaScriptBridge.get_interface("window").elementalGamePointer=null
	profile_session.release()

func _browser_pointer(args:Array)->void:
	if state not in ["logistics","play"] or mix_panel.visible or coop.box.visible:return
	if state=="logistics" and not args[4]:return
	var phase:String=args[0]
	if phase=="down":
		touch_controls=true
		browser_touch_active=true
		if state=="logistics":touch_lists.reset()
	elif not browser_touch_active:return
	var viewport_point:=Vector2(args[1],args[2])*get_viewport_rect().size
	var event:InputEvent
	if phase=="move":
		var drag:=InputEventScreenDrag.new()
		drag.position=viewport_point
		drag.index=int(args[3])
		event=drag
	else:
		var touch:=InputEventScreenTouch.new()
		touch.position=viewport_point
		touch.index=int(args[3])
		touch.pressed=phase=="down"
		touch.canceled=phase=="cancel"
		event=touch
	event.device=TOUCH_POINTER
	_input(event)

static func contact_id(event:InputEvent)->int:
	# Web touch IDs are opaque signed 32-bit values; -1 in game state means idle.
	return int(event.index) & 0xffffffff

func road_distance(p: Vector2) -> float:
	var result := INF
	for route in PATHS:
		for i in range(route.size() - 1):
			result = minf(result, p.distance_to(Geometry2D.get_closest_point_to_segment(p, route[i], route[i + 1])))
	return result

func bake_map() -> void:
	var biome: Dictionary = Maps.BIOMES[active_map]
	rng.seed = biome.seed
	var contours := Image.create(ceili(MAP.x/4), ceili(MAP.y*FLAT.y/4), false, Image.FORMAT_RG8)
	var noise := FastNoiseLite.new()
	noise.seed = 731 + active_map
	noise.frequency = 0.024
	for y in range(0, int(MAP.y * FLAT.y), 4):
		for x in range(0, int(MAP.x), 4):
			var pos := Vector2(x, y / FLAT.y)
			var v := noise.get_noise_2d(pos.x, pos.y)
			var d := road_distance(pos)
			for camp in CAMPS:
				d = minf(d, pos.distance_to(camp) - 24.0)
			contours.set_pixel(x>>2,y>>2,Color(clampf(.5+(d-12-v*11)/56.,0,1),.5+v*.49,0))
			# Preserve the map seed sequence used for solid obstacles and shared prop IDs.
			if d < 12.0 + v * 11.0:
				rng.randi_range(0, 2)
			rng.randf()
			if rng.randf() < 0.075:
				rng.randf()
				rng.randi_range(1, 3)
	paper_terrain = ImageTexture.create_from_image(contours)
	var solid_count := 0
	for i in range(440):
		var p := Vector2(rng.randf_range(13, MAP.x - 13), rng.randf_range(17, MAP.y - 13))
		if road_distance(p) < 35 or p.distance_to(SPAWN) < 95:
			continue
		var near := false
		for anchor in CAMPS + GATES + POOLS:
			if p.distance_to(anchor) < 85:
				near = true
				break
		if near:
			continue
		var kind := rng.rand_weighted(PackedFloat32Array([1, 1, 10, 6]))
		var variant := rng.randi_range(0, 3)
		var radius := 0.0
		if kind <= 1:
			radius = 10.0 if kind == 0 else 9.0
			if solid_count >= 36:
				continue
		if radius > 0 and props.any(func(o): return o.r > 0 and p.distance_to(o.p) < 23.0):
			continue
		props.append({"p":p,"kind":kind,"v":variant,"r":radius,"prop_id":i})
		if radius > 0:
			var durability:=60 if kind==0 else 90
			props.back().merge({"hp":durability,"max_hp":durability})
			solid_count += 1

func seal(index: int) -> Dictionary:
	if index < 3:
		return {"id": index}
	return {"id": index, "rank": 1, "uid": Crypto.new().generate_random_bytes(16).hex_encode()}

func roll_field_loot(boss := false) -> Dictionary:
	var roll := Catalog.field_drop(rng, boss)
	var item := seal(roll.id)
	item.merge(roll,true)
	return item

func unknown_page_pools(known: Array) -> Array:
	var learned := {}
	for key in known:
		learned[key] = true
	var pools := []
	for rank in range(1,Craft.MAX_RANK):
		var pool := []
		for id in range(3,BLUEPRINTS.size()):
			for key in Craft.recipe_keys(id,rank):
				if not learned.has(key):
					pool.append(key)
		pools.append(pool)
	return pools

func draw_page(pools: Array) -> String:
	var total := 0
	for i in pools.size():
		if not pools[i].is_empty():
			total += PAGE_WEIGHTS[i]
	if total==0:
		return ""
	var roll := rng.randi_range(0,total-1)
	for i in pools.size():
		if pools[i].is_empty():
			continue
		roll -= PAGE_WEIGHTS[i]
		if roll<0:
			return pools[i].pop_at(rng.randi_range(0,pools[i].size()-1))
	return ""

func make_site(index: int, pools: Array) -> Dictionary:
	var kind: String = CAMP_SITES[index]
	var site := {"kind":kind,"p":CAMPS[index],"open":false,"recipe":"","item":{},"shards":0,"tag":""}
	if kind=="relic":
		site.item = roll_field_loot()
		if rng.randf()<relic_page_chance(attributes[4]):
			site.recipe = draw_page(pools)
	elif kind=="archive":
		site.recipe = draw_page(pools)
		site.shards = 2 if site.recipe=="" else 0
		if rng.randf()<Maps.DIFFICULTIES[raid_difficulty].scroll:
			site.manual = Cultivation.draw(rng,active_map)
	else:
		site.shards = rng.randi_range(2,4)
	if site.shards>0:
		site.tag = Catalog.ELEMENTS[rng.randi_range(0,Catalog.ELEMENTS.size()-1)]
	return site

func recover_interrupted() -> bool:
	if profile.settle("abandoned", profile.data.pending.carried, 0, -1) == OK:
		return true
	logistics.show_message("上局结算未写入，点击出发重试")
	return false

func deploy() -> void:
	if state != "logistics":
		return
	if profile.error != OK:
		logistics.show_message("存档无法读取，出发已暂停")
		return
	if not profile.data.pending.is_empty() and not recover_interrupted():
		return
	var prepared: Array[Dictionary] = []
	for i in 3:
		var item: Dictionary = profile.find_item(profile.data.plan[i])
		prepared.append(seal(i) if item.is_empty() else item)
	var protected: Dictionary = profile.find_item(profile.data.plan[3])
	var passive_item: Dictionary = profile.find_item(profile.data.plan[LogisticsSave.PASSIVE_PLAN])
	if profile.deploy() != OK:
		logistics.show_message("出发未保存，请重试")
		return
	start_round(prepared, protected, passive_item)

func start_round(prepared: Array[Dictionary], protected: Dictionary, passive_item: Dictionary) -> void:
	raid_difficulty = chosen_difficulty
	if active_map != chosen_map or scenery_changed:
		load_battlefield(chosen_map)
	scenery_changed=false
	dismantle_ready=0
	sealed = protected
	passive = passive_item
	player = SPAWN
	view_turn = 0
	camera = clamp_camera(player)
	facing = 1
	health = 100.0
	remaining = ROUND
	hurt = 0.0
	extraction = 0.0
	extract_gate = -1
	pinned_gate = -1
	pinned_site = {}
	walking = false
	gesture = 0
	hit_labels.clear()
	recent_hits.clear()
	vigils.clear()
	blood_book.wounds.clear()
	afterlight.clear()
	sap.configure(0)
	hunt.configure(0)
	feather.reset()
	mountain.heading=Vector2.RIGHT
	mountain.uproot()
	cast_feedback.clear()
	shield_flash = 0
	flinch = 0
	impact_dir = Vector2.ZERO
	recovery_glow = 0
	well_glow = 0
	recovery_kind = ""
	stride = 0
	gait_clock = 0
	wind_step_left = WIND_STEP
	wind_foot = 1
	wind_prints.clear()
	selected = 0
	hot_swap = -1
	pickup_drag = {}
	ground_offset = 0
	order_flash = 0
	waypoints.clear()
	waypoint = 0
	set_inventory(false)
	swap_left = 0.0
	kills = 0
	casts = [0.0, 0.0, 0.0, 0.0]
	clock_slot = 0
	slots = prepared
	fly_left = 0.0
	wing.clear()
	sprint_left = 0.0
	night.clear()
	voyage.clear()
	bolt.clear()
	wind_stride.rank=0
	guise.clear()
	reset_fuel()
	moving_wake = false
	blood_shield = 0
	blood_grace = 0
	blood_link.clear()
	fire_chains.clear()
	safe_landing = player
	heal_wait = 5.0
	refresh_traits()
	health = max_health()
	energy = max_energy()
	bag = [{}, {}, {}]
	recipe_notes.clear()
	raid_scrolls.clear()
	repeat_casts.clear()
	chest_receipt = {}
	chest_notice_left = 0
	drops.clear()
	motes.clear()
	defeats.clear()
	void_ball.stop()
	void_ball.remains.clear()
	void_ball.allies.clear()
	shot_marks.clear()
	raid_shards.clear()
	shard_notices.clear()
	shots.clear()
	swords.planted.clear()
	swords.dragons.clear()
	swords.finger=-1
	discs.clear()
	anchors.clear()
	borrowed_time.clear()
	echoes.clear()
	passive_proc_wait = 0.0
	walls.clear()
	nav_dirty = true
	floods.clear()
	particles.clear()
	arcs.clear()
	chests.clear()
	enemies.clear()
	interact = {}
	var page_pools := unknown_page_pools(profile.data.known)
	for i in CAMPS.size():
		chests.append(make_site(i,page_pools))
		for j in CAMP_GUARDS[i].size():
			var p: Vector2 = CAMPS[i] + Vector2(39 + j * 15, 20 - j * 29)
			var kind: int = CAMP_GUARDS[i][j]
			enemies.append({"p": p, "home": p, "hp": FOE_HP[kind], "max_hp": FOE_HP[kind], "attack": 0.0, "flash": 0.0, "face": -1, "kind": kind, "phase": rng.randf_range(0.0, TAU), "id": enemies.size()})
			if active_map!=0 and j==0:
				BiomeFoes.assign(enemies.back(),BiomeFoes.species(active_map,i,false))
	var throne: Vector2 = CAMPS[-1] + Vector2(-28, 5)
	enemies.append({"p": throne, "home": throne, "hp": 260.0, "max_hp": 260.0, "attack": 0.0, "flash": 0.0, "face": -1, "kind": 0, "phase": 0.0, "id": enemies.size(), "boss": true, "charge": 0.0, "slam_cd": 1.5})
	if active_map!=0:
		BiomeFoes.assign(enemies.back(),BiomeFoes.species(active_map,0,true))
	for foe in enemies:
		foe.max_hp = roundf(foe.max_hp*Maps.DIFFICULTIES[raid_difficulty].hp)
		foe.hp = foe.max_hp
	if map_objective.has("gate"):
		pinned_gate = map_objective.gate
	elif map_objective.has("camp"):
		pinned_site = chests[map_objective.camp]
	art.round_started = clock
	state = "play"
	say("%s · %s · 五分钟内撤离" % [Maps.NAMES[active_map],Maps.DIFFICULTIES[raid_difficulty].name], 4.0)

func map_layout(index: int) -> Dictionary:
	return first_layout if index==0 else Maps.layout(index)

func load_battlefield(index: int) -> void:
	var layout := map_layout(index)
	active_map = index
	SPAWN = layout.spawn
	CAMPS = layout.camps
	GATES = layout.gates
	GATE_NAMES = layout.names
	POOLS = layout.pools
	PATHS = layout.paths
	forest.reset()
	basic.reset()
	props.clear()
	walls.clear()
	static_nav.clear()
	wall_nav.clear()
	nav.clear()
	var raid_state := rng.state
	bake_map()
	build_navigation()
	rng.state = raid_state

func clamp_camera(p: Vector2) -> Vector2:
	var bounds := MAP if view_turn % 2 == 0 else Vector2(MAP.y, MAP.x)
	return (project(p) - SIZE / 2.0 + Vector2(0, 8)).clamp(-PhoneFrame.bounds.position, bounds * FLAT - PhoneFrame.bounds.end)

func project(p: Vector2) -> Vector2:
	match view_turn:
		1: return Vector2(MAP.y - p.y, p.x * FLAT.y)
		2: return Vector2(MAP.x - p.x, (MAP.y - p.y) * FLAT.y)
		3: return Vector2(p.y, (MAP.x - p.x) * FLAT.y)
	return p * FLAT

func unproject(p: Vector2) -> Vector2:
	p /= FLAT
	match view_turn:
		1: return Vector2(p.y, MAP.y - p.x)
		2: return MAP - p
		3: return Vector2(MAP.x - p.y, p.x)
	return p

func rotate_view(step: int) -> void:
	view_turn = posmod(view_turn + step, 4)
	camera = clamp_camera(player)

func screen_point(p: Vector2) -> Vector2:
	return (project(p) - camera.round()).round()

func mouse_world() -> Vector2:
	return unproject(get_global_mouse_position() + camera.round())

func cast_pointer(pointer: Vector2, item: Dictionary) -> Vector2:
	if item.get("id",-1)==32 and item.get("rank",1)>1 and item.get("rank",1)!=4:
		var relay_target:Dictionary=hud.foe_at(pointer)
		if not relay_target.is_empty():return relay_target.p
	if not item.is_empty() and Catalog.describe(item).type in ["fire","pierce","guise"]:
		var face:int=Catalog.describe(item).program.get("face",0)
		var foe: Dictionary = hud.foe_at(pointer)
		if not foe.is_empty() and (face==0 or Catalog.Program.Face.allowed(face,"foe",foe)):
			return foe.p
		var front:Dictionary={}
		for prop in props:
			if prop.r<=0 or not prop.has("v"):continue
			if face!=0 and not Catalog.Program.Face.allowed(face,"prop",prop):continue
			var foot:=screen_point(prop.p)
			var height:int=40+5*prop.v if prop.kind==0 else 16+2*prop.v
			if Rect2(foot-Vector2(prop.r+4,height),Vector2(2*prop.r+8,height+4)).has_point(pointer) and (front.is_empty() or foot.y>screen_point(front.p).y):front=prop
		if not front.is_empty():return front.p
	return unproject(pointer+camera.round())

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and not event.pressed:
		basic.release_button(self)
	if event is InputEventKey and event.physical_keycode==KEY_A and not event.pressed:
		basic.key_down=false
	var is_touch:=event is InputEventScreenTouch or event is InputEventScreenDrag
	if is_touch and browser_touch_active and event.device!=TOUCH_POINTER and state in ["logistics","play"] and not mix_panel.visible:return
	var finger:=contact_id(event) if is_touch else -1
	if is_touch and void_ball.finger>=0 and finger==void_ball.finger:
		var p:Vector2=get_canvas_transform().affine_inverse()*event.position
		void_ball.axis=((p-void_ball.origin)/THUMB_RANGE).limit_length()
		if void_ball.axis.length()>.13:void_ball.dragged=true
		if event is InputEventScreenTouch and (not event.pressed or event.canceled):
			if not event.canceled and not void_ball.dragged and void_ball.close_tap:void_ball.stop()
			void_ball.finger=-1
			void_ball.axis=Vector2.ZERO
			action_finger=-1
		return
	if wing.get("hold","")=="key" and event is InputEventKey and not event.pressed and event.physical_keycode==[KEY_Q,KEY_W,KEY_E,KEY_R][wing.slot]:
		land_wing()
		return
	if wing.has("finger") and event is InputEventScreenTouch and finger==wing.finger and (not event.pressed or event.canceled):
		if action_finger==finger:action_finger=-1
		land_wing()
		return
	if is_touch and finger==swords.finger:
		var aim:Vector2=get_canvas_transform().affine_inverse()*event.position
		if not (event is InputEventScreenTouch and event.canceled) and world_pointer_at(aim):swords.target=unproject(aim+camera.round())
		if event is InputEventScreenTouch and not event.pressed:
			swords.finger=-1
			action_finger=-1
		return
	if coop.box.visible and coop.is_inside_tree():
		if event is InputEventKey and event.pressed and event.keycode==KEY_ESCAPE:
			coop.leave_panel()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if basic.aiming or basic.held:basic.cancel(self)
		touch_controls = true
	if not mix_panel.visible and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		var list_point: Vector2 = get_canvas_transform().affine_inverse()*event.position
		if touch_lists.handle(self,event,list_point):
			touch_point = list_point
			return
	if state=="play" and not mix_panel.visible and (event is InputEventScreenTouch or event is InputEventScreenDrag):
		var p: Vector2 = get_canvas_transform().affine_inverse()*event.position
		if event is InputEventScreenTouch and event.pressed and not event.canceled and stick_finger<0 and stick_surface(p):
			stick_finger = finger
			stick_origin=p
			steering=false
			waypoints.clear()
		if finger==stick_finger:
			if event is InputEventScreenTouch and (not event.pressed or event.canceled):
				clear_stick()
			else:
				stick_axis = ((p-stick_origin)/20.0).limit_length()
				if extraction>0 and stick_axis.length()>0.14:cancel_extraction("主动移动")
			return
		if event is InputEventScreenTouch and event.pressed and action_finger<0:
			action_finger = finger
		if finger!=action_finger:
			return
		touch_point = p
		if event is InputEventScreenTouch:
			if not event.pressed:
				action_finger = -1
			if event.canceled:
				cancel_pending_input()
				pickup_drag = {}
				inventory.drag_from = -1
				return
			touch_pointer(p,event.pressed)
		return
	if not mix_panel.visible and state in ["play","logistics","abandon"] and event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION:
		return
	if mix_panel.visible and mix_panel.is_inside_tree():
		if event is InputEventKey and event.pressed:
			if not event.echo or event.physical_keycode in [KEY_LEFT,KEY_RIGHT]:
				mix_panel.keypress(event.physical_keycode)
		elif event is InputEventMouseMotion and mix_panel.dragging:
			mix_panel.slide((get_canvas_transform().affine_inverse()*event.position).x)
		elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
			mix_panel.pointer(get_canvas_transform().affine_inverse()*event.position,event.pressed)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and not event.pressed and release_focus_key(event.physical_keycode,get_global_mouse_position()):return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode==KEY_A and (event.alt_pressed or event.meta_pressed):return
		handle_key(event.physical_keycode, event.ctrl_pressed, event.shift_pressed)
		return
	if not event is InputEventMouseButton:
		return
	var mouse: Vector2 = get_canvas_transform().affine_inverse()*event.position
	if state=="abandon":
		if event.pressed and Hud.EXIT_ROWS.has_point(mouse) and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			scroll_exit(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1)
		elif event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if Hud.EXIT_KEEP.has_point(mouse):
				quit_after_settle = false
				state = "play"
			elif Hud.EXIT_CONFIRM.has_point(mouse):
				finish("abandoned")
		return
	if state=="settlement" and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and Hud.RETRY.has_point(mouse):
		finish(settlement)
		return
	if state=="pause" and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		if Hud.PAUSE_RESUME.has_point(mouse):
			state = "play"
			return
		if Hud.PAUSE_EXIT.has_point(mouse):
			review_exit()
			return
	if event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var in_base: bool = state=="logistics" and not logistics.report_open and not logistics.manual_open and not logistics.chart.visible and logistics.craft_sheet.is_empty() and not logistics.salvage_sheet and logistics.preset_index<0 and logistics.mobile_detail.is_empty() and logistics.touch_choice==""
		if (in_base and Hud.BASE_SETTINGS.has_point(mouse)) or (state=="pause" and Hud.PAUSE_SETTINGS.has_point(mouse)) or (state=="play" and not inventory_open and pickup_drag.is_empty() and Hud.RAID_SETTINGS.has_point(mouse)):
			logistics.search.release_focus()
			if touch_controls and state=="play":
				clear_stick()
				action_finger = -1
				cancel_pending_input()
				state = "pause"
			else:
				mix_panel.open()
			get_viewport().set_input_as_handled()
			return
	if state == "logistics" and event.pressed:
		logistics.handle_click(mouse, event.button_index)
		return
	if state != "play":
		return
	if inventory_open and inventory.notes_open:
		if event.pressed:
			inventory.note_input(mouse,event.button_index)
		return
	if touch_controls and event.device==TOUCH_POINTER and event.button_index==MOUSE_BUTTON_LEFT and not inventory_open and pickup_drag.is_empty():
		if touch_field_input(mouse,event.pressed):
			return
	if event.pressed and basic.aiming:
		var other_action:bool = event.button_index==MOUSE_BUTTON_LEFT and (event.alt_pressed or not world_pointer_at(mouse))
		if event.button_index==MOUSE_BUTTON_RIGHT or other_action:
			basic.cancel(self)
	if event.alt_pressed and not inventory_open and not coop.active and not forest.walkers.is_empty() and event.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT] and not (event.shift_pressed and event.button_index==MOUSE_BUTTON_RIGHT and void_ball.rank>0):
		if event.pressed and world_pointer_at(mouse):
			basic.cancel(self)
			forest.command(self,mouse,event.button_index==MOUSE_BUTTON_LEFT)
		return
	if event.button_index==MOUSE_BUTTON_RIGHT and event.alt_pressed and void_ball.rank>0 and not inventory_open:
		if event.pressed and world_pointer_at(mouse):void_ball.command(self,unproject(mouse+camera.round()))
		return
	if event.pressed and not armed_item.is_empty():
		if event.button_index==MOUSE_BUTTON_LEFT:
			if charged_cast(armed_item) and not normal_cast(selected) and not touch_controls:return
			if not aim_surface(mouse,armed_item) or not is_same(armed_item,active_item()):
				armed_item = {}
			elif request_cast(selected,cast_pointer(mouse,armed_item)):
				armed_item = {}
			return
		if event.button_index==MOUSE_BUTTON_RIGHT:
			armed_item = {}
	if event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and not pickup_drag.is_empty():
		pickup_drag = {}
		return
	if event.pressed and browse_ground(mouse,event.button_index):
		return
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if toggle_map_pin(mouse):
				return
			var found := nearby_at(mouse)
			if not found.is_empty():
				pickup_drag = found
				cancel_pending_input()
				waypoints.clear()
				order_flash = 0
				return
			if inventory_open:
				inventory.press(mouse)
			elif hud.bag_at(mouse) >= 0:
				set_inventory(true)
			elif Hud.PASSIVE_BELT.has_point(mouse):
				set_inventory(true)
				inventory.inspect(PASSIVE_SLOT)
			elif mouse.y >= 234 and mouse.y < 263 and mouse.x >= 8 and mouse.x < 193:
				var index := int((mouse.x - 8) / 47)
				if index < 3 or not sealed.is_empty():
					selected = index
			elif basic.aiming:
				basic.confirm(self,mouse)
		elif not pickup_drag.is_empty():
			var target := pickup_bag_at(mouse)
			if target in [0, 1, 2]:
				swap_ground_item(pickup_drag, target)
			pickup_drag = {}
		elif inventory_open:
			inventory.release(mouse)
	elif event.button_index == MOUSE_BUTTON_RIGHT and not (PhoneFrame.active and touch_controls):
		steer_input(mouse,event.pressed)

func touch_pointer(p: Vector2, down: bool) -> void:
	var pointer := InputEventMouseButton.new()
	pointer.device = TOUCH_POINTER
	pointer.button_index = MOUSE_BUTTON_LEFT
	pointer.position = get_canvas_transform()*p
	pointer.pressed = down
	_input(pointer)

func thumb_cancel_center() -> Vector2:
	return Vector2(aim_origin.x-32,minf(aim_origin.y-52,153))

func thumb_target(point: Vector2) -> Vector2:
	var delta := point-aim_origin
	var reach := CAST_REACH
	var item := active_item()
	if not item.is_empty():
		var spec:=Catalog.describe(item)
		if spec.program.get("bolt",0)==9:return player
		reach = spec.get("range",CAST_REACH)
		if spec.program.get("wing","")=="vault":reach=ground_speed(attributes,passive_totals)*float(spec.program.speed)*float(spec.program.span)
		if can_return(selected,item) and anchors[selected].get("fold","")=="stride_fold":reach=anchors[selected].leg
	if delta.length()<2:
		if not item.is_empty() and item.id==26 and not Catalog.Program.Earth.own(self,item.get("uid","")).is_empty():return player
		if not item.is_empty() and Catalog.describe(item).program.has("vigil"):return player
		var cells:=forge_cells(item)
		if not cells.is_empty():
			if Craft.rank_of(item) in [2,3,5,8]:
				var closest:Vector2=cells[0].box.get_center()
				for w in cells:
					var pos:Vector2=w.box.get_center()
					if pos.distance_squared_to(player)<closest.distance_squared_to(player):closest=pos
				return closest
			return player
		if not item.is_empty() and Catalog.describe(item).program.has("hours"):return player
		if not item.is_empty() and Catalog.describe(item).program.has("bolt"):return Catalog.Program.Bolt.tap_target(self,Craft.rank_of(item),reach)
		if not item.is_empty() and Catalog.describe(item).program.get("trade","")=="blood_stake":return player
		return player+Vector2(facing,0)*reach
	var direction := (unproject(delta)-unproject(Vector2.ZERO)).normalized()
	return player+direction*reach*minf(1,delta.length()/THUMB_RANGE)

func touch_field_input(point: Vector2, pressed: bool) -> bool:
	if not pressed:
		if basic.thumb:
			basic.thumb=false
			return true
		if touch_aim_drag:
			touch_aim_drag = false
			if not armed_item.is_empty() and is_same(armed_item,active_item()) and point.distance_to(thumb_cancel_center())>16:
				request_cast(selected,thumb_target(point))
			armed_item = {}
			return true
		return false
	if not touch_replace.is_empty():
		var drop:=touch_replace
		touch_replace={}
		var bag_slot:int=hud.bag_at(point)
		if bag_slot>=0:
			swap_ground_item(drop,bag_slot)
			return true
		if hud.action_rect().has_point(point):return true
	if Hud.TOUCH_BAG.has_point(point):
		set_inventory(true)
		return true
	if hud.action_rect().has_point(point) and not interact.is_empty() and extraction<=0:
		if interact.kind=="drop" and bag_count()==3 and can_take_drop(interact.target):
			touch_replace=interact.target
		else:do_interact()
		return true
	if OS.has_feature("bili_toy") and point.distance_to(hud.basic_center())<=19:
		basic.thumb=true
		basic.fire_thumb(self)
		return true
	var i:int=hud.skill_at(point)
	if i>=0:
		cancel_pending_input()
		selected = i
		var item := active_item()
		if not item.is_empty():
			if Catalog.describe(item).type=="void_spirit":
				var running:bool=void_ball.slot==i and void_ball.uid==item.uid
				if running or request_cast(i,player):
					void_ball.finger=action_finger
					void_ball.goal=Vector2.INF
					void_ball.close_tap=running
					void_ball.dragged=false
					void_ball.origin=point
					void_ball.axis=Vector2.ZERO
			elif wing_recast(i,item) or night.get("slot",-1)==i or bolt.get("slot",-1)==i:
				cast(i,player)
			elif extraction>0 or Catalog.describe(item).type=="passive":
				cast(i,player)
			elif not mix_panel.saved_phone_modes[i] and not charged_cast(item):
				aim_origin = point
				if request_cast(i,thumb_target(point)) and wing_recast(i,item) and wing.mode=="upkeep":
					wing.finger=action_finger
					action_finger=-1
			else:
				aim_origin = point
				armed_item = item
				touch_aim_drag=start_aim(i,item)
		return true
	if world_pointer_at(point) and nearby_at(point).is_empty():
		if armed_item.is_empty() and swords.dragons.has(coop.account if coop.active else ""):
			swords.target=unproject(point+camera.round())
			swords.finger=action_finger
			return true
		if not armed_item.is_empty():
			if is_same(armed_item,active_item()) and request_cast(selected,cast_pointer(point,armed_item)):
				armed_item = {}
		else:
			action_finger=-1
		return true
	return false

func toggle_map_pin(mouse: Vector2) -> bool:
	if state!="play" or inventory_open or not pickup_drag.is_empty() or extraction>0:
		return false
	var index: int = hud.gate_at(mouse)
	if index>=0:
		pinned_gate = -1 if pinned_gate==index and pinned_site.is_empty() else index
		pinned_site = {}
		return true
	var site: Dictionary = hud.site_at(mouse)
	if site.is_empty() or site.open:
		return false
	pinned_site = {} if is_same(site,pinned_site) else site
	return true

func pin_destination() -> Vector2:
	return GATES[pinned_gate] if pinned_site.is_empty() else pinned_site.p

func site_title(site: Dictionary) -> String:
	return site.tag+"晶簇" if site.kind=="crystal" else SITE_STYLE[site.kind].title

func world_pointer_at(mouse: Vector2,full_height:=false) -> bool:
	if state!="play" or inventory_open or not pickup_drag.is_empty() or not PhoneFrame.extend(Rect2(0,0,SIZE.x,SIZE.y if full_height else 231)).has_point(mouse):
		return false
	if Hud.RAID_SETTINGS.has_point(mouse) or Rect2(388,8,84,78).has_point(mouse) or Rect2(8,8,115,46).has_point(mouse) or Rect2(210,8,60,24).has_point(mouse) or ground_panel_at(mouse):
		return false
	if touch_controls and (hud.skill_at(mouse)>=0 or (not interact.is_empty() and hud.action_rect().has_point(mouse))):return false
	var has_shield:=blood_shield>0 or not covering_stone().is_empty()
	if has_shield and Rect2(8,55,115,15).has_point(mouse):
		return false
	var row:=72 if has_shield else 55
	for visible_row in [sap.rank==9,afterlight.amount>0]:
		if visible_row:
			if Rect2(8,row,115,15).has_point(mouse):return false
			row+=17
	return extraction<=0 or not Rect2(191,38,98,24).has_point(mouse)

func stick_surface(p:Vector2)->bool:
	if p.x>=SIZE.x*.5 or not PhoneFrame.safe_bounds.has_point(p):return false
	if hud.bag_at(p)>=0 or Hud.TOUCH_BAG.has_point(p) or Hud.PASSIVE_BELT.has_point(p):return false
	return world_pointer_at(p,true)

func steer_input(mouse: Vector2, pressed: bool) -> void:
	steering = pressed and world_pointer_at(mouse)
	if steering:
		if extraction>0:
			cancel_extraction("主动移动")
		order_ground_move(unproject(mouse+camera.round()),true)
		steer_wait = 0.13

func tick_steering(dt: float, mouse: Vector2) -> void:
	if not steering:
		return
	steer_wait = maxf(0,steer_wait-dt)
	if steer_wait>0 or not world_pointer_at(mouse):
		return
	steer_wait = 0.045
	var goal := unproject(mouse+camera.round()).clamp(Vector2(10,10),MAP-Vector2(11,11))
	if goal.distance_squared_to(move_goal)>=16:
		order_ground_move(goal)

func order_ground_move(target:Vector2,feedback:=false) -> void:
	basic.cancel(self)
	bolt.clear()
	if voyage.get("phase","")=="landing":return
	if not voyage.is_empty():cancel_voyage("主动移动")
	if night.get("rank",0)==9:
		move_goal=cast_point(target,Catalog.Program.Night.RULES[9][2])
		night.goal=move_goal
		return
	night.clear()
	route_to(target,feedback)

func mouse_lock_enabled() -> bool:
	return not OS.has_feature("web") and mix_panel.saved_controls[1]

func normal_cast(slot := 0) -> bool:
	return mix_panel.saved_modes[slot]

func set_normal_cast(enabled: bool) -> void:
	if mix_panel.saved_modes.count(enabled)==4:
		return
	mix_panel.set_all_modes(enabled)
	mix_panel.close(true)
	cancel_pending_input()

func sync_mouse_mode() -> void:
	if not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED if not touch_controls and state == "play" and mouse_lock_enabled() and get_window().has_focus() else Input.MOUSE_MODE_VISIBLE

func cancel_pending_input() -> void:
	basic.cancel(self)
	void_ball.finger=-1
	touch_replace={}
	steering = false
	touch_aim_drag = false
	queued_cast.clear()
	armed_item = {}

func release_mouse() -> void:
	if wing.has("hold") or wing.has("finger"):land_wing()
	swords.finger=-1
	if touch_lists.region=="drag_loot":
		pickup_drag = {}
	touch_lists.reset()
	clear_stick()
	action_finger = -1
	cancel_pending_input()
	mix_panel.dragging = false
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func toggle_mouse_lock() -> void:
	mix_panel.controls[1] = not mouse_lock_enabled()
	mix_panel.close(true)

func handle_key(key: Key, control := false, shift := false, pointer: Vector2 = get_global_mouse_position()) -> void:
	if key == KEY_M and not (state == "logistics" and (logistics.search.has_focus() or logistics.library.query.has_focus())):
		var result := mix_panel.quick_toggle()
		if state == "logistics":
			logistics.show_message(result)
		else:
			say(result, 1.5)
		return
	if key == KEY_F11:
		mix_panel.controls[2] = not mix_panel.saved_controls[2]
		mix_panel.close(true)
		return
	if state == "logistics":
		logistics.handle_key(key)
		return
	if state == "settlement":
		if key == KEY_ENTER:
			finish(settlement)
		return
	if state == "play" and key == KEY_TAB:
		set_inventory(not inventory_open)
		return
	if state == "play" and key == KEY_ESCAPE and not pickup_drag.is_empty():
		pickup_drag = {}
		return
	if inventory_open:
		if key == KEY_ESCAPE:
			if inventory.notes_open:
				inventory.notes_open = false
			else:
				set_inventory(false)
		return
	if key == KEY_ESCAPE:
		if state == "play":
			if basic.aiming:
				basic.cancel(self)
			elif not armed_item.is_empty():
				armed_item = {}
				cast_feedback.clear()
			elif hot_swap >= 0:
				hot_swap = -1
				say("已取消换装")
			else:
				state = "pause"
		elif state == "pause" or state == "abandon":
			quit_after_settle = false
			state = "play"
		return
	if state == "abandon":
		if key == KEY_ENTER:
			finish("abandoned")
		elif key in [KEY_UP,KEY_DOWN]:
			scroll_exit(1 if key==KEY_DOWN else -1)
		return
	if state == "pause":
		if key == KEY_ENTER:
			state = "play"
		elif key == KEY_X:
			review_exit()
		return
	if state != "play":
		return
	if key==KEY_A:
		if not control:basic.arm(self)
		return
	if basic.aiming and not control and key in [KEY_Q,KEY_W,KEY_E,KEY_R,KEY_F,KEY_1,KEY_2,KEY_3]:
		basic.cancel(self)
	if control and key in [KEY_Q,KEY_W,KEY_E,KEY_R]:
		return
	if shift and not control and key in [KEY_Q, KEY_W, KEY_E, KEY_R]:
		armed_item = {}
		var slot := [KEY_Q, KEY_W, KEY_E, KEY_R].find(key)
		if slot != 3 or not sealed.is_empty():
			selected = slot
			hot_swap = -1
			cast_feedback.clear()
			select_clock(slot)
		return
	match key:
		KEY_1, KEY_2, KEY_3:
			if not control:
				armed_item = {}
				var index := key - KEY_1
				if hot_swap == index:
					hot_swap = -1
					say("已取消换装")
					return
				hot_swap = index if not bag[index].is_empty() else -1
				say("背包 %d 已选，按 Q / W / E 换装" % (index + 1) if hot_swap >= 0 else "该背包格为空")
		KEY_Q, KEY_W, KEY_E:
			var index := 0 if key == KEY_Q else (1 if key == KEY_W else 2)
			selected = index
			if hot_swap >= 0:
				var feedback := move_item(3 + hot_swap, index)
				hot_swap = -1
				say("已换装" if feedback.is_empty() else feedback)
			elif not control:
				select_cast(index,pointer)
		KEY_R:
			if sealed.is_empty():
				armed_item = {}
				if not control and world_pointer_at(pointer):
					reject_cast(3,sealed,"封存槽为空")
			else:
				selected = 3
				if not control:
					select_cast(3,pointer)
		KEY_F:
			if pickup_drag.is_empty():
				do_interact()

func set_inventory(open: bool) -> void:
	clear_stick()
	inventory.mobile_info = false
	cancel_pending_input()
	inventory.notes_open = false
	inventory_open = open
	hot_swap = -1
	pickup_drag = {}
	if open:
		if chest_notice_left>0 and chest_receipt.slot<0:
			var index := nearby_drops().find_custom(func(d): return recent_chest_item(d.item))
			var was_visible := index>=ground_offset and index<ground_offset+floori(hud.ground_rect().size.y/16)
			if was_visible:
				ground_offset = maxi(ground_offset,index-floori(inventory.ground_rect().size.y/16)+1)
		waypoints.clear()
		order_flash = 0
		inventory.inspect(SEALED_SLOT if selected == 3 else selected)
	else:
		inventory.drag_from = -1
	inventory.visible = open

func say(value: String, seconds := 1.7) -> void:
	notice = value
	notice_time = seconds

func seal_name(item: Dictionary) -> String:
	return Catalog.describe(item).name

func rank_name(item: Dictionary) -> String:
	return "%d转" % Craft.rank_of(item)

func legend_status(item: Dictionary) -> String:
	return "损伤 %d / %d" % [item.get("wear", 0), Craft.wear_limit(item)] if Craft.legendary(item) else ""

func matching_legend(defeated: Dictionary) -> Dictionary:
	if Craft.legend_claim(sealed, defeated) != "":
		return sealed
	for item in raid_loot():
		if Craft.legend_claim(item, defeated) != "" and profile.is_carried(item.uid):
			return item
	return {}

func claim_legend(defeated: Dictionary, at: Vector2) -> String:
	var own := matching_legend(defeated)
	var result := Craft.legend_claim(own, defeated)
	match result:
		"repair":
			if profile.repair_legend(own.uid) != OK:
				say("修复未保存")
				return ""
			own.wear -= 1
			say("同款传奇已修复 1 点损伤", 3.0)
		"loot":
			if bag_count() < 3:
				take(defeated, at)
				say("已掠夺残破传奇  ·  " + seal_name(defeated), 3.0)
			else:
				drops.append({"p": at, "item": defeated})
				say("残破传奇已掉落，可拖入背包", 3.0)
	return result

func seal_attributes(item: Dictionary) -> Dictionary:
	var rank := Craft.rank_of(item)
	var affinity: Array = Catalog.AFFINITY[BLUEPRINTS[item.id].tag]
	var minor: int = affinity[1]
	var elements: Array = Catalog.describe(item).elements
	if elements.size() == 2:
		var secondary: Array = Catalog.AFFINITY[elements[1]]
		minor = secondary[0] if secondary[0] != affinity[0] else secondary[1]
	return {affinity[0]: rank + 2, minor: 1 + floori(rank * 0.55)}

func attribute_text(item: Dictionary) -> String:
	var bonus := seal_attributes(item)
	var words := PackedStringArray()
	for index in bonus:
		words.append("%s+%d" % [Catalog.ATTRIBUTES[index], bonus[index]])
	return "  ".join(words)

func equipped_manual() -> String:
	return profile.data.get("manual","") if profile!=null else ""

func total_attributes(equipped: Array, book: String = equipped_manual()) -> Array:
	var total: Array = profile.manual_stats(book) if profile!=null else Cultivation.EMPTY_STATS.duplicate()
	for item in equipped:
		if item.is_empty():
			continue
		var bonus := seal_attributes(item)
		for index in bonus:
			total[index] += bonus[index]
	return total

func prepared_traits(plan: Array = [], book: String = equipped_manual()) -> Dictionary:
	if plan.is_empty():
		plan = profile.data.plan
	var equipped := []
	for i in plan.size():
		var item: Dictionary = profile.find_item(plan[i])
		equipped.append(seal(i) if item.is_empty() and i < 3 else item)
	var legends := legendary_count(equipped)
	return {"stats": total_attributes(equipped,book), "passives": count_passives(equipped), "legends":legends, "burden":legend_burden(legends)}

static func legendary_count(equipped:Array) -> int:
	var count:=0
	for item in equipped:
		if not item.is_empty() and Craft.legendary(item):count+=1
	return count

static func legend_burden(count:int) -> int:
	return count*(count+2)

func equipped_seals() -> Array:
	return slots + [sealed,passive]

func refresh_traits() -> void:
	var equipped := equipped_seals()
	attributes = total_attributes(equipped)
	var old_rank:int=passive_totals.get("fuel_rank",0)
	passive_totals = count_passives(equipped)
	afterlight.configure(passive_totals.get("light_rank",0))
	sap.configure(passive_totals.get("sap_rank",0))
	hunt.configure(passive_totals.get("hunt_rank",0))
	feather.configure(passive_totals.get("draft_rank",0))
	mountain.configure(passive_totals.get("mountain_rank",0))
	if old_rank!=int(passive_totals.get("fuel_rank",0)):reset_fuel()
	legend_load = legend_burden(legendary_count(equipped))
	health = minf(health, max_health())
	afterlight.amount=minf(afterlight.amount,max_health()-health)
	energy = minf(energy, max_energy())

func count_passives(equipped: Array) -> Dictionary:
	var totals := {}
	for item in equipped:
		if item.is_empty():
			continue
		var type: String = BLUEPRINTS[item.id].get("passive", "")
		if type=="move" and Craft.rank_of(item)>1:
			totals.draft_rank=maxi(totals.get("draft_rank",0),Craft.rank_of(item))
			continue
		if type=="regen" and Craft.rank_of(item)>1:
			totals.sap_rank=maxi(totals.get("sap_rank",0),Craft.rank_of(item))
			continue
		if type=="cooldown" and Craft.rank_of(item)>1:
			totals.clock_rank=maxi(totals.get("clock_rank",0),Craft.rank_of(item))
			continue
		if type=="harvest" and Craft.rank_of(item)>1:
			totals.hunt_rank=maxi(totals.get("hunt_rank",0),Craft.rank_of(item))
			continue
		if type=="guard" and Craft.rank_of(item)>1:
			totals.mountain_rank=maxi(totals.get("mountain_rank",0),Craft.rank_of(item))
			continue
		if type=="renew" and Craft.rank_of(item)>1:
			totals.light_rank=maxi(totals.get("light_rank",0),Craft.rank_of(item))
			continue
		if not type.is_empty():
			totals[type] = totals.get(type, 0) + 1
			if type=="ember":totals.fuel_rank=maxi(totals.get("fuel_rank",0),Craft.rank_of(item))
	if totals.has("draft_rank"):totals.erase("move")
	return totals

func reset_fuel() -> void:
	fire_count=0
	last_fire_id=-1
	last_fire_time=-INF
	fire_kill=false

func fuel_multiplier(id:int) -> float:
	if id not in [0,3,22]:return 1.0
	var rank:int=passive_totals.get("fuel_rank",0)
	var lit:=false
	match rank:
		2:lit=fire_kill
		3:lit=clock-last_fire_time>=4
		4:lit=last_fire_id>=0 and last_fire_id!=id
		5,9:lit=fire_count%3==2
		6:lit=energy<=max_energy()*0.4
		7:lit=last_fire_id>=0 and last_fire_id!=id and clock-last_fire_time<=4
		8:lit=clock-last_fire_time>=3
	return 1.0+(Catalog.Program.FUEL_BONUS[rank] if lit else 0.0)

func cooldown_rate(totals: Dictionary) -> float:
	return 1.0+totals.get("cooldown",0)*0.15+(0.08 if manual_perk()=="rhythm" else 0.0)+(0.10 if trained("tempo") else 0.0)

func cast_wait(index: int) -> float:
	if casts[index]>0 and passive_totals.get("clock_rank",0)>0:
		return clock_forecast().eta[index]/cooldown_rate(passive_totals)
	return casts[index]/cooldown_rate(passive_totals)

func clock_forecast() -> Dictionary:
	return Catalog.Program.Meter.run(casts,Catalog.Program.Meter.context(self))

func clock_role() -> String:
	match passive_totals.get("clock_rank",0):
		8:return "后钟"
		9:return "主钟"
	return ""

func clock_candidate(slot:int) -> bool:
	if slot<0 or slot>3 or clock_role().is_empty():return false
	var item:Dictionary=sealed if slot==3 else slots[slot]
	return not item.is_empty() and Catalog.describe(item).type!="passive"

func select_clock(slot:int) -> void:
	if clock_candidate(slot):
		clock_slot=slot
		say("%s：%s"%[clock_role(),hud.skill_label(slot)])

func max_health() -> float:
	return life_limit(attributes)

func life_limit(stats: Array, book: String = equipped_manual()) -> float:
	return 100.0 + stats[1] * 3.0 + (12 if manual_perk(book)=="endure" else 0)+(18 if trained("frame",book) else 0)

func energy_limit(stats: Array, book: String = equipped_manual(), burden: int = 0) -> float:
	var capacity: float = 100.0 + stats[3] * 4.0 + (12 if manual_perk(book)=="reserve" else 0)+(18 if trained("vessel",book) else 0)
	return floorf(capacity*(100-burden)/100.0)

func manual_perk(key: String = equipped_manual()) -> String:
	return Cultivation.BOOKS[key].perk if key!="" else ""

func cast_cost(spec: Dictionary) -> int:
	if spec.type=="sword_dragon":return swords.summon_plan(energy,swords.planted.size() if state=="play" else 0,0).min
	var key: String = profile.data.get("manual","")
	return Cultivation.cost(spec,key,profile.data.get("manuals",{}).get(key,0),profile.manual_choices(key))

func trained(trait_id: String, key: String = equipped_manual()) -> bool:
	if profile==null:
		return false
	return Cultivation.has_mod(key,profile.manual_choices(key),trait_id)

func affinity_damage(spec: Dictionary) -> float:
	var key: String = profile.data.get("manual","")
	if key not in Cultivation.POWER_BOOKS or spec.type not in Cultivation.ATTACK_OPS or not Cultivation.affinity(key,spec.elements):
		return 1.0
	return 1.0+Cultivation.percent(key,profile.data.manuals[key],profile.manual_choices(key))/100.0

func max_energy() -> float:
	return energy_limit(attributes,equipped_manual(),legend_load)

func restore_energy(amount: float) -> void:
	energy = minf(max_energy(), energy + amount)

func restore_health(amount: float, kind := "") -> void:
	if amount<=0 or health<=0:
		return
	var before := health
	health = minf(max_health(),health+amount)
	if afterlight.amount>0:afterlight.spend(health-before)
	if kind!="" and health>before:
		recovery_kind = kind
		recovery_glow = RECOVER_SPAN
		hit_label("recover_"+kind,player+Vector2(-12,-7),health-before,Color("#ffc3cb") if kind=="blood" else Color("#a0f0b7"),"汲取 +" if kind=="blood" else ("采收 +" if kind=="bud" else "治疗 +"))

func attack_power() -> float:
	return Details.strength_factor(attributes[2])*(1.0+forest.aura(self,"damage"))

func movement_speed(with_route_bonuses:=true,stride_factor:=-1.0) -> float:
	if not night.is_empty():
		return ground_speed(attributes,passive_totals)*Catalog.Program.Night.RULES[night.rank][3]*(0.55 if in_briars() else 1.0)
	var speed_factor := 2.2 if sprint_left > 0 else (1.65 if fly_left > 0 else 1.0)
	if not wing.is_empty():speed_factor=wing.speed
	if sprint_left>0 and wind_stride.rank!=0:
		speed_factor=stride_factor if stride_factor>=0 else wind_stride.read(self,player,Vector2.ZERO).factor
	if floods.any(func(f): return f.get("haste", false) and player.distance_to(f.p) < f.r):
		speed_factor = maxf(speed_factor, 1.55)
	if with_route_bonuses and fly_left<=0:
		if not hunt.quarry.is_empty():
			speed_factor=maxf(speed_factor,hunt.chase_factor)
		elif feather.available(clock)>.0001 and sprint_left<=0 and bolt.is_empty() and voyage.is_empty():
			speed_factor=maxf(2.0,speed_factor)
	if fly_left<=0:speed_factor=maxf(speed_factor,forest.aura(self,"speed"))
	return ground_speed(attributes, passive_totals) * speed_factor * (0.55 if in_briars() else 1.0)

func in_briars() -> bool:
	return fly_left <= 0 and floods.any(func(f): return f.get("briar",false) and player.distance_squared_to(f.p) <= f.r*f.r)

func ground_speed(stats: Array, totals: Dictionary, book: String = equipped_manual()) -> float:
	return (MOVE_SPEED + stats[0] * 2.0) * (1.0 + totals.get("move", 0.0) * 0.12) * (1.05 if manual_perk(book)=="pace" else 1.0)*(1.06 if trained("stride",book) else 1.0)

func item_at(index: int) -> Dictionary:
	if index < 3:
		return slots[index]
	if index < SEALED_SLOT:
		return bag[index - 3]
	return passive if index == PASSIVE_SLOT else sealed

func active_item() -> Dictionary:
	return sealed if selected == 3 else slots[selected]

func place_item(index: int, item: Dictionary) -> void:
	if index < 3:
		slots[index] = seal(index) if item.is_empty() else item
	elif index < SEALED_SLOT:
		bag[index - 3] = item
	elif index == PASSIVE_SLOT:
		passive = item

func move_item(source: int, target: int) -> String:
	if voyage.get("phase","")=="landing":return "正在抵达，暂不能换装"
	if coop.active and coop.fold_wait>0:return "正在回门，暂不能换装"
	if coop.active and coop.taking:
		return "正在领取物资"
	if state != "play" or source == target or source < 0 or target < 0 or source > PASSIVE_SLOT or target > PASSIVE_SLOT:
		return ""
	if source == SEALED_SLOT or target == SEALED_SLOT:
		return "封存槽在局内锁定"
	var item := item_at(source)
	if item.is_empty() or item.id < 3:
		return "基础刻印由技能槽提供"
	var other := item_at(target)
	if coop.active and ((coop.foreign(item) and target not in [3,4,5]) or (coop.foreign(other) and source not in [3,4,5])):
		return "队友的刻印只能代带撤离"
	if not other.is_empty() and other.id < 3:
		other = {}
	if (target == PASSIVE_SLOT and BLUEPRINTS[item.id].type != "passive") or (source == PASSIVE_SLOT and not other.is_empty() and BLUEPRINTS[other.id].type != "passive"):
		return "被动槽只能放被动刻印"
	if extraction > 0:
		return "撤离中无法移动刻印"
	var equips := source < 3 or target < 3 or source == PASSIVE_SLOT or target == PASSIVE_SLOT
	if equips and swap_left > 0:
		return "换装冷却 %d 秒" % ceili(swap_left)
	place_item(source, other)
	place_item(target, item)
	if not voyage.is_empty() and voyage.slot in [source,target]:cancel_voyage("刻印已换下")
	if not wing.is_empty() and wing.slot in [source,target]:land_wing()
	if coop.active:
		for slot in [source,target]:
			if anchors.get(slot,{}).get("fold","")=="home_fold":coop.send({"t":"fold","op":"close","slot":slot,"uid":anchors[slot].uid})
	anchors.erase(source)
	anchors.erase(target)
	if equips:
		refresh_traits()
		swap_left = 20.0
		for index in [source, target]:
			if index < 3:
				casts[index] = maxf(casts[index], 1.0)
		cue("loot")
	return ""

func bag_count() -> int:
	return 3 - bag.count({})

func do_interact() -> void:
	if not voyage.is_empty():
		say("渡法准备中，移动可取消")
		return
	if coop.active and coop.fold_wait>0:return
	if interact.is_empty() or extraction>0:
		return
	match interact.kind:
		"fruit":
			var lamp:Dictionary=interact.target
			if floods.has(lamp):harvest_buds(lamp)
		"obstacle":
			var prop:Dictionary=interact.target
			if not props.has(prop) or player.distance_to(prop.p)>30 or clock<dismantle_ready:return
			dismantle_ready=clock+0.55
			damage_prop(prop,15,true)
			cast_gesture("shot",player.direction_to(prop.p),Color("#dec6a1"),player)
		"chest":
			var chest: Dictionary = interact.target
			if chest.open or player.distance_to(chest.p)>=LOOT_RADIUS or not chests.has(chest):
				update_interact()
				return
			if coop.active:
				coop.send({"t":"site","id":chests.find(chest)})
				return
			chest.open = true
			if manual_perk()=="scout":
				restore_energy(7)
			elif manual_perk()=="forage":
				restore_health(5,"bud")
			if is_same(chest,pinned_site):
				pinned_site = {}
			var slot := -1 if chest.item.is_empty() else bag.find({})
			chest_receipt = {"chest":chest,"slot":slot,"hand":player}
			chest_notice_left = CHEST_NOTICE
			if chest.item.is_empty():
				if chest.kind=="archive":
					cue("folio")
				if chest.shards>0:
					record_shard(chest.tag,chest.shards)
					say("%s碎片 ×%d · 撤离后入库"%[chest.tag,chest.shards],CHEST_NOTICE)
				else:
					say("找到配方残页 · 已收入残页袋",CHEST_NOTICE)
			elif slot<0:
				drops.append({"p": chest.p, "item": chest.item})
				var nearby := nearby_drops().size()
				ground_offset = maxi(0,nearby-floori(ground_list_rect().size.y/16))
				cue("loot")
				say("背包满 · %s留在箱边"%seal_name(chest.item),CHEST_NOTICE)
			else:
				take(chest.item, chest.p)
			var recipe: String = chest.recipe
			if not recipe.is_empty():
				recipe_notes.append(recipe)
				chest_receipt.page = Craft.page_title(recipe,true)
			if chest.has("manual"):
				raid_scrolls.append(chest.manual)
				say("找到《%s》 · 成功撤离后习得"%Cultivation.BOOKS[chest.manual].name,CHEST_NOTICE)
		"drop":
			var drop: Dictionary = interact.target
			if not can_take_drop(drop):
				update_interact()
				return
			if bag_count() >= 3:
				say("背包已满，可从右侧拖取刻印")
				return
			if coop.active:
				coop.take(drop,bag.find({}))
				return
			take(drop.item, drop.p)
			drops.erase(drop)
		"gate":
			var index: int = interact.index
			if wing.get("mode","")=="upkeep":
				say("先收势落地，再引导撤离")
				return
			if player.distance_to(GATES[index])>=LOOT_RADIUS:
				return
			waypoints.clear()
			extract_gate = index
			pinned_gate = index
			pinned_site = {}
			extraction = EXTRACT_TIME
			cancel_pending_input()
			gesture = 0
			order_flash = 0
			notice_time = 0
	update_interact()

func take(item: Dictionary, p: Vector2) -> void:
	var slot := bag.find({})
	bag[slot] = item
	cue("loot")
	burst(p, BLUEPRINTS[item.id].color, 20, 34.0)
	say("背包 %d · %s %s" % [slot+1,seal_name(item), rank_name(item)],CHEST_NOTICE)

func site_phase(site: Dictionary) -> float:
	if chest_notice_left<=0 or not is_same(site,chest_receipt.chest):
		return 1.0
	return clampf((CHEST_NOTICE-chest_notice_left)/SITE_SPANS[site.kind],0,1)

func recent_chest_item(item: Dictionary) -> bool:
	return chest_notice_left>0 and item.has("uid") and chest_receipt.chest.item.get("uid","")==item.uid

func nearby_drops() -> Array:
	return drops.filter(func(drop): return player.distance_to(drop.p) <= LOOT_RADIUS)

func pickup_bag_at(mouse: Vector2) -> int:
	if inventory_open:
		var slot: int = inventory.hit_slot(mouse)
		return slot-3 if slot in [3,4,5] else -1
	return hud.bag_at(mouse)

func ground_list_rect() -> Rect2:
	return inventory.ground_rect() if inventory_open else hud.ground_rect()

func ground_window(rect: Rect2, count: int) -> int:
	var capacity := floori(rect.size.y/16)
	ground_offset = clampi(ground_offset,0,maxi(0,count-capacity))
	return capacity

func ground_panel_at(mouse: Vector2) -> bool:
	var rect := ground_list_rect()
	if not Rect2(rect.position-Vector2(0,14),rect.size+Vector2(0,14)).has_point(mouse):
		return false
	var count := nearby_drops().size()
	return count>0 and mouse.y < rect.position.y+mini(count,floori(rect.size.y/16))*16

func browse_ground(mouse: Vector2, button: int) -> bool:
	if button not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_LEFT] or not ground_panel_at(mouse):
		return false
	var rect := ground_list_rect()
	var count := nearby_drops().size()
	var capacity := ground_window(rect,count)
	var delta := 0
	if button == MOUSE_BUTTON_LEFT:
		if mouse.y >= rect.position.y or count <= capacity:
			return false
		if Hud.ground_arrow(rect,-1).has_point(mouse):
			delta = -capacity
		elif Hud.ground_arrow(rect,1).has_point(mouse):
			delta = capacity
		else:
			return false
	else:
		delta = 1 if button == MOUSE_BUTTON_WHEEL_DOWN else -1
	if pickup_drag.is_empty() and inventory.drag_from < 0:
		ground_offset = clampi(ground_offset+delta,0,maxi(0,count-capacity))
	return true

func nearby_at(mouse: Vector2) -> Dictionary:
	var rect := ground_list_rect()
	if not rect.has_point(mouse):
		return {}
	var items := nearby_drops()
	ground_window(rect,items.size())
	var index := ground_offset + floori((mouse.y - rect.position.y) / 16.0)
	return items[index] if index < items.size() else {}

func can_take_drop(drop: Dictionary) -> bool:
	return not drop.is_empty() and drops.has(drop) and player.distance_to(drop.p) <= LOOT_RADIUS and extraction <= 0.0

func swap_ground_item(drop: Dictionary, index: int) -> void:
	if not can_take_drop(drop):
		say("刻印不在可拾取范围内")
		return
	if coop.active:
		coop.take(drop,index)
		return
	var previous := bag[index]
	bag[index] = drop.item
	if not previous.is_empty():
		drops[drops.find(drop)] = {"p": player, "item": previous}
	else:
		drops.erase(drop)
	cue("loot")
	say("拾取 %s" % seal_name(drop.item))
	if inventory_open:
		inventory.inspect(index + 3)

func update_interact() -> void:
	if not touch_replace.is_empty() and not can_take_drop(touch_replace):touch_replace={}
	interact = {}
	var best := LOOT_RADIUS
	var full := bag_count() == 3
	for chest in chests:
		var d := player.distance_to(chest.p)
		if not chest.open and d < best:
			var label: String = "采集%s晶簇"%chest.tag if chest.kind=="crystal" else SITE_STYLE[chest.kind].action
			interact = {"kind": "chest", "target": chest, "label": label}
			best = d
	for drop in drops:
		if full and interact.get("kind") == "chest":
			break
		var d := player.distance_to(drop.p)
		if d < best:
			interact = {"kind": "drop", "target": drop, "label": "拾取 %s" % seal_name(drop.item)}
			best = d
	for i in GATES.size():
		var d := player.distance_to(GATES[i])
		if d < best or (full and interact.get("kind") == "drop" and d < LOOT_RADIUS):
			interact = {"kind": "gate", "index": i, "label": "%s · 启动撤离" % GATE_NAMES[i]}
			best = d
	for lamp in floods:
		if lamp.get("crop",1)<2 or health<=0 or health>=max_health():continue
		var d:=player.distance_to(lamp.p)
		if not interact.is_empty() and d>=best:continue
		var offer:=fruit_offer(lamp)
		if not offer.is_empty():
			var label:="采果 · 回 %s 生命"%hud.shield_amount(offer.heal)
			if lamp.crop==9:label="摘果 %d · 实回 %s"%[int(Crop.yield_now(lamp)),hud.shield_amount(offer.heal)]
			elif lamp.crop==7:label="取汁 +%s · 将余 %s"%[hud.shield_amount(offer.heal),hud.shield_amount(Crop.yield_now(lamp)-offer.heal)]
			interact={"kind":"fruit","target":lamp,"label":label}
			best=d
	if interact.is_empty():
		best=30
		for prop in props:
			if not prop.has("hp"):continue
			var d:=player.distance_to(prop.p)
			if d<=best:
				interact={"kind":"obstacle","target":prop,"label":"拆除%s  %d/%d"%["树木" if prop.kind==0 else "岩石",ceili(prop.hp),prop.max_hp]}
				best=d

func focus_fan(item:Dictionary) -> bool:
	return not item.is_empty() and Catalog.describe(item).program.get("spark","")=="focus_fan"

func charged_cast(item:Dictionary) -> bool:
	return not item.is_empty() and (focus_fan(item) or Catalog.describe(item).type=="sword_dragon" or tree_chant(item))

func tree_chant(item:Dictionary)->bool:
	return item.get("id",-1)==39 and item.get("rank",1)==9

func aim_surface(pointer:Vector2,item:Dictionary)->bool:
	return world_pointer_at(pointer) or (tree_chant(item) and Hud.MAP_AREA.has_point(pointer))

func focus_amount() -> float:
	if not charged_cast(armed_item):return 0
	return clampf((clock-aim_started)/(forest.CHANT if tree_chant(armed_item) else (Catalog.Program.FOCUS_TIME if focus_fan(armed_item) else swords.CHARGE_TIME)),0,1)

func release_focus_key(key:Key,pointer:Vector2) -> bool:
	if state!="play" or touch_aim_drag or normal_cast(selected) or not charged_cast(armed_item) or not is_same(armed_item,active_item()):return false
	if key!=[KEY_Q,KEY_W,KEY_E,KEY_R][selected]:return false
	if aim_surface(pointer,armed_item):request_cast(selected,cast_pointer(pointer,armed_item))
	armed_item={}
	return true

func select_cast(index: int, pointer: Vector2) -> void:
	basic.cancel(self)
	var item := active_item()
	armed_item = {}
	queued_cast.clear()
	if not item.is_empty() and Catalog.describe(item).type=="void_spirit":
		request_cast(index,player)
		return
	if wing_recast(index,item) or night.get("slot",-1)==index or bolt.get("slot",-1)==index:
		cast(index,player)
		return
	if not normal_cast(index) and not charged_cast(item):
		if world_pointer_at(pointer) or (not item.is_empty() and Hud.MAP_AREA.has_point(pointer) and Catalog.describe(item).program.get("passage",0)>=8):
			if request_cast(index,cast_pointer(pointer,item)) and wing_recast(index,item) and wing.mode=="upkeep":wing.hold="key"
		return
	if not pickup_drag.is_empty() or item.is_empty():
		return
	if extraction>0 or Catalog.describe(item).type=="passive":
		cast(index,player)
		return
	cast_feedback.clear()
	armed_item = item
	start_aim(index,item)

func start_aim(index:int,item:Dictionary)->bool:
	if tree_chant(item):
		var spec:=Catalog.describe(item)
		if casts[index]>0 or energy<cast_cost(spec):
			armed_item={}
			return reject_cast(index,item,"技能冷却中" if casts[index]>0 else "法力不足")
	aim_started=clock
	if tree_chant(item) and coop.active and coop.forest_supported:coop.send({"t":"forest_chant","slot":index,"uid":item.uid})
	return true

func request_cast(index: int, target: Vector2) -> bool:
	basic.cancel(self)
	queued_cast.clear()
	if state != "play" or inventory_open or not pickup_drag.is_empty():
		return false
	var item := sealed if index == 3 else slots[index]
	if item.is_empty():
		return false
	if not voyage.is_empty():return reject_cast(index,item,"渡法准备中，移动可取消")
	if not bolt.is_empty():return cast(index,target)
	if void_ball.slot==index and void_ball.uid==item.uid:return cast(index,target)
	if not coil_at(item,target).is_empty():return cast(index,target)
	if item.id==26 and item.get("rank",1)==9 and not Catalog.Program.Earth.own(self,item.uid).is_empty():return cast(index,target)
	if Catalog.describe(item).program.get("wing","")!="upkeep" and not wing_recast(index,item) and not can_return(index,item) and casts[index] > 0 and cast_wait(index) <= CAST_BUFFER and extraction <= 0 and forge_cells(item).is_empty() and not aiming_door(target,door_cells(item)):
		if night.get("slot",-1)==index:return cast(index,target)
		queued_cast = {"slot":index,"item":item,"target":target,"focus":focus_amount()}
		cast_feedback.clear()
		return true
	return cast(index,target,{},focus_amount())

func cast_gesture(op: String, direction: Vector2, color: Color, origin: Vector2, turn_stance:=true) -> void:
	if turn_stance:mountain.face(direction)
	match op:
		"wall","bulwark","mine","lure","beacon","root","springwell","budlamp","plant_tree": gesture_kind = "plant"
		"heal","vigil","sacrifice","veil","drain": gesture_kind = "gather"
		"blink": gesture_kind = "fold"
		"chain","sword_dragon","sword_rain","sword_seed": gesture_kind = "conduct"
		"dash","flight","nightwalk": gesture_kind = "launch"
		"water","pull","surge","stopattack","stasis","hours","phasepush": gesture_kind = "sweep"
		"basic": gesture_kind = "basic"
		_: gesture_kind = "shot"
	gesture_span = 0.32 if gesture_kind in ["plant","gather","fold"] else 0.22
	gesture = gesture_span
	gesture_dir = (project(player+direction)-project(player)).normalized()
	if not is_zero_approx(gesture_dir.x):
		facing = 1 if gesture_dir.x > 0 else -1
	gesture_face = facing
	gesture_origin = origin
	gesture_color = color

func can_return(index: int, item: Dictionary) -> bool:
	return anchors.has(index) and anchors[index].uid == item.get("uid","")

func finish_fold(index:int,item:Dictionary,point:Vector2) -> void:
	feather.serial+=1
	night.clear()
	var spec:=Catalog.describe(item)
	var origin:=player
	if extraction>0:cancel_extraction()
	if spec.program.get("fold","")=="home_fold":casts[index]=spec.program.cooldown
	if not wing.is_empty():land_wing()
	player=point
	anchors.erase(index)
	waypoints.clear()
	order_flash=0
	burst(origin,spec.color,16,55)
	burst(player,spec.color,16,55)
	cast_gesture("blink",origin.direction_to(player),spec.color,origin)
	cue(spec.element_name)

func forge_cells(item:Dictionary) -> Array:
	if item.is_empty() or not item.has("uid") or not Catalog.describe(item).program.get("unforge",false):return []
	var owner:=coop.account if coop.active else ""
	return walls.filter(func(w):return w.get("forge","")==item.uid and w.get("owner","")==owner and w.hp>0 and w.ttl>0)

func door_cells(item: Dictionary) -> Array:
	if item.get("id",-1)!=4 or item.get("rank",1)!=9 or not item.has("uid"):return []
	var owner:=coop.account if coop.active else ""
	return walls.filter(func(w):return w.get("door","")==item.uid and w.get("owner","")==owner and w.hp>0 and w.ttl>0)

func door_slide_plan(target:Vector2,cells:Array) -> Dictionary:
	var gap:Vector2=cells[0].gap
	var axis:Vector2=cells[0].axis
	var picked:=wall_at(target)
	var plan:={"src":gap,"gap":gap,"axis":axis,"pair":[],"error":"瞄准本关的一对完整墙板"}
	if target.distance_to(player)>CAST_REACH:
		plan.error="墙板超出移门距离"
		return plan
	if not cells.has(picked):return plan
	# Pairs stay aligned when the two-cell opening changes position.
	var offset:float=(picked.box.get_center()-gap).dot(axis)/WALL_CELL
	plan.src=gap+axis*(2*floori(offset/2))*WALL_CELL
	for i in 2:
		var plate:=wall_at(plan.src+axis*WALL_CELL*i)
		if not cells.has(plate):return plan
		plan.pair.append(plate)
	for i in 2:
		var at:Vector2=gap+axis*WALL_CELL*i
		if blocked_rect(Rect2(at-Vector2.ONE*WALL_CELL/2,Vector2.ONE*WALL_CELL)) or not wall_at(at).is_empty():
			plan.error="旧门洞被占，不能合门"
			return plan
	plan.error=""
	return plan

func aiming_door(target:Vector2,plates:Array) -> bool:
	return plates.any(func(w):return w.box.grow(WALL_CELL).has_point(target))

func reject_cast(index: int, item: Dictionary, message: String) -> bool:
	cast_feedback = {"slot":index,"item":item,"until":clock+1.15,"message":message}
	return false

func cast(index: int, target: Vector2, copy: Dictionary = {}, focus_ratio:=0.0) -> bool:
	var item := copy if not copy.is_empty() else (sealed if index == 3 else slots[index])
	if item.is_empty():
		return false
	if not voyage.is_empty():return reject_cast(index,item,"渡法准备中，移动可取消")
	if not bolt.is_empty():
		if copy.is_empty() and bolt.slot==index and bolt.uid==item.get("uid",""):
			bolt.clear()
			return true
		return reject_cast(index,item,"奔雷途中，再按原键可停步") if copy.is_empty() else false
	var spec := Catalog.describe(item)
	var strike := attack_power()*affinity_damage(spec)
	var program: Dictionary = spec.program
	var origin := player
	if copy.is_empty():
		cast_feedback.clear()
		if void_ball.slot==index and void_ball.uid==item.uid:
			void_ball.stop()
			return true
		var coil:=coil_at(item,target)
		if not coil.is_empty():
			if extraction>0:return reject_cast(index,item,"撤离中无法合阵")
			var pattern:=Catalog.Program.Coil.plan(enemies,coil.p,program.coil,true)
			if pattern.hits.is_empty():return reject_cast(index,item,"两极尚未围成三角，雷仍在")
			floods.erase(coil)
			fire_coil(coil,pattern)
			cast_gesture("chain",aim_direction(coil.p),spec.color,origin)
			return true
		if night.get("slot",-1)==index and night.get("uid","")==item.get("uid",""):
			night.clear()
			return true
		if wing_recast(index,item):
			if wing.mode=="stoop":
				if collision(player,7):return reject_cast(index,item,"脚下没有可俯冲的落点")
				var hit:float=(24+0.8*minf(150,wing.distance))*strike
				for e in enemies:
					if e.hp>0 and player.distance_squared_to(e.p)<=36*36:damage_enemy(e,hit)
				arcs.append({"stoop":true,"points":PackedVector2Array([player]),"ttl":0.45})
				if coop.active:coop.apex_effect("stoop",PackedVector2Array([player]))
			land_wing()
			return true
		if coop.active and coop.field_pending.has(item.get("uid","")):return reject_cast(index,item,"等待房间确认")
		if program.get("earth_rank",0)==9:
			var ward:=Catalog.Program.Earth.own(self,item.uid)
			if not ward.is_empty():
				if extraction>0:return reject_cast(index,item,"撤离中无法移阵")
				var dst:=Catalog.Program.Earth.destination(self,target)
				if dst.is_empty():return reject_cast(index,item,"瞄准自己或附近队友移阵")
				if ward.p.distance_to(dst.p)<2:return reject_cast(index,item,"石阵已在此处")
				if collision(dst.p,3):return reject_cast(index,item,"接阵处需要能落脚的空地")
				if coop.active:coop.field_request(index,item,0,{"t":"earth","who":dst.who})
				else:ward.p=dst.p
				cast_gesture("bulwark",aim_direction(dst.p),spec.color,origin)
				cue("土")
				return true
		var plates:=door_cells(item)
		if aiming_door(target,plates):
			if extraction>0:return reject_cast(index,item,"撤离中无法移门")
			var slide:=door_slide_plan(target,plates)
			if slide.error!="":return reject_cast(index,item,slide.error)
			if coop.active:
				coop.door_request("slide",index,item,slide,0)
			else:
				for plate in slide.pair:
					plate.box=Rect2(plate.box.position+slide.gap-slide.src,plate.box.size)
				for cell in plates:cell.gap=slide.src
				nav_dirty=true
			cast_gesture("wall",aim_direction(target),spec.color,origin)
			cue(spec.element_name)
			return true
		var cells:=forge_cells(item)
		if not cells.is_empty():
			if extraction>0:return reject_cast(index,item,"撤离中无法化剑")
			var plan:=Catalog.Program.Forge.plan(self,program.unforge,cells,target)
			if plan.error!="":return reject_cast(index,item,plan.error)
			if coop.active:
				if not coop.forge_supported:return reject_cast(index,item,"当前房间尚不支持铁幕锻剑")
				var seed:Variant=plan.seed
				coop.field_request(index,item,0,{"t":"forge","op":"draw","seed":null if seed==null else [seed.x,seed.y],"power":strike})
			else:
				var points:=[]
				for cell in plan.cells:
					var pos:Vector2=cell.box.get_center()
					points.append([pos.x,pos.y])
					walls.erase(cell)
				nav_dirty=true
				release_iron(points,"",strike)
			cast_gesture("chain",aim_direction(target),spec.color,origin)
			cue(spec.element_name)
			return true
	if copy.is_empty() and can_return(index,item):
		if extraction>0:
			return reject_cast(index,item,"撤离中无法返回")
		var landing := blink_landing(index,item,target)
		if landing.blocker!="":
			return reject_cast(index,item,landing.note+" · "+landing.blocker)
		if coop.active and program.get("fold","")=="home_fold":
			if coop.fold_wait>0:return reject_cast(index,item,"正在回门")
			coop.fold_move("back",index,item,landing.point)
			return true
		finish_fold(index,item,landing.point)
		return true
	if spec.type == "passive":
		return reject_cast(index,item,"被动已生效，无需施放")
	var mana_cost:float=cast_cost(spec)
	if copy.is_empty() and (extraction > 0.0 or casts[index] > 0.0 or energy < mana_cost):
		return reject_cast(index,item,"撤离中无法施法" if extraction > 0 else ("技能冷却中" if casts[index] > 0 else "法力不足"))
	var dir := aim_direction(target)
	if program.has("cinder") and collision(cast_point(target),2):
		return reject_cast(index,item,"伏烬需要一块没有树石或实墙的空地")
	if copy.is_empty() and item.id in [0,3,22] and passive_totals.get("fuel_rank",0)>=2:
		strike*=fuel_multiplier(item.id)
		fire_count+=1
		last_fire_id=item.id
		last_fire_time=clock
		fire_kill=false
	var pose_dir := dir
	var at := cast_point(target)
	var base_wait:float=program.cooldown
	var apex:String=program.get("apex","")
	var effect:String=program.op
	for authored in ["grove","passage","curtain","bolt","contract"]:
		if program.has(authored):effect=authored
	match effect:
		"void_spirit":
			if void_ball.rank>0:return reject_cast(index,item,"已有虚空球，先收回再召唤")
			void_ball.open(self,index,item,strike)
		"plant_tree":
			var r:int=program.plant_rank
			if coop.active and not coop.forest_supported:return reject_cast(index,item,"当前房间尚不支持灵木")
			if r<9:
				var error:=forest.site(self,at)
				if error!="":return reject_cast(index,item,error)
				if coop.active:coop.field_request(index,item,mana_cost if copy.is_empty() else 0,{"t":"forest","p":[at.x,at.y]})
				else:forest.plant(self,r,at,coop.account)
			else:
				var trees:=forest.eligible(self,forest.radius(focus_ratio))
				if trees.is_empty():return reject_cast(index,item,"吟唱圈内没有可唤醒的活树")
				if coop.active:coop.field_request(index,item,mana_cost if copy.is_empty() else 0,{"t":"forest","focus":focus_ratio})
				else:
					for t in trees:forest.wake(self,t,coop.account)
					say("%d 棵树应召"%trees.size())
		"bolt":
			var line:=Catalog.Program.Bolt.auto_line(self,1) if program.bolt==9 else Catalog.Program.Bolt.plan(self,program.bolt,target)
			if line.error!="":return reject_cast(index,item,line.error)
			bolt=Catalog.Program.Bolt.start(self,line,index,item,strike)
			waypoints.clear()
			waypoint=0
			order_flash=0
			steering=false
			sprint_left=0
			wind_stride.rank=0
			mountain.uproot()
			pose_dir=player.direction_to(line.points[1])
		"curtain":
			var curtain:=Catalog.Program.Curtain.plan(self,program.curtain,target)
			if curtain.error!="":return reject_cast(index,item,curtain.error)
			if coop.active:
				if not coop.curtain_supported:return reject_cast(index,item,"当前房间版本尚不支持视线帘")
				coop.field_request(index,item,mana_cost,{"t":"curtain","p":[at.x,at.y],"angle":dir.angle(),"pins":curtain.pins.map(func(v):return [v.p.x,v.p.y])})
			else:
				for i in range(floods.size()-1,-1,-1):
					if floods[i].has("curtain"):floods.remove_at(i)
				floods.append(curtain)
		"passage":
			var rank:int=program.passage
			var land:=Catalog.Program.Passage.plan(self,rank,target)
			if land.error!="":return reject_cast(index,item,land.error)
			if coop.active and rank>=7 and not coop.passage_supported:return reject_cast(index,item,"当前房间版本尚不支持远渡")
			voyage_serial+=1
			voyage=land.merged({"seq":voyage_serial,"origin":player,"slot":index,"uid":item.uid,"elapsed":0.0,"phase":"hold"})
			waypoints.clear()
			waypoint=0
			move_goal=player
			steering=false
			walking=false
			order_flash=0
			if coop.active and rank>=7:
				voyage.phase="starting"
				coop.send({"t":"passage","op":"start","seq":voyage_serial,"uid":item.uid,"slot":index,"kind":land.kind,"id":land.id,"origin":[player.x,player.y]})
		"grove":
			var rank:int=program.grove
			var roots:=Catalog.Program.Roots.plan(self,at,dir,rank)
			if roots.error!="":return reject_cast(index,item,roots.error)
			for e in enemies:
				if e.hp>0 and Catalog.Program.Roots.hits(roots,e.p):damage_enemy(e,Catalog.Program.Roots.FORMS[rank][2]*strike)
			arcs.append({"grove":roots,"ttl":0.7})
			if coop.active:coop.apex_effect("grove" if rank==9 else "grove_path",roots.edges,rank)
		"hours":
			if not copy.is_empty():return false
			var plan:=Catalog.Program.Hours.plan(self,index,program.hours,target)
			if plan.error!="":return reject_cast(index,item,plan.error)
			var entries:=PackedStringArray()
			for slot:int in plan.loans:
				var ready:Dictionary=sealed if slot==3 else slots[slot]
				var seconds:float=plan.loans[slot]
				borrowed_time[ready.get("uid",ready.id)]=seconds
				casts[slot]=maxf(0,casts[slot]-seconds)
				entries.append("%s %.1f秒"%[hud.skill_label(slot),seconds])
			say("已预支："+"、".join(entries))
			at=player
			arcs.append({"clockface":true,"points":PackedVector2Array([player]),"ttl":0.8,"color":spec.color,"hands":plan.loans.keys(),"count":plan.loans.size()})
			if coop.active:coop.apex_effect("borrow_dawn",PackedVector2Array([player]),plan.loans.size())
		"contract":
			var rank:int=program.contract
			var plan:=blood_book.plan(self,rank,at)
			if plan.error!="":return reject_cast(index,item,plan.error) if copy.is_empty() else false
			if coop.active:
				if not coop.contract_supported:return reject_cast(index,item,"当前房间版本尚不支持血契清算")
				if not copy.is_empty() and coop.field_pending.has(item.uid):
					repeat_casts.append({"slot":index,"item":item,"target":target,"left":0.12})
					return false
				var proofs:=blood_book.wounds.filter(func(w):return w.ticket>=0 and w.left>0 and clock-w.at<Catalog.Program.Contract.LIFE)
				coop.field_request(index,item,mana_cost if copy.is_empty() else 0.0,{"t":"contract","p":[at.x,at.y],"anchor":plan.anchor,
					"rates":plan.rows.map(func(v):return [v.unit.id,outgoing_damage(v.unit,strike)]),
					"proofs":proofs.map(func(w):return [w.ticket,w.lost]) if rank>=6 else []})
			else:
				var sources:=PackedVector2Array()
				var total:=0.0
				for row in plan.rows:
					if row.principal>0:blood_book.pay(row.unit.id,row.principal,clock,1.5 if rank==7 else 0.0)
					var lost:=damage_enemy(row.unit,row.base*strike)
					if lost>0:
						sources.append(row.unit.p)
						total+=lost
				restore_health(total*.5,"blood")
				contract_flash(sources,player,rank)
		"guise":
			var sample:=guise_target(target,program.face)
			if sample.is_empty():return reject_cast(index,item,Catalog.Program.Face.forms[program.face][3])
			if coop.active:
				if not coop.guise_supported:return reject_cast(index,item,"当前房间版本尚不支持伪装")
				coop.field_pending[item.uid]={"slot":index,"paid":mana_cost}
				coop.send({"t":"guise","uid":item.uid,"slot":index,"ref":sample.ref,"aspect":sample.skin.aspect,"skin":sample.skin,"p":[sample.p.x,sample.p.y]})
			else:
				guise=sample.skin.merged({"until":clock+program.span,"rank":program.face,"ref":sample.ref,"foot":player,"seen":Catalog.Program.Face.witnesses(self,program.face)})
			burst(player,spec.color,12,40)
		"sword_seed","sword_rain","sword_dragon":
			var owner:=coop.account if coop.active else ""
			if program.op=="sword_dragon" and swords.dragons.has(owner):return reject_cast(index,item,"剑龙仍在场上")
			swords.target=target
			if program.op=="sword_dragon":
				var muster:=swords.summon_plan(energy,swords.planted.size(),focus_ratio)
				if not muster.can:return reject_cast(index,item,"凑齐九剑至少需要 %d 法力"%muster.min)
				mana_cost=muster.cost
				if coop.active:
					if not coop.charge_supported:return reject_cast(index,item,"当前房间版本尚不支持蓄剑")
					coop.field_pending[item.uid]={"slot":index,"paid":mana_cost}
					coop.send({"t":"sword","op":program.op,"p":[at.x,at.y],"power":strike,"uid":item.uid,"slot":index,"mana":energy,"focus":focus_ratio,"stock":muster.stock,"moveSpeed":movement_speed()})
				else:swords.recall(owner,player,target,strike,swords.recall_selection(player,muster.take),muster.fresh)
			elif coop.active:
				coop.send({"t":"sword","op":program.op,"p":[at.x,at.y],"power":strike})
			else:
				var rain:bool=program.op=="sword_rain"
				swords.sow(swords.scatter(at,24 if rain else 4,rng.randf()*TAU),owner,strike,false,0,rain)
		"mine":
			var mine:={"p":at,"r":program.get("trip",Details.MINE_TRIGGER),"ttl":program.get("life",Details.MINE_LIFE),"slow":1.0,"color":spec.color,"element":spec.tag,"deployable":"mine","power":strike,"seal_spec":spec,"cast_dir":dir}
			if program.get("coil",0)>=8 and item.has("uid"):mine.coil_uid=item.uid
			if program.has("coil") and coop.active:
				coal_sequence+=1
				mine.coil=coal_sequence
				coop.send({"t":"cast","p":[at.x,at.y],"color":spec.color.to_html(false),"coil":[program.coil,coal_sequence]})
			if spec.tag=="火":
				mine.ember=program.get("cinder",1)
				if coop.active:
					coal_sequence+=1
					mine.coal=coal_sequence
					coop.send({"t":"cast","p":[at.x,at.y],"color":spec.color.to_html(false),"coal":[mine.ember,coal_sequence]})
			floods.append(mine)
		"lure":
			floods.append({"p":at,"r":AREAS.lure,"ttl":LURE_TIME,"slow":1.0,"color":spec.color,"deployable":"lure"})
		"beacon":
			if program.has("lamp_rank"):
				if collision(at,2):return reject_cast(index,item,"烛台需要一处空地，树石和墙内不能点灯")
				floods.append(Catalog.Program.Lamp.make(program.lamp_rank,at,dir,spec.color,strike))
			else:
				floods.append({"p":at,"r":AREAS.beacon,"ttl":Details.BEACON.life,"slow":1.0,"color":spec.color,"deployable":"beacon","timer":0.0,"charges":Details.BEACON.charges})
		"pull", "surge":
			if program.has("channel"):
				if collision(player,2) or fly_left>0:return reject_cast(index,item,"先落到空地才能开水路")
				if coop.active:
					if not coop.channel_supported:return reject_cast(index,item,"当前房间版本尚不支持排浪水道")
					coop.field_request(index,item,mana_cost,{"t":"channel","angle":dir.angle()})
				else:
					for i in range(floods.size()-1,-1,-1):
						if floods[i].has("channel"):floods.remove_at(i)
					floods.append(Catalog.Program.Channel.make(program.channel,player,dir))
			else:
				apply_shifts(program.op,at,dir,AREAS[program.op])
				burst(at, spec.color, 24, 65)
		"bulwark":
			if program.has("earth_rank"):
				if collision(at,3):return reject_cast(index,item,"阵心需要一处空地")
				if not copy.is_empty() and not Catalog.Program.Earth.own(self,item.uid).is_empty():return false
				if coop.active:
					if not coop.earth_supported:return reject_cast(index,item,"当前房间尚不支持共用石阵")
					coop.field_request(index,item,mana_cost if copy.is_empty() else 0,{"t":"earth","p":[at.x,at.y],"axis":[dir.x,dir.y]})
				else:Catalog.Program.Earth.set_ward(self,coop.account,Catalog.Program.Earth.make(program.earth_rank,at,dir,item.uid,coop.account))
			elif not place_stone(at,spec.color):
				return reject_cast(index,item,"落点已有石盾")
		"springwell":
			if not program.has("spring_rank"):
				floods.append({"p":at, "r":AREAS.springwell, "ttl":4.0, "slow":1.0, "heal":true, "element":spec.tag, "color":spec.color})
			elif collision(at,4):return reject_cast(index,item,"泉眼需要一处空地")
			elif coop.active:
				if not coop.spring_supported:return reject_cast(index,item,"当前房间版本尚不支持共用清泉")
				coop.field_request(index,item,mana_cost,{"t":"spring","p":[at.x,at.y]})
			else:
				for i in range(floods.size()-1,-1,-1):
					if floods[i].has("spring_rank"):floods.remove_at(i)
				floods.append(Catalog.Program.Spring.make(program.spring_rank,at))
		"budlamp":
			if collision(at,4.0):
				return reject_cast(index,item,"芽灯需要空地")
			if coop.active:
				if not coop.fruit_supported:return reject_cast(index,item,"当前房间版本尚不支持队伍共享芽灯")
				coop.field_pending[item.uid]={"slot":index,"paid":mana_cost}
				coop.send({"t":"bud_plant","uid":item.uid,"slot":index,"p":[at.x,at.y]})
			else:floods.append(new_bud(at,int(program.get("crop",1))))
		"phasepush":
			if program.has("seat"):
				var seating:=Catalog.Program.Seats.plan(self,program.seat,at)
				if seating.error!="":return reject_cast(index,item,seating.error)
				if coop.active:
					if not coop.seat_supported:return reject_cast(index,item,"此房间版本不支持换位")
					coop.seat_request(index,item,at,seating.rows,mana_cost)
				else:
					for row in seating.rows:row.unit.p=row.to
					seat_flash(seating.rows)
			else:emit_payload("displace", at, spec.color, AREAS.phasepush)
		"stopattack":
			if not program.has("needle"):
				floods.append({"p":at, "r":AREAS.stopattack, "ttl":2.0, "hold_attack":true, "slow":1.0, "color":spec.color})
			else:
				var rank:int=program.needle
				if rank==5:at=player
				var picks:=Catalog.Program.Needle.select(self,at,rank)
				if coop.active:
					if not coop.needle_supported:return reject_cast(index,item,"当前房间版本尚不支持截招")
					var stamps:=[]
					for b in picks:stamps.append([b.foe.id,b.stamp])
					coop.field_pending[item.uid]={"slot":index,"paid":mana_cost}
					coop.send({"t":"needle","p":[at.x,at.y],"uid":item.uid,"slot":index,"seen":stamps})
				else:
					for b in picks:
						Catalog.Program.Needle.resolve(self,b,rank)
						needle_flash(b.foe.p,rank)
					if picks.is_empty():needle_flash(at,0)
					elif rank==9:base_wait=0
		"sacrifice":
			var trade:=blood_offer(program,target)
			if trade.error!="":return reject_cast(index,item,trade.error)
			at=origin
			health-=trade.pay
			blood_shield+=trade.shield
			blood_grace=maxf(blood_grace,trade.grace) if blood_shield>0 else 0.0
			restore_health(trade.heal,"unsew")
			hit_label("sacrifice_cost",player+Vector2(-11,0),trade.pay,Color("#f2aeae"),"献血 -")
			hit_label("sacrifice_shield",player+Vector2(10,-8),trade.shield,Color("#ffabc4"),"血盾 +")
		"fire":
			var sparks:=[]
			var kindling:={}
			for ray in spark_rays(spec,target,focus_ratio):
				if program.get("spark","")=="focus_fan":ray.kindling=kindling
				launch_shot(ray.dir,spec,program.get("hit",Details.BASE_HIT[item.id])*strike,ray)
				if coop.active:sparks.append([ray.dir.angle(),MUZZLE_REACH+SHOT_SPEED*ray.age,ray.bend,ray.after.angle()])
			if coop.active:coop.send({"t":"cast","p":[at.x,at.y],"color":spec.color.to_html(false),"sparks":sparks,"seeks":trained("homing"),"heat":focus_ratio if program.get("spark","")=="focus_fan" else 0.0})
			burst(player, spec.color, 8, 45.0)
		"wall":
			var split: bool = spec.get("split", false)
			var bank:String=program.get("bank","")
			var placement := wall_plan(target,split,bank)
			if placement.error!="":return reject_cast(index,item,placement.error)
			if program.has("unforge") and coop.active:
				if not coop.forge_supported:return reject_cast(index,item,"当前房间尚不支持铁幕锻剑")
				coop.field_request(index,item,mana_cost,{"t":"forge","op":"build","p":[placement.gap.x,placement.gap.y],"axis":[placement.axis.x,placement.axis.y]})
			if coop.active and bank=="door_bank":
				if not coop.doors_supported:return reject_cast(index,item,"当前房间版本尚不支持移门")
				coop.door_request("build",index,item,placement,mana_cost)
			if not coop.active:
				if bank=="door_bank":
					for w in door_cells(item):w.erase("door")
				walls = walls.filter(func(wall): return not placement.replaced.has(wall.box))
			var hp: float = 18.0 if split else 24.0
			var forge:String=item.uid if program.get("unforge",false) else ""
			for box: Rect2 in placement.tiles:
				if coop.active:
					if bank=="door_bank" or program.has("unforge"):continue
					var middle:=box.get_center()
					coop.send({"t":"wall","p":[middle.x,middle.y],"split":split,"color":spec.color.to_html(false),"metal":spec.tag=="金","forge":forge})
				else:
					var wall:={"box":box,"ttl":INF if spec.tag=="土" else WALL_LIFE,"born":clock,"hp":hp,"max_hp":hp,"color":spec.color,"metal":spec.tag=="金","forge":forge}
					if bank=="door_bank":wall.merge({"door":item.uid,"gap":placement.gap,"axis":placement.axis})
					walls.append(wall)
				burst(box.get_center(), spec.color, 5, 42.0)
			nav_dirty = true
		"water":
			if spec.get("wave", false):
				var rank:int=program.tide
				var depth:float=Catalog.Program.Tide.depth(player.distance_to(target))
				launch_tide(player,dir,rank,strike,depth)
				if coop.active:
					if rank==9:coop.apex_effect(apex,PackedVector2Array([player,player+dir*24]))
					else:coop.send({"t":"cast","p":[player.x+dir.x*depth,player.y+dir.y*depth],"tide":rank,"color":spec.color.to_html(false),"source":[player.x,player.y]})
				burst(player + dir * 10, spec.color, 20, 55.0)
			else:
				var radius := WATER_RADIUS
				floods.append({"p": at, "ttl": 5.4, "r": radius})
				burst(at, spec.color, 26, 68.0)
				for enemy in enemies:
					if enemy.hp > 0.0 and enemy.p.distance_to(at) < radius:
						damage_enemy(enemy, Details.BASE_HIT[item.id] * strike)
		"pierce":
			launch_shot(dir,spec,Details.BASE_HIT[item.id]*strike)
		"root", "veil", "stasis":
			var root: bool = spec.type == "root"
			var veil: bool = spec.type == "veil"
			if veil:
				at = player
			floods.append({"p": at, "ttl": 2.0 if root else 3.0, "r": AREAS[spec.type], "slow": 0.13 if root else (1.0 if veil else 0.46), "roots":root, "veil": veil, "stasis": spec.type == "stasis", "color": spec.color})
			burst(at, spec.color, 24, 50)
		"dash":
			if program.has("stride_rank") and fly_left>0:return reject_cast(index,item,"地面步法需要先落地")
			wind_stride.begin(program.get("stride_rank",0),player,dir)
			sprint_left = program.get("span",1.15) if wind_stride.rank!=0 else 1.15
			route_to(target)
			burst(player, spec.color, 14, 60)
		"chain":
			var path := cast_chain(origin,at,strike,spec.color,true,program.get("wire",""))
			if path.is_empty():
				return reject_cast(index,item,"雷链范围内没有目标") if copy.is_empty() else false
			pose_dir = aim_direction(path[1])
		"vigil":
			var lamp:=Catalog.Program.Vigil.plan(self,target)
			if lamp.error!="":return reject_cast(index,item,lamp.error)
			if coop.active:
				if not coop.vigil_supported:return reject_cast(index,item,"当前房间尚不支持命光")
				coop.field_request(index,item,mana_cost,{"t":"vigil","who":lamp.who})
			else:Catalog.Program.Vigil.mark(self,program.vigil,"","",player,0)
			at=lamp.foot
		"heal":
			restore_health(20.0,"heal")
			burst(player, spec.color, 26, 48)
		"drain":
			resolve_drain(drain_targets(at,AREAS.drain),Details.BASE_HIT[item.id]*strike,CONTRACT_RATIO)
			burst(at, spec.color, 26, 55)
		"nightwalk":
			var scene:=Catalog.Program.Night.context(self,player,cast_point(target,spec.range))
			var route:=Catalog.Program.Night.plan(self,target,program.night,scene)
			if route.error!="":return reject_cast(index,item,route.error)
			var first:=Catalog.Program.Night.trace(self,player,route.duplicate(),3,scene)
			if first.p.distance_to(player)<0.01:return reject_cast(index,item,first.stop)
			route.slot=index
			route.uid=item.uid
			night=route
			at=route.goal
			waypoints.clear()
			move_goal=at
			steering=false
			sprint_left=0
			wind_stride.rank=0
			moving_wake=false
		"blink":
			if coop.active and program.get("fold","")=="home_fold" and not coop.fold_supported:return reject_cast(index,item,"当前房间版本尚不支持归门")
			var landing := blink_landing(index,item,target)
			at = landing.point
			if landing.blocker!="":
				return reject_cast(index,item,"折跃 · "+landing.blocker)
			burst(player, spec.color, 20, 55)
			var fold:String=program.get("fold","")
			var marking:=fold in ["book_fold","mirror_fold","home_fold"]
			if not marking:
				feather.serial+=1
				if not wing.is_empty():land_wing()
				player = at
				waypoints.clear()
				order_flash = 0
			if program.signature=="anchor" or program.get("window",0)!=0:
				var span:float=program.get("window",ANCHOR_TIME)
				anchors[index]={"p":at if marking else (player if fold=="stride_fold" else origin),"uid":item.uid,"ttl":span,"span":span,"fold":fold,"leg":origin.distance_to(at),"face":facing}
				if fold=="home_fold" and coop.active:
					anchors[index].paid=mana_cost
					coop.fold_move("mark",index,item,at)
			if marking:burst(at,spec.color,8,30)
			burst(player, spec.color, 24, 55)
		"flight":
			var mode:String=program.get("wing","")
			if not wing.is_empty() or (mode!="" and fly_left>0):return reject_cast(index,item,"先落地，再次起飞")
			var goal:=wing_goal(target,mode,dir,program)
			if mode=="vault" and not can_vault(goal):return reject_cast(index,item,"落点须能站立，途中须跨过障碍")
			if mode=="upkeep" and energy<=mana_cost:return reject_cast(index,item,"付清起飞法力后，还需留有续航法力")
			if wind_stride.rank!=0:
				wind_stride.rank=0
				sprint_left=0
			if not collision(player, 7.0):
				safe_landing = player
			fly_left = FLIGHT_TIME
			mountain.uproot()
			if mode!="":
				wing={"mode":mode,"slot":index,"uid":item.uid,"speed":program.speed,"origin":player,"age":0.0,"distance":0.0,"dir":dir,"renewed":false}
				if mode=="arrow_wing":wing.line_end=goal
				fly_left=(energy-mana_cost)/Catalog.Program.AIR_DRAIN if mode=="upkeep" else float(program.span)
			route_to(goal)
			burst(player, spec.color, 22, 55)
	if effect in ["bolt","flight","dash","passage","nightwalk"]:feather.serial+=1
	if copy.is_empty():
		if program.op!="nightwalk":night.clear()
		energy -= mana_cost
		var loan_key:Variant=item.get("uid",item.id)
		if borrowed_time.has(loan_key) and coop.field_pending.has(loan_key):
			coop.field_pending[loan_key].debt=borrowed_time[loan_key]
		casts[index] = base_wait+borrowed_time.get(loan_key,0.0)
		borrowed_time.erase(loan_key)
		if trained("repeat") and spec.type in Cultivation.ATTACK_OPS and spec.type!="sword_dragon":
			repeat_casts.append({"slot":index,"item":item,"target":target,"focus":focus_ratio,"left":Cultivation.REPEAT_DELAY})
	cast_gesture(program.op,pose_dir,spec.color,origin,copy.is_empty() and target.distance_squared_to(origin)>=16)
	if coop.active and not (effect=="mine" and (spec.tag=="火" or program.has("coil"))) and effect not in ["plant_tree","passage","grove","curtain","bolt","contract","hours","chain","fire","nightwalk","vigil"] and not program.has("earth_rank") and not program.has("unforge") and not program.has("spring_rank") and not program.has("channel") and not program.has("needle") and not program.has("seat") and not program.has("tide"):coop.send({"t":"cast","p":[at.x,at.y],"color":spec.color.to_html(false)})
	var focus := player if spec.type in ["blink", "heal", "veil"] else at
	if program.trigger == "cast":
		execute_upgrades(spec, origin, focus, dir)
	if copy.is_empty() and passive_proc_wait <= 0:
		for worn in equipped_seals():
			if not worn.is_empty() and Craft.rank_of(worn) >= 2 and Catalog.describe(worn).program.trigger == "equipped_cast":
				execute_upgrades(Catalog.describe(worn), origin, focus, dir)
				passive_proc_wait = 4.0
	cue(spec.element_name)
	return true

func release_iron(points:Array,owner:String,power:float,first_blade:=0)->void:
	swords.sow(points,owner,power,true,first_blade)
	if owner==(coop.account if coop.active else ""):say("铁墙已卸 · 留剑 %d 柄"%points.size())
	var feet:=PackedVector2Array()
	for p in points:feet.append(Vector2(p[0],p[1]))
	arcs.append({"unforge":true,"points":feet,"ttl":.50})

func contract_flash(sources:PackedVector2Array,recipient:Vector2,rank:int)->void:
	var span:=0.68 if rank==9 else BLOOD_RETURN
	if not sources.is_empty():arcs.append({"blood":true,"contract":rank,"receiver":recipient,"points":sources,"ttl":span,"span":span,"color":Color("#f38d9f")})

func needle_flash(at:Vector2,rank:int) -> void:
	arcs.append({"needle":rank,"points":PackedVector2Array([at]),"ttl":0.55})

func bolt_trail(a:Vector2,b:Vector2,blade:=0)->void:
	if a.distance_squared_to(b)<1 and blade==0:return
	var points:=PackedVector2Array([a,b])
	arcs.append({"bolt":true,"points":points,"ttl":.32})
	if coop.active:coop.apex_effect("bolt_step",points,bolt.rank,-1,blade)

func cancel_voyage(reason:String) -> void:
	if voyage.is_empty():return
	if coop.active and voyage.rank>=7:coop.send({"t":"passage","op":"cancel","seq":voyage.seq})
	voyage.clear()
	say("远渡中断 · "+reason)

func arrive_voyage(point:Vector2) -> void:
	var origin:=player
	voyage.clear()
	player=point
	safe_landing=point
	waypoints.clear()
	move_goal=point
	waypoint=0
	steering=false
	walking=false
	camera=clamp_camera(point)
	mountain.uproot()
	burst(origin,BLUEPRINTS[16].color,12,42)
	burst(point,BLUEPRINTS[16].color,18,58)
	cue("空间")

func tick_voyage(dt:float,struck:=false) -> void:
	if voyage.is_empty() or voyage.phase=="landing":return
	var worn:Dictionary=sealed if voyage.slot==3 else slots[voyage.slot]
	if health<=0 or player.distance_to(voyage.origin)>0.1 or worn.get("uid","")!=voyage.uid:
		cancel_voyage("已离开起渡状态")
		return
	if Catalog.Program.Passage.changed(self,voyage):
		cancel_voyage("物资点状态已改变")
		return
	if struck and voyage.rank!=6:
		cancel_voyage("受到生命伤害")
		return
	if voyage.phase=="starting":return
	voyage.elapsed+=dt
	if voyage.rank==6:
		if not struck:
			if voyage.elapsed+0.000001>=voyage.hold:cancel_voyage("未受敌袭")
			return
	elif voyage.elapsed+0.000001<voyage.hold:return
	var block:=Catalog.Program.Passage.blocker(self,voyage.point)
	if block!="":
		if voyage.rank==5 and voyage.elapsed+0.000001<voyage.hold+Catalog.Program.Passage.rules["5"].grace:return
		cancel_voyage(block)
	elif coop.active and voyage.rank>=7:
		voyage.phase="landing"
		coop.send({"t":"passage","op":"land","seq":voyage.seq})
	else:arrive_voyage(voyage.point)

func blink_landing(index: int, item: Dictionary, target: Vector2) -> Dictionary:
	var returning := can_return(index,item)
	var spec:=Catalog.describe(item)
	var reach:float=spec.get("range",124.0)
	var fold:String=spec.program.get("fold","")
	var anchor:Dictionary=anchors[index] if returning else {}
	var point:Vector2=anchor.p if returning else cast_point(target,reach)
	var capped:=not returning and player.distance_to(target)>reach
	var error:=""
	var note:="免费归影" if returning else ""
	match fold:
		"cross_fold":
			if clear_walk(player,point):error="途中没有地形"
		"fixed_fold":
			if target.distance_to(player)<1:error="请选择迁跃方向"
			point=player+player.direction_to(target)*reach
			note="定距 108"
		"book_fold":
			note="赴约" if returning else "预定渡口"
			if returning and player.distance_to(point)>196:error="渡口超出 196"
		"flank_fold":
			var foe:=nearest_living(point,26,[])
			if foe.is_empty():error="瞄准处没有目标"
			elif player.distance_to(foe.p)<1:error="无法判定彼侧"
			else:point=foe.p+player.direction_to(foe.p)*22
			note="目标彼侧"
		"stride_fold":
			if returning:
				point=cast_point(target,anchor.leg)
				capped=player.distance_to(target)>anchor.leg
				note="借步 · 最远 %d"%roundi(anchor.leg)
			if point.distance_to(player)<1:error="步长不足"
		"mirror_fold":
			note="镜渡" if returning else "定镜心"
			if returning:
				point=2*Vector2(anchor.p)-player
				if player.distance_to(anchor.p)>100:error="离镜心超过 100"
		"home_fold":
			note="回门" if returning else "原地立门"
			capped=false
	if error=="":error=blink_blocker(point)
	return {"point":point,"returning":returning,"capped":capped,"blocker":error,"note":note}

func blink_blocker(point: Vector2, projected := {}) -> String:
	if collision(point,7):
		return "地形阻挡"
	for i in enemies.size():
		if enemies[i].hp>0 and point.distance_squared_to(projected.get(i,enemies[i].p))<144:
			return "目标占位"
	return ""

func blink_clear(point: Vector2, projected := {}) -> bool:
	return blink_blocker(point,projected)==""

func displacement_plan(op: String, center: Vector2, dir: Vector2, radius: float) -> Array[Dictionary]:
	var plan: Array[Dictionary] = []
	var projected := {}
	for i in enemies.size():
		var e := enemies[i]
		var pos: Vector2 = e.p
		if e.hp<=0 or pos.distance_squared_to(center)>radius*radius:
			continue
		var path := PackedVector2Array([pos])
		var blocked := false
		var goal := pos
		if op=="phasepush":
			var away := player.direction_to(pos)
			goal = pos+away*32
			blocked = away==Vector2.ZERO or player.distance_squared_to(goal)<196 or not blink_clear(goal,projected)
			if not blocked:
				projected[i] = goal
				path.append(goal)
		else:
			var away := center.direction_to(pos)
			for step in 6:
				var motion := (center-pos).limit_length(5) if op=="pull" else (dir if away==Vector2.ZERO else away)*6
				goal = pos+motion
				var next := move(pos,motion,7)
				blocked = blocked or not next.is_equal_approx(goal)
				if next.is_equal_approx(pos):
					break
				pos = next
				path.append(pos)
		plan.append({"unit":e,"path":path,"goal":goal,"blocked":blocked})
	return plan

func apply_shifts(op: String, center: Vector2, dir: Vector2, radius: float) -> void:
	for shift in displacement_plan(op,center,dir,radius):
		shift.unit.p = shift.path[-1]
		if coop.active:coop.send({"t":"shift","id":shift.unit.id,"p":[shift.unit.p.x,shift.unit.p.y]})

func seat_flash(rows:Array) -> void:
	for row in rows:
		arcs.append({"seat":true,"points":PackedVector2Array([row.from,row.to]),"ttl":.48})

func execute_upgrades(spec: Dictionary, origin: Vector2, point: Vector2, dir: Vector2) -> void:
	if spec.program.signature != "":
		apply_signature(spec, origin, point, dir)
	if spec.program.shape != "":
		apply_form(spec.program, origin, point, spec.color)
	if not spec.program.weave.is_empty():
		apply_form(spec.program.weave, origin, point, spec.color)

func apply_signature(spec: Dictionary, origin: Vector2, point: Vector2, dir: Vector2) -> void:
	match spec.program.signature:
		"sparks", "blades":
			var fire: bool = spec.program.signature == "sparks"
			for angle in ([0.0, PI / 2, PI, -PI / 2] if fire else [-0.34, 0.34]):
				shots.append({"p": origin if fire else point, "dir": dir.rotated(angle), "age": 0.35, "damage": 8.0 * attack_power(), "color": spec.color, "blade":not fire, "pierce": 0 if fire else 1, "hit": {}})
		"backwash":
			spawn_wave(point,-dir,19,10.0*attack_power())
		"arc": cast_chain(origin,point,0.40*attack_power(),spec.color)
		"siphon":
			for e in enemies:
				if e.hp > 0 and e.p.distance_to(player) < 44:
					fund_blood(damage_enemy(e, 6.0))
		"wake":
			if spec.program.delivery in ["ground_path", "air_path"]:
				moving_wake = true
				wake_position = origin
				return
			for i in 3:
				floods.append({"p": origin.lerp(point, i * 0.5), "ttl": 2.0, "r": 26.0, "slow": 0.45, "color": spec.color,"wake_dir":dir})
		"ward": place_stone(origin, spec.color)
		"spring", "roots", "smoke", "tempo":
			var sig: String = spec.program.signature
			floods.append({"p": origin, "ttl": 3.0, "r": 38.0, "slow": 0.22 if sig == "roots" else 1.0, "roots":sig=="roots", "heal": sig == "spring", "veil": sig == "smoke", "stasis": sig == "tempo", "color": spec.color})

func schedule_payload(op: String, point: Vector2, color: Color, delay: float, count: int, follow := false) -> void:
	echoes.append({"op": op, "p": point, "color": color, "delay": delay, "count": count, "follow": follow})

func emit_payload(op: String, point: Vector2, color: Color, radius := Catalog.Program.PULSE_RADIUS) -> void:
	burst(point, color, 14, 65.0)
	match op:
		"delay", "borrow", "rewind":
			var struck := false
			for e in enemies:
				if e.hp <= 0 or e.p.distance_to(point) > radius:
					continue
				struck = true
				if op == "rewind":
					echoes.append({"delay":1.2,"rewind_unit":e,"p":e.p,"color":color})
				else:
					e.attack = maxf(e.attack, 1.4 if op == "delay" else 0.9)
			if struck and op == "borrow":
				for i in casts.size():
					casts[i] = maxf(0, casts[i]-0.3)
		"guard": place_stone(point, color)
		"mend_wall":
			for wall in walls:
				if wall.hp > 0 and wall.box.get_center().distance_to(point) <= radius:
					wall.hp = minf(wall.max_hp, wall.hp + 8)
		"resource", "recover_cd":
			if player.distance_to(point) <= radius:
				if op == "resource":
					restore_energy(5.0)
				else:
					for i in casts.size():
						casts[i] = maxf(0.0, casts[i] - 0.30)
		"haste", "heal", "veil", "freeze", "root", "slow":
			floods.append({"p": point, "ttl": 1.25, "r": radius, "color": color, "haste": op == "haste", "roots":op=="root", "heal": op == "heal", "veil": op == "veil", "freeze": op == "freeze", "slow": 0.14 if op == "root" else (0.50 if op == "slow" else 1.0)})
		"chain": cast_chain(point,point,0.42*attack_power(),color)
		"pierce":
			var shot := pulse_blade(player,point)
			shot.merge({"damage":8.0*attack_power(),"color":color})
			shots.append(shot)
		"displace": apply_shifts("phasepush",point,Vector2.ZERO,radius)
		"drain":
			resolve_drain(drain_targets(point,radius,true),8.0*attack_power(),0.45)
		"burn":
			for e in enemies:
				if e.hp <= 0 or e.p.distance_to(point) > radius:
					continue
				var damage := 8.0 * attack_power()
				damage_enemy(e, damage)

func pulse_blade(caster: Vector2, point: Vector2) -> Dictionary:
	var ray := caster.direction_to(point)
	if ray==Vector2.ZERO:
		ray = Vector2(facing,0)
	return {"p":point-ray*12,"dir":ray,"age":0.36,"blade":true,"pierce":2,"hit":{}}

func array_sites(shape: String, origin: Vector2, point: Vector2) -> PackedVector2Array:
	var count: int = {"trail":4,"relay":2,"network":5}.get(shape,0)
	var sites := PackedVector2Array()
	for i in count:
		var site := origin.lerp(point,float(i)/(count-1))
		if shape!="trail" and i>0 and origin.distance_squared_to(point)<256:
			site += Vector2.from_angle(i*TAU/count)*48
		sites.append(site)
	return sites

func apply_form(program: Dictionary, origin: Vector2, point: Vector2, color: Color) -> void:
	var op: String = program.payload
	match program.shape:
		"bastion": place_stone(point, color)
		"interrupt":
			floods.append({"p": point, "ttl": 2.0, "r": 48.0, "color": color, "slow": 1.0, "hold_attack": true})
		"wildfire", "tether":
			var victim := nearest_living(point, 50, [])
			if not victim.is_empty():
				if program.shape == "tether":
					blood_link = {"unit": victim, "time": 3.0, "delay": 0.0}
				else:
					fire_chains.append({"unit": victim, "visited": [victim.id], "delay": 0.0, "hits": 0})
		"echo":
			emit_payload(op, point, color)
			schedule_payload(op, point, color, 0.65, 1)
		"trail":
			for site in array_sites("trail",origin,point):
				emit_payload(op,site,color,30.0)
		"vortex":
			for e in enemies:
				if e.hp > 0 and e.p.distance_to(point) < 90:
					for step in 8:
						e.p = move(e.p, (point - Vector2(e.p)).limit_length(5.75), 7.0)
			emit_payload(op, point, color, 50.0)
		"sanctuary":
			emit_payload(op, player, color, 64.0)
			schedule_payload(op, player, color, Catalog.Program.PULSE_PERIOD, 3)
		"relay", "network":
			var sites := array_sites(program.shape,origin,point)
			for i in sites.size():
				schedule_payload(op,sites[i],color,0.12*i,sites.size())
		"seek", "cascade":
			var cascade: bool = program.shape == "cascade"
			var targets := form_targets(point, cascade)
			for i in targets.size():
				var at: Vector2 = targets[i].p
				arcs.append({"points": PackedVector2Array([point, at]), "ttl": 0.24, "color": color})
				if cascade:
					schedule_payload(op, at, color, 0.12 * (1 + i), 2)
				else:
					emit_payload(op, at, color)
		"domain", "orbit":
			var follow: bool = program.shape == "orbit"
			schedule_payload(op, player if follow else point, color, 0.0, Catalog.Program.ORBIT_COUNT if follow else Catalog.Program.DOMAIN_COUNT, follow)

func form_targets(point: Vector2, cascade: bool) -> Array:
	var targets := enemies.filter(func(e): return e.hp > 0 and e.p.distance_to(point) < (180 if cascade else 100))
	targets.sort_custom(func(a, b): return a.p.distance_squared_to(point) < b.p.distance_squared_to(point))
	return targets.slice(0, 9 if cascade else 3)

func nearest_living(p: Vector2, radius: float, exclude: Array) -> Dictionary:
	var found := {}
	for e in enemies:
		var d := p.distance_to(e.p)
		if e.hp > 0 and d <= radius and not exclude.has(e.id):
			found = e
			radius = d
	return found

func drain_targets(center: Vector2, radius: float, inclusive := false) -> Array[Dictionary]:
	var victims: Array[Dictionary] = []
	for e in enemies:
		var d: float = e.p.distance_squared_to(center)
		if e.hp>0 and (d<radius*radius or (inclusive and d==radius*radius)):
			victims.append(e)
	return victims

func preview_contract(center: Vector2, damage: float) -> Dictionary:
	var hits := []
	var fallen := {}
	var loss := 0.0
	for e in drain_targets(center,AREAS.drain):
		var source := weave_source(e,false)
		var power := outgoing_damage(e,damage)
		var blocked := 0.0 if source.is_empty() or fallen.has(source.id) else weave_absorbed(source,power)
		var lost := minf(e.hp,power-blocked)
		hits.append({"unit":e,"lost":lost})
		loss += lost
		if lost>=e.hp:
			fallen[e.id] = true
	return {"hits":hits,"recover":minf(maxf(0,max_health()-health),loss*CONTRACT_RATIO)}

func resolve_drain(victims: Array[Dictionary], damage: float, ratio: float) -> void:
	var sum := 0.0
	var sources := PackedVector2Array()
	for e in victims:
		var lost := damage_enemy(e,damage)
		if lost>0:
			sum += lost
			sources.append(e.p)
	var before := health
	restore_health(sum*ratio,"blood")
	if health>before:
		arcs.append({"blood":true,"points":sources,"ttl":BLOOD_RETURN,"color":Color("#f38d9f")})

func blood_offer(program:Dictionary,target:Vector2) -> Dictionary:
	var mode:String=program.get("trade","")
	var pay:float=Catalog.Program.SACRIFICE_HP
	var gain:=14.0
	var cap:=24.0
	var grace:=2.0
	var heal:=0.0
	var error:=""
	match mode:
		"patch_hide":
			pay=ceilf(clampf(cap-blood_shield,0,12)/2)
			gain=2*pay
		"red_stitch":
			cap=32
			pay=minf(12,recent_hits[0].lost) if heal_wait>2 and not recent_hits.is_empty() else 0.0
			gain=2*pay
			if pay<=0:error="需在上一击实际失血后 3 秒内回针"
		"hold_thread":
			pay=3 if blood_shield>0 else 5
			gain=0 if blood_shield>0 else 8
			grace=7
		"red_line":
			cap=40
			pay=clampf(health-max_health()/2.0,0,20)
			gain=2*pay
			if pay<=0:error="生命未高于半血线"
		"last_life":
			cap=60
			pay=maxf(0,health-1)
			gain=2.5*pay
			if health<=1 or health>25:error="悬命需要当前生命高于 1 且不超过 25"
		"unsew":
			pay=8 if blood_shield<=0 else 0
			gain=12 if blood_shield<=0 else -blood_shield
			if gain<0:
				heal=minf(max_health()-health,floorf(blood_shield/4.0))
				if heal<=0:error="敛衣需要损失生命，且至少持有 4 血盾"
		"double_hide":
			cap=60
			grace=3.5
			gain=minf(blood_shield,maxf(0,cap-blood_shield)) if blood_shield>0 else 12.0
			pay=ceilf(gain/2) if blood_shield>0 else 8.0
		"blood_stake":
			cap=60
			pay=4+roundf(26*clampf(player.distance_to(target)/CAST_REACH,0,1))
			gain=2*pay
			if blood_shield+gain>cap:error="血盾剩余容量不足 8 点" if cap-blood_shield<8 else "血盾放不下，向近处瞄准可少押"
	if gain>0:gain=minf(gain,maxf(0,cap-blood_shield))
	if error=="" and gain==0 and not mode in ["","hold_thread"]:error="血盾已满"
	if error=="" and health<=pay:error="生命不足：本次需支付 %s"%String.num(pay,1).trim_suffix(".0")
	return {"pay":pay,"shield":gain,"heal":heal,"grace":grace,"error":error}

func blood_gain(actual_loss: float) -> float:
	var rule: Dictionary = Catalog.Program.BLOOD_SHIELD
	return clampf(actual_loss*rule["yield"],0.0,maxf(0,rule.capacity-blood_shield))

func fund_blood(actual_loss: float) -> float:
	if actual_loss<=0 or blood_shield>Catalog.Program.BLOOD_SHIELD.capacity:
		return 0
	var gain := blood_gain(actual_loss)
	blood_shield += gain
	blood_grace = maxf(blood_grace,Catalog.Program.BLOOD_SHIELD.grace)
	return gain

func new_bud(p:Vector2,rank:int) -> Dictionary:
	var r:=Crop.rule(rank)
	return {"p":p,"crop":rank,"r":r.get("reach",18),"ttl":float(r.life),"slow":1.0,"picked":0,"color":BLUEPRINTS[30].color}

func ripe_buds(lamp: Dictionary) -> int:
	return Crop.ripe(lamp)

func fruit_offer(lamp:Dictionary) -> Dictionary:
	if lamp.ttl<=0 or health<=0 or health>=max_health() or Crop.empty(lamp):return {}
	var rule:=Crop.rule(lamp.get("crop",1))
	var gap:=player.distance_to(lamp.p)
	var linked:bool=gap>=rule.get("inner",0) and gap<=rule.reach and unobstructed(lamp.p,player,rule.reach)
	if not linked and rule.has("tree_hop") and gap<=rule.tree_hop+rule.shade:
		linked=props.any(func(tree):return tree.kind==0 and tree.get("hp",0)>0 and tree.p.distance_squared_to(lamp.p)<=rule.tree_hop**2 and tree.p.distance_squared_to(player)<=rule.shade**2)
	if not linked or (rule.has("threshold") and health>max_health()*rule.threshold):return {}
	if rule.has("threat") and nearest_living(lamp.p,rule.threat,[]).is_empty():return {}
	var available:=ripe_buds(lamp)-int(lamp.picked)
	if available<=0:return {}
	var amount:=Crop.yield_now(lamp)
	if amount<=0:return {}
	var n:=mini(available,ceili((max_health()-health)/amount))
	return {"count":n,"heal":minf(max_health()-health,n*amount)}

func harvest_buds(lamp: Dictionary) -> void:
	var offer:=fruit_offer(lamp)
	if offer.is_empty():return
	if lamp.has("shared_bud"):
		if not coop.active or coop.bud_wait.has(lamp.shared_bud) or clock<lamp.get("retry",0.0):return
		coop.bud_wait[lamp.shared_bud]=lamp.get("crop",1)
		coop.send({"t":"bud_pick","id":lamp.shared_bud,"hp":health,"max_hp":max_health()})
		return
	var rule:=Crop.rule(lamp.get("crop",1))
	if rule.has("regrow"):lamp.cut=Crop.age(lamp)
	if rule.get("reserve",false):
		lamp.used=lamp.get("used",0.0)+offer.heal
		if Crop.yield_now(lamp)<=0.00001:lamp.picked=1
	else:lamp.picked+=offer.count
	restore_health(offer.heal,"bud")
	cue("bud_pick")

func stone_site_clear(p: Vector2) -> bool:
	var rule: Dictionary = Catalog.Program.STONE_SHIELD
	for f in floods:
		if f.get("stone_hp",0)>0 and f.p.distance_to(p) < rule.radius:
			return false
	return true

func place_stone(p: Vector2, color: Color) -> bool:
	if not stone_site_clear(p):
		return false
	var rule: Dictionary = Catalog.Program.STONE_SHIELD
	floods.append({"p": p, "ttl": rule.ttl, "r": rule.radius, "color": color, "slow": 1.0, "stone_hp": rule.capacity})
	return true

func covering_stone() -> Dictionary:
	var best := {}
	for f in floods:
		if f.get("stone_hp", 0) > best.get("stone_hp", 0) and player.distance_to(f.p) <= f.r:
			best = f
	return best

func tick_links(dt: float) -> void:
	var rule: Dictionary = Catalog.Program.BLOOD_SHIELD
	var decay_time := maxf(0,dt-blood_grace)
	blood_grace = maxf(0.0, blood_grace - dt)
	blood_shield = maxf(0,blood_shield-rule.decay*decay_time)
	if not blood_link.is_empty():
		var e: Dictionary = blood_link.unit
		blood_link.time -= dt
		blood_link.delay -= dt
		if e.hp <= 0 or blood_link.time <= 0 or player.distance_to(e.p) > 130:
			blood_link.clear()
		elif blood_link.delay <= 0:
			fund_blood(damage_enemy(e, 4.0))
			arcs.append({"points": PackedVector2Array([player, e.p]), "ttl": 0.24, "color": Color("#f98590")})
			blood_link.delay = 0.5
	for i in range(fire_chains.size() - 1, -1, -1):
		var fire := fire_chains[i]
		fire.delay -= dt
		if fire.delay > 0:
			continue
		var unit: Dictionary = fire.unit
		if unit.hp > 0:
			damage_enemy(unit, 6.0)
			burst(unit.p, Color("#ff9864"), 10, 36)
		fire.hits += 1
		var next := nearest_living(unit.p, 48, fire.visited)
		if not next.is_empty() and fire.visited.size() < 4:
			fire.unit = next
			fire.visited.append(next.id)
		if fire.hits >= 5:
			fire_chains.remove_at(i)
		else:
			fire.delay = 0.50

func chain_targets(target: Vector2, pick := Details.CHAIN_PICK, hop := Details.CHAIN_HOP, wire: String = "", origin: Vector2 = player) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	var hit := {}
	var center := target
	var rule:Dictionary=Catalog.Program.WIRES.get(wire,{})
	for link in rule.get("hits",Details.CHAIN_BASE).size():
		if wire=="return_arc" and link==2:
			targets.append(targets[0])
			break
		var radius:float=pick if link==0 else rule.get("hop",hop)
		var best:=INF
		var near_dist:=INF
		var next: Dictionary = {}
		for enemy in enemies:
			var distance := center.distance_to(enemy.p)
			if enemy.hp<=0 or hit.has(enemy.id) or distance>radius:continue
			var score:=distance
			if link>0:
				match wire:
					"far":score=-distance
					"wound":score=float(enemy.hp)/maxf(enemy.max_hp,1)
					"climb":
						if enemy.max_hp<=targets.back().max_hp:continue
					"line":
						var heading:=origin.direction_to(targets[0].p)
						if heading.is_zero_approx():heading=Vector2(float(facing),0)
						if distance>0 and heading.dot(center.direction_to(enemy.p))<cos(PI/6):continue
			if score<best or (score==best and distance<near_dist):
				best=score
				near_dist=distance
				next=enemy
		if next.is_empty():
			break
		hit[next.id] = true
		center = next.p
		targets.append(next)
	return targets

func chain_plan(origin:Vector2,target:Vector2,wire:String) -> Dictionary:
	var targets:=chain_targets(target,Details.CHAIN_PICK,Details.CHAIN_HOP,wire,origin)
	var rule:Dictionary=Catalog.Program.WIRES.get(wire,{})
	var bases:Array=rule.get("hits",Details.CHAIN_BASE).duplicate()
	if not targets.is_empty():
		var last:=targets.size()-1
		if wire=="isolated":
			for i in range(last+1,bases.size()):bases[last]+=bases[i]
		elif wire=="terminal":bases[last]=bases.back()
	return {"targets":targets,"hits":bases.slice(0,targets.size())}

func cast_chain(origin: Vector2, target: Vector2, power: float, color: Color, from_hand := false, wire: String = "") -> PackedVector2Array:
	var plan:=chain_plan(origin,target,wire)
	var points:=discharge(origin,plan.targets,plan.hits,power,color,from_hand)
	if from_hand and coop.active and not points.is_empty():
		var links:=[]
		for i in plan.targets.size():links.append([points[i+1].x,points[i+1].y,plan.hits[i]])
		coop.send({"t":"cast","p":[target.x,target.y],"color":color.to_html(false),"links":links})
	return points

func discharge(origin: Vector2, targets: Array[Dictionary], bases: Array, power: float, color: Color, from_hand := false) -> PackedVector2Array:
	if targets.is_empty():
		return PackedVector2Array()
	var points := PackedVector2Array([origin])
	for link in targets.size():
		points.append(targets[link].p)
		if bases[link]>0 and targets[link].hp>0:damage_enemy(targets[link],float(bases[link])*power)
	record_arc(points,bases,color,from_hand)
	return points

func record_arc(points:PackedVector2Array,loads:Array,color:Color,from_hand:bool) -> void:
	var span:=ARC_AFTERGLOW+(points.size()-2)*ARC_HOP_DELAY
	var arc:={"points":points,"ttl":span,"span":span,"color":color,"hand":from_hand,"flight":wing_pose_time() if from_hand else 0.0}
	if not loads.is_empty():arc.loads=loads
	arcs.append(arc)

func coil_at(item:Dictionary,target:=Vector2.INF)->Dictionary:
	if item.is_empty() or item.get("rank",1)<8 or not item.has("uid") or Catalog.describe(item).program.get("coil",0)<8:return {}
	var best:Dictionary={}
	var limit:=Catalog.Program.Coil.PICK**2
	for field in floods:
		if field.get("coil_uid","")!=item.uid or field.ttl<=0:continue
		if not target.is_finite():return field
		var d:float=target.distance_squared_to(field.p)
		if d<=limit:
			limit=d
			best=field
	return best

func fire_coil(field:Dictionary,plan:Dictionary)->void:
	var rank:int=field.seal_spec.program.coil
	for foe in plan.hits:damage_enemy(foe,plan.base*field.power)
	if rank>=6 and plan.path.size()==3:
		arcs.append({"circuit":true,"coil_rank":rank,"points":plan.path,"ttl":0.6,"color":field.color})
		if coop.active:coop.apex_effect("circuit",plan.path,rank,field.coil)
	else:
		record_arc(plan.path,[],field.color,false)
		if coop.active:coop.apex_effect("coil_wire",plan.path,0,field.coil)
	if player.distance_squared_to(field.p)<180*180:cue("coil_trip")

func mine_targets(center: Vector2, element: String, rules:Dictionary={}, lit:=false) -> Array[Dictionary]:
	if element=="雷":
		return chain_targets(center,Details.MINE_TRIGGER,Details.COIL_HOP)
	var targets: Array[Dictionary] = []
	if lit or Catalog.Program.Cinder.trigger(self,{"ember":rules.get("cinder",1),"p":center,"r":rules.get("trip",Details.MINE_TRIGGER),"seal_spec":{"program":rules}},0)==0:
		for e in enemies:
			if e.hp>0 and center.distance_squared_to(e.p)<=float(rules.get("blast",Details.EMBER_MINE_RADIUS))**2:
				targets.append(e)
	return targets

func aim_direction(target: Vector2) -> Vector2:
	var offset := target - player
	return offset.normalized() if offset.length_squared() >= 16.0 else Vector2(facing, 0).rotated(-view_turn * PI / 2.0)

func cast_point(target: Vector2, reach := CAST_REACH) -> Vector2:
	return player + (target - player).limit_length(reach)

func shot_time(spec: Dictionary) -> float:
	return 0.69 if spec.type == "pierce" else (0.53 if spec.get("fan", false) else 0.72)

func spark_rays(spec:Dictionary,target:Vector2,focus_ratio:float) -> Array[Dictionary]:
	var mode:String=spec.program.get("spark","")
	var forward:=aim_direction(target)
	var spread:=FAN_ANGLE
	var lanes:Array=[-1,0,1] if spec.get("fan",false) else [0]
	match mode:
		"twin_fan":lanes=[-1,1];spread=deg_to_rad(24)
		"shear_fan":lanes=[-1,1];spread=deg_to_rad(36)
		"parallel_fan":spread=deg_to_rad(26)
		"lotus_fan","cross_fan":spread=0
		"focus_fan":lanes=[-1,-0.5,0,0.5,1];spread=deg_to_rad(32)*(1.0-clampf(focus_ratio,0,1))
	var rays:Array[Dictionary]=[]
	for lane:float in lanes:
		var dir:=forward.rotated(lane*spread)
		var length:float=spec.program.get("length",MUZZLE_REACH+SHOT_SPEED*shot_time(spec))
		var bend:=0.0
		var after:=dir
		if lane!=0:
			match mode:
				"parallel_fan":bend=36;after=forward
				"wick_fan":length=84
				"shear_fan":
					bend=32
					after=(player+dir*bend).direction_to(player+forward*clampf(player.distance_to(target),64,148))
				"lotus_fan":bend=60;after=forward.rotated(lane*deg_to_rad(40))
				"wall_fan":
					if trace_ray(player,dir,48,0,0).blocked:dir=forward
				"cross_fan":bend=clampf(player.distance_to(target),40,148);after=forward.rotated(lane*PI/2)
		rays.append({"dir":dir,"age":(length-MUZZLE_REACH)/SHOT_SPEED,"bend":bend,"after":after,"heat":focus_ratio if mode=="focus_fan" else 0.0})
	return rays

func preview_spark(origin:Vector2,ray:Dictionary,spec:Dictionary) -> Dictionary:
	if ray.bend<=0:return preview_flight(origin,ray.dir,ray.age,2 if spec.type=="pierce" else 1,MUZZLE_REACH)
	var first:=trace_ray(origin,ray.dir,ray.bend,1,0)
	if first.blocked:
		var contacts:=[]
		for hit in first.hits:contacts.append({"p":origin+ray.dir*hit.d,"dir":ray.dir,"guarded":hit.get("guarded",false)})
		return {"points":PackedVector2Array([origin,first.end]),"contacts":contacts}
	var tail:=preview_flight(first.end,ray.after,(MUZZLE_REACH+ray.age*SHOT_SPEED-ray.bend)/SHOT_SPEED,1)
	tail.points.insert(0,origin)
	return tail

func preview_projectile(origin: Vector2, dir: Vector2, spec: Dictionary) -> Dictionary:
	return preview_flight(origin,dir,shot_time(spec),2 if spec.type=="pierce" else 1,MUZZLE_REACH)

func preview_flight(origin: Vector2, dir: Vector2, age: float, victims: int, muzzle := 0.0, cover: Array = walls) -> Dictionary:
	var reach := muzzle+age*SHOT_SPEED
	var points := PackedVector2Array([origin])
	var contacts := []
	if not trained("homing"):
		var trace := trace_candidates(origin,dir,reach,victims,0,{},props,cover)
		points.append(trace.end)
		for hit in trace.hits:
			contacts.append({"p":origin+dir*hit.d,"dir":dir,"guarded":hit.get("guarded",false)})
		return {"points":points,"contacts":contacts}
	# Include cover beyond the flight path when checking sight to a possible target.
	var window := reach+Cultivation.SEEK_RADIUS
	var scenery := props.filter(func(o): return o.r>0 and origin.distance_squared_to(o.p)<=pow(window+o.r,2))
	var tiles := cover.filter(func(o): return o.box.grow(window+1).has_point(origin))
	var shot := {"p":origin,"dir":dir,"hit":{}}
	var distance := muzzle
	while true:
		if distance>0:
			var trace := trace_candidates(shot.p,shot.dir,distance,victims,0,shot.hit,scenery,tiles)
			for hit in trace.hits:
				contacts.append({"p":shot.p+shot.dir*hit.d,"dir":shot.dir,"guarded":hit.get("guarded",false)})
				shot.hit[hit.unit.id] = true
				victims -= 1
			points.append(trace.end)
			shot.p = trace.end
			if trace.blocked:
				break
		if age<=0:
			break
		var dt := minf(1.0/60.0,age)
		steer_in_scene(shot,dt,scenery,tiles)
		distance = SHOT_SPEED*dt
		age -= dt
	return {"points":points,"contacts":contacts}

func launch_shot(dir: Vector2, spec: Dictionary, damage: float, ray:Dictionary={}) -> void:
	var blade: bool = spec.type=="pierce"
	var shot := {"p":player,"dir":dir,"age":shot_time(spec),"damage":damage,"color":spec.color,"blade":blade,"pierce":int(blade),"hit":{}}
	if spec.type=="fire":shot.flame=true
	if ray.has("kindling"):shot.kindling=ray.kindling
	if not ray.is_empty():
		shot.age=ray.age
		shot.heat=ray.heat
		if ray.bend>0:
			shot.bend=ray.bend
			shot.after=ray.after
	if not travel_shot(shot,MUZZLE_REACH):
		shots.append(shot)

func travel_shot(shot: Dictionary, distance: float) -> bool:
	if shot.has("bend"):
		var first:=minf(distance,shot.bend)
		if travel_straight(shot,first):return true
		shot.bend-=first
		if shot.bend<=0:
			shot.dir=shot.after
			shot.erase("bend")
		distance-=first
		if distance<=0:return false
	return travel_straight(shot,distance)

func travel_straight(shot:Dictionary,distance:float) -> bool:
	var start: Vector2 = shot.p
	var trace := trace_ray(start,shot.dir,distance,shot.get("pierce",0)+1,0,shot.get("hit",{}))
	if shot.get("cosmetic",false):
		shot.p=trace.end
		return trace.blocked
	if shot.get("flame",false):
		for mine in floods:
			if mine.get("deployable","")!="mine" or mine.element!="火":continue
			var closest:=start if start.is_equal_approx(trace.end) else Geometry2D.get_closest_point_to_segment(mine.p,start,trace.end)
			if closest.distance_squared_to(mine.p)<=81:mine.lit=true
	for hit in trace.hits:
		if hit.get("guarded",false):
			shot.p = trace.end
			shot_marks.append({"p":shot.p,"dir":shot.dir,"blade":false,"guarded":true,"color":Color("#a7e2f2"),"age":0.0})
			if clock>=hit.unit.get("clang_ready",0.0) and player.distance_squared_to(shot.p)<180*180:
				hit.unit.clang_ready = clock+0.1
				cue("guard_clang")
			return true
		var damage:float=shot.damage
		if shot.has("kindling"):
			var n:int=shot.kindling.get(hit.unit.id,0)+1
			shot.kindling[hit.unit.id]=n
			damage*=n
			if n==5:
				burst(hit.unit.p,Color("#fff0a6"),20,85)
		damage_enemy(hit.unit,damage)
		if shot.get("basic",false):
			hit.unit.recoil=shot.dir
			hit.unit.recoil_end=clock+.14
			cue("contact")
		shot_marks.append({"p":start+shot.dir*hit.d,"dir":shot.dir,"blade":shot.get("blade",false),"color":shot.color,"age":0.0})
		if shot.get("pierce",0)>0:
			shot.hit[hit.unit.id] = true
			shot.pierce -= 1
	shot.p = trace.end
	if not trace.get("prop",{}).is_empty():damage_prop(trace.prop,shot.damage)
	if not trace.tile.is_empty():
		if coop.active:
			var p:Vector2=trace.tile.box.get_center()
			coop.send({"t":"wallhit","p":[p.x,p.y],"amount":shot.damage})
		else:trace.tile.hp -= shot.damage
		shot_marks.append({"p":shot.p,"dir":shot.dir,"blade":shot.get("blade",false),"color":shot.color,"age":0.0})
	if trace.blocked:
		burst(shot.p,shot.color,8,44)
	return trace.blocked

# Distance to the near edge of a circular hitbox on a unit-length direction.
func ray_circle(origin: Vector2, dir: Vector2, p: Vector2, radius: float) -> float:
	return FoeContact.ray_entry(origin,dir,p,radius,false)

func preview_ray(origin: Vector2, dir: Vector2, length: float, victims: int, clearance := 0.0) -> Vector2:
	return trace_ray(origin,dir,length,victims,clearance).end

func wave_offset(dir: Vector2, radius: float, lane: int) -> Vector2:
	return dir.orthogonal()*radius*((2.0*lane+1)/WAVE_LANES-1)

func wave_open(origin: Vector2, dir: Vector2, radius: float) -> int:
	var mask := 0
	for i in WAVE_LANES:
		var offset := wave_offset(dir,radius,i)
		var half := radius/WAVE_LANES
		if not collision(origin+offset,half) and (offset.is_zero_approx() or not trace_ray(origin,offset.normalized(),offset.length(),0,half).blocked):
			mask |= 1<<i
	return mask

func launch_tide(origin:Vector2,dir:Vector2,rank:int,power:float,depth:float) -> void:
	var f:Array=Catalog.Program.Tide.FORMS[rank]
	spawn_wave(origin,dir,f[0],f[1]*power,rank,depth,f[2]*power)

func spawn_wave(origin: Vector2, dir: Vector2, radius: float, damage: float, rank:=0, depth:=144.0, back_damage:=0.0) -> void:
	var mask := wave_open(origin,dir,radius) & Catalog.Program.Tide.mask_for(rank)
	if mask!=0:
		var span:=depth/WAVE_SPEED if rank==7 else WAVE_TIME
		floods.append({"p":origin,"finish":origin+dir*WAVE_SPEED*span,"ttl":span,"r":radius,"dir":dir,"damage":damage,"hit":{},"lanes":mask,"rank":rank,"shore":origin,"depth":depth,"back_damage":back_damage,"back_hits":{}})

func wave_return(wave:Dictionary,i:int,edge:Vector2,left:float) -> void:
	var goal:Vector2=Catalog.Program.Tide.return_to(wave.rank,wave.shore,edge,wave.dir)
	var dir:=edge.direction_to(goal)
	var length:=edge.distance_to(goal)
	if length<=1:return
	var offset:=wave_offset(dir,wave.r,i)
	var back:={"p":edge-offset,"finish":goal-offset,"dir":dir,"r":wave.r,"lanes":1<<i,"hit":{} if wave.rank==8 else wave.back_hits,"damage":wave.back_damage,"ttl":length/WAVE_SPEED,"returning":true}
	if wave.rank==8:back.confluence=goal
	if not advance_wave(back,maxf(0,left)):floods.append(back)

func advance_wave(wave: Dictionary, dt: float) -> bool:
	if dt<=0:
		return false
	var travel := WAVE_SPEED*minf(wave.ttl,dt)
	var half: float = wave.r/WAVE_LANES
	var rank:int=wave.get("rank",0)
	var cuts:=PackedFloat32Array()
	var open_at_start:int=wave.lanes
	if rank==6:
		for i in WAVE_LANES:
			var start:Vector2=wave.p+wave_offset(wave.dir,wave.r,i)
			if not open_at_start & (1<<i):
				cuts.append(-INF)
				continue
			var shore:=trace_ray(start,wave.dir,travel,0,half)
			cuts.append(start.distance_to(shore.end) if shore.blocked else INF)
	for i in WAVE_LANES:
		if not (int(wave.lanes) & (1<<i)):
			continue
		var start: Vector2 = wave.p+wave_offset(wave.dir,wave.r,i)
		var reach:float=minf(WAVE_SPEED*wave.ttl,travel+half) if rank in [0,1] else travel
		var trace := trace_ray(start,wave.dir,reach,0,half)
		var distance := start.distance_to(trace.end)
		var first:Dictionary={}
		var nearest:=INF
		for e in enemies:
			if e.hp<=0 or (rank!=2 and (wave.damage<=0 or wave.hit.has(e.id))):
				continue
			var relative: Vector2 = e.p-start
			var along: float = relative.dot(wave.dir)
			if absf(relative.cross(wave.dir))>half+0.0001 or along < -half or along>distance+0.0001 or (trace.blocked and along>=distance):
				continue
			if rank==2:
				if along<nearest or (along==nearest and e.id<first.id):
					nearest=along
					first=e
				continue
			if rank==4 and (Vector2(e.p)-Vector2(wave.shore)).dot(wave.dir)<wave.depth:continue
			var hit:float=wave.damage
			if rank==6:
				var open:=0
				for cut in cuts:
					if cut>along:open+=1
				hit*=float(WAVE_LANES)/maxi(1,open)
			wave.hit[e.id] = true
			e.wave_slow = WAVE_SLOW
			damage_enemy(e,hit,false,-1,true)
		if not first.is_empty():
			wave.lanes &= ~(1<<i)
			if wave.damage>0 and not wave.hit.has(first.id):
				wave.hit[first.id]=true
				first.wave_slow=WAVE_SLOW
				damage_enemy(first,wave.damage,false,-1,true)
		elif (trace.blocked and distance<=travel+.0001) or (rank==7 and dt>=wave.ttl):
			wave.lanes &= ~(1<<i)
			if Catalog.Program.Tide.turns(rank,trace):
				wave_return(wave,i,trace.end-wave.dir*(0.5 if trace.blocked else 0.0),dt-distance/WAVE_SPEED)
			if trace.blocked:burst(trace.end,Color("#8ee5ff"),4,33)
	wave.ttl -= dt
	wave.p = wave.finish-wave.dir*(maxf(wave.ttl,0)*WAVE_SPEED)
	return wave.ttl<=0 or wave.lanes==0

func ray_box(origin: Vector2, dir: Vector2, box: Rect2) -> float:
	var near := 0.0
	var far := INF
	for axis in 2:
		if is_zero_approx(dir[axis]):
			if origin[axis]<box.position[axis] or origin[axis]>box.end[axis]:
				return INF
			continue
		var a := (box.position[axis]-origin[axis])/dir[axis]
		var b := (box.end[axis]-origin[axis])/dir[axis]
		near = maxf(near,minf(a,b))
		far = minf(far,maxf(a,b))
		if far<near:
			return INF
	return near

func trace_ray(origin: Vector2, dir: Vector2, length: float, victims: int, clearance := 0.0, ignored := {}) -> Dictionary:
	return trace_candidates(origin,dir,length,victims,clearance,ignored,props,walls)

func trace_candidates(origin: Vector2, dir: Vector2, length: float, victims: int, clearance: float, ignored: Dictionary, scenery: Array, tiles: Array) -> Dictionary:
	var stop := length
	var blocked := false
	var tile := {}
	var obstacle:Dictionary={}
	var bounds := Rect2(Vector2(10, 10), MAP - Vector2(20, 20))
	if not bounds.has_point(origin):
		return {"end":origin,"blocked":true,"tile":tile,"hits":[]}
	for axis in 2:
		if not is_zero_approx(dir[axis]):
			var edge := bounds.end[axis] if dir[axis] > 0 else bounds.position[axis]
			var distance := (edge-origin[axis])/dir[axis]
			if distance<=stop:
				stop = maxf(0,distance)
				blocked = true
	for prop in scenery:
		if prop.r > 0:
			var distance := ray_circle(origin,dir,prop.p,prop.r+clearance)
			if distance<=stop:
				stop = distance
				blocked = true
				obstacle=prop
	for wall in tiles:
		if wall.get("hp",1.0)<=0:
			continue
		var distance := ray_box(origin,dir,wall.box.grow(clearance))
		if distance<=stop:
			stop = distance
			blocked = true
			tile = wall
			obstacle={}
	var hits := []
	if victims > 0:
		for enemy in enemies:
			if enemy.hp<=0 or ignored.has(enemy.get("id",-1)):
				continue
			var d := FoeContact.ray_entry(origin,dir,enemy.p,FoeContact.body(enemy)+3.0)
			if d<stop or (not blocked and d==stop):
				hits.append({"d":d,"unit":enemy})
		hits.sort_custom(func(a,b): return a.unit.get("id",-1)<b.unit.get("id",-1) if a.d==b.d else a.d<b.d)
		for i in mini(victims,hits.size()):
			if guards_projectile(hits[i].unit,dir):
				hits[i].guarded = true
				victims = i+1
				break
		if hits.size() >= victims:
			hits.resize(victims)
			stop = hits.back().d
			tile = {}
			obstacle={}
			blocked = true
	return {"end":origin+dir*stop,"blocked":blocked,"tile":tile,"prop":obstacle,"hits":hits}

func damage_prop(prop:Dictionary,amount:float,by_hand:=false) -> void:
	if not prop.has("hp") or amount<=0:return
	break_guise()
	if coop.active:
		coop.send({"t":"prop_hit","id":prop.prop_id,"amount":amount,"hand":by_hand})
	else:set_prop_hp(prop,maxf(0,prop.hp-amount))

func set_prop_hp(prop:Dictionary,hp:float) -> void:
	scenery_changed=true
	prop.hp=hp
	burst(prop.p,Color("#909e87"),6 if hp>0 else 18,45)
	if hp>0:return
	detach_prop(prop)

func detach_prop(prop:Dictionary)->void:
	props.erase(prop)
	forest.planted.erase(prop)
	update_prop_cells(prop)

func update_prop_cells(prop:Dictionary)->void:
	scenery_changed=true
	var reach:float=prop.r+9
	var first:=Vector2i(((Vector2(prop.p)-Vector2.ONE*reach)/NAV_SIZE).floor())
	var last:=Vector2i(((Vector2(prop.p)+Vector2.ONE*reach)/NAV_SIZE).floor())
	for y in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var cell:=Vector2i(x,y)
			if not nav.region.has_point(cell):continue
			if static_collision(cell_center(cell),9):static_nav[cell]=true
			else:static_nav.erase(cell)
			nav.set_point_solid(cell,static_nav.has(cell) or wall_nav.has(cell))
	nav_dirty=true

func raised_shield(e: Dictionary) -> bool:
	return e.get("kind",-1)==4 and e.has("swing") and not e.swing.struck

func guards_projectile(e: Dictionary, travel_dir: Vector2) -> bool:
	return raised_shield(e) and Vector2(e.swing.dir).dot(-travel_dir)>=cos(BASH.arc)

func wall_axis(target:Vector2) -> Vector2:
	var offset:=target-player
	return Vector2.DOWN if absf(offset.x)>absf(offset.y) else Vector2.RIGHT

func holds_earth(tile:Rect2) -> bool:
	for wall in walls:
		if wall.hp>0 and wall.box==tile:return true
	for prop in props:
		if prop.r>0 and Vector2(prop.p).clamp(tile.position,tile.end).distance_to(prop.p)<prop.r:return true
	return false

func wall_footprints(target: Vector2, split: bool, bank: String = "") -> Array[Rect2]:
	var center := (cast_point(target) / WALL_CELL).round() * WALL_CELL
	var along:=wall_axis(target)
	var extent := Vector2.ONE * WALL_CELL
	var tiles: Array[Rect2] = []
	if bank!="":
		var start:=Rect2(center-extent/2,extent)
		if bank=="join_bank":
			if holds_earth(start):return tiles
			for length in range(1,6):
				for side in [-1,1]:
					var step:Vector2=along*WALL_CELL*side
					if holds_earth(Rect2(start.position+step*length,extent)):
						for i in length:tiles.append(Rect2(start.position+step*i,extent))
						return tiles
			return tiles
		var toward:=along.orthogonal()
		if toward.dot(player-target)<0:toward=-toward
		for pos in Catalog.Program.BANKS[bank][3]:
			tiles.append(Rect2(start.position+(along*pos[0]+toward*pos[1])*WALL_CELL,extent))
		return tiles
	for step in ([-4, -3, -2, 2, 3, 4] if split else [-2, -1, 0, 1, 2]):
		tiles.append(Rect2(center + along * WALL_CELL * step - extent / 2.0, extent))
	return tiles

func blocked_rect(box: Rect2) -> bool:
	if not Rect2(Vector2(14, 14), MAP - Vector2(28, 28)).encloses(box) or box.grow(12).has_point(player):
		return true
	for enemy in enemies:
		if enemy.hp>0 and box.grow(8).has_point(enemy.p):
			return true
	if coop.active:
		for ally in coop.teammates.values():
			if box.grow(12).has_point(ally):return true
	for prop in props:
		if prop.r > 0 and box.grow(prop.r).has_point(prop.p):
			return true
	for gate in GATES:
		if box.grow(23).has_point(gate):
			return true
	return false

func wall_plan(target: Vector2, split: bool, bank: String = "") -> Dictionary:
	var tiles := wall_footprints(target,split,bank)
	var blocked: Array[Rect2] = []
	var replaced: Array[Rect2] = []
	for tile in tiles:
		if blocked_rect(tile):
			blocked.append(tile)
	for wall in walls:
		if tiles.has(wall.box):
			replaced.append(wall.box)
	var error:="附近五格没有可相接的地形" if tiles.is_empty() else ("这里放不下岩墙" if not blocked.is_empty() else "")
	var gap:Vector2=(cast_point(target)/WALL_CELL).round()*WALL_CELL
	var axis:=wall_axis(target)
	if bank=="join_bank" and tiles.is_empty() and holds_earth(Rect2(gap-Vector2.ONE*WALL_CELL/2,Vector2.ONE*WALL_CELL)):
		error="瞄准依托旁的空格"
	if bank=="door_bank":
		for i in 2:
			var tile:=Rect2(gap+axis*WALL_CELL*i-Vector2.ONE*WALL_CELL/2,Vector2.ONE*WALL_CELL)
			if holds_earth(tile):
				blocked.append(tile)
				error="预留门洞内已有障碍"
	return {"tiles":tiles,"blocked":blocked,"replaced":replaced,"gap":gap,"axis":axis,"error":error}

func collision(p: Vector2, radius: float) -> bool:
	for wall in walls:
		if wall.box.grow(radius).has_point(p):
			return true
	return static_collision(p,radius)

func static_collision(p:Vector2,radius:float) -> bool:
	if not Rect2(Vector2(10, 10), MAP - Vector2(20, 20)).has_point(p):return true
	for prop in props:
		if prop.r > 0 and p.distance_squared_to(prop.p) < pow(prop.r + radius, 2):
			return true
	return false

func wall_at(p: Vector2) -> Dictionary:
	for wall in walls:
		if wall.box.has_point(p):
			return wall
	return {}

func move(p: Vector2, step: Vector2, radius: float) -> Vector2:
	if not collision(p + Vector2(step.x, 0), radius):
		p.x += step.x
	if not collision(p + Vector2(0, step.y), radius):
		p.y += step.y
	return p

func build_navigation() -> void:
	nav.region = Rect2i(Vector2i.ZERO, Vector2i((MAP / NAV_SIZE).ceil()))
	nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	nav.update()
	for y in nav.region.size.y:
		for x in nav.region.size.x:
			var cell := Vector2i(x, y)
			if collision(cell_center(cell), 9.0):
				static_nav[cell] = true
				nav.set_point_solid(cell)

func cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * NAV_SIZE

func refresh_navigation() -> void:
	for cell in wall_nav:
		nav.set_point_solid(cell, static_nav.has(cell))
	wall_nav.clear()
	for wall in walls:
		var area: Rect2 = wall.box.grow(9.0)
		var first := Vector2i((area.position / NAV_SIZE).floor())
		var last := Vector2i((area.end / NAV_SIZE).floor())
		for y in range(first.y, last.y + 1):
			for x in range(first.x, last.x + 1):
				var cell := Vector2i(x, y)
				if nav.region.has_point(cell) and area.has_point(cell_center(cell)):
					wall_nav[cell] = true
					nav.set_point_solid(cell)
	nav_dirty = false
	nav_revision += 1

func nearest_clear(p: Vector2) -> Vector2i:
	var current := Vector2i((p / NAV_SIZE).floor())
	if nav.region.has_point(current) and not nav.is_point_solid(current):
		return current
	var best := Vector2i(-1, -1)
	var range_sq := INF
	for y in range(current.y - 3, current.y + 4):
		for x in range(current.x - 3, current.x + 4):
			var cell := Vector2i(x, y)
			if nav.region.has_point(cell) and not nav.is_point_solid(cell):
				var distance := cell_center(cell).distance_squared_to(p)
				if distance < range_sq:
					range_sq = distance
					best = cell
	return best

func route_to(target: Vector2, feedback := false) -> void:
	if wing.has("line_end"):target=wing.line_end
	elif wing.get("mode","")=="tether_wing":target=wing.origin+(target-wing.origin).limit_length(Catalog.Program.SKY_LEASH)
	move_goal = target.clamp(Vector2(10, 10), MAP - Vector2(11, 11))
	waypoints = route_points(move_goal, fly_left > 0.0)
	route_revision = nav_revision
	waypoint = 0
	if feedback:
		order_flash = ORDER_PULSE

func clear_walk(a: Vector2,b: Vector2) -> bool:
	return not collision(b,7.0) and preview_ray(a,a.direction_to(b),a.distance_to(b),0,7.0).distance_squared_to(b)<0.0001

func route_points(goal: Vector2, flying: bool) -> PackedVector2Array:
	return route_points_from(player,goal,flying)

func route_points_from(foot:Vector2,goal:Vector2,flying:bool)->PackedVector2Array:
	var path := PackedVector2Array()
	if flying:
		return PackedVector2Array([goal])
	if nav_dirty:
		refresh_navigation()
	if clear_walk(foot,goal):
		return PackedVector2Array([goal])
	var start := nearest_clear(foot)
	var end := nearest_clear(goal)
	if start.x < 0 or end.x < 0:
		return path
	for cell in nav.get_id_path(start, end, true):
		path.append(cell_center(cell))
	if not path.is_empty() and end == Vector2i((goal / NAV_SIZE).floor()) and path[-1] == cell_center(end) and not collision(goal, 7.0):
		path.append(goal)
	# Skip grid corners only if the character's entire footprint fits the shortcut.
	var turns := PackedVector2Array()
	var anchor := foot
	var previous := foot
	for point in path:
		if not clear_walk(anchor,point):
			if previous==anchor:
				break
			turns.append(previous)
			anchor = previous
			if not clear_walk(anchor,point):
				break
		previous = point
	if previous!=anchor:
		turns.append(previous)
	return turns

func clear_stick() -> void:
	if stick_finger>=0:
		waypoints.clear()
	stick_finger = -1
	stick_origin=Vector2.ZERO
	stick_axis = Vector2.ZERO

func follow_route(dt: float) -> float:
	walking = false
	hunt.quarry={}
	var hunting:=hunt.rank>=2 and fly_left<=0
	var drafting:=feather.rank>=2 and fly_left<=0 and sprint_left<=0
	var riding:=drafting and feather.reserve>.0001 and clock-dt<feather.until
	var stick_scale:=1.0
	gait_clock += dt
	while not wind_prints.is_empty() and wind_prints[0].born<=gait_clock-WIND_PRINT_TIME:
		wind_prints.pop_front()
	var wind_run := sprint_left>0 and fly_left<=0
	if not wind_run and not riding:
		wind_step_left = WIND_STEP
	if wing.has("line_end"):
		waypoints=PackedVector2Array([wing.line_end])
		waypoint=0
	elif stick_finger>=0 and not inventory_open and extraction<=0:
		waypoints.clear()
		waypoint = 0
		if stick_axis.length()>0.14:
			var dir := (unproject(stick_axis)-unproject(Vector2.ZERO)).normalized()
			if hunting or riding or wind_stride.rank!=0:stick_scale=minf(1,stick_axis.length())
			waypoints.append((player+dir*movement_speed()*dt*stick_axis.length()*(4.0 if wind_stride.rank!=0 else (3.0 if hunting or riding else 1.0))).clamp(Vector2(7,7),MAP-Vector2(7,7)))
	if inventory_open or extraction > 0.0 or waypoint >= waypoints.size():
		return dt
	if stick_finger<0 and (nav_dirty or route_revision!=nav_revision) and fly_left <= 0.0:
		route_to(move_goal)
	if waypoint >= waypoints.size():
		return dt
	var normal := movement_speed(false,1.0)*stick_scale
	var grounded:=ground_speed(attributes,passive_totals)*stick_scale*(.55 if in_briars() else 1.0) if hunting or riding else normal
	var draft_speed:=grounded*2.0 if riding else normal
	var hunt_speed:=grounded*float(hunt.FORMS[hunt.rank][1]) if hunting else normal
	var left:=dt
	while left*normal>0.0001 and waypoint<waypoints.size():
		var direction := waypoints[waypoint]-player
		if direction.length_squared()<0.000001:
			waypoint += 1
			continue
		var pace:Dictionary={}
		if wind_stride.rank!=0:
			pace=wind_stride.read(self,player,direction.normalized())
			normal=movement_speed(false,pace.factor)*stick_scale
		var span:=minf(left,1.0/60.0) if hunting else left
		var speed:=normal
		var reach:=direction.length()
		if not pace.is_empty():reach=minf(reach,pace.cap)
		var prey:Dictionary={}
		if hunting and hunt_speed>normal:
			var dir:=direction.normalized()
			prey=hunt.pick(self,dir)
			if not prey.is_empty():
				var extra:float=(hunt_speed-normal)*span
				if hunt.rank==9:extra=minf(extra,hunt.reserve(prey))
				reach=minf(reach,(Vector2(prey.p)-player).dot(dir)-hunt.CONTACT)
				if reach<.001 or collision(player+dir*minf(reach,normal*span+extra),7):
					prey={}
					reach=direction.length()
				else:speed+=extra/span
		var tailwind:=0.0
		if riding and prey.is_empty() and draft_speed>normal and feather.reserve>.0001 and feather.until>clock-left+.000001:
			tailwind=draft_speed-normal
			span=minf(span,minf(feather.reserve/tailwind,feather.until-(clock-left)))
			speed+=tailwind
		var step := direction.limit_length(minf(reach,speed*span))
		var next := player
		if fly_left>0:
			next += step
			if wing.get("mode","")=="tether_wing":next=wing.origin+(next-wing.origin).limit_length(Catalog.Program.SKY_LEASH)
		else:
			var steps := maxi(1,ceili(step.length()/5))
			for i in steps:
				var part := step/steps
				var old:=next
				next = next+part if not collision(next+part,7) else move(next,part,7)
				if drafting and prey.is_empty() and old!=next:
					var seconds:=part.length()/speed
					feather.walk(self,old,next,clock-left+(i+1)*seconds,seconds,normal/speed)
		var traveled := player.distance_to(next)
		if tailwind>0:feather.reserve=maxf(0,feather.reserve-traveled*tailwind/speed)
		if not wing.is_empty():wing.distance+=traveled
		if traveled<0.0001:
			waypoints.clear()
			break
		walk_heading = (project(next)-project(player)).normalized()
		mountain.face(player.direction_to(next))
		if absf(walk_heading.x)>0.001:
			facing = 1 if walk_heading.x>0 else -1
		walking = true
		hunt.quarry=prey
		# Preserve the actual chase boost (including a partially spent wound), not stick tilt.
		if not prey.is_empty():hunt.chase_factor=speed/grounded
		if hunt.rank==9 and not prey.is_empty():
			prey.hunt_spent=prey.get("hunt_spent",0.0)+traveled*(1-normal/speed)
		stride = fmod(stride+traveled*STRIDE_RATE,TAU)
		if wind_run or tailwind>.0001:
			var forward := player.direction_to(next)
			if wind_stride.rank!=0:
				wind_stride.walk(self,player,next,direction.normalized(),pace)
			while wind_step_left<=traveled:
				var stamp := gait_clock-left+step.length()*wind_step_left/traveled/speed
				if stamp>gait_clock-WIND_PRINT_TIME:
					wind_prints.append({"p":player+forward*wind_step_left,"dir":forward,"foot":wind_foot,"born":stamp})
				wind_foot = -wind_foot
				wind_step_left += WIND_STEP
			wind_step_left -= traveled
		player = next
		left=maxf(0,left-step.length()/speed)
		if player.distance_squared_to(waypoints[waypoint])<0.000001:
			waypoint += 1
	if moving_wake and player.distance_to(wake_position) >= 14.0:
		var heading := wake_position.direction_to(player)
		wake_position = player
		floods.append({"p": player, "ttl": 2.0, "r": 20.0, "slow": 0.45, "color": Color("#c2e1b3"),"wake_dir":heading})
	return left

func flight_landing() -> Vector2:
	if not collision(player,7):
		return player
	if not collision(safe_landing,7):
		return safe_landing
	# A new obstacle can cover the last clear footprint while the hero is airborne.
	var center := Vector2i((safe_landing/NAV_SIZE).floor())
	for ring in range(maxi(nav.region.size.x,nav.region.size.y)+1):
		var best := Vector2.INF
		var distance := INF
		for y in range(maxi(0,center.y-ring),mini(nav.region.end.y,center.y+ring+1)):
			var xs := range(center.x-ring,center.x+ring+1) if absi(y-center.y)==ring else [center.x-ring,center.x+ring]
			for x in xs:
				var cell := Vector2i(x,y)
				if not nav.region.has_point(cell):
					continue
				var candidate := cell_center(cell)
				var d := safe_landing.distance_squared_to(candidate)
				if d<distance and not collision(candidate,7):
					best = candidate
					distance = d
		if best.is_finite():
			return best
	return Vector2.INF

func wing_recast(index:int,item:Dictionary) -> bool:
	return wing.get("mode","") in ["upkeep","stoop"] and wing.slot==index and wing.uid==item.get("uid","")

func wing_goal(target:Vector2,mode:String,dir:Vector2,rules:Dictionary) -> Vector2:
	var grounded:=ground_speed(attributes,passive_totals)
	if mode=="arrow_wing":target=player+dir*grounded*float(rules.speed)*float(rules.span)
	elif mode=="tether_wing":target=player+(target-player).limit_length(Catalog.Program.SKY_LEASH)
	elif mode=="vault":target=player+(target-player).limit_length(grounded*float(rules.speed)*float(rules.span))
	return target.clamp(Vector2(10,10),MAP-Vector2(11,11))

func can_vault(goal:Vector2) -> bool:
	if collision(goal,7) or collision(player,7) or player.distance_squared_to(goal)<1:return false
	var trace:=trace_ray(player,player.direction_to(goal),player.distance_to(goal),0,7)
	return not trace.tile.is_empty() or not trace.get("prop",{}).is_empty()

func land_wing() -> void:
	var landing:=flight_landing()
	wing.clear()
	fly_left=0.0 if landing.is_finite() else 0.05
	if landing.is_finite():
		player=landing
		safe_landing=landing
	waypoints.clear()
	order_flash=0.0

func wing_pose_time() -> float:
	if wing.is_empty():return fly_left
	return FLIGHT_TIME-float(wing.age) if wing.age<0.16 else minf(fly_left,FLIGHT_TIME-0.16)

func advance_night(dt:float) -> void:
	var worn:Dictionary=sealed if night.slot==3 else slots[night.slot]
	if worn.get("uid","")!=night.uid or inventory_open or extraction>0 or fly_left>0:
		night.clear()
		walking=false
		return
	var r:int=night.rank
	if r==9 and stick_finger>=0 and stick_axis.length()>0.14:
		var dir:=(unproject(stick_axis)-unproject(Vector2.ZERO)).normalized()
		order_ground_move(player+dir*Catalog.Program.Night.RULES[r][2])
	var speed:=movement_speed()
	var span:=minf(dt,night.field.ttl) if r==8 else dt
	var budget:=speed*span
	var c:=Catalog.Program.Night.context(self,player,night.goal)
	walking=false
	while budget>0.00001:
		var read:=Catalog.Program.Night.trace(self,player,night,budget,c)
		var to:Vector2=read.p
		var length:=to.distance_to(player)
		if length>0.00001:
			if r==8:night.field.p+=to-player
			mountain.face(player.direction_to(to))
			walk_heading=(project(to)-project(player)).normalized()
			if absf(walk_heading.x)>0.001:facing=1 if walk_heading.x>0 else -1
			stride=fmod(stride+length*STRIDE_RATE,TAU)
			walking=true
			player=to
		budget-=length
		if read.stop=="被敌人看见" and r==7 and not night.back and player.distance_to(night.origin)>0.01:
			night.goal=night.origin
			night.back=true
			c=Catalog.Program.Night.context(self,player,night.goal)
			continue
		if read.stop!="" or player.distance_to(night.goal)<0.01 or (r==8 and night.field.ttl<=dt):
			if read.stop!="":say(read.stop,0.7)
			night.clear()
			steering=false
		break
	mountain.settle(maxf(0,dt-(speed*span-budget)/speed),false)

func advance_movement(dt: float) -> float:
	if wind_stride.rank!=0 and not wind_stride.foot.is_equal_approx(player):
		wind_stride.rank=0
		sprint_left=0
	if not bolt.is_empty():
		hunt.quarry={}
		Catalog.Program.Bolt.advance(self,dt)
		return 0.0
	if not voyage.is_empty():
		if voyage.phase=="landing":return 0.0
		if stick_finger>=0 and stick_axis.length()>0.14:cancel_voyage("主动移动")
	if not night.is_empty():
		hunt.quarry={}
		advance_night(dt)
		return 0.0
	var left := dt
	var no_regen:=0.0
	while left>0:
		var step := left
		var mode:String=wing.get("mode","")
		if mode=="upkeep":
			fly_left=energy/Catalog.Program.AIR_DRAIN
			if fly_left<=0.000001:
				land_wing()
				continue
		if mode!="":step=minf(step,1.0/60)
		if sprint_left>0:
			step = minf(step,sprint_left)
			if wind_stride.rank!=0:step/=maxi(1,ceili(step*60.0-.00001))
		var airborne := fly_left>0
		if airborne:
			step = minf(step,fly_left)
		var previous:=player
		var still:=follow_route(step)
		mountain.settle(still,airborne)
		sprint_left = maxf(0,sprint_left-step)
		if wind_stride.rank!=0:
			if sprint_left<=0 or (wind_stride.rank==2 and wind_stride.stock<=.0001):
				wind_stride.rank=0;sprint_left=0
			elif not walking:wind_stride.stop()
		var elapsed:=step
		if mode!="":
			wing.age+=step
			if mode=="hover" and previous.is_equal_approx(player):elapsed/=3
			elif mode=="upkeep":
				no_regen+=step
				energy=maxf(0,energy-step*Catalog.Program.AIR_DRAIN)
			elif mode=="alight" and waypoint>=waypoints.size() and not collision(player,7):
				fly_left=0
			elif mode=="ridge" and not wing.renewed:
				if collision(player,7):
					if not wing.has("entry"):
						wing.entry=previous
						wing.cross_dir=previous.direction_to(player)
						wing.core=false
					if collision(player,0):wing.core=true
				elif wing.has("entry"):
					if wing.core and (player-Vector2(wing.entry)).dot(wing.cross_dir)>=12:
						wing.renewed=true
						fly_left+=1.5
						burst(player,Color("#d2efb5"),12,50)
						say("翻岭 · 借来 1.5 秒")
					wing.erase("entry")
		fly_left = maxf(0,fly_left-elapsed)
		if fly_left<0.000001:fly_left=0
		if airborne:
			var landing := flight_landing()
			if landing.is_finite():
				safe_landing = landing
				if fly_left==0:
					player = landing
					wing.clear()
					if waypoint<waypoints.size():
						route_to(move_goal)
			elif fly_left==0:
				fly_left = 0.05
		left -= step
	if sprint_left<=0 and fly_left<=0:
		moving_wake = false
	return no_regen

func _process(delta: float) -> void:
	if not mix_panel.visible:
		clock += delta
		if not guise.is_empty() and guise.until<=clock:guise.clear()
	if state == "play":
		simulate(minf(delta, 0.05))
	music.update_music(delta, state, player, enemies, mix_panel.enabled, active_map, remaining, extraction)
	var at_base := state == "logistics"
	art.visible = not at_base
	hud.visible = not at_base
	logistics.visible = at_base
	if at_base:
		logistics.queue_redraw()
	else:
		art.refresh_stage()
		art.queue_redraw()
		hud.queue_redraw()
	if inventory_open:
		inventory.queue_redraw()

func simulate(dt: float) -> void:
	blood_book.expire(clock)
	remaining -= dt
	if remaining <= 0.0:
		finish("timeout")
		return
	notice_time = maxf(0, notice_time - dt)
	var strike_at: float = CHEST_NOTICE-SITE_SPANS.crystal*QUARRY_STRIKE
	if chest_notice_left>strike_at and chest_notice_left-dt<=strike_at and chest_receipt.chest.kind=="crystal" and player.distance_squared_to(chest_receipt.chest.p)<160*160:
		cue("quarry_chip")
	chest_notice_left = maxf(0,chest_notice_left-dt)
	hurt = maxf(0, hurt - dt)
	shield_flash = maxf(0,shield_flash-dt)
	flinch = maxf(0,flinch-dt)
	recovery_glow = maxf(0,recovery_glow-dt)
	gesture = maxf(0,gesture-dt)
	basic.tick(self,dt)
	order_flash = maxf(0,order_flash-dt)
	var quiet_time:=maxf(0,dt-heal_wait)
	heal_wait = maxf(0.0, heal_wait - dt)
	if quiet_time>0:
		restore_health(passive_totals.get("renew",0.0)*2.2*quiet_time)
	swap_left = maxf(0, swap_left - dt)
	var recovery := dt*cooldown_rate(passive_totals)
	if passive_totals.get("clock_rank",0)>0 and casts.max()>0.0:
		casts=Catalog.Program.Meter.run(casts,Catalog.Program.Meter.context(self),recovery).left
	else:
		for i in casts.size():
			casts[i] = maxf(0, casts[i]-recovery)
	if not queued_cast.is_empty() and casts[queued_cast.slot] <= 0:
		var queued := queued_cast
		queued_cast = {}
		if (sealed if queued.slot == 3 else slots[queued.slot]) == queued.item:
			cast(queued.slot,queued.target,{},queued.get("focus",0.0))
	if steering:
		tick_steering(dt,get_global_mouse_position())
	var no_regen:=advance_movement(dt)
	forest.advance(self,dt)
	if not forest.planted.is_empty():restore_health(forest.aura(self,"heal")*dt)
	afterlight.advance(self,dt)
	camera = camera.lerp(clamp_camera(player), 1.0 - exp(-10.0 * dt))
	restore_energy(regen_rate() * maxf(0,dt-no_regen))
	if not coop.active:
		tick_enemies(dt)
	tick_effects(dt)
	swords.tick(self,dt)
	void_ball.tick(self,dt)
	tick_voyage(dt)
	if health > 0:
		tick_motes(dt)
	update_interact()
	if health <= 0:
		finish("dead")
	elif extraction > 0.0:
		if extract_gate<0 or player.distance_to(GATES[extract_gate])>=LOOT_RADIUS:
			cancel_extraction("离开阵圈")
			return
		extraction = maxf(0, extraction - dt)
		if extraction <= 0.0:
			extract_gate = -1
			finish("escaped")

func screen_direction(axis: Vector2) -> Vector2:
	return axis.rotated(-view_turn * PI / 2.0)

func regen_rate() -> float:
	var base := base_regen(attributes, passive_totals)+forest.aura(self,"mana")
	var perk := manual_perk()
	if perk=="lowmana" and energy<max_energy()*0.30:
		base += 1.2
	for pool in POOLS:
		if player.distance_to(pool) < SPRING_RADIUS:
			return base + spring_bonus()
	return base

func spring_bonus() -> float:
	return SPRING_REGEN+(2.0 if manual_perk()=="well" else 0.0)+(5.0 if trained("wellspring") else 0.0)

func base_regen(stats: Array, totals: Dictionary, book: String = equipped_manual()) -> float:
	return 2.0 + stats[3] * 0.05 + totals.get("regen", 0.0) * 0.6 + (0.4 if manual_perk(book)=="regen" else 0.0)+(0.8 if trained("breath",book) else 0.0)

func cancel_extraction(reason := "") -> void:
	if extraction<=0:
		return
	if extract_gate>=0:
		burst(GATES[extract_gate],Color("#ed9d85"),10,36)
	extract_gate = -1
	extraction = 0.0
	say("撤离中断" if reason=="" else "撤离中断 · "+reason)

func raid_loot() -> Array[Dictionary]:
	var items: Array[Dictionary] = bag.filter(func(item): return not item.is_empty())
	if not passive.is_empty():
		items.append(passive)
	for item in slots:
		if item.id >= 3:
			items.append(item)
	return items

func review_exit(quit_game := false) -> void:
	if state!="pause" or profile.data.pending.is_empty():
		return
	quit_after_settle = quit_game
	var report: Dictionary = profile.settlement_state("abandoned",raid_loot(),kills,roundi(ROUND-remaining),recipe_notes,raid_shards,recent_hits,raid_scrolls).last
	var rows := []
	for group in ["lost","worn"]:
		for item in report[group]:
			var source := "封存槽" if item.uid==sealed.get("uid","") else ("出战携带" if profile.is_carried(item.uid) else "本局所得")
			var effect := "丢失"
			if Craft.legendary(item):
				effect = "损伤 %d/%d"%[item.wear,Craft.wear_limit(item)]
				if group=="lost":
					effect += " · 破碎"
			var row := {"item":item,"source":source,"effect":effect,"lost":group=="lost"}
			if Craft.legendary(item):
				rows.push_front(row)
			else:
				rows.append(row)
	if not sealed.is_empty() and not Craft.legendary(sealed):
		rows.push_front({"item":sealed,"source":"封存槽","effect":"保留刻印","lost":false})
	var shards := 0
	for count in report.shards.values():
		shards += int(count)
	exit_review = {"rows":rows,"lost":report.lost.size(),"worn":report.worn.size(),"shards":shards,"pages":report.lost_recipes.size(),"scrolls":report.scrolls.size()}
	exit_scroll = 0
	state = "abandon"

func scroll_exit(step: int) -> void:
	exit_scroll = clampi(exit_scroll+step,0,maxi(0,exit_review.rows.size()-Hud.EXIT_COUNT))

func finish(result: String) -> void:
	void_ball.stop()
	if not voyage.is_empty():cancel_voyage("战局结束")
	if coop.active:
		if not coop.ending:
			coop.ending=true
			coop.send({"t":"exit","reason":result})
		return
	swords.planted.clear()
	swords.dragons.clear()
	swords.finger=-1
	set_inventory(false)
	var items := raid_loot()
	if profile.settle(result, items, kills, roundi(ROUND - maxf(0.0, remaining)), recipe_notes, raid_shards, recent_hits, raid_scrolls) != OK:
		settlement = result
		state = "settlement"
		return
	if result == "escaped":
		cue("loot")
	else:
		for i in items.size():
			if not Craft.legendary(items[i]):
				var at := player + Vector2.from_angle(i * 2.4) * (10.0 + i * 4)
				drops.append({"p": at, "item": items[i]})
		cue("hurt")
	state = "logistics"
	if quit_after_settle:
		quit_after_settle = false
		get_tree().quit()
		return
	logistics.open_report()

func hit_label(key: String, pos: Vector2, amount: float, color: Color, prefix := "") -> void:
	if amount <= 0:
		return
	for label in hit_labels:
		if label.key == key and label.age < 0.18:
			label.amount += amount
			label.p = pos
			return
	if hit_labels.size() == 18:
		hit_labels.pop_front()
	hit_labels.append({"key":key,"p":pos,"amount":amount,"color":color,"age":0.0,"prefix":prefix})

func unconditional_damage_rate() -> float:
	return 1.12 if trained("intensity") else 1.0

func outgoing_damage(enemy: Dictionary, damage: float) -> float:
	var perk := manual_perk()
	if perk=="siege" and enemy.get("boss",false):
		damage *= 1.09
	elif (perk=="laststand" and health<max_health()*0.4) or (perk=="execute" and enemy.hp<=enemy.get("max_hp",enemy.hp)*0.30):
		damage *= 1.12
	return damage*(1.15 if enemy.get("boss",false) and trained("hunter") else 1.0)*unconditional_damage_rate()

func damage_enemy(enemy: Dictionary, damage: float,blade_hit:=false,dragon_id:=-1,tide_hit:=false) -> float:
	if enemy.hp>=enemy.get("max_hp",INF):enemy.erase("hunt_spent")
	damage = outgoing_damage(enemy,damage)
	var weaver := weave_source(enemy)
	var blocked := weave_absorbed(weaver,damage)
	if blocked>0:
		weaver.weave.armor -= blocked
		damage -= blocked
		hit_label("weave_%s"%enemy.id,enemy.p+Vector2(-10,-8),blocked,Color("#8ce8cd"),"护甲 ")
		burst(enemy.p,Color("#8ce8cd"),5,35)
		if weaver.weave.armor<=0:
			weaver.erase("weave")
		if damage<=0:
			return 0.0
	var dealt := minf(maxf(0.0,enemy.hp),damage)
	if dealt>0:break_guise()
	hit_label(str(enemy.get("id",-1)),enemy.p,dealt,Color("#ffdf99"))
	if coop.active:
		if dragon_id>=0 and coop.shatter_supported:
			coop.dragon_hits.append([dragon_id,enemy.id,damage])
			enemy.flash=0.14
			return -1.0
		if blade_hit:coop.blade_hit(enemy.id,damage)
		else:
			var msg:={"t":"hit","id":enemy.id,"amount":damage}
			if tide_hit:msg.tide=true
			coop.send(msg)
		enemy.flash=0.14
		return dealt
	enemy.hp -= damage
	enemy.flash = 0.14
	burst(enemy.p, Color("#f3ab8b"), 10, 55.0)
	if enemy.get("boss",false):
		shift_lord_phase(enemy)
	return dealt

func relic_page_chance(luck: int) -> float:
	return minf(0.60,0.28+luck*0.012)

func mob_shard_chance(luck: int) -> float:
	return minf(0.15,0.08+luck*0.002)

func drop_mob_resources(pos: Vector2) -> void:
	var count := rng.randi_range(1,5)
	var phase := rng.randf_range(0.0,TAU)
	for i in count:
		var offset := Vector2.from_angle(phase + TAU*i/count)*7.0
		var landing := pos + offset
		if collision(landing,1.0):
			landing = pos
		motes.append({"p":landing,"tag":"","amount":5,"born":clock})
	if rng.randf() < mob_shard_chance(attributes[4]):
		var tag: String = Catalog.ELEMENTS[rng.randi_range(0,Catalog.ELEMENTS.size()-1)]
		var side := pos+Vector2(4,0)
		motes.append({"p":pos if collision(side,1.0) else side,"tag":tag,"amount":1,"born":clock})

func player_draws_mote(mote: Dictionary) -> bool:
	return (mote.tag!="" or energy<max_energy() or void_ball.rank>=8) and unobstructed(mote.p,player,LOOT_RADIUS+(14 if manual_perk()=="gather" else 0))

func tick_motes(dt: float) -> void:
	var found_shard := false
	for i in range(motes.size()-1,-1,-1):
		var mote := motes[i]
		if mote.has("shared"):continue
		mote.erase("pull_dir")
		if not player_draws_mote(mote):
			continue
		if dt>0:
			mote.pull_dir = mote.p.direction_to(player)
			mote.p = mote.p.move_toward(player, 130.0*dt)
		if player.distance_to(mote.p) > 5:
			continue
		if mote.tag == "":
			var before := energy
			restore_energy(void_ball.feed_mana(mote.amount))
			hit_label("energy_gain",player,energy-before,Color("#86e8ff"),"法力 +")
		else:
			record_shard(mote.tag)
			found_shard = true
		motes.remove_at(i)
	if found_shard:
		cue("loot")
	sap.advance(self,dt)

func record_shard(tag: String, amount := 1) -> void:
	raid_shards[tag] = raid_shards.get(tag,0)+amount
	var count := amount
	for i in shard_notices.size():
		var prior := shard_notices[i]
		if prior.tag==tag:
			if clock<prior.until:
				count += int(prior.count)
			shard_notices.remove_at(i)
			break
	shard_notices.push_front({"tag":tag,"count":count,"until":clock+SHARD_NOTICE_TIME})
	if shard_notices.size()>3:
		shard_notices.pop_back()

func interrupt_action(e: Dictionary, action: String) -> void:
	if not e.has(action):
		return
	var move_state: Dictionary = e[action]
	if not move_state.get("struck",false) and not move_state.get("hit",false):
		e.interrupt_until = clock+INTERRUPT_FLASH
	e.erase(action)

func veil_left() -> float:
	var remaining := 0.0
	for field in floods:
		if field.get("veil",false) and player.distance_squared_to(field.p)<field.r*field.r:
			remaining = maxf(remaining,field.ttl)
	for veil in coop.foreign_veils:
		if player.distance_squared_to(veil.p)<veil.r*veil.r:remaining=maxf(remaining,(veil.end-Time.get_ticks_msec())/1000.0)
	return remaining

func guise_target(at:Vector2,rank:int) -> Dictionary:
	var best:Dictionary={}
	var consider:=func(aspect:String,p:Vector2,source:Dictionary,ref:Variant):
		var d:=at.distance_squared_to(p)
		if d>324 or d>=best.get("d",INF) or player.distance_squared_to(p)>CAST_REACH*CAST_REACH:return
		if not Catalog.Program.Face.allowed(rank,aspect,source):return
		best.merge({"aspect":aspect,"p":p,"d":d,"source":source,"ref":ref},true)
	for e in enemies:
		if e.hp>0:consider.call("foe",e.p,e,e.get("id",-1))
	if rank not in [5,6,7]:
		for prop in props:consider.call("prop",prop.p,prop,prop.get("prop_id",-1))
		for i in chests.size():consider.call("chest",chests[i].p,chests[i],i)
		for w in walls:
			if w.get("hp",1)>0 and w.get("ttl",1)>0:consider.call("wall",w.box.get_center(),w,0)
	if rank==9:
		for i in GATES.size():consider.call("gate",GATES[i],{},i)
		for i in POOLS.size():consider.call("pool",POOLS[i],{},i)
		consider.call("stone",SPAWN+Vector2(-30,-19),{},0)
		for d in drops:consider.call("drop",d.p,d.item,d.item.get("net_id",-1))
		for m in motes:consider.call("mote",m.p,m,m.get("shared",-1))
		for ally in coop.teammates:consider.call("ally",coop.teammates[ally],{},ally)
		for sword in swords.planted:
			if sword.age>=0:consider.call("sword",sword.p,{},0)
		for f in floods:
			if f.has("deployable") or f.has("picked") or f.has("stone_hp") or f.has("earth_rank") or f.has("remote_coil") or f.has("remote_coal"):consider.call("device",f.p,f,0)
	if best.is_empty():return best
	var s:Dictionary=best.source
	var skin:={"aspect":best.aspect}
	match best.aspect:
		"foe":
			skin.kind=s.kind
			skin.boss=s.get("boss",false)
			if s.has("species"):skin.species=s.species
		"prop":skin.merge({"kind":s.kind,"v":s.v})
		"chest":skin.merge({"kind":s.kind,"tag":s.get("tag",""),"open":s.open})
		"wall":skin.metal=s.get("metal",false)
		"drop":skin.id=s.id
		"mote":skin.tag=s.tag
		"device":skin.device=s.get("deployable","mine" if s.has("remote_coil") or s.has("remote_coal") else ("budlamp" if s.has("picked") else "shield"))
	best.skin=skin
	return best

func guise_name(form:Dictionary) -> String:
	match form.get("aspect","foe"):
		"foe":return foe_name(form)
		"prop":return ["树木","岩石","草丛","地衣"][int(form.kind)]
		"chest":return SITE_STYLE[form.kind].title
		"wall":return "铁墙" if form.metal else "岩墙"
		"drop":return "地面刻印"
		"mote":return "法力球" if form.tag=="" else "元素碎片"
	return {"gate":"撤离门","pool":"回能泉","stone":"路标","sword":"留剑","ally":"队友","device":"术具"}.get(form.aspect,"伪装")

func break_guise() -> void:
	if guise.is_empty():return
	guise.clear()
	if coop.active:coop.send({"t":"reveal"})

func sees_player(e: Dictionary, concealed: bool, screens:Variant=null) -> bool:
	if Catalog.Program.Face.fools(self,guise,e):return false
	var reach := float(Details.VEIL_SIGHT) if concealed else 145.0
	if e.hp<=0 or player.distance_squared_to(e.p)>=reach*reach or player.distance_squared_to(e.home)>=235.0*235.0:return false
	return not Catalog.Program.Curtain.blocked(e.p,player,Catalog.Program.Curtain.screens(self) if screens==null else screens)

func lure_reaches(e: Dictionary, center: Vector2, radius: float) -> bool:
	return e.hp>0 and not e.get("boss",false) and e.p.distance_squared_to(center)<radius*radius

func enemy_lure(e: Dictionary) -> Dictionary:
	if e.hp>0 and not e.get("boss",false):
		for field in floods:
			if field.get("deployable","")=="lure" and field.ttl>0 and lure_reaches(e,field.p,field.r):
				return field
	return {}

func new_lure_targets(center: Vector2) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	for e in enemies:
		if lure_reaches(e,center,AREAS.lure) and enemy_lure(e).is_empty():
			targets.append(e)
	return targets

func kill_rewards(e: Dictionary) -> void:
	if hunt.rank==7:hunt.last_kill=clock
	if passive_totals.get("fuel_rank",0)==2:fire_kill=true
	restore_health((2 if manual_perk()=="vital" else 0)+(4 if trained("leech") else 0),"blood")
	for worn in equipped_seals():
		if not worn.is_empty() and Craft.rank_of(worn) > 1 and Catalog.describe(worn).program.trigger == "kill":
			execute_upgrades(Catalog.describe(worn), player, e.p, aim_direction(e.p))
	restore_energy(passive_totals.get("ember", 0) * 6)
	restore_health(passive_totals.get("harvest",0)*5,"blood")

func tick_enemies(dt: float) -> void:
	var concealed := veil_left()>0
	var screens:=Catalog.Program.Curtain.screens(self)
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		if e.hp <= 0.0:
			var boss: bool = e.get("boss",false)
			void_ball.remains.append(e.p)
			defeats.append({"p":e.p,"kind":e.kind,"face":e.get("face",1),"boss":boss,"awakened":e.get("awakened",false),"age":0.0,"span":0.86 if boss else 0.48})
			if e.has("species"):
				defeats.back().species = e.species
			if e.has("legend"):
				claim_legend(e.legend, e.p)
			if e.get("boss", false):
				var count := 2 + int(rng.randf() < Maps.DIFFICULTIES[raid_difficulty].bonus)
				for n in count:
					drops.append({"p": e.p + Vector2.from_angle(n * TAU / count) * 10.0, "item": roll_field_loot(true)})
				say(foe_name(e)+"已击败", 3.0)
			else:
				drop_mob_resources(e.p)
			enemies.remove_at(i)
			kills += 1
			kill_rewards(e)
			continue
		e.flash = maxf(0, e.flash - dt)
		if e.get("phase_glow",0.0)>0:
			e.phase_glow = maxf(0,e.phase_glow-dt)
		var lure := enemy_lure(e)
		var lured := not lure.is_empty()
		var engaged := not lured and sees_player(e,concealed,screens)
		var target: Vector2 = lure.p if lured else (player if engaged else e.home)
		var dir := Vector2(e.p).direction_to(target)
		var speed: float = FOE_SPEED[e.kind]
		var speed_factor := 0.47 if e.get("wave_slow",0.0)>0 else 1.0
		if e.has("wave_slow"):
			e.wave_slow -= dt
			if e.wave_slow<=0:
				e.erase("wave_slow")
		var attack_factor := 1.0
		var frozen := false
		var rooted := false
		var interrupted := false
		for field in floods:
			if field.has("lanes"):
				continue
			if e.p.distance_to(field.p) < field.r:
				speed_factor = minf(speed_factor, field.get("slow", 0.47))
				if field.get("stasis", false):
					attack_factor = 0.38
				frozen = frozen or field.get("freeze", false)
				rooted = rooted or field.get("roots",false)
				interrupted = interrupted or field.get("hold_attack", false)
		e.field_status = "冻结" if frozen else ("封招" if interrupted else ("缠根" if rooted else ("缓时" if attack_factor<1 else ("减速" if speed_factor<1 else ""))))
		e.field_clock = 0.0 if frozen else attack_factor
		if interrupted and e.get("charge",0.0)>0:
			e.interrupt_until = clock+INTERRUPT_FLASH
			e.charge = 0.0
		if interrupted or lured or frozen:
			for action in ["siphon","mend","sow","rift","prism","lob","weave","glean","throw_disc","breach","pattern"]:
				interrupt_action(e,action)
		if rooted and e.has("rift") and not e.rift.arrived:
			interrupt_action(e,"rift")
		if rooted or interrupted or lured:
			interrupt_action(e,"lance")
		if interrupted or lured:
			interrupt_action(e,"swing")
		if frozen:
			continue
		var look: Vector2 = e.lance.dir if e.has("lance") else dir
		if e.has("prism"):
			look = e.prism.dir.rotated(prism_angle(e.prism.t))
		elif e.has("lob"):
			look = e.p.direction_to(e.lob.target)
		elif e.has("weave"):
			look = e.p.direction_to(e.weave.ally.p)
		elif e.has("glean"):
			look = e.p.direction_to(e.glean.mote.p)
		elif e.has("throw_disc"):
			look = e.throw_disc.dir
		elif e.has("breach"):
			look = e.breach.dir
		if engaged or lured:e.model_dir=look
		var screen_x := (project(Vector2(e.p)+look)-project(e.p)).x
		if not is_zero_approx(screen_x):
			e.face = 1 if screen_x>0 else -1
		if e.has("swing"):
			tick_swing(e,dt*attack_factor)
			continue
		if e.kind == 5 and not rooted and tick_lancer(e,dt,engaged,interrupted,attack_factor,speed_factor):
			continue
		if e.has("species") and not interrupted and not lured and tick_pattern(e,dt*attack_factor,engaged):
			continue
		if e.get("boss", false) and not e.has("species") and tick_lord(e,dt*attack_factor,not interrupted and engaged):
			continue
		e.attack = maxf(0, e.attack - dt * attack_factor)
		if e.kind == 6 and not interrupted and not lured and tick_siphoner(e,dt,engaged,attack_factor):
			continue
		if not interrupted and not lured:
			if e.kind==BREAKER and tick_breach(e,dt*attack_factor,engaged):
				continue
			if e.kind==DISC_WARDEN and tick_throw(e,dt,attack_factor,engaged):
				continue
			if e.kind==GLEANER and tick_gleaner(e,dt*attack_factor,engaged):
				continue
			if e.kind==WEAVER and tick_weaver(e,dt*attack_factor,engaged):
				continue
			if e.kind==2 and tick_ember(e,dt,attack_factor,engaged):
				continue
			if e.kind == 3 and tick_medic(e,dt*attack_factor):
				continue
			if e.kind == 7 and tick_sower(e,dt*attack_factor,engaged):
				continue
			if e.kind == 8 and tick_rift(e,dt*attack_factor,engaged,rooted):
				continue
			if e.kind == 9 and tick_prism(e,dt*attack_factor,engaged):
				continue
		speed *= speed_factor
		var hold_range: bool = engaged and (e.kind in [2,6,7] or (e.kind==9 and unobstructed(e.p,player,PRISM_REACH)) or (e.kind==DISC_WARDEN and unobstructed(e.p,player,DISC.reach,DISC.edge)))
		if e.p.distance_to(target) > (83.0 if hold_range else 14.0):
			var step := dir*speed*dt
			var next := move(e.p,step,7.0)
			if not step.is_zero_approx() and next.is_equal_approx(e.p):
				for wall in walls:
					if e.kind!=BREAKER and not interrupted and e.attack <= 0.0 and wall.box.grow(11.0).has_point(e.p):
						wall.hp -= 12.0
						e.attack = 0.66
						burst(e.p, Color("#f2bb7d"), 8, 30)
						break
				next = move(e.p, dir.rotated(0.9 if i % 2 == 0 else -0.9) * speed * dt, 7.0)
			e.stride = fmod(e.get("stride",0.0)+e.p.distance_to(next)*0.23,TAU)
			e.p = next
		if engaged and not interrupted and e.p.distance_to(player) < 23 and e.attack <= 0:
			start_swing(e)

func lord_attack(e: Dictionary) -> Dictionary:
	return LORD_RING if e.get("ring",false) else LORD_SLAM

func foe_name(e: Dictionary) -> String:
	if e.has("species"):
		return BiomeFoes.FORMS[e.species].name
	return "遗迹领主" if e.get("boss",false) else Hud.FOE_NAMES[e.kind]

func tick_pattern(e: Dictionary, dt: float, engaged: bool) -> bool:
	var rule: Dictionary = BiomeFoes.FORMS[e.species]
	if not e.has("pattern"):
		if not engaged or e.attack>0:
			return false
		e.pattern = {"stages":BiomeFoes.attack(e,player),"stage":0,"left":0.85,"span":0.85}
		e.attack = 2.5
		return true
	var cast: Dictionary = e.pattern
	cast.left -= dt
	if cast.left>0:
		return true
	var struck := false
	for area in cast.stages[cast.stage]:
		if not struck and BiomeFoes.contains(area,player):
			hit_player(rule.damage,area.p,rule.name+" · "+rule.move,e.id)
			struck = true
		for j in 8:
			burst(area.p+Vector2.from_angle(TAU*j/8)*area.outer,rule.color,2,36)
	feather_landing(cast,cast.stages[cast.stage],e.p,not struck)
	cast.stage += 1
	if cast.stage>=cast.stages.size():
		e.erase("pattern")
	else:
		cast.span = 0.65 if e.species=="ferryman" else 0.48
		cast.left = cast.span
	return true

# Signed whole units to clear an inclusive radial hitbox: negative points inward.
func lord_escape(e: Dictionary, point: Vector2) -> int:
	var rule := lord_attack(e)
	var gap := point.distance_to(e.get("strike_center",e.p))
	if gap<rule.inner or gap>rule.outer:
		return 0
	if rule.inner>0 and gap-rule.inner<rule.outer-gap:
		return -(floori(gap-rule.inner)+1)
	return floori(rule.outer-gap)+1

func tick_breach(e: Dictionary, dt: float, engaged: bool) -> bool:
	if not e.has("breach"):
		if not engaged or walls.is_empty() or e.attack>0 or e.p==player:
			return false
		var dir: Vector2 = e.p.direction_to(player)
		var reach := minf(BREACH.reach,e.p.distance_to(player))
		var trace := trace_ray(e.p,dir,reach,0)
		var clearance := 0.0
		if not trace.blocked:
			clearance = 7.0
			trace = trace_ray(e.p,dir,reach,0,clearance)
		if trace.tile.is_empty():
			return false
		e.breach = {"tile":trace.tile,"origin":e.p,"dir":dir,"reach":reach,"clearance":clearance,"left":BREACH.wind}
		e.attack = BREACH.cooldown
		cue("alarm_breach")
	else:
		var cast_state: Dictionary = e.breach
		if e.p.distance_squared_to(cast_state.origin)>1 or not is_same(trace_ray(e.p,cast_state.dir,cast_state.reach,0,cast_state.clearance).tile,cast_state.tile):
			interrupt_action(e,"breach")
			return false
	e.breach.left -= dt
	if e.breach.left<=0:
		var tile: Dictionary = e.breach.tile
		tile.hp -= BREACH.damage
		shot_marks.append({"p":tile.box.get_center(),"dir":e.breach.dir,"color":Color("#ffe4a2"),"blade":false,"age":0.0})
		burst(tile.box.get_center(),tile.color,14,58)
		cue("wedge_hit")
		e.breach_impact = clock+0.20
		e.erase("breach")
	return true

func tick_throw(e: Dictionary, dt: float, rate: float, engaged: bool) -> bool:
	if not e.has("throw_disc"):
		if not engaged or e.attack>0 or e.p.distance_squared_to(player)<28*28 or not unobstructed(e.p,player,DISC.reach,DISC.edge):
			return false
		e.throw_disc = {"origin":e.p,"dir":e.p.direction_to(player),"left":DISC.wind}
		e.attack = 3.8
		cue("alarm_disc")
	var cast_state: Dictionary = e.throw_disc
	if e.p.distance_squared_to(cast_state.origin)>1:
		interrupt_action(e,"throw_disc")
		return false
	var release_in: float = cast_state.left/rate
	if release_in>dt:
		cast_state.left -= dt*rate
	else:
		discs.append({"p":e.p,"dir":cast_state.dir,"left":DISC.reach,"back":false,"hit":false,"delay":release_in,"caster":e.id})
		e.erase("throw_disc")
	return true

func advance_disc(disc: Dictionary, dt: float) -> bool:
	var remaining := maxf(0,dt-disc.delay)*float(DISC.speed)
	disc.delay = maxf(0,disc.delay-dt)
	while remaining>0:
		var travel := minf(remaining,disc.left)
		var trace := trace_ray(disc.p,disc.dir,travel,0,DISC.edge)
		var contact := ray_circle(disc.p,disc.dir,player,7.0+float(DISC.edge))
		var end_dist: float = disc.p.distance_to(trace.end)
		if not disc.hit and hurt<=0 and (contact<end_dist or (not trace.blocked and contact<=end_dist)):
			disc.hit = true
			hit_player(DISC.damage,player-Vector2(disc.dir),Hud.FOE_NAMES[DISC_WARDEN]+(" · 回程" if disc.back else " · 去程"),disc.get("caster",-1))
		disc.p = trace.end
		if trace.blocked:
			if not trace.tile.is_empty():
				trace.tile.hp -= DISC.damage
			shot_marks.append({"p":disc.p,"dir":disc.dir,"blade":true,"color":Color("#ff9479"),"age":0.0})
			return true
		remaining -= travel
		disc.left -= travel
		if disc.left<=0:
			if disc.back:
				return true
			disc.back = true
			disc.dir = -disc.dir
			disc.left = DISC.reach
	return false

func tick_ember(e: Dictionary, dt: float, rate: float, engaged: bool) -> bool:
	if not e.has("lob"):
		if not engaged or e.attack>0 or e.p.distance_squared_to(player)>=115*115:
			return false
		e.lob = {"target":player,"left":EMBER_WIND}
		e.attack = 2.6
		cue("alarm_ember")
	var release_in: float = e.lob.left/rate
	if release_in>dt:
		e.lob.left -= dt*rate
	else:
		# World effects tick later in this same frame; only its post-release portion is flight.
		var ember:={"p":e.lob.target,"origin":e.p,"face":e.face,"r":EMBER_RADIUS,"ttl":EMBER_AIR+release_in,"slow":1.0,"hostile":true,"caster":e.id,"color":Color("#ff775e")}
		if e.lob.has("draft"):ember.draft=e.lob.draft
		floods.append(ember)
		e.erase("lob")
	return true

func prism_angle(t: float) -> float:
	return lerpf(-PRISM_ARC,PRISM_ARC,clampf(t/PRISM_SWEEP,0,1))

func prism_tip(beam: Dictionary, angle: float) -> Vector2:
	return preview_ray(beam.origin,Vector2(beam.dir).rotated(angle),PRISM_REACH,0)

func tick_prism(e: Dictionary, dt: float, engaged: bool) -> bool:
	if not e.has("prism"):
		if not engaged or e.attack>0 or not unobstructed(e.p,player,PRISM_REACH) or e.p.distance_squared_to(player)<24*24:
			return false
		e.prism = {"origin":e.p,"dir":e.p.direction_to(player),"t":-PRISM_WIND,"hit":false}
		e.attack = 5.2
		cue("alarm_shot")
		return true
	var beam: Dictionary = e.prism
	if e.p.distance_to(beam.origin)>1:
		e.erase("prism")
		return true
	var start := prism_angle(beam.t)
	beam.t += dt
	if beam.t<0:
		return true
	# Evaluate the closest direction actually swept this tick, not just its end.
	if not beam.hit and hurt<=0 and unobstructed(e.p,player,PRISM_REACH+6):
		var angle := Vector2(beam.dir).angle_to(e.p.direction_to(player))
		var tip := prism_tip(beam,clampf(angle,start,prism_angle(beam.t)))
		if tip!=e.p and Geometry2D.get_closest_point_to_segment(player,e.p,tip).distance_squared_to(player)<=36:
			beam.hit = true
			hit_player(12,e.p,Hud.FOE_NAMES[9]+" · 扫光",e.id)
	if beam.t>=PRISM_SWEEP:
		e.erase("prism")
	return true

func tick_rift(e: Dictionary, dt: float, engaged: bool, rooted: bool) -> bool:
	if e.has("rift"):
		var fold: Dictionary = e.rift
		if fold.arrived and e.p.distance_to(fold.exit)>1:
			e.erase("rift")
			return true
		fold.left -= dt
		if fold.left>0:
			return true
		if not fold.arrived:
			if rooted or not blink_clear(fold.exit):
				e.erase("rift")
				return true
			e.p = fold.exit
			fold.arrived = true
			fold.left = RIFT_STRIKE
		else:
			if hurt<=0 and player.distance_to(fold.exit)<=RIFT_RADIUS:
				hit_player(13.0,fold.exit,Hud.FOE_NAMES[8]+" · 迁跃震击",e.id)
			burst(e.p,Color("#b5a2f2"),12,48)
			e.erase("rift")
		return true
	var gap: float = e.p.distance_to(player)
	if not engaged or rooted or e.attack>0 or gap<28 or gap>108:
		return false
	var landing: Vector2 = player+e.p.direction_to(player)*25
	if not blink_clear(landing):
		return false
	e.rift = {"exit":landing,"origin":e.p,"face":e.face,"arrived":false,"left":RIFT_WIND}
	e.attack = 4.8
	cue("alarm_shot")
	return true

func shift_lord_phase(e: Dictionary) -> void:
	if e.get("awakened",false) or e.hp<=0 or e.hp>0.5*e.max_hp:
		return
	e.awakened = true
	e.phase_glow = 0.8
	burst(e.p,Color("#ffc77c"),18,62)

func tick_lord(e: Dictionary, dt: float, engaged: bool) -> bool:
	shift_lord_phase(e)
	e.slam_cd = maxf(0,e.slam_cd-dt)
	if e.get("recovery",0.0)>0:
		e.recovery = maxf(0,e.recovery-dt)
		return true
	if e.charge>0:
		e.charge = maxf(0,e.charge-dt)
		if e.charge==0:
			var rule := lord_attack(e)
			var center: Vector2 = e.get("strike_center",e.p)
			var distance := player.distance_to(center)
			if e.has("draft"):feather_landing(e,[feather.circle(center,rule.outer,rule.inner)],e.p,lord_escape(e,player)==0)
			if lord_escape(e,player)!=0 and hurt<=0:
				hit_player(rule.damage,center,"遗迹领主 · "+rule.title,e.id)
			for i in 12:
				burst(center+Vector2.from_angle(TAU*i/12.0)*(rule.outer-2),Color("#ffc282"),2,42)
			if distance < 180:
				cue("lord_impact")
			e.recovery = LORD_RECOVERY
			e.attack = maxf(e.attack,0.35)
		return true
	if not engaged or e.slam_cd>0:
		return false
	var gap := player.distance_to(e.p)
	var wounded: bool = e.get("awakened",false)
	if gap >= (LORD_RING.outer if wounded else 65.0):
		return false
	e.ring = wounded and (gap>=65 or not e.get("ring",false))
	e.strike_center = e.p
	e.erase("draft")
	e.charge = lord_attack(e).wind
	e.erase("delayed_stage")
	e.slam_cd = 5.0
	cue("alarm_ring" if e.ring else "alarm_slam")
	return true

func unobstructed(a: Vector2, b: Vector2, reach: float, clearance := 0.0) -> bool:
	var gap := a.distance_to(b)
	return gap <= reach and (gap < 1 or preview_ray(a,a.direction_to(b),gap,0,clearance).distance_to(b) <= 1)

func gleanable(e: Dictionary, mote: Dictionary) -> bool:
	return mote.tag=="" and unobstructed(e.p,mote.p,GLEAN_REACH) and not player_draws_mote(mote)

func tick_gleaner(e: Dictionary, dt: float, engaged: bool) -> bool:
	if not engaged or e.hp>=e.max_hp:
		e.erase("glean")
		return false
	if not e.has("glean"):
		if e.attack>0:
			return false
		var closest := INF
		var pick := {}
		for mote in motes:
			var gap: float = e.p.distance_squared_to(mote.p)
			if gap<closest and gleanable(e,mote):
				pick = mote
				closest = gap
		if pick.is_empty():
			return false
		e.glean = {"mote":pick,"left":GLEAN_WIND}
		e.attack = 5.0
		e.face = 1 if project(pick.p).x>=project(e.p).x else -1
		cue("alarm_glean")
		return true
	var mote: Dictionary = e.glean.mote
	var index := motes.find_custom(func(other): return is_same(other,mote))
	if index<0 or not gleanable(e,mote):
		interrupt_action(e,"glean")
		return false
	e.glean.left -= dt
	if e.glean.left<=0:
		var gain := minf(e.max_hp-e.hp,2.0*mote.amount)
		e.hp += gain
		motes.remove_at(index)
		e.erase("glean")
		burst(e.p,Color("#8ce7cf"),12,34.0)
		hit_label("glean_%s"%e.id,e.p,gain,Color("#a9f4d5"),"回复 +")
	return true

func weave_absorbed(source: Dictionary, damage: float) -> float:
	return minf(damage,source.weave.armor) if not source.is_empty() and source.weave.t>=0 else 0.0

func weave_source(ally: Dictionary, prune := true) -> Dictionary:
	for e in enemies:
		if e.has("weave") and is_same(e.weave.ally,ally) and e.hp>0 and ally.hp>0:
			if unobstructed(e.p,ally.p,WEAVE_RANGE):
				return e
			if prune:
				e.erase("weave")
	return {}

func tick_weaver(e: Dictionary, dt: float, engaged: bool) -> bool:
	if e.has("weave"):
		var ward: Dictionary = e.weave
		if not engaged or ward.ally.hp<=0 or not unobstructed(e.p,ward.ally.p,WEAVE_RANGE):
			e.erase("weave")
			return false
		ward.t += dt
		if ward.t>=WEAVE_TIME:
			e.erase("weave")
		return true
	if not engaged or e.attack>0 or e.p.distance_squared_to(player)>125*125:
		return false
	var ally := {}
	var best := INF
	for other in enemies:
		if other.hp<=0 or other.kind==WEAVER or other.get("boss",false):
			continue
		var gap: float = other.p.distance_squared_to(e.p)
		if gap>=best or not unobstructed(e.p,other.p,WEAVE_RANGE) or not weave_source(other).is_empty():
			continue
		ally = other
		best = gap
	if ally.is_empty():
		return false
	e.weave = {"ally":ally,"t":-WEAVE_WIND,"armor":WEAVE_ARMOR}
	e.attack = 6.0
	var dx := project(ally.p).x-project(e.p).x
	if absf(dx)>1:
		e.face = 1 if dx>0 else -1
	cue("alarm_weave")
	return true

func mend_recipient(e: Dictionary) -> Dictionary:
	var recipient := {}
	var lowest := 1.0
	for ally in enemies:
		if e.has("mend") and ally.id != e.mend.id:
			continue
		var fraction: float = ally.hp/ally.get("max_hp",42.0)
		if fraction > 0 and fraction < lowest and unobstructed(e.p,ally.p,MEND_REACH):
			recipient = ally
			lowest = fraction
	return recipient

func mend_amount(ally: Dictionary, doses := 1) -> float:
	return clampf(ally.get("max_hp",42.0)-ally.hp,0,MEND_AMOUNT*doses)

func pending_mends() -> Dictionary:
	var linked := {}
	for e in enemies:
		if e.hp<=0 or not e.has("mend"):
			continue
		var ally := mend_recipient(e)
		if not ally.is_empty():
			linked[e.id] = ally
	return linked

func incoming_mend(ally: Dictionary, linked: Dictionary) -> float:
	var doses := 0
	for id in linked:
		if is_same(linked[id],ally):
			doses += 1
	return mend_amount(ally,doses)

func tick_medic(e: Dictionary, dt: float) -> bool:
	var casting := e.has("mend")
	if e.hp<=0 or (not casting and e.attack>0):
		return false
	var recipient := mend_recipient(e)
	if recipient.is_empty():
		interrupt_action(e,"mend")
		return false
	if not casting:
		e.mend = {"id":recipient.id,"left":MEND_WIND}
		e.attack = 3.5
		if player.distance_squared_to(e.p) < 145*145:
			cue("alarm_mend")
	var horizontal := project(recipient.p).x-project(e.p).x
	if absf(horizontal)>1:
		e.face = 1 if horizontal>0 else -1
	e.mend.left -= dt
	if e.mend.left <= 0:
		var healed := mend_amount(recipient)
		recipient.hp += healed
		burst(recipient.p,Color("#85dc88"),8,30)
		hit_label("heal_%s"%recipient.id,recipient.p,healed,Color("#99efac"),"药疗 +")
		e.erase("mend")
	return true

func tick_sower(e: Dictionary, dt: float, engaged: bool) -> bool:
	if not e.has("sow"):
		if not engaged or e.attack > 0 or not unobstructed(e.p,player,113):
			return false
		e.sow = {"target":player,"left":BRIAR_WIND}
		e.attack = 5.0
		cue("alarm_briar")
	if not unobstructed(e.p,e.sow.target,113):
		e.erase("sow")
		return false
	e.sow.left -= dt
	if e.sow.left <= 0:
		floods.append({"p":e.sow.target,"r":BRIAR_RADIUS,"ttl":2.8,"briar":true,"slow":1.0,"color":Color("#cb987a")})
		e.erase("sow")
	return true

func tick_siphoner(e: Dictionary, dt: float, engaged: bool, rate := 1.0) -> bool:
	var charging := e.has("siphon")
	if not engaged or energy <= 0.001 or (not charging and e.attack > 0):
		interrupt_action(e,"siphon")
		return false
	var from: Vector2 = e.p
	if not unobstructed(from,player,SIPHON_BREAK if charging else SIPHON_RANGE):
		interrupt_action(e,"siphon")
		return false
	if not charging:
		cue("alarm_siphon")
		e.siphon = {"wind":SIPHON_WINDUP,"tick":0.0,"remaining":3}
		e.attack = 5.2
	var channel: Dictionary = e.siphon
	var available := dt*rate
	var due: float = channel.wind if channel.wind>0 else channel.tick
	if due>available+0.000001:
		if channel.wind>0:
			channel.wind -= available
		else:
			channel.tick -= available
		return true
	channel.wind = 0.0
	while due<=available+0.000001 and channel.remaining>0 and energy>0.001:
		var taken := minf(7.0,energy)
		var old_hp: float = e.hp
		energy -= taken
		e.hp = minf(e.max_hp,e.hp+taken*0.5)
		hit_label("mana",player+Vector2(10,5),taken,Color("#9fe7ff"),"法力 -")
		hit_label("siphon_hp_%d"%e.get("id",-1),e.p,e.hp-old_hp,Color("#aae5bd"),"汲能 +")
		var offset := minf(due/rate,dt)
		if dt-offset<SIPHON_PACKET:
			arcs.append({"mana_packet":true,"points":PackedVector2Array([player,e.p]),"face":e.get("face",1),"fly":wing_pose_time(),"ttl":SIPHON_PACKET+offset,"amount":taken})
			cue("siphon_tick")
		channel.remaining -= 1
		due += SIPHON_INTERVAL
	channel.tick = maxf(0,due-available)
	if channel.remaining==0 or energy<=0.001:
		e.erase("siphon")
	return true

func start_swing(e: Dictionary) -> void:
	var rule: Dictionary = BASH if e.kind == 4 else (SLASH if e.kind == 0 else JAB)
	var direction := Vector2(e.p).direction_to(player)
	if direction == Vector2.ZERO:
		direction = Vector2(e.face,0)
	e.swing = {"rule":rule,"dir":direction,"left":rule.wind,"struck":false}
	e.attack = rule.recover

func swing_rim(e: Dictionary) -> PackedVector2Array:
	var swing: Dictionary = e.swing
	var origin: Vector2 = e.p
	var reach: float = swing.rule.reach
	# Filter once for the fan; every spoke uses the same occlusion rules as the hit.
	var scenery := []
	var tiles := []
	for prop in props:
		if prop.r>0 and origin.distance_squared_to(prop.p)<=pow(reach+prop.r,2):
			scenery.append(prop)
	for tile in walls:
		if tile.box.grow(reach+1).has_point(origin):
			tiles.append(tile)
	var segments := 2*ceili(swing.rule.arc*reach/1.5)
	var points := PackedVector2Array()
	for i in segments+1:
		var ray: Vector2 = swing.dir.rotated(lerpf(-swing.rule.arc,swing.rule.arc,float(i)/segments))
		points.append(trace_candidates(origin,ray,reach,0,0,{},scenery,tiles).end)
	return points

func tick_swing(e: Dictionary, dt: float) -> void:
	var swing: Dictionary = e.swing
	var rule: Dictionary = swing.rule
	e.face = 1 if project(Vector2(e.p)+swing.dir).x >= project(e.p).x else -1
	swing.left -= dt
	if swing.left <= 0 and not swing.struck:
		swing.struck = true
		var offset := player - Vector2(e.p)
		var distance := offset.length()
		var ray := offset.normalized()
		if distance <= rule.reach and (distance < 1 or ray.dot(swing.dir) >= cos(rule.arc)):
			var trace := trace_ray(e.p,ray,distance,0)
			if trace.blocked:
				shot_marks.append({"p":trace.end,"dir":ray,"blade":e.kind!=4,"color":Color("#ffbc78"),"age":0.0})
			elif hurt<=0:
				hit_player(rule.damage,e.p,foe_name(e)+" · "+rule.title,e.id)
				var steps := ceili(float(rule.push)/4)
				for i in steps:
					player = move(player,(ray if distance >= 1 else Vector2(swing.dir)) * rule.push/steps,7)
				burst(player, Color("#ed766e"), 8, 52)
	if swing.left <= -0.14:
		e.erase("swing")

func tick_lancer(e: Dictionary, dt: float, engaged: bool, interrupted: bool, attack_rate := 1.0, move_rate := 1.0) -> bool:
	if interrupted:
		interrupt_action(e,"lance")
		return false
	if not e.has("lance"):
		var gap := player.distance_to(e.p)
		if not engaged or e.attack > 0 or gap < 30 or gap > LANCE_REACH:
			return false
		e.lance = {"wind":LANCE_WINDUP,"left":LANCE_REACH,"dir":Vector2(e.p).direction_to(player),"hit":false}
		cue("alarm_lance")
		e.attack = 3.8
	var lance: Dictionary = e.lance
	if lance.wind > 0:
		var wind_time := minf(dt,lance.wind/attack_rate)
		lance.wind = maxf(0,lance.wind-wind_time*attack_rate)
		dt -= wind_time
		if dt<=0:
			return true
	var travel := minf(lance.left,LANCE_SPEED*dt*move_rate)
	var steps := maxi(1,ceili(travel/4.0))
	for i in steps:
		var next: Vector2 = e.p + lance.dir * travel / steps
		if collision(next,7):
			lance.left = 0
			break
		e.p = next
		# Resolve interdiction before contact, including fields entered mid-charge.
		var chilled := false
		for f in floods:
			if next.distance_squared_to(f.p)>=f.r*f.r:
				continue
			if f.get("roots",false) or f.get("hold_attack",false) or f.get("deployable","")=="lure":
				interrupt_action(e,"lance")
				return true
			chilled = chilled or f.get("freeze",false)
		if chilled:
			lance.left -= travel*(i+1)/steps
			if lance.left<=0:
				e.erase("lance")
			return true
		if not lance.hit and player.distance_to(next) < 14 and hurt <= 0:
			lance.hit = true
			hit_player(16,player-Vector2(lance.dir),Hud.FOE_NAMES[5]+" · 冲锋",e.id)
	lance.left -= travel
	if lance.left <= 0:
		e.erase("lance")
	return true

func hit_player(amount: float, origin := Vector2.INF, source := "未识别攻击",caster:=-1,ticket:=-1,proof:Dictionary={},room_stone:=0.0) -> void:
	if amount<=0 or health<=0:
		return
	night.clear()
	bolt.clear()
	break_guise()
	amount *= Maps.DIFFICULTIES[raid_difficulty].damage
	amount=basic.reduce(self,origin,amount)
	var earth:=minf(amount,room_stone) if coop.active else Catalog.Program.Earth.absorb(self,player,origin,amount,caster)
	amount-=earth
	var before_hp := health
	var guard := minf(0.55, passive_totals.get("guard", 0.0) * 0.15)
	guard+=(1.0-guard)*forest.aura(self,"guard",origin)
	var left := amount * (1.0 - guard)
	var braced:=mountain.cut(self,left,origin)
	left-=braced
	if braced>0:
		var points:=PackedVector2Array([player,player+player.direction_to(origin)*19])
		arcs.append({"mountain":true,"points":points,"ttl":0.48})
		hit_label("mountain",player+Vector2(-15,-18),braced,Color("#ffd495"),"卸力 ")
		if coop.active:coop.apex_effect("mountain",points)
	var stone := covering_stone()
	var blocked := 0.0
	if not stone.is_empty():
		blocked = minf(left, stone.stone_hp)
		left -= blocked
		stone.stone_hp -= blocked
		if stone.stone_hp<=0:
			floods.erase(stone)
	var blood := minf(left, blood_shield)
	blood_shield -= blood
	var wound:=maxf(0,left-blood)
	blocked+=earth
	var turned:=wound if Catalog.Program.Vigil.turn(self,wound,blocked+blood,caster,proof,ticket) else 0.0
	health = maxf(0, health - (wound-turned))
	blood_book.record(caster,before_hp-health,clock,ticket)
	recent_hits.push_front({"source":source,"at":floori(clampf(ROUND-remaining,0,ROUND)),"guard":amount*guard+braced,"stone":blocked,"blood":blood,"lost":before_hp-health,"lethal":health<=0})
	if turned>0:recent_hits[0].light=turned
	if recent_hits.size()>LogisticsSave.HIT_LIMIT:
		recent_hits.pop_back()
	var absorbed := blocked+blood
	impact_dir = Vector2.ZERO if origin==Vector2.INF else (project(player)-project(origin)).normalized()
	flinch = FLINCH_SPAN if health<before_hp else 0.0
	if absorbed > 0:
		shield_flash = 0.24
		stone_flared = blocked>0
		blood_flared = blood>0
		if stone_flared:
			hit_label("stone_block",player+Vector2(-13,-17),blocked,Color("#f3cc94"),"石盾 ")
		if blood_flared:
			hit_label("blood_block",player+Vector2(10,-8),blood,Color("#ffabb6"),"血盾 ")
	if health < before_hp:
		hit_label("hero",player+Vector2(8,0),before_hp-health,Color("#ff9489"),"-")
	hurt = 0.6
	heal_wait = 5.0
	cue("block" if (absorbed>0 or braced>0) and is_equal_approx(health,before_hp) else "hurt")
	if extraction > 0:
		cancel_extraction("受到攻击")
	afterlight.record(self,before_hp-health,blocked+blood,origin)
	if health<before_hp:tick_voyage(0.0,true)
	if turned>0:
		restore_health(turned,"vigil")
		cue("明")

func flash_afterlight() -> void:
	var points:=PackedVector2Array([player])
	arcs.append({"afterlight":true,"points":points,"ttl":0.7})
	if coop.active:coop.apex_effect("afterlight",points)

func tick_beacon(lamp: Dictionary, dt: float) -> bool:
	var rule := Details.BEACON
	var due: float = lamp.timer
	var rank:int=lamp.get("lamp_rank",1)
	var f:Array=Catalog.Program.Lamp.FORMS.get(rank,[])
	if rank in [6,9] and lamp.lock>=0:
		var reach:float=Catalog.Program.Lamp.LOCK_REACH if rank==9 else lamp.r
		if not enemies.any(func(e):return e.id==lamp.lock and e.hp>0 and unobstructed(lamp.p,e.p,reach)):
			lamp.lock=-1
			lamp.stack=0
	# Expiry wins at the exact endpoint; an idle wick stays ready without banking strikes.
	while due<=dt and due<lamp.ttl and lamp.charges>0:
		var pulse:Dictionary
		if rank>1:pulse=Catalog.Program.Lamp.plan(self,lamp)
		else:
			var foe:=nearest_living(lamp.p,lamp.r,[])
			pulse={"hits":[] if foe.is_empty() else [foe],"end":foe.get("p",lamp.p)}
		if pulse.hits.is_empty():
			due = dt
			break
		if rank in [6,9]:
			lamp.stack=mini(3 if rank==9 else 2,lamp.stack+1) if lamp.lock==pulse.lock else 0
			lamp.lock=pulse.lock
		var hit:float=f[5]*(1<<int(lamp.stack))*lamp.power if rank>1 else rule.damage
		for foe in pulse.hits:damage_enemy(foe,hit)
		var beam:=PackedVector2Array([lamp.p,pulse.end])
		if rank>1 and coop.active:coop.apex_effect("sun_lock",beam,lamp.stack)
		lamp.charges -= 1
		if dt-due<rule.flash:
			arcs.append({"points":beam,"ttl":rule.flash+due,"color":lamp.color,"sunbeam":true,"stack":lamp.get("stack",0),"lit":pulse.hits.map(func(e):return e.p) if rank>1 else []})
			if player.distance_squared_to(lamp.p)<180*180:
				cue("wick")
		due += float(f[4]) if rank>1 else rule.period
	lamp.timer = maxf(0,due-dt)
	lamp.ttl -= dt
	return lamp.charges==0 or lamp.ttl<=0

func steer_shot(shot: Dictionary, dt: float) -> void:
	steer_in_scene(shot,dt,props,walls)

func steer_in_scene(shot: Dictionary, dt: float, scenery: Array, tiles: Array) -> void:
	var closest := Cultivation.SEEK_RADIUS
	var wanted := Vector2.ZERO
	for e in enemies:
		var distance: float = shot.p.distance_to(e.p)
		if e.hp<=0 or distance<=0 or distance>closest or shot.hit.has(e.id):
			continue
		var dir: Vector2 = shot.p.direction_to(e.p)
		if distance>=1 and trace_candidates(shot.p,dir,distance,0,0,{},scenery,tiles).end.distance_to(e.p)>1:
			continue
		closest = distance
		wanted = dir
	if wanted!=Vector2.ZERO:
		var angle: float = shot.dir.angle_to(wanted)
		shot.dir = shot.dir.rotated(clampf(angle,-Cultivation.TURN_RATE*dt,Cultivation.TURN_RATE*dt))

func tick_effects(dt: float) -> void:
	for i in range(shot_marks.size()-1,-1,-1):
		shot_marks[i].age += dt
		if shot_marks[i].age>=0.20:
			shot_marks.remove_at(i)
	for i in range(defeats.size()-1,-1,-1):
		defeats[i].age += dt
		if defeats[i].age>=defeats[i].span:
			defeats.remove_at(i)
	for i in range(hit_labels.size()-1,-1,-1):
		hit_labels[i].age += dt
		if hit_labels[i].age >= HIT_TIME:
			hit_labels.remove_at(i)
	tick_links(dt)
	var healing_time := 0.0
	var water_time := 0.0
	for f in floods:
		if f.get("heal",false) and player.distance_squared_to(f.p)<f.r*f.r:
			healing_time = maxf(healing_time,minf(f.ttl,dt))
			if f.get("element","")=="水":
				water_time = maxf(water_time,minf(f.ttl,dt))
	var before_flow := health
	restore_health(4.0*healing_time)
	well_glow = maxf(0,well_glow-dt)
	if health>before_flow and water_time>0:
		well_glow = maxf(well_glow,RECOVER_SPAN-(dt-water_time))
	passive_proc_wait = maxf(0.0, passive_proc_wait - dt)
	for index in anchors.keys():
		if anchors[index].get("span",ANCHOR_TIME)<0:continue
		anchors[index].ttl -= dt
		if anchors[index].ttl <= 0:
			anchors.erase(index)
	for i in range(echoes.size() - 1, -1, -1):
		var echo := echoes[i]
		echo.delay -= dt
		if echo.delay <= 0:
			if echo.has("rewind_unit"):
				var unit: Dictionary = echo.rewind_unit
				if unit.hp > 0 and not collision(echo.p, 7) and player.distance_to(echo.p) >= 14 and not enemies.any(func(other): return other.id != unit.id and other.hp > 0 and other.p.distance_to(echo.p) < 12):
					unit.p = echo.p
					burst(echo.p, echo.color, 8, 35)
				echoes.remove_at(i)
				continue
			emit_payload(echo.op, player if echo.follow else echo.p, echo.color, Catalog.Program.ORBIT_RADIUS if echo.follow else Catalog.Program.PULSE_RADIUS)
			echo.count -= 1
			echo.delay = Catalog.Program.PULSE_PERIOD
			if echo.count == 0:
				echoes.remove_at(i)
	for i in range(discs.size()-1,-1,-1):
		if advance_disc(discs[i],dt):
			discs.remove_at(i)
	for i in range(shots.size() - 1, -1, -1):
		var shot := shots[i]
		if shot.age<=0:
			shots.remove_at(i)
			continue
		var step := SHOT_SPEED*minf(dt,shot.age)
		if step>0 and not shot.has("bend") and (shot.seeks if shot.get("cosmetic",false) or shot.get("basic",false) else trained("homing")):
			steer_shot(shot,minf(dt,shot.age))
		shot.age -= dt
		if step<=0:
			continue
		if travel_shot(shot,step):
			shots.remove_at(i)
		elif shot.age <= 0.0:
			burst(shot.p,shot.color,2,44)
			shots.remove_at(i)
		elif rng.randf() < 0.8:
			burst(shot.p, shot.color, 1, 16)
	for i in range(repeat_casts.size()-1,-1,-1):
		var repeat := repeat_casts[i]
		repeat.left -= dt
		if repeat.left<=0:
			repeat_casts.remove_at(i)
			cast(repeat.slot,repeat.target,repeat.item,repeat.get("focus",0.0))
	for i in range(walls.size() - 1, -1, -1):
		var wall := walls[i]
		wall.ttl -= dt
		if wall.ttl <= 0.0 or wall.hp <= 0.0:
			walls.remove_at(i)
			nav_dirty = true
			burst(wall.box.get_center(), Color("#cfaa78"), 20, 75)
	var fire_mines:Array=[]
	for i in range(floods.size() - 1, -1, -1):
		var field := floods[i]
		if field.has("ember"):
			fire_mines.append(field)
			continue
		if field.has("spring_rank"):
			if Catalog.Program.Spring.advance(self,field,dt):floods.remove_at(i)
			continue
		if field.has("channel"):
			if Catalog.Program.Channel.advance(self,field,dt):floods.remove_at(i)
			continue
		if field.has("lanes"):
			if advance_wave(field,dt):
				floods.remove_at(i)
			continue
		if field.get("deployable","")=="beacon":
			if tick_beacon(field,dt):
				floods.remove_at(i)
			continue
		field.ttl -= dt
		if field.has("picked"):
			if field.get("crop",1)==1:harvest_buds(field)
			if Crop.empty(field) or field.ttl<=0:
				floods.remove_at(i)
			continue
		if field.ttl <= 0.0:
			if field.get("hostile",false) and not field.get("blast",false):
				if field.has("draft"):feather_landing(field,[feather.circle(field.p,field.r)],field.origin,player.distance_to(field.p)>field.r)
				if player.distance_to(field.p)<=field.r and hurt<=0:
					hit_player(15,field.p,Hud.FOE_NAMES[2]+" · 焰弹",field.get("caster",-1))
				field.blast = true
				field.ttl += EMBER_FLASH
				if player.distance_squared_to(field.p)<160*160:
					cue("ember_impact")
				if field.ttl>0:
					continue
			floods.remove_at(i)
			continue
		var device: String = field.get("deployable", "")
		if device=="mine":
			var rules:Dictionary=field.seal_spec.program
			if rules.has("coil"):
				if rules.coil==8:continue
				var pattern:=Catalog.Program.Coil.plan(enemies,field.p,rules.coil)
				if not pattern.hits.is_empty():
					floods.remove_at(i)
					fire_coil(field,pattern)
				continue
			var lit:bool=field.get("lit",false)
			var targets := mine_targets(field.p,field.element,rules,lit)
			if targets.is_empty() and not lit:
				continue
			floods.remove_at(i)
			discharge(field.p,targets,Details.COIL_BASE,field.power,field.color)
			if player.distance_squared_to(field.p)<180*180:
				cue("coil_trip")
			execute_upgrades(field.seal_spec,field.p,field.p,field.cast_dir)
			continue
	if not fire_mines.is_empty():Catalog.Program.Cinder.advance(self,fire_mines,dt)
	for i in range(particles.size() - 1, -1, -1):
		var bit := particles[i]
		bit.age -= dt
		bit.p += bit.d * dt
		if bit.age <= 0:
			particles.remove_at(i)
	for i in range(arcs.size() - 1, -1, -1):
		arcs[i].ttl -= dt
		if arcs[i].ttl <= 0.0 or (arcs[i].has("wick") and not Catalog.Program.Cinder.clear_line(self,arcs[i].points[0],arcs[i].points[1])):
			arcs.remove_at(i)

func burst_cinder(field:Dictionary,remaining:float,ends:Array)->void:
	var rules:Dictionary=field.seal_spec.program
	var radius:float=rules.get("blast",Details.EMBER_MINE_RADIUS)
	var base:float=rules.get("hit",Details.BASE_HIT[22])+clampf(rules.get("life",Details.MINE_LIFE)-remaining,0,3)*rules.get("heat_rate",0)
	for foe in mine_targets(field.p,"火",rules,true):damage_enemy(foe,base*field.power)
	for prop in props.duplicate():
		if prop.has("hp") and field.p.distance_squared_to(prop.p)<=radius*radius:damage_prop(prop,base*field.power)
	var ash:={"p":field.p,"r":radius,"scorch":true,"slow":1.0,"color":field.color,"ttl":SCORCH_SPAN}
	if field.ember>=8:ash.kiln=clampf((rules.life-remaining)/3,0,1)
	floods.append(ash)
	if coop.active:
		var msg:={"t":"cinder_fx","p":[field.p.x,field.p.y],"r":radius}
		if field.has("coal"):msg.coal=field.coal
		if not ends.is_empty():msg.wicks=ends
		coop.send(msg)
	if player.distance_squared_to(field.p)<180*180:cue("cinder_trip")
	execute_upgrades(field.seal_spec,field.p,field.p,field.cast_dir)

func feather_landing(owner:Dictionary,areas:Array,caster:Vector2,miss:bool)->void:
	var trail:PackedVector2Array=owner.get("draft",{}).get("trail",PackedVector2Array())
	var gain:=feather.settle(self,owner,areas,caster,miss)
	if gain>0:
		for i in range(hit_labels.size()-1,-1,-1):
			if hit_labels[i].key=="borrow_wind":hit_labels.remove_at(i)
		hit_label("borrow_wind",player+Vector2(0,-5),feather.reserve,Color("#c1f2de"),"借风 ")
		arcs.append({"feather":true,"points":trail,"ttl":.48,"foot":player})
		if coop.active and not trail.is_empty():coop.apex_effect("borrow_wind",PackedVector2Array([trail[-1],player]),feather.rank)
		cue("风")

func drink_spring(offer:float,source:Vector2)->float:
	if offer<=0 or health<=0:return 0.0
	var before:=health
	restore_health(offer)
	var gain:=health-before
	if gain>0:
		well_glow=RECOVER_SPAN
		spring_flow(source,player,gain,"spring")
	return gain

func spring_flow(source:Vector2,foot:Vector2,gain:float,key:String)->void:
	hit_label(key,foot,gain,Color("#93ebe1"),"泉水 +")
	arcs.append({"spring":true,"points":PackedVector2Array([source,foot]),"ttl":.4})

func burst(at: Vector2, color: Color, count: int, speed: float) -> void:
	for i in count:
		var t := rng.randf_range(0.18, 0.56)
		particles.append({"p": at, "d": Vector2.from_angle(rng.randf_range(0, TAU)) * rng.randf_range(8, speed), "age": t, "max": t, "color": color})

func make_audio() -> void:
	var voices := {}
	for key in Sound.VOICES:
		voices[key] = Sound.voice(key)
	for id in Catalog.FUSION_CATALYST:
		var spec := Catalog.describe({"id":id,"rank":2})
		if not voices.has(spec.element_name):
			voices[spec.element_name] = Sound.cast_clip(spec.elements,voices)
	for key in voices:
		var sound := AudioStreamPlayer.new()
		sound.bus = &"Effects"
		sound.stream = voices[key]
		sound.volume_db = -10 if not str(key).begins_with("alarm_") else -13
		sound.max_polyphony = 2
		add_child(sound)
		audio_players[key] = sound

func cue(id: String) -> void:
	var sound: AudioStreamPlayer = audio_players.get(id)
	if sound != null:
		sound.play()
