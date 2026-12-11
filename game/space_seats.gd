extends RefCounted

static var rules:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/seats.json"))

static func nearby(g,p:Vector2,r:float) -> Array:
	var list:=[]
	for e in g.enemies:
		if e.hp>0 and p.distance_squared_to(e.p)<=r*r:list.append(e)
	list.sort_custom(func(a,b):
		var d:=p.distance_squared_to(a.p)
		var f:=p.distance_squared_to(b.p)
		return d<f if d!=f else a.id<b.id)
	return list

static func plan(g,rank:int,p:Vector2) -> Dictionary:
	var rule:Dictionary=rules[str(rank)]
	var pick:=nearby(g,p,rule.r)
	var result:={"error":"","rows":[],"center":p}
	if pick.is_empty():
		result.error="准星附近没有活敌"
		return result
	var e:Dictionary=pick[0]
	var a:Vector2=e.p
	var dir:Vector2=g.player.direction_to(a)
	var dest:=a
	var d:float=rule.d
	match rank:
		2:dest=a+dir*d
		3:
			var side:=dir.orthogonal()
			var delta:float=(p-a).dot(side)
			if absf(delta)<2:result.error="准星往目标左侧或右侧偏一点"
			else:dest=a+side*signf(delta)*d
		4:
			if a.distance_to(g.player)<d+12:result.error="目标太近，接引会撞到自己"
			dest=a-dir*d
		5:
			var crossed:=false
			for k in range(4,int(d)+1,4):
				var spot:=a+dir*k
				if g.collision(spot,7):crossed=true
				elif crossed:
					dest=spot
					break
			if dest==a:result.error="目标身后没有可以越过的实槛"
		6:
			dest=2*p-a
			if a.distance_to(p)<d:result.error="镜心太近，至少留 8 距离"
		7:
			dest=e.home
			if a.distance_to(dest)<32 or a.distance_to(dest)>d:result.error="目标离出生点须在 32 至 192 之间"
		8,9:
			var peers:=pick.duplicate() if rank==8 else nearby(g,g.player,d)
			peers.erase(e)
			if peers.is_empty() or (rank==8 and peers.size()!=1):
				result.error="圈内须恰有两名活敌" if rank==8 else "身边 42 内需要另一名活敌"
			else:
				var other:Dictionary=peers[0]
				var b:Vector2=other.p
				if a.distance_to(b)<12:result.error="两名目标的位置太近"
				dest=b if rank==9 else a+b.direction_to(a)*d
				result.rows.append({"unit":other,"from":b,"to":a if rank==9 else b+a.direction_to(b)*d})
	result.rows.push_front({"unit":e,"from":a,"to":dest})
	if result.error!="":return result
	for row in result.rows:
		var foot:Vector2=row.to
		if foot.distance_squared_to(row.from)<1:
			result.error="无法确定迁移方向"
		elif g.collision(foot,7):result.error="落点被地形封住"
		elif foot.distance_squared_to(g.player)<144 or g.coop.teammates.values().any(func(q):return foot.distance_squared_to(q)<144):result.error="落点有队员"
		else:
			for foe in g.enemies:
				if foe.hp>0 and foot.distance_squared_to(foe.p)<144 and not result.rows.any(func(x):return x.unit.id==foe.id):
					result.error="落点有其他目标"
					break
		if result.error!="":break
	return result
