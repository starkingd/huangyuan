extends "res://art/battle_stage.gd"

# Same proportions, mesh buffers and joints as combat, without loading terrain or a second game.
const ANGLES := [.49,.85,.23]
var target := .49
var clock := 0.
var previous_role := -1
var change := 0.

func mount() -> void:
	own_world_3d=true
	transparent_bg=true
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(eye)
	eye.current=true
	eye.environment=Environment.new()
	eye.environment.background_mode=Environment.BG_COLOR
	eye.environment.background_color=Color(0,0,0,0)
	eye.set_orthogonal(53.,.1,250.)
	eye.rotation.x=-.146
	eye.position=Vector3(3.35,16.45,0)+eye.basis.z*108.
	stock=Theatre.make_stock()
	actor.setup(self)

func turn(amount:float) -> void:
	target=wrapf(target+amount*.018,-PI,PI)

func animate(dt:float,role:int,quality:bool) -> void:
	var extent:=get_window().size
	var edge:=clampi(roundi(minf(extent.x*(270./480.),extent.y)),480,1040 if quality else 620)
	if edge!=size.x or high_detail!=quality:
		high_detail=quality
		size=Vector2i.ONE*edge
		msaa_3d=Viewport.MSAA_4X if quality else Viewport.MSAA_2X
	if previous_role!=role:
		target=ANGLES[role]
		if previous_role==-1:heading=target
		else:change=.52
		previous_role=role
	clock+=dt
	change=maxf(change-dt,0.)
	var old:=heading
	heading=lerp_angle(heading,target,1.-exp(-dt*13.))
	eye.position.x=3.76*sin(heading+1.19)
	actor.turn=lerpf(actor.turn,clampf(angle_difference(old,heading)/maxf(.001,dt)*.068,-.8,.8),1.-exp(-dt*7.))
	var salute:=.36*sin(PI*change/.52)
	actor.pose(Vector3.ZERO,clock,heading+.051*sin(.85*clock),0.,0.,0.,0,0.,0.,"conduct",salute)
	flush_instances()
