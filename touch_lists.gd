extends RefCounted

const SLOP := 5.0 # Logical canvas units, independent of screen DPI or orientation.
const TAP_SLOP := 9.0
var finger := -1
var origin := Vector2.ZERO
var last := Vector2.ZERO
var region := ""
var scene := ""
var moved := false
var horizontal := false
var remainder := 0.0
var paged := false
var pressed_at := 0
var loot := {}

func reset() -> void:
	finger = -1
	region = ""
	loot = {}

func region_at(g, p: Vector2) -> String:
	if g.state=="logistics":
		return g.logistics.touch_region(p)
	if g.state=="abandon":
		return "exit" if g.Hud.EXIT_ROWS.has_point(p) else "menu"
	if g.state=="play" and g.pickup_drag.is_empty() and g.action_finger<0 and g.inventory.drag_from<0:
		if g.inventory_open and g.inventory.notes_open:
			return "notes" if g.inventory.NOTE_BOX.has_point(p) else ""
		if not g.inventory.mobile_info and g.ground_list_rect().has_point(p) and not g.nearby_at(p).is_empty():
			return "ground"
	return ""

func handle(g, event: InputEvent, p: Vector2) -> bool:
	if event is InputEventScreenTouch and event.pressed:
		if region!="" and finger==event.index:
			if region=="drag_loot":g.pickup_drag={}
			reset()
		if region!="":
			return g.contact_id(event)!=g.stick_finger and not (g.state=="play" and g.stick_surface(p))
		var found := region_at(g,p)
		if found=="":
			return false
		finger = event.index
		scene = g.state
		region = found
		origin = p
		last = p
		moved = false
		paged = false
		remainder = 0
		pressed_at = Time.get_ticks_msec()
		loot = g.nearby_at(p) if found=="ground" else (g.logistics.item_at_row(p) if found=="vault" else {})
		return true
	if region=="" or event.index!=finger:
		return false
	if scene!=g.state or (event is InputEventScreenTouch and event.canceled):
		if region=="drag_loot":
			g.pickup_drag = {}
		reset()
		return true
	var travel := p-origin
	if not moved and travel.length()>=(TAP_SLOP if scene=="logistics" else SLOP):
		moved = true
		horizontal = absf(travel.x)>absf(travel.y)
		if region=="vault" and horizontal and travel.x<0 and g.logistics.mode in [0,1] and not loot.is_empty():
			region="drag_vault"
		if region=="ground":
			var rect: Rect2 = g.ground_list_rect()
			if horizontal or g.nearby_drops().size()<=floori(rect.size.y/16):
				region = "drag_loot"
				if g.can_take_drop(loot):
					g.pickup_drag = loot
					g.cancel_pending_input()
					g.waypoints.clear()
	if moved:
		scroll(g,p)
		last = p
	if event is InputEventScreenTouch:
		var inspect := region=="vault" and not moved and Time.get_ticks_msec()-pressed_at>=400
		var tap := not moved and not inspect
		var transfer := region=="drag_loot"
		var vault_drop:=region=="drag_vault"
		var grabbed:=loot
		var ground := region=="ground"
		reset()
		if inspect:
			var ui = g.logistics
			if not grabbed.is_empty():
				ui.mobile_detail = grabbed
				ui.search.release_focus()
		elif vault_drop:
			var slot:int=g.logistics.target_slot(p)
			if slot>=0:g.logistics.put_touch_item(slot,grabbed.uid)
		elif transfer:
			g.touch_pointer(p,false)
		elif tap:
			g.touch_pointer(origin if scene=="logistics" else p,true)
			if ground:
				g.touch_pointer(p,false)
	return true

func scroll(g, p: Vector2) -> void:
	var ui = g.logistics
	if region=="track":
		var available := maxi(0,ui.visible_items().size()-ui.rows_shown())
		ui.offset = roundi(clampf((p.y-ui.ROWS.position.y)/ui.ROWS.size.y,0,1)*available)
		return
	if region in ["manual","ready","tree"] and not (region=="tree" and ui.zoom_book and not horizontal):
		var distance := (origin.x-p.x) if horizontal else (origin.y-p.y)
		if not paged and absf(distance)>=14:
			paged = true
			var direction := int(signf(distance))
			match region:
				"manual": ui.library.turn(direction)
				"ready": ui.step_ready(direction)
				"tree": ui.turn_book(direction)
		return
	if horizontal or region in ["menu","drag_loot","drag_vault"]:
		return
	var height := 20.0
	match region:
		"vault": height = ui.row_height()
		"ground","tree","notes": height = 16
		"report","exit": height = 18
	remainder += last.y-p.y
	var rows := int(remainder/height)
	if rows==0:
		return
	remainder -= rows*height
	match region:
		"vault": ui.offset = clampi(ui.offset+rows,0,maxi(0,ui.visible_items().size()-ui.rows_shown()))
		"tree": ui.book_center = clampf(ui.book_center+rows/27.0,0.07,0.93)
		"ground": g.ground_offset = clampi(g.ground_offset+rows,0,maxi(0,g.nearby_drops().size()-floori(g.ground_list_rect().size.y/16)))
		"exit": g.scroll_exit(rows)
		"notes": g.inventory.scroll_notes(rows)
		"report":
			for i in absi(rows):
				ui.report_click(origin,MOUSE_BUTTON_WHEEL_DOWN if rows>0 else MOUSE_BUTTON_WHEEL_UP)
