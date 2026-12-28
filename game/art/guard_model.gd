extends Node3D

# Build one vertex-coloured mesh per rigid joint, shared by matching enemies.
const INK := Color("#1c1927")
const JADE := Color("#526371")
const BRASS := Color("#bd7236")
const RIM := Color("#ffce72")
const RED := Color("#a22923")
const VIOLET := Color("#61438b")
const EMBER := Color("#ff5420")
const LIGHT := Color("#fff1a2")
const STEEL := Color("#99a8ab")
const HIDE := Color("#483348")
const ICE := Color("#8ef5ff")
const MINT := Color("#7efcc1")
const ROLES := ["patrol","scout","ember","medic","shield","lancer","drain","briar","rift","prism","weaver","gleaner","disc","breaker"]
const ARMOR := {
	"patrol":"465173","scout":"714475","ember":"a43826","medic":"277665","shield":"345877",
	"lancer":"983e21","drain":"37245e","briar":"476838","rift":"47478b","prism":"997134",
	"weaver":"28646b","gleaner":"99472c","disc":"375368","breaker":"633e37","lord":"27635c",
	"bell":"408dc1","needle":"46578a","ferryman":"275082","auger":"8b5630","kiln":"613534","caldera":"903426"
}
var role := ""
var release := 0.0
var winding := false
var joints := {}
var style := 0
var last_step := 0.0
var gait := 0.0
var heading := 0.0
var last_pos := Vector2.INF
var builder:SurfaceTool

func triangle(a:Vector3,b:Vector3,c:Vector3,ink:Color) -> void:
	var n := (b-a).cross(c-a).normalized()
	if n.is_zero_approx():return
	builder.set_color(ink)
	builder.set_normal(n)
	for v in [a,b,c]:builder.add_vertex(v)

func band(center:Vector3, dims:Vector3, ink:Color, taper:=1.0, lean:=Vector3.ZERO, sides:=8, tilt:=0.0) -> void:
	var basis3 := Basis(Vector3.BACK,tilt)
	var prev := PackedVector3Array()
	for j in 4:
		var h:float = [-.5,-.32,.32,.5][j]
		var k := lerpf(1,taper,h+.5)*(.72 if j==0 or j==3 else 1.0)
		var pivot := center+lean*h+basis3*Vector3(0,dims.y*h,0)
		var ring := PackedVector3Array()
		for i in sides:
			var a := TAU*(i+.5)/sides
			ring.append(pivot+basis3*Vector3(cos(a)*dims.x*k*.5,0,sin(a)*dims.z*k*.5))
		for i in sides:
			var next := (i+1)%sides
			if j==0:triangle(pivot,ring[i],ring[next],ink.darkened(.18))
			if j==3:triangle(pivot,ring[next],ring[i],ink.lightened(.08))
			if j>0:
				var shade := ink if j==2 else (ink.lightened(.1) if j==3 else ink.darkened(.12))
				triangle(prev[i],ring[i],ring[next],shade)
				triangle(prev[i],ring[next],prev[next],shade)
		prev=ring

func gem(p:Vector3,r:float,c:Color) -> void:
	var a:=Vector3.UP*r
	var b:=Vector3.RIGHT*r*.78
	var v:=p+Vector3.BACK*r*.5
	triangle(p+a,p+b,v,c.lightened(.24))
	triangle(p+b,p-a,v,c)
	triangle(p-a,p-b,v,c.darkened(.24))
	triangle(p-b,p+a,v,c)

func wheel(p:Vector3,r:float,c:Color,spokes:int,teeth:=false) -> void:
	for i in spokes:
		var angle:=i*TAU/spokes
		var radial:=Vector3(cos(angle),sin(angle),0)
		band(p+radial*r,Vector3(1.2,r*TAU/spokes*1.23,1),c,1,Vector3.ZERO,5,angle)
		if teeth and i%2==0:
			band(p+radial*(r+1.3),Vector3(2.5,4,1.4),STEEL,.03,Vector3.ZERO,4,angle-PI*.5)

