## Upper and lower turbocharger heat shields (11 - 7 and 11 - 8, 28 N·m screws).
## Seam, creases, beads, pockets and screws are traced in two factory views at once (8W - 91
## Fig. 16 and 11 - 8 Fig. 11) and agree within 2 mm. The sheet between them, the skirt
## behind the head cover and the 0.9 mm gauge are estimates. The lower tabs overlap the upper
## ones, as the manual asks. The parts book draws a few more tabs than these two views.
## Hidden until asked for, so that the manifold stays in view.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const FlangeBolt = preload("res://scripts/parts/flange_bolt.gd")
const UPPER := preload("res://assets/shield_upper.res")
const LOWER := preload("res://assets/shield_lower.res")
const GAUGE := .9
## Seat on the casting's boss, outward axis, sheets under the head.
const SCREWS := [
	[Vector3(106,411.8,306.9),Vector3(0,1,0),1],
	[Vector3(106,310.2,312),Vector3(0,0,1),1],
	[Vector3(-30.2,348.9,264.6),Vector3(-.613,0,.79),2],
	[Vector3(-158.3,270.7,158.6),Vector3(-.617,0,.787),2],
	[Vector3(17.4,207.1,238.4),Vector3(.45,0,.89),1],
]


static func screws() -> ArrayMesh:
	var screw:=FlangeBolt.make(8,1.25,16,7.8,17)
	var parts:=[]
	for row in SCREWS:
		var out:Vector3=(row[1] as Vector3).normalized()
		parts.append(FlangeBolt.place(screw,(row[0] as Vector3)+out*(GAUGE*float(row[2])+.15),out))
	return K.merge(parts)
