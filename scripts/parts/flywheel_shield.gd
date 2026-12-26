## 2004 PL, EDV/DDR T850-120 item 4 (04660925AA), and the oil pan
## structural collar (04792251AC, serviced by 04891641AA). PL 9-140
## Fig. 87, 21-64/65 Figs. 15–20. The two separate parts close the
## engine side of the clutch cavity. Both stay still as the drive rotates.
## Shape fitted to MoparPartsGiant 4660925AA and 4891641AA product
## photos, not production drawings. Thickness, webs and bosses estimated.
extends RefCounted
const Fastener = preload("res://scripts/parts/flange_bolt.gd")

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Case = preload("res://scripts/parts/t850_case.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const FACE := Case.FACE_X
const THICK := BlockHead.REAR_PLATE_THICKNESS
const SCREW := BlockHead.SHIELD_SCREW
const REGISTER := 32.0
const FRONT := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
const X := Vector3.RIGHT
const Y := Vector3.UP
const GRAY := Color("#8b8b83")
const STUD_X := 195.0
const STUD_Z := 68.0
const STUD_SEAT := -149.0
const CLAMP_THICKNESS := 2.0
const STUD_HEAD := STUD_SEAT-CLAMP_THICKNESS-.06
const PIPE_SEAT := STUD_HEAD-6.15
const SIDE_TRAVEL := .22


## Shared by the bridge, vertical studs and both steering-line clips.
## Drop clear of the oil pan and flywheel before sliding sideways.
static func collar_offset(t:float) -> Vector3:
	var drop := .098*smoothstep(0,.035,t)+.53*t+.135*smoothstep(0,.12,t)
	return Vector3(SIDE_TRAVEL*smoothstep(.32,.61,t),-drop,0)


static func _hole(i:int) -> Vector2:
	var e:Vector2 = Case.EARS[i]
	return Vector2(-e.y,e.x)


static func _flange(at:Vector3, normal:Vector3, shank:float, length:float) -> Array:
	var basis:=Basis(Quaternion(Y,normal))
	var r:=shank
	return [F.turn([[0,-length],[r*.74,-length],[r,1.1-length],[r,0],
		[r*1.96,0],[r*1.96,r*.28],[r*1.8,r*.43],[0,r*.43]],at,basis),
		F.turn([[0,r*.43],[r*1.75,r*.43],[r*1.75,r*1.55],[r*1.5,r*1.74],
		[0,r*1.74]],at,basis,6)]


## U-shaped stamp. Coordinates viewed toward the engine, in (-Z,Y).
## Shared register and bolt datums leave no independent starter offset.
static func _shield() -> ArrayMesh:
	var pinion := Starter.axis()
	var centre := Vector2(-pinion.z,pinion.y)
	var mid := _hole(10)
	var outline := [Vector2(-153,-64),Vector2(-156,-37),Vector2(-153,1),
		Vector2(-169,5),Vector2(-180,11),Vector2(-180,23),Vector2(-169,29),
		Vector2(-157,32),Vector2(-155,87),Vector2(-78,183),Vector2(-22,196),Vector2(3,202),
		Vector2(19,202),Vector2(30,190),Vector2(121,183),Vector2(134,158),
		Vector2(133,125),mid+Vector2(15,8),mid+Vector2(13,-9),
		Vector2(181,1),Vector2(158,-22),Vector2(131,-22),
		Vector2(124,-64),Vector2(91,-64),Vector2(89,1)]
	# Rear main seal relief. Keep the stamped lips inside the crankcase
	# outline where the unflanged side walls narrow toward the deck.
	for i in range(1,48):
		var a:=PI*i/48.0
		outline.append(Vector2(89*cos(a),92*sin(a)))
	outline.append_array([Vector2(-89,1),Vector2(-91,-64)])
	var holes: Array = [K.circle(REGISTER,centre,64),K.circle(3.45,SCREW,24)]
	# Only the stud eye breaks through the exhaust-side tab.
	for i in [0,1,3,9,10,11,12]:
		holes.append(K.circle(6.6,_hole(i),28))
	# Inset both clamping faces by 0.02 mm to avoid coincident triangles.
	return BlockHead._drilled(Case._dense(Case._fillet(outline,4)),holes,THICK-.04)


## Lower cast closure. The forward shoulder sits below the starter pad,
## the rear ear faces the differential. The shallow top lip laps the pan.
static func _wall(parts:Array, bolts:Array) -> void:
	var poly := Case._fillet([Vector2(-142,-64.1),Vector2(-120,-64.1),
		Vector2(-108,-75.9),Vector2(108,-75.9),Vector2(117,-64.1),Vector2(125,-64.1),
		Vector2(133,-22.4),Vector2(172,-22.4),Vector2(179,-46),
		Vector2(138,-119),Vector2(87,-148),Vector2(45,-159),Vector2(-45,-159),
		Vector2(-97,-141),Vector2(-143,-100)],6)
	var holes := []
	for i in [4,7,8]:
		var p:=_hole(i)
		holes.append(K.circle(6.55,p,28))
		var base:=Vector3(FACE-5,p.y,-p.x)
		var depth:=17.0 if i==4 else 8.0
		var r:=5.9 if i==4 else 4.9
		parts.append(F.turn([[r+.52,0],[r+.52,depth],[14,depth],[13,1],[12,0],[r+.52,0]],
				base-X*depth,RotatingParts.y_to_x(),32))
		bolts.append_array(_flange(base-X*(depth+.02),-X,r,depth+23))
	parts.append(F.piece(BlockHead._drilled(Case._dense(poly),holes,4.95),X*(FACE-2.525),FRONT))
	parts.append(F.plate(235,12.2,1.1,.77,Vector3(214.55,-70.2,0),FRONT))
	# A shallow rebate under the two legs of the stamp closes the seam
	# around the pan. The stepped side follows the lower starter return.
	var lip := X*(FACE-THICK-1.6)
	parts.append(F.plate(39,10,1.6,3,lip+Vector3(0,-66,121),FRONT))
	var step := Case._fillet([Vector2(101,-61),Vector2(121,-61),
		Vector2(128,-20),Vector2(171,-20),Vector2(170,-26),Vector2(135,-26),
		Vector2(126,-70),Vector2(101,-70)],2)
	parts.append(F.piece(K.extrude(step,3),lip,FRONT))


## Ribbed underside. A matched pair of vertical bores runs into the
## ears of the oil-pan shelf at x=195 and z=±68. PL 9-140 nos. 2 and 5.
static func _bridge(parts:Array,bolts:Array) -> void:
	var pad := Case._fillet([Vector2(210.2,-113),Vector2(184,-108),
		Vector2(168,-80),Vector2(168,80),Vector2(184,108),Vector2(210.2,113)],5)
	# Side returns tie the shelf into the upright, just outside the pan.
	# The diagonal heel clears the two rear pan flange bolts.
	var web := K.extrude(Case._fillet([Vector2(210.6,-84),Vector2(210.6,-125),
		Vector2(183,-125),Vector2(188,-107),Vector2(195,-87)],4),5)
	var bores := []
	for side in [-1,1]:
		var p:=Vector2(STUD_X,side*STUD_Z)
		bores.append(K.circle(5.6,p,32))
		var b:=Vector3(p.x,STUD_SEAT,p.y)
		parts.append(F.turn([[5.55,0],[12,0],[12,25.8],[5.55,25.8],[5.55,0]],b))
		# Two M10 / M8 stepped studs, 54 mm overall (6502564).
		# The steering strap sits above the head. The charge pipe and
		# its M8 nut stack on the smaller thread below it (PL 19-46).
		var h:=Vector3(p.x,STUD_HEAD,p.y)
		# The lower threaded end carries the M8 x 1.25 washer nut.
		bolts.append(F.piece(K.helix(3.52,8.75,7,.85,7),h-Y*16.1))
		bolts.append(F.turn([[0,-17.15],[3.2,-17.15],[3.48,-16.4],[3.48,-6.15],
			[5,-6.15],[5,-1.5],[9.7,-1.5],[9.7,-.25],[9.45,0],
			[5,0],[5,36],[4.15,36.85],[0,36.85]],h))
		bolts.append(F.turn([[5,-6.15],[8.6,-6.15],[9.15,-5.65],
			[9.15,-1.5],[5,-1.5],[5,-6.15]],h,Basis.IDENTITY,6))
		for z in [52,84]:
			parts.append(F.plate(37,16,2,4.5,Vector3(191.7,-136,z*side)))
		parts.append(F.plate(4.5,16,1.8,32,Vector3(172,-136,68*side)))
		parts.append(F.piece(web,Vector3.BACK*(102*side)))
		var start:=Vector3(174,-136,side*47)
		var end:=Vector3(207,-136,0)
		var d:=start.direction_to(end)
		parts.append(F.plate(5,16,1.6,start.distance_to(end),(start+end)*.5,Basis(Y.cross(d),Y,d)))
	parts.append(F.piece(BlockHead._drilled(Case._dense(pad),bores,5),Vector3(0,-125.75,0),F.FLAT))
	parts.append(F.plate(4,15,1.5,98,Vector3(170,-135.75,0)))
	parts.append(F.plate(5,14,1.6,86,Vector3(208,-135.2,0)))


static func build() -> Dictionary:
	var plate:=F.piece(_shield(),X*(FACE-THICK*.5),FRONT)
	var seat:=Vector3(FACE+.02,SCREW.y,-SCREW.x)
	var retain:=[Fastener.place(Fastener.make(6,1,16,5.3,6.55),seat,X)]
	var casting: Array = []
	var bolts: Array = []
	_wall(casting,bolts)
	var studs: Array = []
	_bridge(casting,studs)
	return {
		"T850FlywheelShield":[K.merge([plate]),Color("#4a4b4a"),.61,X*.182],
		"T850ShieldScrew":[K.merge(retain),Color("#858587"),.72,X*.182],
		"T850StructuralCollar":[K.merge(casting),Color("#a3a29c"),.56,X*SIDE_TRAVEL],
		"T850CollarStuds":[K.merge(studs),GRAY,.74,X*SIDE_TRAVEL],
		"T850CollarBolts":[K.merge(bolts),GRAY,.74,-X*.048]
	}