func ornament() -> void:
	match role:
		"patrol","lancer":
			band(Vector3(0,0,0),Vector3(1,14,1),BRASS)
			band(Vector3(0,6,0),Vector3(5,1,1.6),RIM)
			band(Vector3(0,11,0),Vector3(3,10,1.4),STEEL,.12,Vector3(1,0,0),4)
			band(Vector3(-1,5,0),Vector3(2,6,1),RED,.58,Vector3(2,0,0))
		"scout","rift":
			for s in [-1,1]:
				band(Vector3(s*7,2,-1),Vector3(4,10,2),RED if role=="scout" else VIOLET,.12,Vector3(s*6,0,-2))
				band(Vector3(s*6,-1,0),Vector3(2,8,1),RIM if role=="scout" else ICE,.09,Vector3(s*7,0,-2))
			if role=="rift":wheel(Vector3.ZERO,12,VIOLET,16)
		"ember","kiln","caldera":
			var r:=10.0 if role=="caldera" else 6.0
			wheel(Vector3.ZERO,r,BRASS,14,true)
			wheel(Vector3.ZERO,r-1.2,EMBER,14)
			for s in [-1,1]:
				band(Vector3(s*r,-4,-1),Vector3(4,10,4),INK)
				band(Vector3(s*r,1,-1),Vector3(5,1.6,5),BRASS)
				band(Vector3(s*r,3,-1),Vector3(3,6,3),EMBER,.05,Vector3(s,0,0))
			gem(Vector3.ZERO,4,EMBER)
			gem(Vector3(0,0,1.3),2.6,LIGHT)
		"medic":
			for s in [-1,1]:
				band(Vector3(s*12,0,0),Vector3(6,8,6),MINT,.64)
				band(Vector3(s*12,4,0),Vector3(3,5,3),JADE,.42)
				band(Vector3(s*12,6,0),Vector3(3,1,3),RIM)
				band(Vector3(s*8,-2,0),Vector3(10,2,3),BRASS)
			for i in 5:band(Vector3((i-2)*3,5,0),Vector3(3,10,3),MINT,.04,Vector3((i-2)*2,0,0))
		"shield":
			band(Vector3.ZERO,Vector3(16,20,5),BRASS,.87)
			band(Vector3(0,0,1),Vector3(14,18,4),JADE,.85)
			for s in [-1,1]:
				for y in [-5,0,5]:
					band(Vector3(s*4,y,2.6),Vector3(5,1,1),RIM,1,Vector3.ZERO,5,s*.5)
			gem(Vector3(0,0,3),5.6,INK)
			gem(Vector3(0,0,4),4,BRASS)
			gem(Vector3(0,0,5),2.4,LIGHT)
		"drain","prism","weaver","disc","lord":
			var r:float={"drain":7,"prism":10,"weaver":8,"disc":5,"lord":14}[role]
			var color:Color={"drain":Color("#ff4069"),"prism":ICE,"weaver":MINT,"disc":RIM,"lord":LIGHT}[role]
			wheel(Vector3.ZERO,r,BRASS,16,role in ["disc","lord"])
			wheel(Vector3.ZERO,r-1,color,16)
			for i in 6:
				var a:=i*TAU/6
				gem(Vector3(cos(a),sin(a),0)*r+Vector3.BACK,1.8,color)
				if role=="weaver":band(Vector3.ZERO,Vector3(.36,16,.6),RIM,1,Vector3.ZERO,4,a)
			if role!="lord":gem(Vector3.ZERO,r*.6,color)
		"briar","needle","ferryman":
			for s in [-1,1]:
				for j in 3:
					var p:=Vector3(s*(8+2*j),6-j*4,-j)
					band(p,Vector3(3,14-j,3),Color("#38775c") if role=="briar" else ICE,.04,Vector3(s*(4+j),0,0),5)
					band(p,Vector3(2,6,2),MINT if role=="briar" else STEEL,.08,Vector3(s*6,0,0),4)
			if role=="ferryman":band(Vector3(0,8,0),Vector3(16,4,12),JADE,.42)
		"gleaner","bell":
			band(Vector3.ZERO,Vector3(16,11,16),BRASS if role=="gleaner" else STEEL,.44)
			band(Vector3(0,-5,0),Vector3(17,2,17),RIM)
			gem(Vector3(0,-6,1),3,ICE)
			for s in [-1,1]:band(Vector3(s*8,-7,0),Vector3(1.5,7,1),RED,.4)
		"auger":
			for i in 5:
				var r:=12-i*2
				band(Vector3(0,i*2,0),Vector3(r,3,r),RIM if i%2 else BRASS,.35)
		"breaker":
			band(Vector3.ZERO,Vector3(2,18,2),BRASS)
			band(Vector3(0,7,0),Vector3(14,7,7),JADE)
			for s in [-1,1]:band(Vector3(5*s,7,0),Vector3(2,8,8),STEEL)
			gem(Vector3(0,7,3.5),2,EMBER)

