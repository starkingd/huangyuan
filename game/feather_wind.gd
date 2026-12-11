extends RefCounted

const WINDOW:=2.0
const LIMIT:=96.0
const FORMS:={2:["掠岸",16,"从预警外缘跑出，落击时离外缘不超过 12，借风 16。"],
	3:["入眼",24,"穿过危险环带，落击时藏在安全的内圈，借风 24。"],
	4:["走弦",32,"从圈外穿入，再从另一侧跑出；入口和出口在同一圆心看相隔至少 90 度，借风 32。"],
	5:["迎潮",36,"走出预警时迎向施术者，落击时比最初踩进危险区离它至少近 12，借风 36。"],
	6:["末拍",40,"在落击前最后 0.20 秒跑出危险区，借风 40。"],
	7:["候潮",48,"跑出后在安全处停步至少 0.30 秒，直到这招落下，借风 48。"],
	8:["双渡",64,"同一道预警内，两次跑入危险区再跑出去，落击时在安全处，借风 64。起步就在圈内也算第一趟。"],
	9:["借招乘风",96,"从敌方圆形或环形地面预警里跑出去。落击时仍在安全处，刚才在危险区跑过多少距离，就借回多少风程，最多 96。"]}

var rank:=0
var serial:=0
var reserve:=0.0
var until:=-1.0
var last_gain:=0.0
var caught:=Vector2.ZERO

func reset()->void:
	serial+=1
	reserve=0
	last_gain=0
	until=-1

func configure(value:int)->void:
	if rank!=value:
		reset()
		rank=value

func available(now:float)->float:
	return reserve if now<until else 0.0

static func circle(p:Vector2,r:float,inner:=0.0)->Dictionary:
	return {"p":p,"outer":r,"inner":inner}

static func inside(areas:Array,p:Vector2)->bool:
	for a in areas:
		var d:=p.distance_squared_to(a.p)
		if d<=a.outer*a.outer and d>=a.inner*a.inner:return true
	return false

static func rim(areas:Array,p:Vector2)->Dictionary:
	var best:={}
	var gap:=INF
	for a in areas:
		var d:=p.distance_to(a.p)
		for inner:bool in [false,true]:
			if inner and a.inner<=0:continue
			var v:=absf(d-float(a.inner if inner else a.outer))
			if v<gap:
				gap=v
				best={"p":a.p,"inner":inner,"gap":v}
	return best

# Split once at every circle crossing. Overlapping disks are a union, never two fares.
func segment(owner:Dictionary,areas:Array,a:Vector2,b:Vector2,now:float,seconds:float,paid:=1.0)->void:
	var dist:=a.distance_to(b)
	if rank<2 or dist<=.0001:return
	var t:Dictionary=owner.get("draft",{})
	var fresh:bool=t.is_empty() or t.serial!=serial or not Vector2(t.last).is_equal_approx(a)
	if fresh and not areas.any(func(v):return a.distance_to(v.p)<=v.outer+dist):
		owner.erase("draft")
		return
	if fresh:
		t={"serial":serial,"last":a,"in":inside(areas,a),"first":a,"length":0.0,"leg":0.0,"entered":{},"cross":false,"exits":0,"exit_time":-INF}
	var dir:=a.direction_to(b)
	var cuts:Array[float]=[0.0,dist]
	for region in areas:
		var rel:Vector2=region.p-a
		var along:=rel.dot(dir)
		if along < -region.outer or along > dist+region.outer:continue
		var side:=rel.cross(dir)
		for radius:float in [region.outer,region.inner]:
			if radius<=absf(side):continue
			var half:=sqrt(radius*radius-side*side)
			for s:float in [along-half,along+half]:
				if s>0 and s<dist:cuts.append(s)
	cuts.sort()
	for i in range(cuts.size()-1):
		var length:=cuts[i+1]-cuts[i]
		if length<=.00001:continue
		var at:=a+dir*cuts[i]
		var wet:=inside(areas,at+dir*length*.5)
		if wet!=bool(t["in"]):
			var edge:=rim(areas,at)
			if wet:
				t.leg=0.0
				t.entered=edge
				t.enter_at=at
				if t.length==0:t.first=at
			elif t.leg>.0001:
				t.exits+=1
				t.exit_time=now-seconds*(1-cuts[i]/dist)
				if not t.entered.is_empty() and edge.p==t.entered.p and not edge.inner and not t.entered.inner:
					if (at-Vector2(edge.p)).dot(Vector2(t.enter_at)-Vector2(edge.p))<=.0001:t.cross=true
			t["in"]=wet
		if wet:
			t.leg+=length
			t.length=minf(LIMIT,t.length+length*paid)
			if not t.has("trail"):t.trail=PackedVector2Array()
			var end:=at+dir*length
			var trail:PackedVector2Array=t.trail
			if trail.size()>=2 and trail[-1].is_equal_approx(at) and trail[-2].direction_to(at).dot(dir)>.996:
				trail[-1]=end
			else:
				if trail.size()>=64:trail=trail.slice(2)
				trail.append(at)
				trail.append(end)
			t.trail=trail
	t.last=b
	t.moved=now
	owner.draft=t

func walk(g,a:Vector2,b:Vector2,now:float,seconds:float,paid:float)->void:
	if rank<2:return
	if g.coop.active:
		for w in g.coop.warnings.values():
			var part:=clampf((float(w.get("impact_at",INF))-now+seconds)/maxf(.000001,seconds),0,1)
			if part>0:segment(w,[circle(w.p,w.r,w.inner)],a,a.lerp(b,part),now-seconds*(1-part),seconds*part,paid)
		return
	for e in g.enemies:
		if e.hp<=0:continue
		if e.has("pattern"):
			var c:Dictionary=e.pattern
			segment(c,c.stages[c.stage],a,b,now,seconds,paid)
		elif e.get("charge",0)>0:
			var r:Dictionary=g.lord_attack(e)
			segment(e,[circle(e.get("strike_center",e.p),r.outer,r.inner)],a,b,now,seconds,paid)
		elif e.has("lob"):
			segment(e.lob,[circle(e.lob.target,g.EMBER_RADIUS)],a,b,now,seconds,paid)
	for f in g.floods:
		if f.get("hostile",false) and not f.get("blast",false):segment(f,[circle(f.p,f.r)],a,b,now,seconds,paid)

func settle(g,owner:Dictionary,areas:Array,caster:Vector2,miss:bool)->float:
	var t:Dictionary=owner.get("draft",{})
	owner.erase("draft")
	if rank<2 or not miss or t.is_empty() or t.serial!=serial or t.exits==0 or t.length<.01:return 0
	var impact:float=minf(g.clock,owner.get("impact_at",INF))
	var p:Vector2=t.last if owner.has("impact_at") and g.clock>impact else g.player
	if not p.is_equal_approx(t.last) or inside(areas,p) or g.health<=0 or g.fly_left>0:return 0
	var edge:=rim(areas,p)
	match rank:
		2:
			if edge.inner or edge.gap>12:return 0
		3:
			if not areas.any(func(v):return v.inner>0 and p.distance_to(v.p)<v.inner):return 0
		4:
			if not t.cross:return 0
		5:
			if Vector2(t.first).distance_to(caster)-p.distance_to(caster)<12:return 0
		6:
			if impact-t.exit_time>.20001:return 0
		7:
			if impact-t.moved<.29999:return 0
		8:
			if t.exits<2:return 0
	var gain:float=t.length if rank==9 else FORMS[rank][1]
	reserve=maxf(available(g.clock),gain)
	until=g.clock+WINDOW
	last_gain=gain
	caught=p
	return gain
