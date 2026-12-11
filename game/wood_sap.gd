extends RefCounted

const Roots=preload("res://living_roots.gd")
const BEAT:=0.5
const PAIR:=18.0
const FORMS:={
	2:[80,24,"人球相距不超过 80，法力球在活木 24 内即可取回；人不必站在树下。"],
	3:[92,24,"自己站在活木 24 内，能取身边 92 内的法力球；球旁不需要树。"],
	4:[100,0,"在身边 100 内取相距不超过 18 的两颗法力球。一拍必须同时容下 10 法力，单球不动。"],
	5:[112,0,"只取身边 112 内、被实物挡住直线的法力球；没有遮挡的球留在原地。"],
	6:[132,0,"只取身边 132 内已落地至少 3 秒的法力球；刚掉的球要先等熟。"],
	7:[180,0,"在身边 180 内，从相距不超过 18 的球簇中每次取一颗。孤零零的最后一颗留作种，不会远取。"],
	8:[160,80,"借同一株活木：你与球都在它 80 内才相通。各靠一棵不同的树不能取。"],
	9:[INF,32,"你站在一株活木 32 内，即可从全图任意活木 32 内取回自己的法力球，无视中间的距离和墙。"],
}

var rank:=0
var phase:=0.0
var stock:=0
var linked:=false
var sources:={}
var guide:=Vector2.INF

func configure(next:int)->void:
	if next==rank:return
	rank=next
	phase=0
	stock=0
	linked=false
	sources.clear()
	guide=Vector2.INF

static func nearer(a:Vector2,b:Vector2,from:Vector2)->bool:
	var da:=a.distance_squared_to(from)
	var db:=b.distance_squared_to(from)
	return a<b if da==db else da<db

static func nearest(nodes:Dictionary,p:Vector2,r:float)->Vector2:
	var best:=Vector2.INF
	for node:Vector2 in nodes:
		if node.distance_squared_to(p)<=r*r and (best==Vector2.INF or nearer(node,best,p)):best=node
	return best

func beat(g)->bool:
	var reach:float=FORMS[rank][0]
	var collar:float=FORMS[rank][1]
	var nodes:Dictionary=Roots.anchors_in(g,g.player,reach+collar) if collar>0 else {}
	var local:={}
	for node:Vector2 in nodes:
		if node.distance_squared_to(g.player)<=collar*collar:local[node]=true
	var receiver:=nearest(local,g.player,collar)
	if rank==9:guide=nearest(nodes,g.player,collar+32)
	linked=g.fly_left<=0 and (rank not in [3,8,9] or receiver!=Vector2.INF)
	var balls:Array[Dictionary]=[]
	for m in g.motes:
		if m.tag=="" and not m.has("shared") and g.player.distance_squared_to(m.p)<=reach*reach:balls.append(m)
	balls.sort_custom(func(a,b):return nearer(a.p,b.p,g.player))
	stock=0
	sources.clear()
	var draw:Array[Dictionary]=[]
	var inlet:=Vector2.INF
	for m in balls:
		var peg:=Vector2.INF
		match rank:
			2,8,9:
				peg=nearest(local if rank==8 else nodes,m.p,collar)
				if peg==Vector2.INF:continue
			4,7:
				var sibling:=balls.find_custom(func(n):return not is_same(n,m) and n.p.distance_squared_to(m.p)<=PAIR*PAIR)
				if sibling<0:continue
				if rank==4:draw.append(balls[sibling])
			5:
				if g.unobstructed(m.p,g.player,reach):continue
			6:
				if g.clock-m.get("born",g.clock)<3:continue
		stock+=1
		if rank==9:sources[peg]=sources.get(peg,0)+1
		if draw.is_empty() or rank==4:
			draw.append(m)
			inlet=peg
		if rank!=9:break
	if not linked or draw.is_empty():return false
	var amount:=0.0
	for ball in draw:amount+=float(ball.amount)
	if g.max_energy()-g.energy<amount:return false
	if rank==8:receiver=inlet
	for ball in draw:
		var i:int=g.motes.find_custom(func(m):return is_same(m,ball))
		g.motes.remove_at(i)
	stock=maxi(0,stock-draw.size())
	if rank==9:
		sources[inlet]-=1
		if sources[inlet]==0:sources.erase(inlet)
	amount=g.void_ball.feed_mana(amount)
	g.restore_energy(amount)
	g.hit_label("energy_gain",g.player,amount,Color("#a5ebbe"),"法力 +")
	var source:Vector2=draw[-1].p
	g.arcs.append({"sap":true,"points":PackedVector2Array([source,source if inlet==Vector2.INF else inlet,g.player if receiver==Vector2.INF else receiver,g.player]),"ttl":BEAT})
	return true

func advance(g,dt:float)->void:
	if rank==0:return
	phase+=dt
	while phase+0.0000001>=BEAT:
		phase=maxf(0,phase-BEAT)
		if not beat(g):
			phase=fmod(phase,BEAT)
			break
