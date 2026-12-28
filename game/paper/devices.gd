extends RefCounted

const UP := Vector3.UP

# Detached pieces reflect the live state, including each spent wick and picked fruit.
static func submit(stage,field:Dictionary,t:float) -> bool:
	var p:Vector2=field.p
	var kind:String=field.get("deployable","")
	if field.has("picked"):kind="budlamp"
	elif field.has("stone_hp"):kind="shield"
	elif field.has("remote_coil") or field.has("remote_coal") or field.get("ember",0) in [2,8]:kind="mine"
	if kind.is_empty():return false
	var radius:float=field.get("r",18.)
	if not stage.on_stage(p,maxf(34.,radius)):return true
	match kind:
		"budlamp":fruit(stage,field,t)
		"beacon":candles(stage,field,t)
		"mine":mine(stage,field,t)
		"lure":stage.lure(p,t,clampf(field.ttl/.38,0.,1.))
		"shield":
			var hp:float=field.stone_hp/stage.g.Catalog.Program.STONE_SHIELD.capacity
			for i in 6:
				var dir:=Vector2.from_angle(TAU*i/6.)
				var pos:Vector3=stage.to_world(p+dir*radius*.84)
				var rot:=Basis(UP,atan2(dir.x,dir.y))*Basis.from_scale(Vector3(1.,.33+.87*clampf(hp*6.-i,0.,1.),1.))
				stage.instance("clayShard",Color.WHITE,pos,rot)
			return true
		_:return false
	stage.paper.foot(p,11.)
	return true

static func candles(stage,lamp:Dictionary,t:float) -> void:
	var rank:int=lamp.get("lamp_rank",1)
	var rule:Array=stage.g.Catalog.Program.Lamp.FORMS[rank] if rank>1 else []
	var count:int=rule[3] if rank>1 else stage.g.Details.BEACON.charges
	var interval:float=rule[4] if rank>1 else stage.g.Details.BEACON.period
	var ready:=clampf(1.-lamp.timer/interval,0.,1.)
	var pos:Vector3=stage.to_world(lamp.p)
	stage.instance("wickstand",Color.WHITE,pos,Basis.IDENTITY)
	for i in mini(count,lamp.charges):
		var u:=float(i)/(count-1)-.5
		var wick:=pos+Vector3(u*21.,15.+4.5*cos(u*PI),1.)
		var height:=.54+.36*ready+.11*sin(8.*t+i)
		var rot:=Basis(Vector3.BACK,.19*sin(4.*t+3.2*i))*Basis.from_scale(Vector3(.81,height,.8))
		stage.instance("lightpetal",Color.WHITE,wick,rot,true)
	if rank==9:
		var halo:=Basis(Vector3.RIGHT,PI*.5-.18)
		stage.instance("ring",Color("#ffbf63"),pos+UP*13.,halo*(8.1+.73*lamp.stack),true)

static func fruit(stage,lamp:Dictionary,t:float) -> void:
	var g=stage.g
	var rank:int=lamp.get("crop",1)
	var rule:Dictionary=g.Crop.rule(rank)
	var age:float=g.Crop.age(lamp)
	var mature:int=g.ripe_buds(lamp)
	var year:=rank==9
	var growth:=minf(1.,age/float(rule.peak)) if year else minf(1.,age/float(rule.ripe))
	var base:Vector3=stage.to_world(lamp.p)
	var axes:=Basis(Vector3.BACK,.047*sin(t*3.4+lamp.p.y))
	axes*=Basis.from_scale(Vector3(1.+.48*growth,1.+.52*growth,1.)) if year else Basis.from_scale(Vector3(.86,.43+.57*growth,1.))
	stage.instance("budBough",Color.WHITE,base,axes)
	if rank==1:
		for j in range(lamp.picked,2):
			var loc:=base+axes*Vector3(-8 if j==0 else 8,12.,1.)
			var open:=j<mature
			stage.instance("budFruit",Color.WHITE if open else Color("#96cf82"),loc,Basis.IDENTITY*(1. if open else .46),open)
		return
	var ripe:bool=mature>lamp.picked
	if rank==4 and g.nearest_living(lamp.p,rule.threat,[]).is_empty():ripe=false
	var scale:=.48+1.9*growth if year else (1.13 if ripe else .49)
	var hub:=base+axes*Vector3(0,14.2+.48*sin(t*3.),2.1)
	stage.instance("budFruit",Color.WHITE if ripe else Color("#6dd48b"),hub,Basis.IDENTITY*scale,ripe)
	if year and growth>=1.:
		for j in 4:
			var d:=Basis(UP,t+j*PI*.5)
			stage.streak(hub+d.x*11.-UP,hub+d.x*11.+UP*2,1.8,Color("#fff1bc"))

static func mine(stage,field:Dictionary,t:float) -> void:
	var base:Vector3=stage.to_world(field.p)
	if field.get("element","")=="雷" or field.has("remote_coil"):
		stage.instance("thunderCoil",Color.WHITE,base,Basis.IDENTITY)
		var prev:=base+Vector3(-6.7,9.55,1.)
		for i in 4:
			var y:=9.55+(sin(18.*t+i)*2.27 if i<3 else 0.)
			var next:=base+Vector3(-3.35+3.35*i,y,1.)
			stage.streak(prev,next,1.2,Color("#dabfff"))
			prev=next
	else:
		stage.instance("fireMine",Color.WHITE,base,Basis.IDENTITY)
		if field.get("ember",field.get("remote_rank",0))>=8:
			var heat:=clampf((field.get("life",stage.g.Details.MINE_LIFE)-field.ttl)/3.,0.,1.)
			var tilt:=Basis(Vector3.BACK,.1*sin(t*5.5))
			stage.instance("lightpetal",Color.WHITE,base+UP*7.,tilt*(1.+heat+.14*sin(t*9.)),true)
