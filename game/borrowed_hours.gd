extends RefCounted

const FORMS := {
	2:[8,4.0,"拾回最快转好的那招，只能借它最后 2 秒。"],
	3:[10,5.0,"把剩余冷却最长的一招向前拨一半。例如还差 12 秒，就先借 6 秒。"],
	4:[12,5.5,"将最慢的一招拨到第二慢的一招所在的时刻；只借两者的差额。"],
	5:[10,5.0,"拨针指定一招，预支最多 3 秒。不必把时间花在最慢的招上。"],
	6:[14,7.0,"指定一招。若它已走到基础冷却的最后三分之一，立即借回整招。"],
	7:[16,9.0,"选一招，再取与它至少一种元素相同、剩余冷却最短的另一招。两招同时前拨，以较短的剩余时间为限。"],
	8:[18,15.0,"指定一招留在今晚。其余可借的招式全数就绪，留下的这招一秒也不提前。"],
	9:[18,24.0,"瞄脚下，只借回剩余冷却最长的一招。向技能方位拨针，所有可借招式一同向前走该招的剩余秒数，到就绪为止。每招下次施放各还各的时间。"],
}
const DIRS := [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]
const CENTER := 13.0

static func hand(offset:Vector2)->int:
	if offset.length()<=CENTER:return -1
	return posmod(roundi((offset.angle()+PI/2)/(PI/2)),4)

static func plan(g,index:int,rank:int,target:Vector2)->Dictionary:
	var pointer:=hand(g.project(target)-g.project(g.player)) if rank>=5 else -1
	var rows:Array[int]=[]
	var spec:={}
	for i in 4:
		var item:Dictionary=g.sealed if i==3 else g.slots[i]
		if i==index or item.is_empty() or g.casts[i]<=0:continue
		if g.borrowed_time.has(item.get("uid",item.id)) or g.coop.field_pending.has(item.get("uid","")):continue
		var s:Dictionary=g.Catalog.describe(item)
		if s.type=="passive" or s.program.has("hours") or s.program.get("fold","")=="home_fold":continue
		if g.can_return(i,item) or g.wing_recast(i,item) or g.night.get("slot",-1)==i or not g.forge_cells(item).is_empty() or not g.door_cells(item).is_empty():continue
		rows.append(i)
		spec[i]=s
	var out:={"loans":{},"pointer":pointer,"error":"","eligible":rows}
	if rows.is_empty():
		out.error="没有正在冷却且可预支的刻印"
		return out
	rows.sort_custom(func(a:int,b:int)->bool:return a<b if g.casts[a]==g.casts[b] else g.casts[a]>g.casts[b])
	var longest:int=rows[0]
	var picked:int=longest if pointer<0 else pointer
	if not rows.has(picked):
		out.error="这一格不能借时"
		return out
	var shortest:int=longest
	for i in rows:
		if g.casts[i]<g.casts[shortest]:shortest=i
	match rank:
		2:
			if g.casts[shortest]<=2:out.loans[shortest]=g.casts[shortest]
			else:out.error="没有走到最后 2 秒的招式"
		3:out.loans[longest]=g.casts[longest]*0.5
		4:
			if rows.size()<2 or is_equal_approx(g.casts[longest],g.casts[rows[1]]):out.error="须有两招冷却，且最慢的一招尚未追平"
			else:out.loans[longest]=g.casts[longest]-g.casts[rows[1]]
		5:out.loans[picked]=minf(3,g.casts[picked])
		6:
			if g.casts[picked]<=spec[picked].cd/3.0:out.loans[picked]=g.casts[picked]
			else:out.error="这招还没走到基础冷却的最后三分之一"
		7:
			var partner:=-1
			for i in rows:
				if i!=picked and g.Catalog.Program.Meter.shares(spec[picked].elements,spec[i].elements) and (partner<0 or g.casts[i]<g.casts[partner]):partner=i
			if partner<0:out.error="还需要一招正在冷却的同元素刻印"
			else:
				var common:=minf(g.casts[picked],g.casts[partner])
				out.loans[picked]=common
				out.loans[partner]=common
		8:
			for i in rows:
				if i!=picked:out.loans[i]=g.casts[i]
			if out.loans.is_empty():out.error="留下一招之外，至少还要有一招可借"
		9:
			for i in rows:
				if pointer>=0 or i==picked:out.loans[i]=minf(g.casts[i],g.casts[picked])
	return out
