## The upper torque strut, rear A/C pair and recovery bottle leave through
## the same space. The cover breather passes above the cam sensor.
## Check the assembled fit and the first releases on the slider path.
## Run with --headless --path . --script res://tests/test_clearance.gd
extends SceneTree

const STRUT := ["EngineMountUpperLink","EngineMountUpperIron","EngineMountUpperDamper","EngineMountUpperBolts","EngineMountUpperCoreBolt","EngineMountUpperSleeves",
	"EngineMountUpperRubber","EngineMountUpperTower","EngineMountUpperTowerBolt"]
const LINES := ["ACRearPair","ACLineClip","ACLineFoam","ACServiceCaps","ACSuctionTube","RecoveryHose","RecoveryClips","RecoveryBottle"]
const BREATHER := ["CrankcaseHoses","CamCover"]
const SENSOR := ["CamSensor","CamSensorGasket","CamSensorBolts"]
const STOPS := [0,.00005,.00015,.0003,.0005,.0006,.001,.002,.004,.007,.01,.013,.016,.021,.026,
	.029,.033,.037,.041,.044,.048,.055,.064,.076,.092,.12,.15,.22,.021,.004,.0006,.0003,0]
var failed := false
var trees := {}


func check(ok:bool,title:String) -> void:
	if not ok: failed=true
	print("PASS " if ok else "FAIL ",title)


# The recovery hose bows around the belt guard with a normalized shape.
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


func tree(part:MeshInstance3D) -> TriangleMesh:
	var key := [part.mesh,part.get_blend_shape_value(0) if part.get_blend_shape_count() else 0.]
	if not trees.has(key):
		var shape := TriangleMesh.new()
		shape.create_from_faces(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1000),Vector3.ZERO)*posed_faces(part))
		trees[key]=shape
	return trees[key]


# Test the edges of each part against the faces of the other, in mm.
func crosses(a:MeshInstance3D,b:MeshInstance3D) -> bool:
	for pair in [[a,b],[b,a]]:
		var rel:Transform3D = pair[1].global_transform.affine_inverse()*pair[0].global_transform
		# A bent hose can leave its rest bounds.
		if not (rel*pair[0].get_aabb()).grow(.08).intersects(pair[1].get_aabb().grow(.08)): return false
		var mm := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*1000),Vector3.ZERO)
		var surface := tree(pair[1])
		var p := (mm*rel)*posed_faces(pair[0])
		for i in range(0,p.size(),3):
			for j in 3:
				if surface.intersect_segment(p[i+j],p[i+(j+1)%3]): return true
	return false


func _initialize() -> void:
	var model := EngineModel.new()
	root.add_child(model)
	await process_frame
	var pieces:Dictionary[String,MeshInstance3D]={}
	for key in STRUT+LINES+BREATHER+SENSOR:
		var item := model.find_child(key,true,false) as MeshInstance3D
		if item==null:
			check(false,"missing "+key)
			continue
		pieces[key]=item
	if failed:
		quit(1)
		return
	var fit := []
	for key in BREATHER:
		for target in SENSOR:
			if crosses(pieces[key],pieces[target]): fit.append(key+" / "+target)
	if crosses(pieces.CrankcaseHoses,model.get_node("Factory/head/Head")): fit.append("CrankcaseHoses / Head")
	check(fit.is_empty(),"breather nipple and hose clear the cam sensor "+str(fit))
	var collisions := {}
	for t:float in STOPS:
		model.set_exploded(t)
		for key in STRUT:
			for target in LINES:
				var pair:String=key+" / "+target
				if not collisions.has(pair) and crosses(pieces[key],pieces[target]): collisions[pair]=t
	check(collisions.is_empty(),"A/C pair and coolant bottle clear the upper strut "+str(collisions))
	print("ALL TESTS PASSED" if not failed else "CLEARANCE TESTS FAILED")
	model.queue_free()
	await process_frame
	quit(1 if failed else 0)
