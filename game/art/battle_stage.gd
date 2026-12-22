extends SubViewport

const Guard = preload("res://art/guard_model.gd")
const CEL = preload("res://art/cel.gdshader")
const UP := Vector3.UP
var eye := Camera3D.new()
var models := {}
var cache := {}
var materials := {}
var groups := {}
var trees:Array[Sprite3D]=[]
var tree_count:=0
var used := {}
var elapsed := 0.0
var view
var g
const SCENERY:=preload("res://art/sprites.png")

func setup(sight) -> void:
	view=sight
	g=sight.game
	own_world_3d=true
	transparent_bg=true
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(eye)
	eye.current=true
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color(0,0,0,0)
	eye.environment=env
	make_sword()
	preload("res://art/relic_meshes.gd").bake(cache)

func material_for(tint:Color,glow:=false,flash:=false) -> ShaderMaterial:
	var key:=str(tint.to_rgba32())+str(glow)+str(flash)
	if not materials.has(key):
		var m:=ShaderMaterial.new()
		m.shader=CEL
		m.set_shader_parameter("patina",preload("res://art/gravel.png"))
		m.set_shader_parameter("tint",tint)
		m.set_shader_parameter("glow",1.0 if glow else 0.0)
		m.set_shader_parameter("flash",1.0 if flash else 0.0)
		materials[key]=m
	return materials[key]

func make_sword() -> void:
	# Long axis +Y, sharpened diamond section, separate facets on both sides.
	var tool:=Guard.new()
	tool.builder=SurfaceTool.new()
	tool.builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.band(Vector3(0,-1,0),Vector3(1.92,12,.78),Color("#dcefff"),.73,Vector3.ZERO,4)
	tool.band(Vector3(0,4.4,0),Vector3(1.36,3.1,.68),Color.WHITE,.025,Vector3.ZERO,4)
	tool.band(Vector3(0,-6.2,0),Vector3(5,.7,1.4),Color("#e7b666"))
	tool.band(Vector3(0,-7.8,0),Vector3(.68,3,.68),Color("#4b2830"))
	tool.band(Vector3(0,-9.4,0),Vector3(1.2,.9,1.2),Color("#ffda7d"))
	for s in [-1,1]:
		tool.band(Vector3(s*1.9,-5.9,0),Vector3(.8,1.6,1),Color("#ffc76c"),.23,Vector3(s,0,0))
	cache.sword=tool.builder.commit()
	tool.free()
	var shard:=CylinderMesh.new()
	shard.radial_segments=6
	shard.rings=0
	shard.top_radius=.005
	shard.bottom_radius=.5
	shard.height=1
	cache.spark=shard
	var orb:=SphereMesh.new()
	orb.radial_segments=16
	orb.rings=8
	cache.orb=orb
	var torus:=TorusMesh.new()
	torus.rings=40
	torus.ring_segments=5
	torus.inner_radius=.94
	torus.outer_radius=1.0
	cache.ring=torus
	cache.wall=BoxMesh.new()

func to_world(p:Vector2,h:float=0.0) -> Vector3:
	return Vector3(p.x,h,p.y)

func on_stage(p:Vector2,r:=26.0) -> bool:
	return PhoneFrame.bounds.grow(r+14).has_point(g.screen_point(p))

# Reuse instance buffers; each material/shape combination costs one draw call.
func instance(kind:String,tint:Color,pos:Vector3,basis3:Basis,glow:=false) -> void:
	var key:=kind+str(tint.to_rgba32())+str(glow)
	if not groups.has(key):
		var node:=MultiMeshInstance3D.new()
		var buffer:=MultiMesh.new()
		buffer.transform_format=MultiMesh.TRANSFORM_3D
		buffer.mesh=cache[kind]
		buffer.instance_count=32
		node.multimesh=buffer
		node.material_override=material_for(tint,glow)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
		groups[key]=buffer
	var batch:MultiMesh=groups[key]
	var index:int=used.get(key,0)
	if index>=batch.instance_count:
		var previous:=batch.buffer
		batch.instance_count*=2
		previous.resize(batch.instance_count*12)
		batch.buffer=previous
	batch.set_instance_transform(index,Transform3D(basis3,pos))
	used[key]=index+1

