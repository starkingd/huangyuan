extends RefCounted

static func body(foe:Dictionary)->float:
	return 16.0 if foe.get("boss",false) else 10.0

# Entry distance along a unit direction; a stationary sweep tests only its origin.
static func ray_entry(origin:Vector2,dir:Vector2,center:Vector2,r:float,tangent:=true)->float:
	var offset:=center-origin
	if dir==Vector2.ZERO:return 0.0 if offset.length_squared()<=r*r else INF
	var side:=absf(offset.cross(dir))
	if side>r or (not tangent and side==r):return INF
	var along:=offset.dot(dir)
	var half_chord:=sqrt(maxf(0,r*r-side*side))
	return maxf(0,along-half_chord) if along+half_chord>=0 else INF
