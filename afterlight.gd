extends RefCounted

const Crop=preload("res://bud_crop.gd")
const RAYS:=[
	{}, {},
	{"cap":12,"time":1.25,"hint":"记下最近一击实际失血的一半，最多 12 点。连续 1.25 秒未再失血，一次收回。"},
	{"cap":24,"time":4.0,"hint":"记下最近一击实际失血，最多 24 点。4 秒内用地形挡住受击时来处的视线，一次收回。只跑远、没有遮挡不算。"},
	{"cap":32,"time":6.0,"hint":"记下最近一击实际失血，最多 32 点。6 秒内靠近未摘尽的芽灯或自己的烛台，距离不超过 32 且中间无遮挡，即可收回。不摘果，也不消耗灯的照射次数。"},
	{"cap":36,"time":2.0,"hint":"记下最近一击实际失血，最多 36 点。在受伤位置周围 20 距离内守满 2 秒即可收回；迈出光圈立即失去这次机会。可以在圈内移动和施法。"},
	{"cap":48,"time":5.0,"hint":"记下最近一击实际失血，最多 48 点。5 秒内若用石盾或血盾完整挡下一击，即可收回。只挡住一部分时，改记新伤。"},
	{"cap":48,"time":3.0,"hint":"记下最近一击实际失血，最多 48 点。3 秒内离开受伤处至少 72 距离，一次收回。看直线距离，绕圈不算；飞行或瞬移均可。"},
	{"cap":64,"time":3.0,"hint":"多次受伤只保留最大一笔尚未治好的伤，最多 64 点，不相加。连续 3 秒未再失血，一次收回。"},
	{"cap":INF,"time":2.5,"hint":"把这轮来袭实际打掉的生命记成余光。连续 2.5 秒未再失血，开始每秒收回 30 点，直到余光用尽。回填开始后只要再失血，旧余光立即熄灭，只记新的一击。"}
]
const RATE:=30.0
var rank:=0
var amount:=0.0
var elapsed:=0.0
var wound:=Vector2.ZERO
var source:=Vector2.INF
var flowing:=false

func clear() -> void:
	amount=0
	elapsed=0
	flowing=false

func configure(next:int) -> void:
	if next!=rank:
		clear()
		rank=next

func spend(actual:float) -> void:
	amount=maxf(0,amount-actual)
	if amount<=0.00001:clear()

func record(g,loss:float,absorbed:float,origin:Vector2) -> void:
	if rank<2:return
	if g.health<=0:
		clear()
		return
	if loss<=0:
		if rank==6 and amount>0 and absorbed>0:pay(g)
		return
	var value:=loss
	match rank:
		2:value*=0.5
		3:if not origin.is_finite():value=0
		8:value=maxf(amount,loss)
		9:if not flowing:value+=amount
	clear()
	source=origin
	wound=g.player
	amount=minf(value,minf(RAYS[rank].cap,g.max_health()-g.health))

func advance(g,dt:float) -> void:
	if amount<=0 or dt<=0:return
	var previous:=elapsed
	elapsed+=dt
	var limit:float=RAYS[rank].time
	if rank in [3,4,6,7] and elapsed>=limit:
		clear()
		return
	match rank:
		2,8:if elapsed>=limit:pay(g)
		3:if not g.unobstructed(source,g.player,INF):pay(g)
		4:
			for lamp in g.floods:
				if lamp.ttl<=0:continue
				if not (lamp.get("deployable","")=="beacon" or (lamp.has("picked") and not Crop.empty(lamp))):continue
				if g.unobstructed(lamp.p,g.player,32):
					pay(g)
					break
		5:
			if wound.distance_to(g.player)>20:clear()
			elif elapsed>=limit:pay(g)
		7:if wound.distance_to(g.player)>=72:pay(g)
		9:
			var active_dt:=maxf(0,elapsed-limit)-maxf(0,previous-limit)
			if active_dt<=0:return
			if not flowing:g.flash_afterlight()
			flowing=true
			g.restore_health(minf(amount,active_dt*RATE))

func pay(g) -> void:
	g.flash_afterlight()
	g.restore_health(amount)

func cue() -> String:
	var remaining:=maxf(0,RAYS[rank].time-elapsed)
	match rank:
		3:return "避入掩体 %.1fs"%remaining
		4:return "靠近灯火 %.1fs"%remaining
		5:return "守住原地 %.1fs"%remaining
		6:return "完整挡击 %.1fs"%remaining
		7:return "离开光圈 %.1fs"%remaining
	return "正在回填" if flowing else "再等 %.1fs"%remaining
