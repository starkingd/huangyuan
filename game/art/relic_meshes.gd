extends RefCounted

const Facets=preload("res://art/guard_model.gd")
const WOOD:=Color("#733f35")
const STONE:=Color("#455369")
const DARK:=Color("#232536")
const PATINA:=Color("#246559")
const JADE:=Color("#95ffde")
const GOLD:=Color("#d19341")
const EDGE:=Color("#ffd37e")
const CLOTH:=Color("#be3728")

# The lid is modelled relative to its back hinge. Y=0 is the floor for static parts.
static func bake(cache:Dictionary) -> void:
	var m:=Facets.new()
	for part in ["relic","lid","archive","books","crystal","portal","oak","crown","root","branch","seal","pilgrim","crag","bastion","wave","blaze","coat","mantle","sleeve","boot","scarf","bow","arrow","staff","buckler","tuft","flowers","pebbles"]:
		m.builder=SurfaceTool.new()
		m.builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		match part:
			"tuft","flowers":
				for i in 19:
					var a:=i*2.4
					var axis:=Vector3(cos(a),0,sin(a))
					var p:=axis*sqrt(float(i))*1.1
					var tip:=p+axis*2+Vector3.UP*(3+sin(i*8)*1.9)
					var edge:=axis.cross(Vector3.UP)*.83
					var mid:=p.lerp(tip,.65)+Vector3.UP
					m.triangle(p-edge,mid,p+edge,Color("#719377"))
					m.triangle(p+edge,mid,tip,Color("#d3d787"))
					if part=="flowers" and i%3==1:
						m.band(tip,Vector3(2,1.3,2),EDGE if i%2 else CLOTH,.67,Vector3.ZERO,5)
			"pebbles":
				for i in 5:
					m.band(Vector3(sin(i*3.)*7.,.3,cos(i*4.)*5),Vector3(4.-.45*i,1.6,3.),STONE.lightened(.05*i),.7,Vector3.ZERO,5)
			"coat":
				var indigo:=Color("#233662")
				m.band(Vector3(0,7,0),Vector3(16,10,13),indigo,.62)
				m.band(Vector3(0,3,0),Vector3(16,.95,13),GOLD)
				m.band(Vector3(0,13,0),Vector3(11,9,9),indigo,1.27)
				m.band(Vector3(0,11,0),Vector3(13,2,12),GOLD)
				m.band(Vector3(0,20,0),Vector3(11,10,10),Color("#101727"))
				m.band(Vector3(0,17.5,0),Vector3(15,4,13),Color("#dd3522"))
				m.band(Vector3(0,23,-2),Vector3(24,1.2,21),EDGE,1,Vector3.ZERO,16,-.10)
				m.band(Vector3(0,24,-2),Vector3(25,4,22),indigo,.44,Vector3.ZERO,16,-.10)
				m.band(Vector3(0,25,-1.6),Vector3(15,.8,14),Color("#408ca2"),1,Vector3.ZERO,16,-.1)
				m.band(Vector3(0,26,-1),Vector3(11,1.3,11),EDGE)
				m.band(Vector3(0,29,-1),Vector3(11,7,11),indigo,.26,Vector3(-5,0,-2))
				m.band(Vector3(-6,31,-2),Vector3(3,9,4),indigo,.04,Vector3(-3,0,-2),6,1.3)
				m.gem(Vector3(0,26,5.5),2.8,GOLD)
				m.gem(Vector3(0,26,6.4),1.9,JADE)
				m.gem(Vector3(0,11,6),1.7,JADE)
				for s in [-1,1]:
					m.band(Vector3(2*s,21,4.7),Vector3(2.7,1.1,1),JADE)
					m.band(Vector3(4*s,6,5),Vector3(2,8,1.4),PATINA,.48,Vector3(-2*s,0,0))
			"mantle":
				m.band(Vector3(0,-7,0),Vector3(8,15,2),Color("#215177"),.58,Vector3.ZERO,5)
				m.band(Vector3(0,-13,0),Vector3(8,1,2.2),EDGE)
				m.gem(Vector3(0,-10,-1.2),2,JADE)
			"sleeve":
				m.band(Vector3(0,-4,0),Vector3(6,9,6),Color("#25497b"),.8)
				m.band(Vector3(0,-1,0),Vector3(7,3,7),Color("#15294c"),.7)
				m.band(Vector3(0,-2,0),Vector3(7,.8,7),EDGE)
				m.band(Vector3(0,-7,0),Vector3(6.5,2,6.5),GOLD)
				m.band(Vector3(0,-9,0),Vector3(4,3,4),DARK)
			"boot":
				m.band(Vector3(0,-3,0),Vector3(4,7,5),DARK)
				m.band(Vector3(0,-6,1),Vector3(4.5,3,7),DARK)
				m.band(Vector3(0,-5,0),Vector3(4.7,1,5),GOLD)
			"scarf":
				m.band(Vector3.ZERO,Vector3(3.6,.94,5.6),Color("#f2371d"),1,Vector3.ZERO,5)
				m.band(Vector3(1.5,0,0),Vector3(.47,1,5.4),Color("#ff9257"))
			"bow":
				for s in [-1,1]:
					m.band(Vector3(0,s*4,1),Vector3(1.7,9,1.8),GOLD,1,Vector3(0,0,-4*s))
					m.band(Vector3(0,s*7,-2),Vector3(1.2,4,1.2),JADE,1,Vector3(0,0,-3*s))
				m.gem(Vector3(0,0,2.2),1.6,JADE)
			"arrow":
				m.band(Vector3(0,-6,0),Vector3(.8,12,.8),EDGE)
				m.band(Vector3(0,-1,0),Vector3(3.5,4,2),Color.WHITE,.04,Vector3.ZERO,4)
				m.band(Vector3(0,-11,0),Vector3(3,4,2),JADE,.22,Vector3.ZERO,4)
			"staff":
				m.band(Vector3.ZERO,Vector3(1.3,19,1.3),WOOD)
				for s in [-1,1]:
					m.band(Vector3(s*2.6,11,0),Vector3(1.4,7,1.4),EDGE,.25,Vector3(s*3,0,0))
				m.band(Vector3(0,9,0),Vector3(5,4,5),GOLD,.6)
				m.band(Vector3(0,12,0),Vector3(4,5,4),Color("#78efff"),.4)
			"buckler":
				m.band(Vector3.ZERO,Vector3(12,13,4),GOLD,1.26)
				m.band(Vector3(0,0,1),Vector3(11,11,4),PATINA,1.22)
				for s in [-1,1]:
					m.band(Vector3(s*4,1,3),Vector3(1,7,1),EDGE,.55,Vector3(s*2,0,0))
				m.gem(Vector3(0,0,3),3,EDGE)
				m.gem(Vector3(0,0,4),1.8,JADE)
			"wave":
				# A curled cross-section extruded across one collision lane.
				var curve:=[Vector2(-7,0),Vector2(-3,.34),Vector2(-2,.85),Vector2(.3,1.12),Vector2(2.4,1),Vector2(3.6,.72),Vector2(1,.82),Vector2(.2,.48),Vector2(3,0)]
				for i in curve.size()-1:
					var a:=Vector3(-.51,curve[i].y,curve[i].x)
					var b:=Vector3(-.51,curve[i+1].y,curve[i+1].x)
					var edge:=Vector3.RIGHT*1.02
					var paint:=Color("#c8fff9") if i in [2,3,4,5] else Color("#219cbf").darkened(.07*absf(i-4))
					m.triangle(a,b,a+edge,paint)
					m.triangle(a+edge,b,b+edge,paint.lightened(.06))
					for side in [-.51,.51]:m.triangle(Vector3(side,0,0),Vector3(side,a.y,a.z),Vector3(side,b.y,b.z),paint)
			"blaze":
				for i in 5:
					var r:=Vector3(cos(i*2.4),0,sin(i*2.4))
					var h:=1.-i*.13
					m.band(r*.7+Vector3.UP*h*.48,Vector3(1.65,h,1.4),Color("#ff5022"),.06,r*1.3,5)
					m.band(r+Vector3.UP*h*.27,Vector3(1.25,h*.6,1.2),Color("#ffcf59"),.05,r*.7,5)
			"relic":
				m.band(Vector3(0,4,0),Vector3(20,8,13),PATINA,1.04)
				m.band(Vector3(0,7,0),Vector3(21,1.2,14),GOLD)
				m.band(Vector3(0,7.6,0),Vector3(19,.4,12),DARK)
				m.band(Vector3(0,.9,0),Vector3(21,1.6,14),GOLD)
				for s in [-1,1]:
					m.band(Vector3(6*s,4,0),Vector3(2,8.4,14),GOLD)
					m.gem(Vector3(6*s,4,6.6),.8,EDGE)
				m.gem(Vector3(0,6,6),2.8,GOLD)
				m.gem(Vector3(0,6,7),1.5,JADE)
			"lid":
				m.band(Vector3(0,2,6),Vector3(21,5,14),PATINA,.8)
				for s in [-1,1]:m.band(Vector3(6*s,2,6),Vector3(2,5.7,15),GOLD)
				m.band(Vector3(0,0,6),Vector3(21,.9,14),EDGE)
			"archive":
				m.band(Vector3(0,9,0),Vector3(22,18,8),WOOD)
				for h in [1,9,17]:
					m.band(Vector3(0,h,0),Vector3(25,2.4,12),GOLD)
				for s in [-1,1]:m.band(Vector3(s*9,9,0),Vector3(2,18,10),DARK)
				m.band(Vector3(0,18,0),Vector3(27,3,14),STONE,.72)
				m.gem(Vector3(0,18,6),2,EDGE)
			"books":
				for s in [-1,1]:
					for i in 7:
						var h:=5.4+i%3*.4
						var tint:Color=[PATINA,CLOTH,EDGE,STONE][i%4]
						m.band(Vector3((i-3)*2.1,5,s*4),Vector3(2.3,h,2),tint)
						m.band(Vector3((i-3)*2.1,6,s*4),Vector3(2.4,.6,2.4),EDGE)
			"crystal":
				for i in 7:
					var p:=Vector3(sin(4*i),0,cos(4*i))*minf(i*3,6)
					var h:=18.0 if i==0 else 8.+i%3*3
					m.band(p+Vector3.UP*h*.43,Vector3(5,h*.84,5),Color("#d6eeee"),1.26,p*.46,5)
					m.band(p*1.28+Vector3.UP*h*.91,Vector3(5,5,5),Color.WHITE,.01,p*.14,5)
			"portal":
				for s in [-1,1]:
					var col:=Vector3(s*24,0,0)
					m.band(col+Vector3.UP*26,Vector3(9,52,10),STONE,.88)
					for y in [3,46]:
						m.band(col+Vector3.UP*y,Vector3(15,7,15),DARK)
						m.band(col+Vector3.UP*(y+3),Vector3(15,1,15),GOLD)
					m.band(col+Vector3.UP*42,Vector3(10,2,12),GOLD)
					m.band(col+Vector3(s*6,33,0),Vector3(5,24,1),CLOTH,1.35,Vector3(-s*3,0,0))
					m.gem(col+Vector3(0,29,5),4,JADE)
					m.band(Vector3(s*34,57,0),Vector3(5,14,12),GOLD,.08,Vector3(s*10,0,0))
				m.band(Vector3(0,50,0),Vector3(80,6,16),GOLD)
				m.band(Vector3(0,54,0),Vector3(86,7,20),DARK,.67)
				m.band(Vector3(0,57,0),Vector3(58,2,15),GOLD)
				m.gem(Vector3(0,51,9),6,EDGE)
				m.gem(Vector3(0,51,11),3,PATINA)
			"oak":
				m.band(Vector3(0,12,0),Vector3(14,25,12),WOOD,.63,Vector3(1,0,-2))
				for s in [-1,1]:
					m.band(Vector3(s*6,20,0),Vector3(5,13,6),WOOD,.48,Vector3(s*10,0,0))
					m.band(Vector3(s*2.7,15,5),Vector3(4,1.4,2),JADE,1,Vector3.ZERO,6,s*.4)
				m.gem(Vector3(0,10,6),3,GOLD)
				m.gem(Vector3(0,10,7),2,JADE)
			"root":
				m.band(Vector3(0,-4,0),Vector3(6,9,7),WOOD,.61,Vector3(0,0,-3))
				m.band(Vector3(0,-7,2),Vector3(6,3,9),Color("#543831"),.7)
			"branch":
				m.band(Vector3(0,-5,0),Vector3(5,12,5),WOOD,.8)
				m.band(Vector3(0,-10,1),Vector3(7,7,7),WOOD,.8)
				m.band(Vector3(0,-8,1),Vector3(7.5,2,7.5),PATINA)
				m.gem(Vector3(0,-10,4),2,JADE)
				m.band(Vector3(0,-1,0),Vector3(9,5,9),Color("#709944"),.6)
			"crown":
				for i in 8:
					var d:=Vector3(cos(i*2.4),0,sin(i*2.4))*minf(10,i*3)
					var top:=d+Vector3.UP*(8-i*1.2)
					m.band(top,Vector3(16,10,14),Color.WHITE.darkened(.065*i),.7,Vector3.ZERO,7)
					m.band(top+Vector3.UP*3,Vector3(11,6,10),Color("#e1ffa7"),.48,d*.25,6)
					m.band(top+Vector3.UP*6,Vector3(2,4,3),EDGE,.08,d*.26,4)
			"seal":
				m.band(Vector3.ZERO,Vector3(9,10,2.6),DARK)
				for s in [-1,1]:
					m.gem(Vector3(0,0,1.4*s),4.7,EDGE)
					m.band(Vector3(0,0,2*s),Vector3(4,5,2),Color.WHITE,.8)
			"pilgrim":
				m.band(Vector3(0,10,0),Vector3(16,18,12),STONE,.6)
				m.band(Vector3(0,21,0),Vector3(9,9,9),DARK)
				m.band(Vector3(0,24,0),Vector3(22,6,19),STONE,.12)
				m.band(Vector3(0,22,0),Vector3(22,.7,19),GOLD)
				m.band(Vector3(0,17,0),Vector3(13,3,12),CLOTH)
				m.band(Vector3(-6,12,-3),Vector3(4,11,1),CLOTH,.7,Vector3(6,0,0))
				for s in [-1,1]:m.gem(Vector3(s*2,20,4.3),.8,JADE)
			"crag":
				for i in 7:
					var d:=Vector3(cos(i*2.4),0,sin(i*2.4))*minf(12,i*3)
					var h:=25-i*3
					m.band(d+Vector3.UP*h*.43,Vector3(17,h,14),STONE.lightened(i*.035),.6,Vector3(4,0,-3),6)
					m.band(d+Vector3(2,h*.87,-1),Vector3(9,2,7),PATINA,.7)
			"bastion":
				for i in 4:
					m.band(Vector3(0,i*5+2.5,0),Vector3(15,5.5,15),Color.WHITE.darkened(.12*(i%2)),.98,Vector3.ZERO,8)
				m.band(Vector3(0,19,0),Vector3(15,1,15),EDGE)
				m.band(Vector3(0,21,0),Vector3(15,2,15),STONE)
				for s in [-1,1]:
					m.gem(Vector3(0,12,7*s),4.5,GOLD)
					m.gem(Vector3(0,12,8*s),2.8,EDGE)
		cache[part]=m.builder.commit()
	m.free()