func streak(a:Vector3,b:Vector3,width:float,c:Color) -> void:
	var length:=a.distance_to(b)
	if length<.01:return
	var rotation3:=Basis(Quaternion(UP,a.direction_to(b)))
	instance("spark",c,(a+b)*.5,rotation3*Basis.from_scale(Vector3(width,length,width)),true)

func sync_guard(e:Dictionary,dt:float) -> void:
	var key:int=e.id
	var style:=3 if e.get("boss",false) else int([0,2,1,1,0,2,1,0,1,1,1,2,0,0][e.kind])
	if e.get("species","") in ["bell","needle"]:style=1
	if e.get("species","")=="auger":style=2
	var tint:Color=view.foe_color(e).lightened(.62)
	if e.get("field_status","")=="冻结":tint=Color("#75ceff")
	var mat:=material_for(tint,false,e.flash>0)
	var role:String=e.get("species","lord" if style==3 else Guard.ROLES[e.kind])
	if not models.has(key) or models[key].role!=role:
		if models.has(key):models[key].queue_free()
		var guard:=Guard.new()
		add_child(guard)
		guard.setup(style,role,cache,mat)
		models[key]=guard
	var rig:Guard=models[key]
	rig.visible=true
	if rig.joints.body0.material_override!=mat:
		for part in rig.joints.values():part.material_override=mat
	var windup:Dictionary=g.hud.foe_windup(e)
	rig.animate(e,g.clock,dt,windup)
	if not windup.is_empty():
		var pulse:float=.5+windup.progress*1.6
		for hand in ["fist1","fist-1"]:
			var at:Vector3=rig.joints[hand].to_global(Vector3(0,-6,3))
			instance("ring",view.foe_color(e).lightened(.25),at,Basis(UP,g.clock*5)*Basis(Vector3.RIGHT,.95)*(2+pulse),true)
			instance("orb",Color("#fff7bd"),at,Basis.IDENTITY*pulse,true)

func draw_swords(t:float) -> void:
	for s in g.swords.planted:
		if s.age<-.42 or not on_stage(s.p):continue
		var h:=maxf(0,-s.age*195)
		var pos:=to_world(s.p,5+h)
		var rot:=Basis(Vector3.BACK,PI+.16)*Basis(UP,s.p.x)
		instance("sword",Color.WHITE,pos,rot,true)
		if s.age<0:streak(pos,pos+UP*23,1.35,Color("#ffe7a6"))
		elif s.age<.35:
			var scale3:Vector3=Vector3.ONE*(1+s.age*29)
			instance("ring",Color("#ffbf45"),to_world(s.p,.45),Basis.from_scale(scale3),true)
	for dragon in g.swords.dragons.values():
		for i in dragon.blades.size():
			var p:Vector2=dragon.blades[i]
			if not on_stage(p):continue
			var link:=ceili(i/2.0)
			var axis:Vector2=dragon.heading
			if link>0:axis=dragon.spine[link].direction_to(dragon.spine[link-1])
			if axis==Vector2.ZERO:axis=dragon.heading
			if i>0:axis=axis.rotated(.56 if i%2==0 else -.56)
			var dir:=to_world(axis,.15*cos(t*8-link*.6)).normalized()
			var pos:=to_world(p,12+sin(t*8-link*.6)*2)
			var k:=1.
			instance("sword",Color.WHITE,pos,Basis(Quaternion(UP,dir))*Basis(UP,t*3+i)*(.94 if i==0 else .75)*k,true)
			streak(pos-dir*6*k,pos-dir*17*k,.42*k,Color("#ffd78c"))

func vortex(p:Vector2,r:float,t:float) -> void:
	if not on_stage(p):return
	var c:=to_world(p,14)
	var radius:=4+r*.09
	instance("orb",Color("#0e0a22"),c,Basis.from_scale(Vector3.ONE*radius*2),true)
	for i in 3:
		var tilt:=Basis(UP,t*.8+i*1.9)*Basis(Vector3.RIGHT,.32+i*.64)
		instance("ring",Color("#a088ff") if i else Color("#71efff"),c,tilt*(radius*(1.15+.23*i)),true)
	for i in 24:
		var f:=1-fposmod(t*.63+i*.38,1)
		var orbit:=Basis(UP,t*2.5+i*2.4-f)*Vector3.RIGHT
		var a:=c+orbit*radius*(1+f*2)+UP*(sin(i)*f*10)
		streak(a,a+orbit.cross(UP)*3,1,Color("#d7c5ff"))

