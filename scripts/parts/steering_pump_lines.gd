## PL 2004 VIN S Steering, 2.4L Turbo Figs. 20 and 22. EDV 5290977AE.
## The rigid pressure line crosses behind the rubber return, then ends
## in a swaged transition above the two-line clip. The first bracket has
## one bolt on the front crankcase. Positions, bend radii, line diameters
## and clip detail are fitted to the illustrations and this engine in mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const A = preload("res://scripts/parts/accessories.gd")
const PRESSURE_END := Vector3(-50,-120,-207)
const RETURN_END := Vector3(-76,-120,-220)
const PRESSURE_DIR := Vector3.DOWN
const RETURN_DIR := Vector3.DOWN
const HOSE_R := 8.0
const TUBE_R := 5.0
const CRIMP := Vector3(-50,19,-207)
const BOLT := Vector3(-23,-36,-130)



static func pressure_path() -> PackedVector3Array:
	var seat := A.pressure_seat()
	var axis := A.PRESSURE_AXIS
	var path := PackedVector3Array([seat-axis*16,seat+axis*18,seat+axis*23])
	# Leave the pump along the tube nut axis. Hook down under the
	# support, then roll back towards the front face of the engine.
	K.append_bend(path,path[-1]+axis*18,Vector3(-272,103,-292),Vector3(-260,95,-279))
	K.append_bend(path,Vector3(-236,79,-253),Vector3(-193,78,-214),Vector3(-146,72,-208))
	K.append_bend(path,Vector3(-99,66,-202),Vector3(-50,61,-207),CRIMP)
	path.append(CRIMP+PRESSURE_DIR*6)
	path.append(CRIMP+PRESSURE_DIR*10)
	return path


static func pressure_hose_path() -> PackedVector3Array:
	return PackedVector3Array([CRIMP+PRESSURE_DIR*10.1,PRESSURE_END])


static func return_path() -> PackedVector3Array:
	var port := A.return_root()
	var path := PackedVector3Array([port+A.RETURN_AXIS*23,port+A.RETURN_AXIS*45])
	K.append_bend(path,path[-1]+A.RETURN_AXIS*23,Vector3(-224,117,-280),Vector3(-204,92,-273))
	K.append_bend(path,Vector3(-184,67,-266),Vector3(-170,62,-242),Vector3(-132,53,-230))
	K.append_bend(path,Vector3(-94,44,-218),Vector3(-76,43,-220),Vector3(-76,4,-220))
	path.append(RETURN_END)
	return path


static func _fittings() -> ArrayMesh:
	var parts := []
	var seat := A.pressure_seat()
	var nut := Basis(Quaternion(Vector3.UP,A.PRESSURE_AXIS))
	# Nose, sealing land, hollow hex tube nut and rolled outlet.
	parts.append(F.turn([[5.15,-15],[6.3,-15],[7,-14],[7,-11],[6.5,-10.5],[6.5,-9],
		[7.3,-8.5],[7.3,.05],[10,.05],[10,1.9],[5.15,1.9],[5.15,-15]],seat,nut))
	parts.append(F.turn([[5.95,1.9],[10,1.9],[11.1,2.7],[11.1,12],[10,13],[5.95,13],[5.95,1.9]],seat,nut,6))
	parts.append(F.turn([[5.15,13],[7.6,13],[7.6,14.5],[6.9,15],[5.15,15],[5.15,13]],seat,nut))
	# Swaged steel sleeve on the pressure hose only.
	var sleeve := [[5.2,0],[7,0],[7.5,1],[7.5,4],[10,7],[10,10]]
	for y in [10,15,20,25]:
		sleeve.append_array([[9.45,y+.7],[9.45,y+3.9],[10,y+4.5],[10,y+5]])
	sleeve.append_array([[9.5,31],[8.15,31],[8.15,9],[5.2,6],[5.2,0]])
	parts.append(F.turn(sleeve,CRIMP,Basis(Vector3.RIGHT,PI),32))
	# Reservoir spring clamp seats above the molded bead on the barb.
	var clip := A.return_root()+A.RETURN_AXIS*29
	var band := Basis(Quaternion(Vector3.DOWN,A.RETURN_AXIS))
	parts.append(F.turn([[8.1,-4],[9,-4],[9,4],[8.1,4],[8.1,-4]],clip,band))
	for sign_x in [-1,1]:
		var ear := clip+band*Vector3(2*sign_x,1.6*sign_x,-11.4)
		parts.append(F.plate(1.5,4,.5,6.2,ear,band*Basis(Vector3.UP,-.19*sign_x)))
	return K.merge(parts)


