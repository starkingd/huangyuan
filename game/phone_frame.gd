extends Node

const BASE := Vector2(480,270)
var active := false
var turned := false
var bounds := Rect2(Vector2.ZERO,BASE)
var safe_bounds := Rect2(Vector2.ZERO,BASE)
var refreshing := false
var frame_changed:JavaScriptObject

func _ready() -> void:
	active = OS.has_feature("web") and bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 0 || matchMedia('(pointer: coarse)').matches || ('ontouchstart' in window)"))
	if active:
		frame_changed=JavaScriptBridge.create_callback(func(_args): refresh())
		JavaScriptBridge.get_interface("window").elementalFrameChanged=frame_changed
		get_window().size_changed.connect(refresh)
		refresh()

func refresh() -> void:
	if refreshing:
		return
	refreshing = true
	var window := get_window()
	turned = window.size.y>window.size.x
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	window.content_scale_size = Vector2i(270,480) if turned else Vector2i(480,270)
	var size := window.get_visible_rect().size
	var screen:=Rect2(Vector2.ZERO,size)
	var safe:=screen
	var browser:=JavaScriptBridge.get_interface("window")
	if browser.elementalSafeFrame!=null:
		var edges:JavaScriptObject=browser.elementalSafeFrame()
		var from:=Vector2(edges.left,edges.top)*size
		var to:=Vector2(edges.right,edges.bottom)*size
		if to.x>from.x and to.y>from.y:safe=Rect2(from,to-from)
	var view:=fit_frame(size,safe,turned)
	var inverse:=view.affine_inverse()
	bounds=inverse*screen
	safe_bounds=inverse*safe
	window.canvas_transform=view
	refreshing = false

static func fit_frame(size:Vector2,safe:Rect2,rotate:bool)->Transform2D:
	var turn:=Transform2D(Vector2.DOWN,Vector2.LEFT,Vector2(size.x,0)) if rotate else Transform2D.IDENTITY
	var area:Rect2=turn.affine_inverse()*safe
	var zoom:=minf(area.size.x/BASE.x,area.size.y/BASE.y)
	var origin:=area.get_center()-BASE*zoom*.5
	return turn*Transform2D(Vector2.RIGHT*zoom,Vector2.DOWN*zoom,origin)

func extend(rect: Rect2) -> Rect2:
	return rect.grow_individual(-bounds.position.x,-bounds.position.y,bounds.end.x-BASE.x,bounds.end.y-BASE.y)

func thumb_margin() -> float:
	return maxf(0,-safe_bounds.position.x-24)
