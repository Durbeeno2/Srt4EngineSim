## PL/SRT-4 11-10 Figs. 15–16. Check the two flexible ends of the lower
## pipe, its collar bracket and the V-band across the actual slider path.
## Run with --headless --path . --script res://tests/test_charge_release.gd
extends SceneTree

const JOINTS := ["CompressorCuff","CompressorCuffClamp","Couplers","HotElbowClamps","TurbineClamp"]
const NEIGHBORS := ["ChargePipes","HotPipeTabs","HotPipeNuts","Intercooler","IntercoolerTanks","IntercoolerStuds",
	"ColdChargePipe","CompressorHousing","CHRA","ExhaustManifold",
	"TurboSupport","TurboSupportUpper","TurboTopBanjo","TurboOilSupply","TurboWaterSupply","TurboWaterFlare",
	"TurboDrainTube","TurboDrainSleeve","TurboDrainBoltA","ElbowSupport"]
## Joints that grip their own part while they let go.
const SEATED := {"Couplers":["ChargePipes","IntercoolerTanks"],"HotElbowClamps":["ChargePipes"],"CompressorCuff":["CompressorHousing"]}
## Parts of one assembly, or a joint that stays made while the pipe comes away.
const JOINED := ["Couplers / ChargePipes","HotElbowClamps / ChargePipes","CompressorCuff / ChargePipes"]
const STOPS := [0,.0005,.001,.0015,.002,.0025,.003,.0035,.004,.005,.007,.01,.015,.02,
	.025,.03,.04,.05,.08,.1,.15,.2,.25,.32,.38,.45,.5,.6,.7,.8,.9,1,.45,.025,.003,.001,0]
var failed := false


func check(ok:bool,title:String) -> void:
	if not ok: failed=true
	print("PASS " if ok else "FAIL ",title)


# get_faces() alone only sees the undeformed mesh. Sample the actual
# normalized blend shape before testing the cuff and V-band edges in mm.
func posed_faces(part:MeshInstance3D) -> PackedVector3Array:
	if part.get_blend_shape_count()==0: return part.mesh.get_faces()
	var surface := part.mesh.surface_get_arrays(0)
	var points:PackedVector3Array = surface[Mesh.ARRAY_VERTEX].duplicate()
	var bent:PackedVector3Array = part.mesh.surface_get_blend_shape_arrays(0)[0][Mesh.ARRAY_VERTEX]
	var w := part.get_blend_shape_value(0)
	for i in points.size(): points[i]=points[i].lerp(bent[i],w)
	if surface[Mesh.ARRAY_INDEX]==null: return points
	var out := PackedVector3Array()
	for i in surface[Mesh.ARRAY_INDEX]: out.append(points[i])
	return out


var trees := {}

func crosses(part:MeshInstance3D,faces:PackedVector3Array,neighbor:MeshInstance3D) -> bool:
	var rel := neighbor.global_transform.affine_inverse()*part.global_transform
	if not (rel*part.get_aabb()).intersects(neighbor.get_aabb()): return false
	var mm := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1000),Vector3.ZERO)
	if not trees.has(neighbor.mesh):
		var shape := TriangleMesh.new()
		shape.create_from_faces(mm*neighbor.mesh.get_faces())
		trees[neighbor.mesh]=shape
	var surface:TriangleMesh=trees[neighbor.mesh]
	var p := (mm*rel)*faces
	for i in range(0,p.size(),3):
		for j in 3:
			if surface.intersect_segment(p[i+j],p[i+(j+1)%3]): return true
	return false


func _initialize() -> void:
	var model := EngineModel.new()
	root.add_child(model)
	await process_frame
	var pieces:Dictionary[String,MeshInstance3D]={}
	for key in JOINTS+NEIGHBORS:
		var item := model.find_child(key,true,false) as MeshInstance3D
		if item==null:
			check(false,"missing "+key)
			continue
		pieces[key]=item
	if failed:
		quit(1)
		return
	var follow := true
	var response := true
	var collisions := {}
	for t:float in STOPS:
		model.set_exploded(t)
		var pipe := pieces.ChargePipes.global_position
		for name in ["Couplers","HotElbowClamps","CompressorCuff"]:
			follow=follow and pieces[name].global_position.is_equal_approx(pipe)
		var cuff := pieces.CompressorCuff.get_blend_shape_value(0)
		var elbow := pieces.Couplers.get_blend_shape_value(0)
		var clamp := pieces.TurbineClamp.get_blend_shape_value(0)
		var shift := pieces.CompressorCuffClamp.global_position-pipe
		follow=follow and shift.is_equal_approx(InductionParts.Hoses.CUFF_SIDE*InductionParts.Hoses.CUFF_FLEX*cuff)
		follow=follow and is_equal_approx(elbow,pieces.HotElbowClamps.get_blend_shape_value(0))
		if t==.003: response=response and cuff>.5 and elbow>.95
		if t==.025 or t==.45: response=response and clamp>.99
		if t==0 or t==1: response=response and cuff==0 and elbow==0 and clamp==0
		for key in JOINTS:
			var subject := pieces[key]
			var faces := posed_faces(subject)
			for target in NEIGHBORS:
				var pair:String=key+" / "+target
				if pair in JOINED: continue
				# Rubber stretches over its neck while the joint lets go.
				if t<=.05 and key in SEATED and target in SEATED[key]: continue
				if not collisions.has(pair) and crosses(subject,faces,pieces[target]):
					collisions[pair]=t
	check(follow,"clamps follow both hose ends and pipe seats throughout travel")
	check(response,"two rubber joints release, band opens, all recover on return")
	check(collisions.is_empty(),"no interference with adjacent seats, brackets or lines "+str(collisions))
	model.queue_free()
	await process_frame
	quit(1 if failed else 0)
