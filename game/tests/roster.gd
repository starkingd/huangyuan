extends Node

func _ready() -> void:
	var g=preload("res://game.gd").new()
	g.profile_path="user://roster-test-%d.cfg"%OS.get_process_id()
	add_child(g)
	g.mix_panel.enabled=false
	get_window().mode=Window.MODE_WINDOWED
	get_window().size=Vector2i(1280,720)
	var kit:Array[Dictionary]=[g.seal(0),g.seal(1),g.seal(2)]
	g.start_round(kit,{}, {})
	await get_tree().process_frame
	g.set_process(false)
	g.logistics.hide()
	g.art.show()
	g.hud.hide()
	var template:Dictionary=g.enemies.front()
	g.enemies.clear()
	g.props.clear()
	g.chests.clear()
	g.player=g.SPAWN
	g.camera=g.clamp_camera(g.player)
	var kinds:Array=g.Hud.FOE_NAMES+["lord"]+g.BiomeFoes.FORMS.keys()
	for i in kinds.size():
		var unit:=template.duplicate(true)
		unit.id=i
		unit.kind=i if i<14 else 0
		unit.boss=kinds[i] in ["lord","caldera","ferryman"]
		unit.charge=0
		if i>=15:g.BiomeFoes.assign(unit,kinds[i])
		var point:=Vector2(60+60*(i%7),55+66*(i/7))
		unit.p=g.unproject(point+g.camera.round())
		g.enemies.append(unit)
	for i in 5:
		g.clock+=.016
		g.art.refresh_stage()
		g.art.queue_redraw()
		await RenderingServer.frame_post_draw
	var frame:=get_viewport().get_texture().get_image()
	assert(g.art.stage.models.size()>=21 and g.art.visible and not g.logistics.visible)
	frame.save_png("res://build/overhead-roster.png")
	print("Rendered ",kinds.size()," overhead enemies")
	get_tree().quit()