func flame(p:Vector3,axis:Vector3,k:float,t:float) -> void:
	instance("orb",Color("#ffed90"),p,Basis.IDENTITY*(4.4*k),true)
	for i in 8:
		var radial:=Basis(axis,i*TAU/8+t*4)*UP
		var head:=p+radial*(1.87*k)
		var tail:=p+radial*.7*k-axis*(8+sin(t*23+i*3)*3)*k
		streak(head,tail,2.3*k,Color("#ff6b24") if i%2 else Color("#ffc346"))
		var f:=fposmod(t*2+i*.618,1)
		var mote:=head-axis*f*16*k+radial*f*4*k
		streak(mote,mote-axis*1.8*k,.7*k,Color("#ffbb44"))

func field_fx(field:Dictionary,t:float) -> void:
	if not field.has("p"):return
	var radius:float=field.get("r",16)
	var c:Color=field.get("color",Color("#73ceff"))
	if field.get("hostile",false) and field.has("origin") and not field.get("blast",false):
		var f:=clampf(1.-field.ttl/g.EMBER_AIR,0,1)
		var pos:Vector2=field.origin.lerp(field.p,f)
		if on_stage(pos):
			var axis:=to_world(field.origin.direction_to(field.p))
			if not axis.is_zero_approx():flame(to_world(pos,15*(1-f)+sin(f*PI)*23+2),axis,1.4,t)
		return
	if not on_stage(field.p,radius):return
	var base:=to_world(field.p,.24)
	if field.has("lanes"):
		var width:float=radius*2/g.WAVE_LANES
		var axes:=Basis(UP,atan2(field.dir.x,field.dir.y))
		for i in g.WAVE_LANES:
			if not (int(field.lanes)&(1<<i)):continue
			var at:=base+to_world(g.wave_offset(field.dir,radius,i))
			var height:=6.+sin(t*8+i*.4)*1.5
			instance("wave",Color.WHITE,at,axes*Basis.from_scale(Vector3(width,height,1)))
			var foam:=fposmod(t*2+i*.607,1)
			var mist:=at+UP*(height+3*sin(foam*PI))+axes.z*foam*5
			streak(mist,mist+UP*1.3+axes.z*1.4,1.05,Color("#ecffff"))
		return
	var burn:bool=field.has("ember") or field.has("scorch") or field.get("blast",false)
	var roots:bool=field.get("roots",false) or field.has("briar")
	var frost:bool=field.get("freeze",false)
	var clock:bool=field.get("stasis",false)
	if not (burn or roots or frost or clock or field.get("heal",false) or field.has("spring_rank")):return
	for i in 12:
		var radial:=Basis(UP,i*TAU/12)*Vector3.RIGHT
		var f:=fposmod(t*1.43+i*.618,1)
		var at:=base+radial*radius*(.78+.15*sin(i*5.))
		if burn:
			var size3:=Vector3(1.55,5+sin(t*12+i)*2,1.55)
			instance("blaze",Color.WHITE,at,Basis(UP,t+i)*Basis.from_scale(size3),true)
			streak(at+UP*f*10,at+UP*(f*10+1.8)+radial*.7,.65,Color("#ffd266"))
		elif roots or frost:
			var length:float=(6.+sin(t*4+i)*2)*minf(1.,field.ttl*5)
			var tilt:=Basis(UP,i*TAU/12)*Basis(Vector3.BACK,.4)
			instance("spark",Color("#adf2ff") if frost else c,at+tilt.y*length*.5,tilt*Basis.from_scale(Vector3(3,length,3)))
		elif clock:
			streak(base+radial*radius,base+radial*(radius-3),1.2,c)
		else:
			instance("orb",Color("#84ffbf"),at+UP*f*12,Basis.IDENTITY*(1.25-f),true)
	if clock:
		instance("ring",c,base,Basis.from_scale(Vector3(radius,3,radius)),true)
		for rate in [.24,1.]:
			streak(base,base+Basis(UP,t*rate).x*radius*(.46+rate*.42),1.6,c)

