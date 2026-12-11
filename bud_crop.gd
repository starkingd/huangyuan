extends RefCounted

static var rules:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/buds.json"))

static func rule(rank:int) -> Dictionary:
	return rules[clampi(rank,1,rules.size())-1]

static func age(lamp:Dictionary) -> float:
	return maxf(0,float(rule(lamp.get("crop",1)).life)-lamp.ttl)

static func ripe(lamp:Dictionary) -> int:
	var r:=rule(lamp.get("crop",1))
	var t:=age(lamp)
	if t<r.ripe:return 0
	if r.has("second"):return 1+int(t>=r.second)
	if r.has("regrow") and lamp.has("cut"):return 1+int(t>=lamp.cut+r.regrow)
	return 1

static func yield_now(lamp:Dictionary) -> float:
	var r:=rule(lamp.get("crop",1))
	if r.has("peak"):return r.heal+floorf(r.bonus*pow(minf(1,age(lamp)/r.peak),2))
	return maxf(0,r.heal-lamp.get("used",0.0))

static func empty(lamp:Dictionary) -> bool:
	var r:=rule(lamp.get("crop",1))
	return lamp.picked>=(2 if r.has("second") or r.has("regrow") else 1)
