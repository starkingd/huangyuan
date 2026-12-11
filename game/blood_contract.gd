extends RefCounted

const LIFE:=6.0
const CAP:=40.0
static var forms:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/blood_contracts.json"))
var wounds:Array[Dictionary]=[]

func expire(now:float)->void:
	while not wounds.is_empty() and now-wounds[0].at>=LIFE:wounds.pop_front()

func record(foe:int,lost:float,now:float,ticket:int)->void:
	if foe<0 or lost<=0:return
	expire(now)
	wounds.append({"foe":foe,"at":now,"left":lost,"lost":lost,"ticket":ticket})

func account(id:int,now:float,wait:=0.0)->float:
	var credit:=0.0
	for w in wounds:
		var age:float=now-w.at
		if w.foe==id and age<LIFE and age>=wait:credit+=w.left
	return minf(CAP,credit)

func pay(id:int,amount:float,now:float,wait:=0.0)->void:
	for w in wounds:
		var age:float=now-w.at
		if w.foe!=id or age<wait or age>=LIFE:continue
		var used:=minf(amount,w.left)
		w.left-=used
		amount-=used
		if amount<=0:return

func plan(g,rank:int,p:Vector2)->Dictionary:
	var f:Dictionary=forms[str(rank)]
	var rows:=[]
	var around: Array=g.drain_targets(p,f.r,true)
	around.sort_custom(func(a,b):
		if rank==3 and a.hp!=b.hp:return a.hp>b.hp
		var d:=p.distance_squared_to(a.p)
		var v:=p.distance_squared_to(b.p)
		return a.id<b.id if d==v else d<v)
	var result:={"rows":rows,"anchor":-1,"error":"准星旁没有活敌"}
	if around.is_empty():return result
	var e:Dictionary=around[0]
	result.anchor=e.id
	if rank<6:
		var base:float=f.hit
		if rank==4:
			base=clampf(e.max_hp-e.hp,0,f.hit)
			if base<=0:
				result.error="这个目标还没有失血"
				return result
		if rank==5:base/=around.size()
		for unit in (around if rank==5 else [e]):rows.append({"unit":unit,"base":base,"principal":0.0})
	else:
		var wait:=1.5 if rank==7 else 0.0
		var own:float=account(e.id,g.clock,wait)
		if own<=0:
			result.error="这笔伤还未满 1.5 秒" if rank==7 and account(e.id,g.clock)>0 else "这个目标没有欠你血"
			return result
		var peers:=[]
		if rank>=8:
			for other in g.enemies:
				if other.hp<=0 or other.id==e.id or account(other.id,g.clock)<=0:continue
				if rank==9 or e.p.distance_squared_to(other.p)<=80*80:peers.append(other)
		if rank==8:
			if peers.is_empty():
				result.error="目标身边 80 内还需要另一名欠血者"
				return result
			peers.sort_custom(func(a,b):
				var d:float=e.p.distance_squared_to(a.p)
				var v:float=e.p.distance_squared_to(b.p)
				return a.id<b.id if d==v else d<v)
			peers.resize(1)
			own=minf(own,account(peers[0].id,g.clock))
		rows.append({"unit":e,"base":own*f.rate,"principal":own})
		for other in peers:
			var n:=own if rank==8 else account(other.id,g.clock)
			rows.append({"unit":other,"base":n*f.rate,"principal":n})
	result.error=""
	return result
