extends RefCounted

const SAND := Color("#ffb568")
const FROST := Color("#a1eaff")
const FORMS := {
	"auger":{"name":"钻砂卫","move":"地下突刺","shape":"spike","hp":47,"damage":12,"color":SAND,"rows":[".....oo.....","....oBBo....","...oBBBBo...","..oBBYYBBo..",".obbbbbbbbo.","..oObbbbOo..","...obbbbo...","..obboobbo..",".ooo....ooo."]},
	"kiln":{"name":"熔窑傀","move":"夹击火井","shape":"fork","hp":57,"damage":14,"color":Color("#ed925c"),"rows":["..oo....oo..","..oBo..oBo..",".oBBooooBBo.","obBbbYYbbBbo","obbbRrrRbbbo","obbbRrrRbbbo",".oBBBBBBBBo.","..oObbbOOo..","..ooo..ooo.."]},
	"caldera":{"name":"裂环炉王","move":"行进砂脊","shape":"ridge","hp":290,"damage":22,"color":SAND,"rows":["...oo.....oo...","...oBo...oBo...","..oBBBoooBBBo..",".oBBbbYYYbbBBo.","obBbbbbbbbbbBbo","obbbRRrrrRRbbbo","oBBbRrYYYrRbBBo",".oBbRRrrrRRbBo.","..oBbbbbbBbBo..",".oBBoo...ooBBo.","oooo.......oooo"]},
	"bell":{"name":"鸣霜使","move":"离身冰环","shape":"ring","hp":43,"damage":12,"color":FROST,"rows":[".....oo.....","....oBBo....","....oYYo....","...oBBBBo...","..oBbbbbBo..",".oBBbbbbBBo.","oBBBBBBBBBBo",".....YY.....",".....oo....."]},
	"needle":{"name":"冰钉哨","move":"定点冰楔","shape":"pin","hp":49,"damage":13,"color":Color("#89b4ef"),"rows":["...o.....o..","...Bo...Bo..","...oBooBo...","....oYYo....","...oBBBBo...","..oBbbbbBo..","...oBbbBo...","....obbo....",".....oo....."]},
	"ferryman":{"name":"寒潮渡主","move":"换潮","shape":"tide","hp":275,"damage":21,"color":FROST,"rows":[".......o.......","...o..oBo..o...","...BooBBBoob...","..oBBBBBBBBBo..",".....oYYYo.....","....oBBBBBo....","...oBbOOObBo...","..oBBbOOObBBo..",".oBBbbOOObbBBo.","oBBBbbbbbbbBBBo","...oooo.oooo..."]}
}

static func species(map: int, camp: int, boss: bool) -> String:
	if map==1:
		return "caldera" if boss else ("auger" if camp%2==0 else "kiln")
	return "ferryman" if boss else ("bell" if camp%2==0 else "needle")

static func assign(e: Dictionary, key: String) -> void:
	e.species = key
	e.kind = 0
	e.hp = float(FORMS[key].hp)
	e.max_hp = e.hp

static func region(p: Vector2, outer: float, inner := 0.0) -> Dictionary:
	return {"p":p,"outer":outer,"inner":inner}

static func attack(e: Dictionary, target: Vector2) -> Array:
	var origin: Vector2 = e.p
	var dir := origin.direction_to(target)
	if dir==Vector2.ZERO:
		dir = Vector2.RIGHT
	var stages := []
	match FORMS[e.species].shape:
		"spike":
			stages.append([region(target,17)])
		"fork":
			stages.append([region(target+dir.orthogonal()*17,20),region(target-dir.orthogonal()*17,20)])
		"ridge":
			var gap := minf(origin.distance_to(target),112)
			for i in (5 if e.get("awakened",false) else 3):
				stages.append([region(origin+dir*(gap+23*(i-1)),24)])
		"pin":
			stages.append([region(target,21)])
			stages.append([region(target,34,18)])
		"ring":
			stages.append([region(origin,94,34)])
		"tide":
			stages.append([region(origin,119,39)])
			stages.append([region(origin,39)])
			if e.get("awakened",false):
				stages.append([region(origin,119,52)])
	return stages

static func contains(r: Dictionary, point: Vector2) -> bool:
	var d := point.distance_to(r.p)
	return d<=r.outer and d>=r.inner
