extends RefCounted

const FORMS := {
	2:[15,5.0,"抽出点中的一块铁板，单开一格。"],
	3:[18,6.0,"抽出点中的铁板，连同与它共边的本印铁板一起化剑。"],
	4:[18,6.5,"只将已经挨打、尚未被摧毁的本印铁板化剑。完好的继续挡路。"],
	5:[20,7.0,"点一块铁板作为门柱保留，其余本印铁板一起化剑。"],
	6:[20,7.5,"抽出距自己不超过 34 的本印铁板。靠墙端开侧门，贴墙中段开宽门。"],
	7:[24,8.0,"只抽出距活敌不超过 22 的本印铁板。在追兵真正贴近的一侧布剑。"],
	8:[26,10.0,"点本印铁板，沿横竖两轴中较长的连续自家铁墙拆出整排剑；两排一样长时取横排，不在转角拐弯。"],
	9:[30,12.0,"点本印铁板，沿四边相接的自家铁墙一路化剑，能拐弯、能分岔。瞄空地则只卸本印尚存的铁板，包括已经断开的。"],
}
const SIDES := [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]
const SEED_REACH:=157.0

static func plan(g,rank:int,own:Array,target:Vector2)->Dictionary:
	var chosen:Array=[]
	var out:={"cells":chosen,"seed":null,"error":""}
	var pick:Dictionary=g.wall_at(target)
	var aimed:=own.has(pick)
	if rank in [2,3,5,8,9] and aimed:
		var foot:Vector2=pick.box.get_center()
		if foot.distance_to(g.player)>SEED_REACH:
			out.error="铁板超出点选范围"
			return out
		out.seed=foot
	elif rank in [2,3,5,8]:
		out.error="瞄准本印仍在场的铁板"
		return out
	elif rank==9 and not pick.is_empty():
		out.error="须从本印的铁板起剑；瞄空地只卸本印"
		return out
	match rank:
		2:chosen.append(pick)
		3:
			for w in own:
				var d:Vector2=(w.box.get_center()-out.seed).abs()
				if d.x+d.y<=g.WALL_CELL:chosen.append(w)
		4:
			for w in own:
				if w.hp<w.max_hp:chosen.append(w)
		5:
			for w in own:
				if not is_same(w,pick):chosen.append(w)
		6:
			for w in own:
				if g.player.distance_squared_to(w.box.get_center())<=34*34:chosen.append(w)
		7:
			for w in own:
				for e in g.enemies:
					if e.hp>0 and e.p.distance_squared_to(w.box.get_center())<=22*22:
						chosen.append(w)
						break
		8,9:
			if not aimed:chosen.append_array(own)
			else:
				var owner:String=g.coop.account if g.coop.active else ""
				var iron:={}
				for w in g.walls:
					if w.hp>0 and w.ttl>0 and w.get("metal",false) and w.get("owner","")==owner:iron[w.box.get_center()]=w
				var start:Vector2=out.seed
				if rank==8:
					for axis:Vector2 in [Vector2.RIGHT,Vector2.DOWN]:
						var line:Array=[pick]
						for signum in [-1,1]:
							var step:Vector2=axis*g.WALL_CELL*signum
							var next:=start+step
							while iron.has(next):
								line.append(iron[next])
								next+=step
						if line.size()>chosen.size():chosen.assign(line)
				else:
					var visit:Array[Vector2]=[start]
					iron.erase(start)
					chosen.append(pick)
					while not visit.is_empty():
						var p:Vector2=visit.pop_back()
						for dir:Vector2 in SIDES:
							var n:Vector2=p+dir*g.WALL_CELL
							if iron.has(n):
								chosen.append(iron[n])
								visit.append(n)
								iron.erase(n)
	if chosen.is_empty():
		out.error={4:"没有受损仍在场的铁板",5:"没有可拆的其余铁板",6:"靠近铁墙再开门",7:"还没有敌人贴近铁板"}.get(rank,"没有可化剑的铁板")
	return out
