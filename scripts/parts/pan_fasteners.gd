## PL/SRT-4 9-146 Fig. 99 and 9-148 Figs. 101–102. 2004 EDV engine
## oiling catalog 6101451 screw and captive washer, 6507741AA plug.
## Hardware profiles and wrench sizes are visual fits. Dimensions in mm.
extends RefCounted

const Fastener = preload("res://scripts/parts/flange_bolt.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Pan = preload("res://scripts/parts/oil_pan.gd")
const DRAIN := Pan.DRAIN
const HEX_FACE := 5.6
const PLUG_FACE := 9.0

static func centers() -> PackedVector3Array:
	var points := PackedVector3Array()
	for p in Pan.PATTERN:
		points.append(Vector3(p.x,Pan.SCREW_FACE,p.y))
	return points


static func info(key: String) -> Dictionary:
	if key == "OilDrainPlug":
		return {"title":"Oil drain plug • Rear sump","detail":"M14 × 1.50 mm pitch • 6507741AA",
			"tip":(DRAIN+Vector3.BACK*PLUG_FACE)*K.MM}
	if key == "OilDrainSeal":
		return {"title":"Drain plug seal","detail":"Seals the drain plug against the machined sump seat",
			"tip":(DRAIN+Vector3.BACK*1.25+Vector3.UP*9.5)*K.MM}
	if not key.begins_with("OilPanBolt"): return {}
	var index := key.trim_prefix("OilPanBolt").to_int()-1
	var points := centers()
	if index<0 or index>=points.size(): return {}
	var p := points[index]
	var side := "Exhaust side" if p.z>0 else "Intake side"
	if p.x>200: side="Flywheel end"
	if p.x< -215: side="Oil pump end"
	return {"title":"Oil pan bolt %02d • %s"%[index+1,side],
		"detail":"M6 × 1 × 25 mm • 1 mm pitch • 6101451 with washer",
		"tip":(p+Vector3.DOWN*HEX_FACE)*K.MM}


static func _turn(data: Array, count:=28) -> ArrayMesh:
	return K.lathe(PackedVector2Array(data),count,count!=6)


static func build() -> Dictionary:
	var bolt := K.merge([
		[_turn([Vector2(0,-HEX_FACE),Vector2(5,-HEX_FACE),Vector2(5.77,-5.17),
			Vector2(5.77,-1.7),Vector2(5.3,-1.3),Vector2(0,-1.3)],6)],
		[_turn([Vector2(3.13,-1.3),Vector2(6.7,-1.3),Vector2(7.1,-1.05),
			Vector2(7.1,-.2),Vector2(6.8,0),Vector2(3.13,0),Vector2(3.13,-1.3)])],
		[_turn([Vector2(0,-1.3),Vector2(3,-1.3),Vector2(3,8.3),Vector2(2.46,8.9),Vector2(0,8.9)],16)],
		[Fastener.thread(3,1,8.9,23.7,16)],
		[_turn([Vector2(0,23.7),Vector2(2.46,23.7),Vector2(2.46,23.6),Vector2(0,23.6)],16)]])
	var result := {}
	var points := centers()
	for i in points.size():
		result["OilPanBolt%02d"%(i+1)] = K.merge([[bolt,Transform3D(Basis(),points[i]*K.MM)]])
	var xf := Transform3D(Basis(Vector3.RIGHT,-PI/2),DRAIN*K.MM)
	result["OilDrainPlug"] = K.merge([
		[_turn([Vector2(0,-PLUG_FACE),Vector2(6.4,-PLUG_FACE),Vector2(7.5,-8.25),
			Vector2(7.5,-3.5),Vector2(0,-3.5)],6),xf],
		[_turn([Vector2(0,-3.5),Vector2(10.8,-3.5),Vector2(11.7,-3.1),Vector2(11.7,-1.55),
			Vector2(11.3,-1.25),Vector2(7,-1.25),Vector2(7,.5),Vector2(6.19,1.2),Vector2(0,1.2)]),xf],
		[Fastener.thread(7,1.5,1.2,20.25,28),xf],
		[_turn([Vector2(0,20.25),Vector2(6.19,20.25),Vector2(6.19,20.15),Vector2(0,20.15)]),xf]])
	result["OilDrainSeal"] = K.merge([[_turn([Vector2(7.1,0),Vector2(10.8,0),
		Vector2(11,-.25),Vector2(11,-1),Vector2(10.8,-1.25),Vector2(7.1,-1.25),Vector2(7.1,0)]),xf]])
	return result