func spells(t:float) -> void:
	draw_swords(t)
	for field in g.floods:field_fx(field,t)
	for disc in g.discs:
		if not on_stage(disc.p):continue
		var at:=to_world(disc.p,11)
		instance("ring",Color("#ff915b"),at,Basis.IDENTITY*4,true)
		for i in 6:
			var axes:=Basis(UP,i*TAU/6+t*17)
			streak(at+axes.x*3,at+axes.x*5+axes.z*3,2,Color("#ffecac"))
	for e in g.enemies:
		if e.hp<=0 or not e.has("prism") or e.prism.t<0:continue
		var a:=to_world(e.p,21)
		var b:=to_world(g.prism_tip(e.prism,g.prism_angle(e.prism.t)),9)
		streak(a,b,2.6,Color("#ff9144"))
		streak(b,a,1.2,Color("#fffcd4"))
	for fallen in g.defeats:
		if not on_stage(fallen.p):continue
		var f:float=clampf(fallen.age/fallen.span,0,1)
		var k:=1.6 if fallen.get("boss",false) else 1.0
		for i in 14:
			var d:=Vector3(cos(i*2.4),0,sin(i*2.4))
			var y:=maxf(.0,(6+i)*k*(1-f)+sin(f*PI)*6*k)
			var chip:=to_world(fallen.p,y)+d*(3+f*10)*k
			var tint:=Color("#ffb144") if i%3==0 else Color("#4c4151")
			instance("wall",tint,chip,Basis(d,f*9+i)*Basis.from_scale(Vector3(2,3,1.5)*k*(1-f)))
	for mote in g.motes:
		if not on_stage(mote.p):continue
		var p:=to_world(mote.p,view.mote_lift(mote))
		var c:Color=view.shard_colors.get(mote.tag,Color("#5bceff"))
		if mote.tag=="":
			instance("orb",c,p,Basis.from_scale(Vector3.ONE*3.1))
			instance("ring",Color("#bdfaff"),p,Basis(UP,t*2)*Basis(Vector3.RIGHT,.72)*2,true)
		else:
			instance("wall",c,p,Basis(UP,t*2)*Basis(Vector3.BACK,.78)*Basis.from_scale(Vector3(3,4,1)))
	if g.void_ball.rank>0:vortex(g.void_ball.pos,g.void_ball.reach(),t)
	for w in g.walls:
		if not on_stage(w.box.get_center()) or w.hp<=0:continue
		var p:=to_world(w.box.get_center())
		var rise:=smoothstep(-.045,.2,t-w.get("born",t-1))
		var size3:=to_world(w.box.size/14.0,rise)
		instance("bastion",w.get("color",Color("#965e3a")),p,Basis.from_scale(size3))
	for shot in g.shots:
		if not on_stage(shot.p):continue
		var k:=.82 if shot.get("basic",false) else 1.
		var pos:=to_world(shot.p,14)
		var axis:=to_world(shot.dir)
		if axis.is_zero_approx():continue
		if shot.get("basic",false) and shot.get("blade",false):
			instance("arrow",Color.WHITE,pos,Basis(Quaternion(UP,axis.normalized())),true)
			streak(pos-axis*8,pos-axis*22,1.25,shot.color)
			continue
		if shot.get("blade",false):
			instance("sword",Color.WHITE,pos,Basis(Quaternion(UP,axis.normalized()))*Basis(UP,t*6)*k,true)
			streak(pos-axis*4*k,pos-axis*15*k,1.5*k,shot.color)
			continue
		if shot.get("flame",false) or shot.has("heat"):
			flame(pos,axis.normalized(),k,t)
			continue
		instance("orb",shot.color,pos,Basis.from_scale(Vector3.ONE*4*k),true)
		for i in 5:
			var d:=Basis(axis.normalized(),t*12+i*TAU/5)*UP*k
			streak(pos+d*1.7,pos-axis*10*k+d*2,1.4*k,shot.color.lightened(.23))
	for mark in g.shot_marks:
		if not on_stage(mark.p):continue
		for j in 9:
			var dir:=Vector3(cos(j*2.4),sin(j*4.3),sin(j*2.4)).normalized()
			var p:Vector3=to_world(mark.p,14)+dir*mark.age*60
			streak(p,p+dir*4,.95,mark.color)
	for arc in g.arcs:
		if not (arc.has("blood") or arc.has("wood_strike") or arc.has("bolt") or arc.has("loads")):continue
		if arc.has("blood"):
			var f:=clampf(1.-arc.ttl/arc.get("span",g.BLOOD_RETURN),0,1)
			for origin in arc.points:
				var path:Vector2=origin.lerp(arc.get("receiver",g.player),f)
				if not on_stage(path):continue
				var at:=to_world(path,10.+sin(f*PI)*9.)
				instance("orb",Color("#fa3259"),at,Basis.IDENTITY*2.4,true)
				streak(at,at+to_world(path.direction_to(origin))*6,1.4,Color("#ff898d"))
			continue
		if not arc.has("points") or arc.points.size()<2 or not (arc.points[0] is Vector2):continue
		for j in range(1,arc.points.size()):
			if not arc.points[j] is Vector2:continue
			if arc.has("loads") and arc.span-arc.ttl<(j-1)*g.ARC_HOP_DELAY:break
			var a:=to_world(arc.points[j-1],13)
			var b:=to_world(arc.points[j],13)
			if arc.has("sunbeam") or arc.has("wood_strike") or arc.has("spring"):
				streak(a,b,2.1,arc.get("color",Color("#98e9ab")))
				continue
			if arc.has("mana_packet"):
				var packet:=a.lerp(b,clampf(1.-arc.ttl/g.SIPHON_PACKET,0,1))
				instance("orb",Color("#71defc"),packet,Basis.IDENTITY*2.8,true)
				continue
			var prev:=a
			for k in range(1,7):
				var q:=a.lerp(b,k/6.0)
				if k<6:
					q.y+=sin(k*27+t*48)*2
					q+=UP.cross(a.direction_to(b))*cos(k*17+t*58)*1.6
				streak(prev,q,1.3,arc.get("color",Color("#8edfff")))
				prev=q

