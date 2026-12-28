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
	for part in ["relic","lid","archive","books","crystal","oak","root","branch","seal","wave","blaze","arrow"]:
		m.builder=SurfaceTool.new()
		m.builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		match part:
			"arrow":
				m.band(Vector3(0,-6,0),Vector3(.8,12,.8),EDGE)
				m.band(Vector3(0,-1,0),Vector3(3.5,4,2),Color.WHITE,.04,Vector3.ZERO,4)
				m.band(Vector3(0,-11,0),Vector3(3,4,2),JADE,.22,Vector3.ZERO,4)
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
			"seal":
				m.band(Vector3.ZERO,Vector3(9,10,2.6),DARK)
				for s in [-1,1]:
					m.gem(Vector3(0,0,1.4*s),4.7,EDGE)
					m.band(Vector3(0,0,2*s),Vector3(4,5,2),Color.WHITE,.8)
		cache[part]=m.builder.commit()
	m.free()
