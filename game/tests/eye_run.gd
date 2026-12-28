extends Node

# The test window runs offscreen: substitute only the cursor, not the draw path.
class TestWeapon extends "res://basic_attack.gd":
	var cursor:=Vector2.ZERO
	var frames:=0
	func draw_aim(art,_pointer:Vector2)->void:
		frames+=1
		super.draw_aim(art,cursor)

func _ready() -> void:
	var g=preload("res://game.gd").new()
	var weapon:=TestWeapon.new()
	g.basic=weapon
	g.profile_path="user://overhead-test-%d.cfg"%OS.get_process_id()
	var local := ConfigFile.new()
	local.set_value("controls","fullscreen",false)
	local.set_value("controls","lock_mouse",false)
	local.save(g.profile_path+".audio")
	add_child(g)
	g.mix_panel.enabled=false
	g.mix_panel.saved_controls[1]=false
	g.mix_panel.saved_modes.fill(false)
	get_window().mode=Window.MODE_WINDOWED
	get_window().size=Vector2i(1280,720)
	if DisplayServer.get_name()!="headless":
		g.logistics.chart.open(true)
		for j in 4:await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://build/equipment.png")
		g.logistics.chart.close(false)
	var kit:Array[Dictionary]=[g.Catalog.node_item(6,9,1),g.Catalog.node_item(6,9,0),g.Catalog.node_item(8,4,0)]
	for index in 3:
		g.chosen_map=index
		g.start_round(kit,{}, {})
		await get_tree().process_frame
		await get_tree().process_frame
		if DisplayServer.get_name()!="headless":
			assert(g.art.stage.paper!=null and g.art.stage.cache.has("foldgate") and g.art.stage.cache.has("visage") and g.art.stage.cache.has("longhair"))
			for i in 56:await get_tree().process_frame
		assert(g.art.get_parent()==g and g.art.visible and g.view_turn==0)
		var start:Vector2=g.player
		var point:Vector2=g.screen_point(start)+Vector2(24,6)
		g.steer_input(point,true)
		g.steer_input(point,false)
		assert(g.move_goal.is_equal_approx(g.unproject(point+g.camera.round())))
		g.advance_movement(.04)
		assert(g.player.distance_to(start)>0)
		g.handle_key(KEY_W,false,true,point)
		assert(g.selected==1)
		g.player=g.CAMPS[0]-Vector2(70,0)
		g.basic.kind=[0,1,2][index]
		g.camera=g.clamp_camera(g.player)
		g.handle_key(KEY_Q,false,false,g.screen_point(g.CAMPS[0]))
		assert(not g.swords.planted.is_empty())
		for i in 16:await get_tree().process_frame
		if DisplayServer.get_name()!="headless":
			await RenderingServer.frame_post_draw
			var stage=g.art.stage
			for offset in [Vector2.ZERO,Vector2(72,40),Vector2(-115,-62)]:
				var at:Vector2=g.player+offset
				var pixel:Vector2=stage.eye.unproject_position(stage.to_world(at))*g.SIZE/Vector2(stage.size)
				assert(pixel.distance_to(g.screen_point(at))<1.,"Orthographic model and mouse target differ")
			get_viewport().get_texture().get_image().save_png("res://build/overhead-%d.png"%index)
	if DisplayServer.get_name()!="headless":
		g.chosen_map=0
		for kind in 4:
			g.start_round(kit,{}, {})
			g.art.round_started-=2.
			g.enemies.resize(1)
			var foe:Dictionary=g.enemies[0]
			foe.p=g.player+Vector2(28 if kind in [0,3] else 96,12)
			foe.hp=400
			foe.max_hp=400
			g.basic.kind=kind
			g.notice_time=0.
			var tree:Dictionary=g.forest.plant(g,1,g.player+Vector2(-50,32),"")
			g.forest.wake(g,tree,"")
			var pointer:Vector2=g.screen_point(foe.p)
			weapon.cursor=pointer
			weapon.frames=0
			g.handle_key(KEY_A)
			assert(g.basic.aiming and g.basic.remaining==0.)
			for j in 5:await get_tree().process_frame
			await RenderingServer.frame_post_draw
			assert(weapon.frames>0 and weapon.available(g) and g.world_pointer_at(pointer),"Weapon targeting was not rendered")
			get_viewport().get_texture().get_image().save_png("res://build/attack-aim-%d.png"%kind)
			g.forest.command(g,pointer,true)
			var click:=InputEventMouseButton.new()
			click.position=g.get_canvas_transform()*pointer
			click.button_index=MOUSE_BUTTON_LEFT
			click.pressed=true
			g._input(click)
			click.pressed=false
			g._input(click)
			var release:=InputEventKey.new()
			release.physical_keycode=KEY_A
			g._input(release)
			assert(g.basic.remaining>0)
			for j in 7:await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("res://build/combat-%d.png"%kind)
	print("Overhead view, movement, W selection and sword rain passed on three maps")
	get_tree().quit()