func build(part:String,side:int) -> ArrayMesh:
	builder=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ink:=Color(ARMOR[role])
	var frost:=role in ["bell","needle","ferryman"]
	var trim:=ICE if frost else RIM
	var eyes:=ICE if frost or role in ["prism","rift"] else (MINT if role in ["briar","medic","weaver"] else EMBER)
	match part:
		"crest":ornament()
		"body":
			band(Vector3.ZERO,Vector3(11,10,8),INK,1.35)
			band(Vector3(0,2,0),Vector3(13,7,9),ink,1.3)
			band(Vector3(0,-3.7,0),Vector3(12,1.8,9),BRASS)
			band(Vector3(0,-5,0),Vector3(15,2,10),ink,.86)
			band(Vector3(0,5.5,0),Vector3(13,2.7,10),RED)
			for s in [-1,1]:
				band(Vector3(3.5*s,2,4.5),Vector3(6,2,2),RIM,1,Vector3.ZERO,6,.42*s)
				band(Vector3(4*s,-6,.8),Vector3(4,5,9),ink,.86,Vector3(-s*1.3,0,0))
				band(Vector3(3.2*s,1,-4),Vector3(3,8,3),BRASS,.95)
			band(Vector3(0,-7,4),Vector3(4,7,1),RED,.82)
			gem(Vector3(0,.5,4.7),4,INK)
			gem(Vector3(0,.5,5.3),3,BRASS)
			gem(Vector3(0,.5,5.9),2.2,eyes)
			gem(Vector3(0,.5,6.6),1.1,LIGHT)
			if style==1:
				band(Vector3(0,-8,0),Vector3(17,12,11),ink,.52)
				band(Vector3(0,-13,0),Vector3(17,1,11),trim,.94)
				for i in 5:
					band(Vector3((i-2)*2.8,-10,4.1),Vector3(.6,6,1),trim,.45,Vector3(2-i,0,0))
			if style==3:
				for s in [-1,1]:
					band(Vector3(s*8,7,-4),Vector3(3,15,3),BRASS,.14,Vector3(6*s,0,0))
					band(Vector3(s*10,-1,-5),Vector3(5,18,2),RED,.6)
		"head":
			band(Vector3.ZERO,Vector3(10,8,8),INK,1.18)
			band(Vector3(0,2,-.8),Vector3(12,5,9),ink,.84)
			band(Vector3(0,-2,3),Vector3(7,3,4),BRASS,.9)
			for s in [-1,1]:
				band(Vector3(s*2.3,.1,4),Vector3(3.6,1.25,1.5),eyes,1,Vector3.ZERO,6,.29*s)
				band(Vector3(s*2.3,.1,4.6),Vector3(2.4,.61,.75),LIGHT,1,Vector3.ZERO,6,.29*s)
				band(Vector3(2.8*s,1.4,4),Vector3(6,1.5,2),ink,1,Vector3.ZERO,6,.31*s)
				band(Vector3(s*4,-1.4,2.3),Vector3(2.4,4,3),ink,1.3,Vector3(s,0,0))
				band(Vector3(s*2,-2.5,5),Vector3(.4,2.5,1.3),RIM,2.6)
				if role in ["patrol","shield","lord","caldera","briar","lancer","ferryman"]:
					band(Vector3(5*s,3,1),Vector3(3,4,3),BRASS,.76,Vector3(3*s,0,.5))
					band(Vector3(6.2*s,6,1.5),Vector3(2.2,4,2),RIM,.04,Vector3(-s,0,1))
				if style==3:
					band(Vector3(s*3,6,-1),Vector3(2,7,2),RIM,.2)
			if role in ["medic","weaver","gleaner","disc"]:
				band(Vector3(0,3,0),Vector3(18,1.3,14),BRASS,.9,Vector3.ZERO,12)
				band(Vector3(0,6,-.3),Vector3(12,6,10),ink,.62)
				band(Vector3(0,9,-.3),Vector3(8,1.5,7),RIM)
			elif role in ["bell","drain","rift","needle"]:
				band(Vector3(0,4,0),Vector3(14,9,12),ink,.08,Vector3(0,0,-4))
				for s in [-1,1]:band(Vector3(s*4,-3,3),Vector3(3,10,3),ink,.9,Vector3(-s*2,0,0))
			elif role in ["prism","kiln","caldera","breaker"]:
				band(Vector3(0,0,4.7),Vector3(11,4,2),INK)
				band(Vector3(0,0,5.6),Vector3(9,1,1),eyes)
				gem(Vector3(0,0,6),1.6,LIGHT)
			elif role in ["scout","ember","lancer"]:
				for j in 4:
					band(Vector3(0,5,-j*2),Vector3(2,5-j,3),RED if j%2 else BRASS,.52,Vector3(0,0,-3))
			gem(Vector3(0,2.8,4.5),1.7,trim)
			if style==3:band(Vector3(0,7,0),Vector3(3,9,3),BRASS,.25)
		"arm":
			band(Vector3(0,-3,0),Vector3(5,8,5),HIDE)
			band(Vector3.ZERO,Vector3(8,6,9),ink,.91)
			band(Vector3(0,1,0),Vector3(8.4,1,9.3),BRASS)
			gem(Vector3(0,0,4.6),2.2,RIM)
			if style in [0,3]:band(Vector3(side*1.8,3,0),Vector3(3.5,6,4),STEEL,.07,Vector3(side*2.4,0,0))
		"fist":
			band(Vector3(0,-2,0),Vector3(7,5.7,7),ink,.8)
			band(Vector3(0,-3.5,0),Vector3(7.3,1.2,7),BRASS)
			band(Vector3(0,-5.8,.5),Vector3(6,4,6),INK)
			for i in 3:
				band(Vector3((i-1)*1.8,-6.1,3),Vector3(1.8,3,2.3),STEEL,.86)
			if style==1:gem(Vector3(0,-8,1),2.4,Color("#bda3ff"))
		"leg":
			band(Vector3(0,-3,0),Vector3(5,7,6),HIDE)
			band(Vector3(0,-5,0),Vector3(5.6,4.5,6.4),ink)
			band(Vector3(0,-7.3,.9),Vector3(6,3.5,8.5),INK)
			band(Vector3(0,-6,0),Vector3(6,1,7),BRASS)
			gem(Vector3(0,-4,3.6),1.4,BRASS)
	var mesh := builder.commit()
	builder=null
	return mesh

