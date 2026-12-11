extends RefCounted

const HALF_WIDTH:=8.0
const LOCK_REACH:=94.0
const Needle=preload("res://time_needle.gd")
# Mana, cooldown, reach, shots, period, base hit, aiming rule.
const FORMS:={
	2:[16,3.8,36,5,0.65,13,"守住灯脚：只照 36 内最近的可见目标。隔墙不亮，空等不耗灯芯。"],
	3:[19,4.0,94,4,1.0,21,"每拍重新选最远的可见目标。想照后排，就把灯放在近敌身侧。"],
	4:[21,4.5,132,6,0.8,27,"沿放灯时的朝向守一条直线，只照线上第一人。绕到灯后便安全。"],
	5:[22,5.0,148,5,0.85,42,"借前排作准星，只照直线上第二人；第一人不伤。线上不足两人，灯就等。"],
	6:[26,7.0,85,6,0.85,17,"只守一人，首拍 17，连照第二、三拍为 34、68，之后保持 68。断视线或出圈须重新升温。"],
	7:[27,6.5,112,5,0.75,64,"只照已经起手、尚未落招的敌人，优先剩余起手时间最短者。只伤敌，不打断。"],
	8:[29,7.5,172,6,0.8,55,"守一条固定光路。线上至少有两名活敌才亮，一拍贯穿整列；只剩一人不耗灯芯。"],
	9:[32,10.0,180,8,0.75,12,"锁住灯旁 94 内最近的可见目标，光束穿过它直达 180。全线同吃这一拍的光：连续照住主目标，基础伤害 12、24、48、96，之后每拍 96。"]
}

static func make(rank:int,p:Vector2,axis:Vector2,color:Color,power:float)->Dictionary:
	var f:Array=FORMS[rank]
	return {"p":p,"r":float(f[2]),"ttl":6.0,"slow":1.0,"color":color,"deployable":"beacon","timer":0.0,
		"charges":f[3],"lamp_rank":rank,"axis":axis,"lock":-1,"stack":0,"power":power}

static func primary(g,l:Dictionary)->Dictionary:
	var r:int=l.lamp_rank
	var best:Dictionary={}
	var best_key:=INF
	var best_gap:=INF
	var reach:float=LOCK_REACH if r==9 else l.r
	for e in g.enemies:
		var gap:float=l.p.distance_squared_to(e.p)
		if e.hp<=0 or gap>reach*reach:continue
		var key:float=-gap if r==3 else gap
		if r==7:
			var beat:=Needle.observed(g,e)
			if beat.is_empty():continue
			key=beat.left
		if not g.unobstructed(l.p,e.p,reach):continue
		if e.id==l.lock:return e
		if key<best_key or (key==best_key and (gap<best_gap or (gap==best_gap and e.id<best.get("id",2147483647)))):
			best=e
			best_key=key
			best_gap=gap
	return best

static func plan(g,l:Dictionary)->Dictionary:
	var r:int=l.lamp_rank
	var axis:Vector2=l.axis
	var pin:Dictionary={}
	if r not in [4,5,8]:
		pin=primary(g,l)
		if pin.is_empty():return {"hits":[],"end":l.p,"lock":-1}
		if r!=9:return {"hits":[pin],"end":pin.p,"lock":pin.id}
		if not l.p.is_equal_approx(pin.p):axis=l.p.direction_to(pin.p)
	var end:Vector2=g.preview_ray(l.p,axis,l.r,0,0)
	var depth:float=(end-l.p).dot(axis)
	var line:=[]
	for e in g.enemies:
		if e.hp<=0:continue
		var offset:Vector2=e.p-l.p
		var along:=offset.dot(axis)
		if along<0 or along>depth+0.001 or absf(offset.cross(axis))>HALF_WIDTH or not g.unobstructed(l.p,e.p,l.r+HALF_WIDTH):continue
		line.append({"e":e,"along":along})
	line.sort_custom(func(a,b):return a.e.id<b.e.id if a.along==b.along else a.along<b.along)
	var hits:=line.map(func(row):return row.e)
	if r==4:hits=hits.slice(0,1)
	if r==5:hits=hits.slice(1,2)
	if r==8 and hits.size()<2:hits.clear()
	if r in [4,5] and not hits.is_empty():end=hits[0].p
	return {"hits":hits,"end":end,"lock":pin.get("id",-1)}
