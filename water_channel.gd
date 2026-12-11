extends RefCounted

const FRONT:=200.0
static var forms:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/channels.json"))

static func make(rank:int,p:Vector2,dir:Vector2)->Dictionary:
	var f:Dictionary=forms[str(rank)]
	return {"channel":rank,"p":p,"axis":dir,"side":Vector2(-dir.y,dir.x),"depth":0.0,"ttl":f.life,"rule":f,"steer":0,"color":Color("#8ee5ff"),"slow":1.0,"r":0.0}

static func drift(w:Dictionary,s:float,z:float,age:float)->Vector2:
	var width:float=w.rule.width
	match int(w.channel):
		2:return w.side*(width-z)
		3:return -w.axis*s
		4:return w.axis*(w.depth-s)
		5:return -w.side*z
		6:return w.axis*(w.depth-s if z>=0 else -s)
		7:return Vector2.ZERO if w.steer==0 else w.side*(w.steer*width-z)
		8:return w.axis*(w.depth-s if age<w.rule.life/2 else -s)
		_:return w.side*((width if z>=0 else -width)-z)

static func advance(g,w:Dictionary,dt:float)->bool:
	var left:=minf(w.ttl,dt)
	var age:float=w.rule.life-w.ttl
	var z:float=(g.player-w.p).dot(w.side)
	w.steer=-signf(z) if absf(z)>=8 else 0
	var limit:float=w.p.distance_to(g.preview_ray(w.p,w.axis,w.rule.reach,0))
	while left>0.000001:
		var part:=left
		if w.channel==8 and age<w.rule.life/2:part=minf(left,w.rule.life/2-age)
		var old:=minf(w.depth,limit)
		w.depth=minf(limit,old+part*FRONT)
		for e in g.enemies:
			if e.hp<=0:continue
			var delta:Vector2=e.p-w.p
			var s:float=delta.dot(w.axis)
			var lateral:float=delta.dot(w.side)
			if s<0 or s>w.depth or absf(lateral)>w.rule.width:continue
			var time:=part-maxf(0,s-old)/FRONT
			if time<=0:continue
			var motion:=drift(w,s,lateral,age).limit_length(time*w.rule.speed)
			if motion.length_squared()<0.000001:continue
			var spine:Vector2=w.p+w.axis*s
			if not g.unobstructed(spine,e.p,w.rule.width+0.01):continue
			var to:Vector2=g.preview_ray(e.p,motion.normalized(),motion.length(),0,7)
			if not to.is_equal_approx(e.p+motion):to=e.p+motion.normalized()*maxf(0,e.p.distance_to(to)-0.05)
			e.p=to
		age+=part
		left-=part
	w.ttl=maxf(0,w.ttl-dt)
	return w.ttl<=0.000001