func joint(parent:Node3D,part:String,pos:Vector3,side:int,cache:Dictionary,mat:Material) -> MeshInstance3D:
	var key := "%s-%s-%d"%[role,part,side if part=="arm" else 0]
	if not cache.has(key):
		cache[key]=build(part,side)
		cache[key].resource_name=key
	var member := MeshInstance3D.new()
	parent.add_child(member)
	member.mesh=cache[key]
	member.material_override=mat
	member.position=pos
	member.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	joints[part+str(side)]=member
	return member

func setup(shape:int,variant:String,cache:Dictionary,mat:Material) -> void:
	style=shape
	role=variant
	var torso:=joint(self,"body",Vector3(0,14,0),0,cache,mat)
	joint(torso,"head",Vector3(0,8,.5),0,cache,mat)
	for s in [-1,1]:
		var arm:=joint(torso,"arm",Vector3(7*s,3,0),s,cache,mat)
		joint(arm,"fist",Vector3(0,-6,0),s,cache,mat)
		if style!=1:joint(self,"leg",Vector3(3.6*s,9,0),s,cache,mat)
	if style==1:torso.scale=Vector3(.76,1,.76)
	elif style==2:torso.scale=Vector3(.85,.82,.95)
	if role in ["shield","kiln","breaker","caldera"]:torso.scale=Vector3(1.23,.94,1.12)
	if role in ["scout","needle","lancer"]:torso.scale=Vector3(.72,.96,.82)
	if role in ["bell","drain","prism","medic","scout"]:
		for s in [-1,1]:joints["arm"+str(s)].scale=Vector3(.67,.92,.67)
	var mount:=torso
	var offset:=Vector3(0,6,-6)
	match role:
		"patrol","lancer","breaker","disc":
			mount=joints.fist1
			offset=Vector3(1,-6,4)
		"shield":
			mount=joints["fist-1"]
			offset=Vector3(2,-4,5)
		"auger":
			mount=joints.head0
			offset=Vector3(0,4,0)
		"bell","gleaner":offset=Vector3(0,-7,2.3)
		"kiln","caldera":offset=Vector3(0,0,6.4)
		"prism","drain","weaver","ember":offset=Vector3(0,11,-5)
	joint(mount,"crest",offset,0,cache,mat)
	scale=Vector3.ONE*float([.94,.95,.82,1.52][style])

