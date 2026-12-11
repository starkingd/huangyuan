extends RefCounted

# Half-width, outward hit, return hit, mana, cooldown, rule.
const FORMS:=[
	[],[21,19,0,24,2.8,"浪头向前扫过，命中并减速沿途目标。遇到障碍，只有被挡住的那部分浪会消失。"],
	[21,39,0,16,2.4,"浪头撞上前排就碎。每股水只打沿路第一个目标；想打后排，先找前排露出的空隙。"],
	[35,48,0,19,3.2,"两股浪分别扫过准星两翼，中间宽 30 的水道没有伤害。要打单人，把一翼对准他。"],
	[28,55,0,20,3.6,"准星定出水线（距你 24 至 144）。水在此之前不伤人，浮出后才打后排；潜行时同样会被墙截断。"],
	[28,0,74,18,3.8,"去程只探岸，不造成伤害或减速。碰到实墙或树石的那部分沿原路折返，才打出伤害。"],
	[35,18,0,26,5.4,"七股水共分水压。每挡掉一股，剩下的每股就更重；七股畅通时每敌 18，单股穿过窄口时 126。不能打到被墙遮住的位置。"],
	[28,18,56,26,5.6,"准星定退潮线（距你 24 至 144）。浪走到线便原路回头，不需要岸；提前遇墙的那部分消散，不会折返。"],
	[35,0,18,29,6.2,"去程不伤人。每股撞岸后都折向你施法时的脚下，可分别打中同一人一次。你后来移动，汇流点不会跟着走。"],
	[35,36,108,30,7.0,"撞到树、石或墙的那部分浪才沿原路折返。去程基础 36，回程 108；每个目标每程最多受击一次。"]]

static func depth(aim:float) -> float:return clampf(aim,24,144)

static func mask_for(rank:int) -> int:return 99 if rank==3 else 127

static func turns(rank:int,trace:Dictionary) -> bool:
	if rank==7:return not trace.blocked
	return rank in [5,8,9] and (not trace.tile.is_empty() or not trace.get("prop",{}).is_empty())

static func return_to(rank:int,origin:Vector2,edge:Vector2,heading:Vector2) -> Vector2:
	return origin if rank==8 else edge-heading*(edge-origin).dot(heading)
