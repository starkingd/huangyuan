extends RefCounted

const NAMES := ["苔原古道","赤砂双环","霜河渡口"]
const DIFFICULTIES := [
	{"name":"标准","hp":1.0,"damage":1.0,"scroll":0.40,"bonus":0.50},
	{"name":"险境","hp":1.25,"damage":1.15,"scroll":0.52,"bonus":0.65},
	{"name":"绝境","hp":1.55,"damage":1.35,"scroll":0.65,"bonus":0.80}
]
const BIOMES := [
	{"seed":58428,"ground":[Color("#243d35"),Color("#29453a"),Color("#304b3f"),Color("#364e43")],"road":[Color("#4f483d"),Color("#595144"),Color("#605849")]},
	{"seed":91347,"ground":[Color("#58413a"),Color("#694a41"),Color("#725145"),Color("#805e4d")],"road":[Color("#9b7754"),Color("#a07e5c"),Color("#ab8763")]},
	{"seed":61832,"ground":[Color("#32494e"),Color("#3c575a"),Color("#446064"),Color("#4d6a6c")],"road":[Color("#738684"),Color("#7e9290"),Color("#849997")]}
]

static func layout(index: int) -> Dictionary:
	var desert := index==1
	var s := Vector2(990,1190) if desert else Vector2(280,970)
	var c := [Vector2(790,1020),Vector2(1175,1035),Vector2(465,790),Vector2(800,590),Vector2(1150,680),Vector2(1510,840),Vector2(530,405),Vector2(900,325),Vector2(1510,420),Vector2(1250,280)] if desert else [Vector2(460,910),Vector2(670,700),Vector2(405,430),Vector2(855,930),Vector2(980,600),Vector2(1100,355),Vector2(1330,775),Vector2(1465,1090),Vector2(1580,520),Vector2(1720,300)]
	var g := [Vector2(310,610),Vector2(1710,710),Vector2(920,175),Vector2(1340,1225)] if desert else [Vector2(250,250),Vector2(720,1210),Vector2(1740,925),Vector2(1320,175)]
	var p := [Vector2(650,855),Vector2(970,660),Vector2(1380,930),Vector2(735,365),Vector2(1430,290)] if desert else [Vector2(535,600),Vector2(765,1025),Vector2(1060,475),Vector2(1435,905),Vector2(1640,405)]
	var routes := [[s,c[0],p[0],c[2],g[0],c[6],p[3],c[7],g[2]],[c[7],c[9],p[4],c[8],g[1],c[5],p[2],c[1],s],[c[0],c[3],p[1],c[4],c[1],g[3]],[c[2],c[3],c[7]],[c[4],c[8]]] if desert else [[s,c[0],c[1],p[0],c[2],g[0]],[c[0],p[1],g[1]],[p[1],c[3],c[4],p[2],c[5],g[3]],[c[1],c[4],c[6],p[3],c[7],g[2]],[g[3],c[9],p[4],c[8],c[6]]]
	return {"spawn":s,"camps":c,"gates":g,"names":["西砂隘","东砂口","北环门","南矿门"] if desert else ["寒松渡","旧渔港","浮冰渡","上游渡"],"pools":p,"paths":routes}
