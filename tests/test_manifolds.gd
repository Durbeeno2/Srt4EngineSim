extends SceneTree
## Check the actual runtime meshes in unmirrored builder coordinates (mm).
const Fuel = InductionParts.Fuel
const T = preload("res://scripts/parts/turbo.gd")
var mm := Transform3D(Basis().scaled(Vector3.ONE * 1000), Vector3.ZERO)
var failures := 0


func _check(condition: bool, message: String) -> void:
	if not condition:
		print("FAIL ", message)
		failures += 1


func _surface(mesh: ArrayMesh) -> TriangleMesh:
	var tree := TriangleMesh.new()
	tree.create_from_faces(mm * mesh.get_faces())
	return tree


func _rail() -> void:
	var intake := _surface(InductionParts.intake_manifold())
	var rail := _surface(Fuel.rail())
	var screws := _surface(Fuel.rail_screws())
	for c in 4:
		var tip := Fuel.tip(c)
		_check(intake.intersect_segment(tip, tip + Fuel.AXIS * 31).is_empty(), "injector %d" % c)
	for side in [-1, 1]:
		var p := Fuel.rail_seat(side)
		var start := p - Fuel.EAR_FRAME.z * 6
		var end := p + Fuel.EAR_FRAME.z * 16
		var offset := Fuel.EAR_FRAME.y * 6
		for surface in [intake, rail]:
			_check(surface.intersect_segment(start, end).is_empty(), "rail bore %d" % side)
			_check(not surface.intersect_segment(start + offset, end + offset).is_empty(), "rail land %d" % side)
		_check(not screws.intersect_segment(p - Vector3.RIGHT*5, p + Vector3.RIGHT*5).is_empty(), "rail screw %d" % side)
		# Follow the inboard cheek from the drilled ear to the toe. A flat strap misses the lower rays.
		for pt in [Vector2(122,309),Vector2(135,311),Vector2(152,311),Vector2(169,302),
				Vector2(185,291),Vector2(195,285),Vector2(204,279)]:
			var a := Vector3(side*104, pt.y, -pt.x)
			var b := Vector3(side*112, pt.y, -pt.x)
			_check(not intake.intersect_segment(a, b).is_empty(), "rail wall %d at %s" % [side,pt])


func _clear(tree: TriangleMesh, faces: PackedVector3Array) -> bool:
	for i in range(0, faces.size(), 3):
		for k in 3:
			if not tree.intersect_segment(faces[i+k], faces[i+(k+1)%3]).is_empty():
				return false
	return true


func _exhaust() -> void:
	var casting := _surface(T.exhaust_manifold())
	# Aligned bare casting reference sections, x and z followed by lower/upper y.
	# These envelopes catch a missing branch. They are not production tolerances.
	for section in [Vector4(105,140,263,304),Vector4(105,160,265,319),Vector4(105,180,269,328),
			Vector4(105,200,271,336),Vector4(135,140,260,303),Vector4(135,160,267,312),Vector4(135,180,279,319)]:
		var low := casting.intersect_ray(Vector3(section.x,225,section.y), Vector3.UP)
		var high := casting.intersect_ray(Vector3(section.x,420,section.y), Vector3.DOWN)
		_check(absf(low.get("position",Vector3.ZERO).y-section.z) < 9 and
				absf(high.get("position",Vector3.ZERO).y-section.w) < 9, "feed section %s %s %s" % [section,low,high])
	_check(casting.intersect_segment(Vector3(54,420,234), Vector3(54,225,234)).is_empty(), "arch gap")
	var paths := T.primary_paths()
	_check(paths.size() == 4, "four runner paths")
	paths.append(T.turbine_discharge_path())
	for path in paths:
		for i in range(1,path.size()):
			_check(casting.intersect_segment(path[i-1],path[i]).is_empty(), "blocked flow at %s" % path[i])
	var rod := T.wastegate_rod().get_faces()
	var lever := T.wastegate_lever().get_faces()
	var flapper := T.wastegate_flapper().get_faces()
	for i in 101:
		var step := float(i)/100
		var pivot := mm * Transform3D(T.gate_basis(step), T.WG_SHAFT * .001)
		_check(_clear(casting, mm * T.rod_pose(step) * rod), "rod contact %d%%" % i)
		_check(_clear(casting, pivot * lever), "lever contact %d%%" % i)
		if i > 0: # At zero opening the valve must touch the seat.
			_check(_clear(casting, pivot * flapper), "flapper contact %d%%" % i)


func _initialize() -> void:
	_rail()
	_exhaust()
	print("ALL MANIFOLD TESTS PASSED" if failures == 0 else "%d MANIFOLD FAILURES" % failures)
	quit(0 if failures == 0 else 1)