func sites(t:float) -> void:
	for gate in g.GATES:
		if not on_stage(gate,50):continue
		var p:=to_world(gate)
		var axes:=Basis(UP,atan2(g.SPAWN.x-gate.x,g.SPAWN.y-gate.y))
		instance("portal",Color.WHITE,p,axes)
		for side in [-1,1]:
			instance("orb",Color("#3f3441"),p+axes.x*24*side+UP*.09,Basis.from_scale(Vector3(20,.14,17)))
		var pivot:=p+UP*23
		for i in 2:
			var spin:=axes*Basis(Vector3.BACK,t*(1.1 if i else -.76))*Basis(Vector3.RIGHT,PI*.5)
			instance("ring",Color("#96fff0") if i else Color("#ffde83"),pivot,spin*(15+i*3),true)
			for j in 4:
				var a:=spin*Basis(UP,j*PI*.5)
				instance("seal",Color("#74efd4"),pivot+a.x*(15+i*3),a*Basis(Vector3.RIGHT,-PI*.5)*.33,true)
	for site in g.chests:
		if not on_stage(site.p):continue
		var p:=to_world(site.p)
		var axes:=Basis(UP,atan2(g.SPAWN.x-site.p.x,g.SPAWN.y-site.p.y))
		var phase:float=g.site_phase(site) if site.open else 0.0
		var shade:=Color("#a19a9c") if site.open else Color.WHITE
		instance("orb",Color("#322735"),p+UP*.13,axes*Basis.from_scale(Vector3(22,.2,15)))
		match site.kind:
			"relic":
				instance("relic",shade,p,axes)
				instance("lid",shade,p+axes*Vector3(0,7.6,-6),axes*Basis(Vector3.RIGHT,-1.9*smoothstep(0,.48,phase)))
			"archive":
				instance("archive",shade,p,axes)
				instance("books",shade,p,axes)
				if phase<.28:instance("books",shade,p+UP*8,axes)
			"crystal":
				var tint:Color=view.shard_colors.get(site.tag,Color("#8bddff"))
				var broken:bool=phase>=g.QUARRY_STRIKE
				instance("crystal",shade*tint,p,axes*Basis.from_scale(Vector3(1,.22 if broken else 1.,1)))
				if broken and phase<.95:
					var f:=inverse_lerp(g.QUARRY_STRIKE,.95,phase)
					for i in 7:
						var mid:=p+Vector3(cos(i*4)*f*12,10*(1-f)+sin(f*PI)*9,sin(i*4)*f*12)
						instance("spark",tint,mid,Basis(Vector3.RIGHT,f*7+i)*(4*(1-f)),true)
		if not site.open:
			var h:float=16 if site.kind=="relic" else 24
			instance("seal",Color("#ffe379"),p+UP*(h+sin(t*3)),Basis(UP,t*1.3)*.56,true)
	for drop in g.drops:
		if not on_stage(drop.p):continue
		var h:=7.+sin(t*4)*2
		if g.recent_chest_item(drop.item) and g.chest_receipt.slot<0:
			var f:=clampf((g.CHEST_NOTICE-g.chest_notice_left)/g.CHEST_LIFT,0,1)
			h+=14*sin(f*PI)+5*(1-f)
		instance("seal",g.BLUEPRINTS[drop.item.id].color,to_world(drop.p,h),Basis(UP,t*2),true)
	for ally in g.coop.teammates.values():
		if on_stage(ally):instance("pilgrim",Color.WHITE,to_world(ally),Basis(UP,atan2(g.player.x-ally.x,g.player.y-ally.y)))

