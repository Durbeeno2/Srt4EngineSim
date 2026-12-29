## Inspection window in the underside of the release fork housing. PL 6-26
## Fig. 50 for the cylinder beside it. The opening is seen in the case
## photographs of eBay 297897734853 and 1791934794 and MP 1893/5541. Its
## place on the housing is solved from owner photo 1000639459, its size and
## the moulded plug are fits to those views, not factory measurements.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const X := Vector3.RIGHT
const XZ := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
# Outside of the plate and its thickness. In 1000639459 the plug shows along
# the lower front edge of the housing up to x 362, so it covers most of the
# underside. The slanted end keeps clear of the bowl.
const FLOOR := -82.3
const WALL := 3.2 # the end of the fork passes half a millimetre above it
const LAP := 4.6 # cap over the land
const OPENING := [Vector2(357.5,-107),Vector2(303,-107),Vector2(296,-118),Vector2(289.5,-126),Vector2(284.5,-130),
	Vector2(282,-133),Vector2(281.5,-135.5),Vector2(357.5,-135.5)]
const EDGE := Vector2(-141.0,-92.5)


static func axis() -> Vector3:
	return Vector3.DOWN


static func _slot(margin:float,corner:float) -> PackedVector2Array:
	const Case = preload("res://scripts/parts/t850_case.gd")
	var edge:=PackedVector2Array(OPENING)
	if absf(margin)>.01: edge=Case._offset(edge,margin)
	return Case._fillet(Array(edge),corner)


## Floor of the fork housing with the open window and its raised land. The
## front edge follows the surface of the bowl.
static func sill() -> ArrayMesh:
	const Bell = preload("res://scripts/parts/t850_bell.gd")
	const Case = preload("res://scripts/parts/t850_case.gd")
	var rim:=PackedVector2Array([Vector2(Bell.BOX_END-.5,EDGE.y),Vector2(Bell.BOX_END-.5,-134.5),Vector2(372,EDGE.x)])
	for i in 9:
		var z:=lerpf(EDGE.x,EDGE.y,i/8.0)
		rim.append(Vector2(Bell._exit(Vector2(FLOOR,z),3.0),z))
	var plate:=BlockHead._drilled(Case._dense(rim),[Case._dense(_slot(0,4))],WALL)
	var land:=K.frame_plate(_slot(LAP+.6,6),_slot(0,4),2.0)
	return K.merge([F.piece(plate,Vector3.UP*(FLOOR+WALL*.5),XZ),F.piece(land,Vector3.UP*(FLOOR-.95),XZ)])


## Moulded plug. A hollow skirt registers inside the opening, the cap laps
## the land and carries a finger recess.
static func insert() -> ArrayMesh:
	var y:=FLOOR-2.0
	var cap:=K.extrude(_slot(LAP,5),2.4)
	var bead:=K.frame_plate(_slot(LAP,5),_slot(-2.0,3),1.2)
	var skirt:=K.frame_plate(_slot(-.7,3.7),_slot(-2.6,2.4),4.6)
	var parts:=[F.piece(cap,Vector3.UP*(y-1.26),XZ),F.piece(bead,Vector3.UP*(y-3.0),XZ),
		F.piece(skirt,Vector3.UP*(y+2.2),XZ)]
	for x in [306.0,318.0,330.0,342.0,354.0]:
		parts.append(F.plate(1.6,1.1,.3,22,Vector3(x,y-2.9,-121)))
	return K.merge(parts)
