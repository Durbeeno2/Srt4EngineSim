## 2004 PL EDV/DDR, T850-230 item 8 and T850-220 item 12.
## PL 21-100 Figs. 110–111 distinguish the rubber side fill on the end
## casting from the recessed drain in the main differential cradle.
## Profiles fitted to Mopar 4348325 and 4797323 photos. Dimensions and
## clocking are estimates in the same mm frame as t850_case.gd.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
## PL Fig. 111 looks up at the installed case. Match the end-on T850
## photo (eBay 3042775429) to the shafts instead of reading height from
## that view. The tab sits just below the output shaft, facing forward
## with a slight downward cant (DodgeForum SRT-4 fluid-change photos).
const FILL := Vector3(513,-53,-113)
const OUT := Vector3(0,-.16,-sqrt(1.0-.16*.16))
const FILL_FRAME := Basis(Vector3.RIGHT,OUT,Vector3(0,-OUT.z,OUT.y))
const DRAIN := Vector3(326,-169,170)
const DOWN := Vector3.DOWN
const DRAIN_FRAME := Basis(Vector3.RIGHT,DOWN,Vector3.FORWARD)
const HEX_R := 8.0/sqrt(3.0)


## Cut through the near wall between the two forward flange screws.
## The outer land falls away into the strengthening rib behind it.
static func fill_seat(housing:Array, cuts:Array) -> void:
	# Keep the cutter's polygon corners inside the turned wall.
	cuts.append([FILL,OUT,10.55,-35,4])
	housing.append(F.turn([[10.7,0],[16.1,0],[17,-.9],[17.2,-7],[18.6,-11],
		[18.6,-17],[15,-22],[12,-24],[10.7,-24],[10.7,0]],FILL,FILL_FRAME,48))


static func fill_plug() -> ArrayMesh:
	# Recess in the back of the stopper, stepped retention bead, dished
	# flexible lip and the flat finger tab. Its long edge follows the
	# line between the flange screws in Fig. 111.
	var body := F.turn([[0,-.5],[6.7,-.5],[7.4,-1.1],[7.7,-10.2],[8.2,-10.6],
		[9.6,-10.6],[10.42,-9.7],[10.42,-5.6],[10.1,-5.15],[9.35,-5],
		[9.35,-.6],[9.9,.02],[13.7,.02],[14.3,.48],[14.3,1.1],[13.6,2.45],
		[12.4,3.45],[10.9,3.9],[8,4.25],[0,4.25]],FILL,FILL_FRAME,48)
	var path := PackedVector3Array()
	for run in [3.6,4.3,5.2,6.9,15,16.5,17.2,17.5]:
		path.append(FILL+OUT*run)
	var tab := K.sweep(path,[8.8,8.4,7.8,7.5,7.25,7.05,6.6,6.1],
		[4.8,3.95,3.3,2.85,2.7,2.5,1.9,1.2],5.4,36,true,null,Vector3.RIGHT)
	return K.merge([body,F.piece(tab)])


## The lower annulus belongs to the forward half of the differential
## casting, just in front of the cover joint. Counterbore inside the lip.
static func drain_seat(nose:Array, cuts:Array) -> void:
	cuts.append([DRAIN,DOWN,9.05,-34,3])
	nose.append(F.turn([[9.1,-21],[9.1,-3.1],[9.55,-2.55],[9.55,-.45],
		[10,0],[13.25,0],[14,-.8],[14,-10],[15.5,-16],[15.5,-21],[9.1,-21]],
		DRAIN,DRAIN_FRAME,48))


static func drain_plug() -> ArrayMesh:
	# A blind internal hex, below the casting face. Leave the socket floor
	# in the plug so removing the plug exposes the actual case bore.
	var face := BlockHead._drilled(K.circle(8.55,Vector2.ZERO,48),
		[K.circle(HEX_R,Vector2.ZERO,6)],5.6)
	var socket := F.piece(face,DRAIN+DOWN*(-4.05),Basis(Vector3.RIGHT,Vector3.BACK,DOWN))
	var core := F.turn([[0,-15],[7.6,-15],[8.15,-14.4],[8.15,-7.3],
		[8.55,-6.85],[0,-6.85]],DRAIN,DRAIN_FRAME,48)
	return K.merge([socket,core])


static func thread_band() -> ArrayMesh:
	# Visible sealant on the male threads of 4797323, inside the casting
	# when installed. Profile shows the ridges, not a thread specification.
	var section := [[8.19,-14.15]]
	for i in 5:
		var y := -14.1+1.28*i
		section.append_array([[8.23,y],[8.76,y+.44],[8.76,y+.73],[8.23,y+1.26]])
	section.append_array([[8.19,-7.65],[8.19,-14.15]])
	return K.merge([F.turn(section,DRAIN,DRAIN_FRAME,40)])