func spirit(tree:Dictionary,walking:bool) -> void:
	var p:=to_world(tree.p)
	var yaw:float=tree.p.x
	var gait:=0.
	var lean:=0.
	if walking:
		var dir:Vector2=tree.get("dir",Vector2(tree.face,0))
		var goal:=atan2(dir.x,dir.y)
		yaw=lerp_angle(tree.get("yaw",goal),goal,1.-exp(-frame_dt*21.))
		tree.yaw=yaw
		tree.motion=move_toward(tree.get("motion",0.),float(tree.get("moving",false)),frame_dt*10)
		gait=sin(tree.stride*.16)*tree.motion
		lean=sin(PI*pow(clampf((tree.get("swing_end",0.)-g.clock)/.32,0,1),2.))
		var facing:=Basis(UP,yaw)
		for side in [-1,1]:
			instance("root",Color.WHITE,p+facing*Vector3(side*4,8,0),facing*Basis(Vector3.RIGHT,gait*side*.52))
		p+=UP*(4+absf(gait)*1.4)
	var axes:=Basis(UP,yaw)*Basis(Vector3.RIGHT,.35*lean)
	if walking:
		for side in [-1,1]:
			var arm:=axes*Basis(Vector3.RIGHT,-.38+gait*side*.45-lean*1.55)*Basis(Vector3.BACK,side*.22)
			instance("branch",Color.WHITE,p+axes*Vector3(side*7,18,0),arm)
	instance("oak",Color.WHITE,p,axes)
	var crown:=axes*Basis(Vector3.BACK,sin(g.clock*1.5+tree.p.x)*.07)
	if walking:crown*=Basis.from_scale(Vector3(.81,.93,.75))
	instance("crown",Color("#89c877"),p+axes*Vector3(0,27,-3),crown)

var verge:Array[Vector2]=[]
var region:=-1

