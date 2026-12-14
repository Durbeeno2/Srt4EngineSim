## T850 inspection window by the bayonet slave. PL 6-26 Fig. 50 for
## cylinder orientation. Casting photo 4 in eBay 297897734853 shows
## the ~1.8:1 window and central slot continuing to the socket. The
## inside is visible in 1791934794 and MP 1893/5541. Dimensions and
## moulded skirt are fits to the casting, not factory measurements.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Clutch = preload("res://scripts/parts/t850_clutch.gd")
const X := Vector3.RIGHT
const CENTER_X := 279.0
const HALF_X := 27.0
const HALF_T := 15.0
const SEAT := 166.0
const HALF_SLOT := 2.6


static func axis() -> Vector3:
	return (Clutch.SLAVE-X*Clutch.SLAVE.x).normalized()


## Four eight-edge sides match the bell grid. A shared profile keeps the
## sealing ledge, inside wall and removable skirt on the same datum.
static func _ring(depth:float,margin:Vector2,corner:float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var normal := axis()
	var tangent := normal.cross(X)
	var middle := X*CENTER_X+normal*depth
	var extent := Vector2(HALF_X,HALF_T)+margin
	var corners := [Vector2(-1,1),Vector2(1,1),Vector2(1,-1),Vector2(-1,-1)]
	for i in 4:
		var a:Vector2 = corners[i]
		var b:Vector2 = corners[(i+1)%4]
		var first := a*extent+a.direction_to(b)*corner
		var last := b*extent+b.direction_to(a)*corner
		var peak := a*extent-a*(corner*(1.0-sqrt(.5)))
		for j in 8:
			var v := peak if j==0 else first.lerp(last,(j-1)/6.0)
			out.append(middle+X*v.x+tangent*v.y)
	return out


static func _rim(rows:Array) -> PackedVector3Array:
	assert(rows.size()==9 and rows[0].size()==9)
	var edge := PackedVector3Array()
	for i in 8: edge.append(rows[i][0])
	for i in 8: edge.append(rows[8][i])
	for i in 8: edge.append(rows[8-i][8])
	for i in 8: edge.append(rows[0][8-i])
	return edge


## Join both shell skins around a true through-opening. Row and column
## corners are the original casting vertices, with no hidden wall behind.
static func throat(st:SurfaceTool, outer:Array, inner:Array) -> void:
	var previous := _rim(outer)
	for profile in [[SEAT-1.5,Vector2(3.6,10.5),2.3],[SEAT-.24,Vector2(3,9.6),1.8],
			[SEAT,Vector2(2.5,9.1),1.4],[SEAT,Vector2(.55,.55),1.3],
			[SEAT-.5,Vector2.ZERO,.75],[152.5,Vector2.ZERO,.75],[151.8,Vector2(.5,.5),1.25]]:
		var ring := _ring(profile[0],profile[1],profile[2])
		BlockHead._strip(st,ring,previous)
		previous=ring
	inner.reverse()
	BlockHead._strip(st,_rim(inner),previous)


## The open casting has one continuous pad from the window to the
## bayonet. Clear the narrow slot through the pad, shell and lock rim
## in a single cut. The side walls follow the steps of the slave bore.
static func slotted_pad(parts:Array) -> ArrayMesh:
	var n := axis()
	var t := n.cross(X)
	var start := CENTER_X+HALF_X
	var end := Clutch.SLAVE.x
	var width := end-start
	var pad := F.plate(width-.05,49.5,1.5,16,X*(end-width*.5)+n*(SEAT-8.04),Basis(X,t,n))
	parts.append(F.piece(F.port_shell(K.merge([pad]),[[Clutch.SLAVE,X,22.8,-width-1,1]])))
	var tool := X*(start+26.25)+n*(SEAT-6)
	var cut := F.port_shell(K.merge(parts),[[tool,t,27,-HALF_SLOT,HALF_SLOT]])
	var section := PackedVector2Array()
	for p in [[start,16.55],[end-6,16.55],[end-6,20.5],[end-1,20.5],[end-1,15.8],[end,15.8]]:
		section.append(Vector2(p[0],Clutch.SLAVE.dot(n)+sqrt(p[1]*p[1]-HALF_SLOT*HALF_SLOT)))
	section.append(Vector2(end,SEAT-.04))
	section.append(Vector2(start,SEAT-.04))
	var wall := K.extrude(section,.20)
	return K.merge([F.piece(cut),F.piece(wall,t*(HALF_SLOT+.1),Basis(X,n,-t)),
		F.piece(wall,-t*(HALF_SLOT+.1),Basis(X,n,-t))])


## A hollow skirt registers inside the opening. The stepped cap overlaps
## the cast seat and withdraws radially clear of the recessed pushrod.
static func insert() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	var profiles := [[SEAT+3.4,.9,1.5],[SEAT+3.25,1.6,2.0],[SEAT+2.8,2.05,2.2],
			[SEAT+.08,2.15,2.3],[SEAT+.08,-.25,.85],[154.6,-.25,.85],
			[153.9,-.8,.7],[153.9,-2.6,.95],[SEAT+.55,-2.6,.95]]
	for k in profiles.size():
		var profile:Array = profiles[k]
		var ring := _ring(profile[0],Vector2.ONE*profile[1],profile[2])
		if k==0 or k==profiles.size()-1:
			# Split the flat cap normals from the moulded edge.
			st.set_smooth_group(-1)
			var center := (ring[0]+ring[ring.size()>>1])*.5
			var step := 1 if k==0 else -1
			for i in ring.size():
				st.add_vertex(center*K.MM)
				st.add_vertex(ring[i]*K.MM)
				st.add_vertex(ring[(i+step)%ring.size()]*K.MM)
		if not previous.is_empty():
			st.set_smooth_group(1 if k<4 else 2)
			BlockHead._strip(st,previous,ring)
		previous=ring
	return K._finish(st)