## The circular foot follows the draft of the iron wall under the bolt.
## Keep the shank and the two hose passages open through the pressing.
static func _retainer() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var previous := PackedVector3Array()
	for station in [[5.6,0],[13.5,0],[11.5,-126],[10.8,-127],[5.6,-127],[5.6,0]]:
		var row := PackedVector3Array()
		for i in 32:
			var pt: Vector2 = Vector2(BOLT.x,BOLT.y)+Vector2.from_angle(TAU*i/32.0)*station[0]
			var z := float(station[1])
			if z==0: z=-BlockHead.bedplate_outer(pt.x,pt.y)-.25
			row.append(Vector3(pt.x,pt.y,z))
		if not previous.is_empty(): BlockHead._strip(st,previous,row)
		previous=row
	var parts := [[K._finish(st)]]
	var eye := BlockHead._drilled(K.rounded_rect(32,24,6),[K.circle(5.6)],3)
	parts.append(F.piece(eye,BOLT+Vector3.BACK*1.5))
	var hp := Vector3(PRESSURE_END.x,BOLT.y,PRESSURE_END.z)
	var lp := Vector3(RETURN_END.x,BOLT.y,RETURN_END.z)
	for c in [hp,lp]:
		parts.append(F.turn([[8.2,-9],[9.8,-9],[9.8,9],[8.2,9],[8.2,-9]],c))
	# Bent sheet from the engine to the near ring, then a short joining web.
	var reach := PackedVector3Array([BOLT+Vector3(-14,0,1),BOLT+Vector3(-14,0,-14),
		Vector3(-32,BOLT.y,-165),Vector3(-32,BOLT.y,-196),hp+Vector3(9.48,0,0)])
	parts.append(F.piece(K.sweep(reach,1.4,8,6.0,12)))
	var direction := hp.direction_to(lp)
	parts.append(F.piece(K.sweep(PackedVector3Array([hp+direction*8.8,lp-direction*8.8]),1.4,8,6.0,12)))
	return K.merge(parts)


static func build() -> Dictionary:
	var pressure := K.tube(pressure_path(),TUBE_R,20,false)
	# Start at the rear face of the swage on the vertical datum
	# so the 24 vertices meet the continuation at the same clock angles.
	var path := return_path()
	path.reverse()
	var hose := K.tube(path,HOSE_R,24,false)
	var cuff := F.turn([[5.7,0],[HOSE_R,0],[HOSE_R,.8],[5.7,.8],[5.7,0]],
		A.return_root()+A.RETURN_AXIS*23,Basis(Quaternion(Vector3.UP,A.RETURN_AXIS)),24)
	var rubber := K.merge([[hose],cuff])
	var bolt := []
	BlockHead._water_bolt(bolt,BOLT,Vector3.FORWARD,5,16)
	return {
		"PSPressureTube":[pressure,Color("#99978e"),.73],
		"PSLineFittings":[_fittings(),Color("#b1ad9e"),.75],
		"PSReturnHose":[rubber,Color("#25272a"),.08],
		"PSPressureHose":[K.tube(pressure_hose_path(),HOSE_R,24,false),Color("#25272a"),.08],
		"PSLineRetainer":[_retainer(),Color("#807f79"),.69],
		"PSRetainerBolt":[K.merge(bolt),Color("#a4a5a0"),.78]}