func roadside()->void:
	if region!=g.active_map:
		region=g.active_map
		verge.clear()
		for path in g.PATHS:
			for i in range(1,path.size()):
				var p:Vector2=path[i-1]
				var dir:=p.direction_to(path[i])
				for j in range(0,int(p.distance_to(path[i])),12):
					var side:=1. if sin(j*43+p.y)>0. else -1.
					verge.append(p+dir*(j+cos(j)*4)+dir.orthogonal()*side*(17+absf(sin(j+p.y))*19))
	var shade:Color=[Color("#c8e987"),Color("#ffc281"),Color("#bcf1ff")][region]
	for pos in verge:
		if not on_stage(pos,8.):continue
		var choice:=sin(pos.x*11+pos.y*3)
		var kind:="flowers" if choice>.7 else ("pebbles" if choice<-.73 else "tuft")
		var tilt:=0. if kind=="pebbles" else .24*sin(g.clock*1.8+pos.x*.04)
		instance(kind,shade,to_world(pos),Basis(Vector3.BACK,tilt)*Basis(UP,pos.x)*(.88+choice*.29))
		if choice>.4:
			instance("tuft",shade,to_world(pos+Vector2(6,-3)),Basis(Vector3.BACK,tilt)*.65)

func scenery() -> void:
	sites(g.clock)
	roadside()
	for walker in g.forest.walkers:
		if on_stage(walker.p):spirit(walker,true)
	tree_count=0
	for item in g.props:
		if not on_stage(item.p,52):continue
		if item.kind>=2:
			instance("tuft" if item.kind==2 else "flowers",Color.WHITE,to_world(item.p),Basis(Vector3.BACK,.17*sin(g.clock*2+item.p.x))*(1.+.25*item.v))
			continue
		if item.kind==1:
			instance("crag",Color.WHITE,to_world(item.p),Basis(UP,item.p.y)*(.93+item.v*.09))
			continue
		if item.has("plant_rank"):
			spirit(item,false)
			continue
		if trees.size()==tree_count:
			var card:=Sprite3D.new()
			card.region_enabled=true
			card.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
			card.alpha_scissor_threshold=.4
			card.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			card.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
			add_child(card)
			trees.append(card)
		var sprite:=trees[tree_count]
		tree_count+=1
		sprite.visible=true
		var h:float=68+item.v*7
		var autumn:bool=item.v==1 or g.active_map==1
		sprite.texture=SCENERY
		var half:=sprite.texture.get_size()/2
		sprite.region_rect=Rect2(Vector2(half.x if autumn else 0,0),half)
		sprite.pixel_size=h/half.y
		sprite.position=to_world(item.p)+eye.basis.y*h*.427
		sprite.offset.x=sin(g.clock*1.2+item.p.x)*4
		var delta:Vector2=g.screen_point(g.player)-g.screen_point(item.p)
		var fade:=absf(delta.x)<26 and delta.y>-h and delta.y<8
		sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED if fade else SpriteBase3D.ALPHA_CUT_DISCARD
		sprite.modulate=Color(1,1,1,.24 if fade else 1.)
	for i in range(tree_count,trees.size()):trees[i].visible=false

var heading:=.65
var frame_dt:=0.
var motion:=0.

