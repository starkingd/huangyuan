extends RefCounted

const HINT := {
	2:"剩余冷却最长的一招让出一半恢复速度，给最先能转好的一招。",
	3:"恰有两招冷却时，短钟停走，长钟双速追平；随后两招同步就绪。",
	4:"正在冷却的招式若有元素相同，优先转好剩余最短的一招。与它同元素、剩余最长的一招暂停为它供时。",
	5:"一招进入最后 1 秒基础冷却时，其他冷却中的招式各让一半速度，送它先就绪。",
	6:"法力不足以施放的冷却招式暂停，把速度给当前付得起、剩余冷却最短的一招。没有可接手的招式时正常恢复。",
	7:"生命低于一半时，把剩余冷却最长的一招非救援术的恢复速度，转给最快能就绪的救援术。",
	8:"指定一招为后钟。后钟暂停，把自己的恢复速度均分给其他冷却中的招式；无人可分就自行恢复。",
	9:"指定一招为主钟。主钟冷却时，其他冷却中的招式全部停走，把恢复速度交给主钟；主钟就绪即归还。",
}
const AID := ["heal","vigil","springwell","budlamp","bulwark","sacrifice","drain"]
const EPS := 0.000001

# Capture only the conditions this form uses. An unconfirmed cast never lends or receives time.
static func context(g) -> Dictionary:
	var rank:int=g.passive_totals.get("clock_rank",0)
	var c:={"rank":rank,"focus":g.clock_slot,"enabled":[false,false,false,false],"tags":[[],[],[],[]],"paid":[false,false,false,false],"aid":[false,false,false,false],"low":false}
	if rank==7:c.low=g.health<g.max_health()*0.5
	for i in 4:
		var item:Dictionary=g.sealed if i==3 else g.slots[i]
		if item.is_empty() or g.coop.field_pending.has(item.get("uid","")):continue
		var spec:Dictionary=g.Catalog.describe(item)
		c.enabled[i]=spec.type!="passive"
		if rank==4:c.tags[i]=spec.elements
		if rank==6:c.paid[i]=g.energy>=g.cast_cost(spec)
		if rank==7:c.aid[i]=spec.type in AID
	return c

static func shares(a:Array,b:Array) -> bool:
	for tag in a:
		if tag in b:return true
	return false

# Stop at a readiness or a rule boundary, even when a frame spans the entire event.
# Budget and ETA are both in base cooldown seconds; the caller applies the common clock rate.
static func run(clocks:Array,c:Dictionary,budget:=INF) -> Dictionary:
	var left:=clocks.duplicate()
	var eta:=[0.0,0.0,0.0,0.0]
	var initial: Array=[]
	var elapsed:=0.0
	while true:
		var live:Array[int]=[]
		for i in 4:
			if c.enabled[i] and left[i]>EPS:live.append(i)
		live.sort_custom(func(a:int,b:int)->bool:return a<b if left[a]==left[b] else left[a]<left[b])
		var speed:=[1.0,1.0,1.0,1.0]
		var step:=INF
		if live.size()>1:
			var first:=live.front() as int
			var last:=live.back() as int
			match c.rank:
				2:
					speed[first]=1.5
					speed[last]=0.5
				3:
					if live.size()==2 and left[last]-left[first]>EPS:
						speed[first]=0.0
						speed[last]=2.0
						step=(left[last]-left[first])/2.0
				4:
					for recipient in live:
						for k in range(live.size()-1,-1,-1):
							var donor:=live[k]
							if donor!=recipient and shares(c.tags[recipient],c.tags[donor]):
								speed[recipient]=2.0
								speed[donor]=0.0
								break
						if speed[recipient]>1.0:break
				5:
					if left[first]>1.0+EPS:step=left[first]-1.0
					else:
						for i in live:
							if i!=first:
								speed[i]=0.5
								speed[first]+=0.5
				6:
					for recipient in live:
						if not c.paid[recipient]:continue
						for donor in live:
							if not c.paid[donor]:
								speed[donor]=0.0
								speed[recipient]+=1.0
						break
				7:
					if c.low:
						for recipient in live:
							if not c.aid[recipient]:continue
							for k in range(live.size()-1,-1,-1):
								if not c.aid[live[k]]:
									speed[live[k]]=0.0
									speed[recipient]=2.0
									break
							break
				8,9:
					if c.focus in live:
						for i in live:
							if c.rank==8:speed[i]=0.0 if i==c.focus else 1.0+1.0/(live.size()-1)
							else:speed[i]=float(live.size()) if i==c.focus else 0.0
		if initial.is_empty():initial=speed
		for i in 4:
			if left[i]>0.0 and speed[i]>0:step=minf(step,left[i]/speed[i])
		if is_inf(step) or elapsed>=budget:break
		step=minf(step,budget-elapsed)
		elapsed+=step
		for i in 4:
			if left[i]<=0:continue
			left[i]=maxf(0.0,left[i]-speed[i]*step)
			if left[i]<=EPS:
				left[i]=0.0
				eta[i]=elapsed
		if elapsed>=budget:break
	return {"left":left,"eta":eta,"rate":initial}