func animate(e:Dictionary,time:float,dt:float,windup:Dictionary) -> void:
	var p:Vector2=e.p
	var dir:Vector2=e.get("model_dir",Vector2(e.face,0))
	if e.has("swing"):dir=e.swing.dir
	if dir.length_squared()>.01:
		var goal:=atan2(dir.x,dir.y)
		heading=goal if last_pos==Vector2.INF else lerp_angle(heading,goal,1-exp(-12*dt))
	position=Vector3(p.x,0,p.y)
	if e.get("recoil_end",0.)>time:
		var away:Vector2=e.recoil
		var kick:=sin(PI*pow((e.recoil_end-time)/.14,2.))
		position+=Vector3(away.x,0,away.y)*kick*(.65 if style==3 else 2.2)
	rotation.y=heading
	if last_pos!=Vector2.INF:gait+=minf(last_pos.distance_to(p),4.0)*.29
	var moving:=last_pos!=Vector2.INF and last_pos.distance_squared_to(p)>.0001
	last_pos=p
	last_step=move_toward(last_step,1 if moving else 0,dt*8)
	var stride:=sin(gait)*last_step
	var breath:=sin(time*3+e.phase)
	if winding and windup.is_empty():release=.19
	winding=not windup.is_empty()
	release=maxf(0,release-dt)
	var swing:float=windup.get("progress",0.0)
	var wind:=sin(swing*PI)
	var punch:=maxf(smoothstep(.65,1,swing),smoothstep(0,.19,release))
	var recoil:=clampf(e.flash*8,0,1)
	var torso:Node3D=joints.body0
	torso.position.y=14+absf(stride)*.9+breath*.29-wind*1.4
	if style==1:torso.position.y+=2+breath*1.4
	torso.rotation=Vector3(.06+wind*.19-recoil*.32,-wind*.63+punch*.21,stride*.08)
	joints.head0.rotation=Vector3(-breath*.044+recoil*.12,wind*.4,-stride*.07)
	var crest:Node3D=joints.crest0
	match role:
		"patrol","lancer","breaker":crest.rotation.x=1.72+wind*.55-punch*.48 if role=="lancer" else 1.0+wind*.6-punch*.52
		"shield":crest.rotation.x=.56+wind*.6+punch*.85
		"disc","lord","drain","prism","weaver":crest.rotation.z=time*(1.2 if role!="disc" else 5.0)
		"auger":crest.rotation.y=time*9
		"bell","gleaner":crest.rotation.z=breath*.18
		"caldera","kiln":crest.scale=Vector3.ONE*(1.0+breath*.05+wind*.16)
	for s in [-1,1]:
		var angle:float=.45*stride*s
		joints["arm"+str(s)].rotation=Vector3(-.21+angle+wind*.7-punch*1.65,0,s*(.16+wind*.48+(.52 if style==1 else 0)))
		joints["fist"+str(s)].rotation.x=-.39-wind*.8+breath*.05
		if style==1:joints["arm"+str(s)].rotation.z+=s*(.1*breath+wind*.92)
		if role in ["scout","lancer"]:joints["arm"+str(s)].rotation.x-=.32*last_step
		if style!=1:
			var leg:Node3D=joints["leg"+str(s)]
			leg.rotation.x=-angle
			leg.position.y=9+maxf(0,s*cos(gait))*last_step*1.5