func traveler(dt:float) -> void:
	var t:float=g.clock
	var casting:bool=g.gesture>0 and g.gesture_kind!="basic"
	var attack=g.basic
	var gear:String=["sword","bow","staff","buckler"][attack.kind]
	var age:float=attack.DELAY[attack.kind]-attack.remaining
	var acting:bool=not casting and age<(.5 if gear=="buckler" else .32)
	var dir:Vector2=(g.gesture_dir if casting else g.walk_heading)/g.FLAT
	if acting:dir=attack.direction
	if (casting or g.walking or acting) and dir.length_squared()>.001:
		var goal:=atan2(dir.x,dir.y)
		heading=lerp_angle(heading,goal,1.-exp(-dt*(42. if acting else 23.)))
	var axes:=Basis(UP,heading)
	motion=move_toward(motion,float(g.walking),dt*10.)
	var step:=sin(float(g.stride))*motion
	var cast:=sin(PI*float(g.gesture)/g.gesture_span) if casting else 0.
	var strike:=0.
	var twist:=0.
	if acting:
		strike=(1.-smoothstep(.07,.31,age))
		if gear=="sword":
			twist=(1. if attack.reverse else -1.)*(1.-2.*smoothstep(0,.15,age))*strike
		if gear=="buckler":strike=.72+.28*strike-.25*attack.contact/.12
	var lift:float=view.flight_height(g.wing_pose_time())/.694
	var foot:=to_world(g.player,5.25+lift+absf(step)*.94+.22*sin(t*3.6))
	var hue:=Color("#ff968d") if g.flinch>0 else Color.WHITE
	var torso:=axes*Basis(UP,twist*.42)*Basis(Vector3.RIGHT,.095*absf(step)+.15*cast+.09*strike)
	instance("coat",hue,foot,torso)
	# Legs follow travel even when aiming sideways or backing away.
	var travel:Vector2=g.walk_heading/g.FLAT
	var run:=Basis(UP,atan2(travel.x,travel.y)) if g.walking else axes
	for s in [-1,1]:
		var foot_axes:=run*Basis(Vector3.RIGHT,s*step*.68)
		instance("boot",hue,foot+run*Vector3(s*3,2,0),foot_axes)
		var hem:=torso*Basis(Vector3.BACK,s*.26)*Basis(Vector3.RIGHT,.21+.56*motion+.14*step*s+.07*sin(t*4+s))
		instance("mantle",hue,foot+torso*Vector3(s*3,14,-4),hem)
		var shoulder:=foot+torso*Vector3(s*5.5,15,0)
		var swing:float=-.22+step*s*.51-cast*.65
		if s==1:swing=-.58-cast*1.13-strike*1.01+.14*step*(1.-strike)
		elif gear=="bow":swing=lerpf(swing,-1.22,strike)
		var arm:=torso*Basis(UP,.43*twist-.46*strike)*Basis(Vector3.RIGHT,swing)*Basis(Vector3.BACK,s*.28)
		instance("sleeve",hue,shoulder,arm)
		if s==1:
			var hand:=shoulder-arm.y*9
			var rot:=axes
			match gear:
				"sword":
					rot=axes*Basis(UP,1.22*(1.-strike)+1.17*twist)*Basis(Vector3.RIGHT,.86+.78*strike+.54*cast)
					hand+=rot.y*7.6
				"bow":
					rot=axes*Basis(Vector3.BACK,-.47+.28*strike)
					var pull:=hand-rot.z*(3.6+4.*strike*exp(-age*31.))
					for side in [-1,1]:
						streak(hand+rot*Vector3(0,side*9,-3.5),pull,.54,Color("#ffedba"))
				"staff":
					rot=axes*Basis(Vector3.RIGHT,.25+strike*1.18+cast)
					if strike>0.:
						instance("ring",Color("#98f7ff"),hand+rot.y*13,rot*(2.+5.*strike),true)
				"buckler":
					rot=axes*Basis(UP,.34*(1.-strike))*Basis(Vector3.RIGHT,-.16*strike)
					hand+=rot.z*strike*3.
			instance(gear,Color.WHITE,hand,rot)
	var tip:=foot+torso*Vector3(-4,18,-4)
	for j in 7:
		var d:=axes*Vector3(.38*sin(t*5-j*.84)-.45,.26*cos(j*1.1-t*6)-.22+.19*motion,-1)
		var next:=tip+d*4.
		instance("scarf",Color.WHITE,tip.lerp(next,.5),Basis(Quaternion(Vector3.BACK,d.normalized()))*Basis.from_scale(Vector3(1.32-j*.14,1,1)))
		tip=next

func refresh() -> void:
	var area:=PhoneFrame.bounds
	var width:=clampi(get_window().size.x,960,1920)
	size=Vector2i(width,roundi(width*area.size.y/area.size.x))
	# sin(pitch) matches the map's compressed Y axis, including near map edges.
	eye.set_orthogonal(area.size.y,.5,1500.)
	eye.rotation=Vector3(-asin(g.FLAT.y),g.view_turn*PI*.5,0)
	eye.position=to_world(g.unproject(g.camera.round()+area.get_center()))+eye.basis.z*660.
	var dt:=clampf(g.clock-elapsed,0.,.08)
	frame_dt=dt
	elapsed=g.clock
	for rig in models.values():rig.visible=false
	for e in g.enemies:
		if e.hp>0 and on_stage(e.p):sync_guard(e,dt)
	scenery()
	if g.guise.is_empty():traveler(dt)
	spells(g.clock)
	for key in groups:groups[key].visible_instance_count=used.get(key,0)
	used.clear()
	render_target_update_mode=SubViewport.UPDATE_ONCE
