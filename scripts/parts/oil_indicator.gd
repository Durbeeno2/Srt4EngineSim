## PL/SRT-4 9-146 Fig. 98 and the installed handles in engine-bay/01,05,10.
## 5045027AA indicator in guide 5045005AA. Guide lengths, formed blade
## and range spacing are reconstructed. Do not infer oil volume from the mesh.
const MM := MeshKit.MM
const PLUG := 16.0
const AXIS := BlockHead.DIPSTICK_AXIS
const TOP := BlockHead.DIPSTICK_TOP
static var FRAME := Basis(Vector3.RIGHT,AXIS,Vector3.RIGHT.cross(AXIS))

var route := Curve3D.new()
var travel: float
var _range_mesh: Array
var _previous := -1.0
var _blade: MeshInstance3D
var _marks: MeshInstance3D
var _grip: Array[MeshInstance3D] = []


func _init() -> void:
	route.bake_interval = 1.0
	for p in BlockHead.blade_path():
		route.add_point(p)
	# Clear the manifold and rail before they lift across the guide axis.
	travel = route.get_baked_length()+263
	_range_mesh = _range().surface_get_arrays(0)


## Rounded shoulders, return webs, relieved end and a ribbed push-in plug.
static func grip() -> Dictionary:
	var bar := MeshKit.rounded_rect(51,14.2,3.1)
	var lip := MeshKit.rounded_rect(49.8,13,2.6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for step in [[lip,22.6],[bar,23.3],[bar,28.4],[lip,29.15]]:
		var row := PackedVector3Array()
		for p in step[0]:
			row.append(Vector3(p.x,step[1],p.y))
		if not prev.is_empty(): BlockHead._strip(st,prev,row)
		prev = row
	var yellow := [[MeshKit._finish(st)]]
	for y in [22.6,29.15]:
		yellow.append(MeshKit.plate(lip,.12,Transform3D(BlockHead.FLAT,Vector3.UP*y)))
	# Tapered vertical wall under each end of the T, with a thin return.
	var web := PackedVector2Array([Vector2(-21,22.7),Vector2(-16,21.2),Vector2(-8,19.8),
		Vector2(-5.4,16),Vector2(-5.3,5),Vector2(5.3,5),Vector2(5.4,16),
		Vector2(8,19.8),Vector2(16,21.2),Vector2(21,22.7)])
	yellow.append([MeshKit.extrude(web,2.15)])
	yellow.append([MeshKit.box(Vector3(2.3,17.5,11.6),Vector3(0,14.1,0))])
	var plug := PackedVector2Array([Vector2(0,-PLUG),Vector2(2.9,-PLUG),Vector2(3.32,-15),
		Vector2(3.32,-12.3),Vector2(3.64,-11.75),Vector2(3.64,-10.4),Vector2(3.2,-10.4),
		Vector2(3.2,-7.2),Vector2(3.64,-6.8),Vector2(3.64,-5.3),Vector2(3.22,-5.3),
		Vector2(3.22,0),Vector2(7.2,0),Vector2(7.7,.5),Vector2(7.7,2),
		Vector2(7.15,2.55),Vector2(7.15,4.5),Vector2(6.7,5.2),Vector2(5.1,5.4),
		Vector2(4.5,6.3),Vector2(4.5,22.6),Vector2(0,22.6)])
	yellow.append([MeshKit.lathe(plug,36)])
	var print_mesh := MeshKit.arc_text("ENGINE OIL",31.8,4.55,0,0,29.28)
	var pose := Transform3D(FRAME*Basis(Vector3.UP,.115),TOP*MM)
	return {"body":MeshKit.merge(yellow),"print":print_mesh,"pose":pose}


## Follow the guide by distance and leave the bell along its final tangent.
## Only the moving ribbon is rebuilt, and only when the slider changes.
func _at(s: float) -> Vector3:
	var extra := s-route.get_baked_length()
	return TOP+AXIS*extra if extra>0 else route.sample_baked(s)


func _section(s: float) -> Transform3D:
	var forward := (_at(s+.55)-_at(s-.55)).normalized()
	var normal := Vector3.RIGHT.cross(forward).normalized()
	return Transform3D(Basis(forward.cross(normal),forward,normal),_at(s))


## Etched diamond field between the two marks, read from the pointed end.
static func _range() -> ArrayMesh:
	var pieces := []
	for face in [-1,1]:
		var cross := Basis(Vector3.UP,Vector3.BACK*face,Vector3.RIGHT*face)
		for row in [["MIN",8.0],["MAX",43.0]]:
			var text := MeshKit.arc_text(row[0],6.7,2.28,0,0,.51)
			pieces.append([text,Transform3D(cross,Vector3.UP*row[1]*MM)])
		for y in [12,33]:
			pieces.append([MeshKit.box(Vector3(4.16,.34,.05),Vector3(0,y,.51*face))])
		for side in [-1,1]:
			for j in 12:
				var y := 11+j*2.05
				var a := maxf(-1.95,12-y)
				var b := minf(1.95,33-y)
				if a>=b: continue
				# Break the diagonals into short strokes so their inside face
				# follows the flexible strip around the curved guide.
				var count := ceili(b-a)
				for index in count:
					var mid := a+(index+.5)*(b-a)/count
					var center := Vector3(mid*side,y+mid,.51*face)
					pieces.append([MeshKit.box(Vector3((b-a)*sqrt(2.0)/count,.19,.05)),
						Transform3D(Basis(Vector3.BACK,side*PI/4),center*MM)])
	return MeshKit.merge(pieces)


func _strip(draw: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var end := route.get_baked_length()-PLUG
	var outline := MeshKit.rounded_rect(5.1,.9,.23,2)
	var prev := PackedVector3Array()
	# Follow the same bend as the lettering. A single 22 mm chord under
	# the hatch field used to shear through its marks during withdrawal.
	var stations := PackedFloat32Array([0,1])
	for s in range(8,97): stations.append(s*.5)
	for i in range(52,int(end),4): stations.append(i)
	stations.append(end)
	for s in stations:
		var xf := _section(s+draw)
		var w := lerpf(.11,1.0,clampf(s/4,0,1))-.16*smoothstep(49,52,s)
		var offset := .85*smoothstep(33,35.6,s)*(1-smoothstep(36.4,39,s))
		var ring := PackedVector3Array()
		for p in outline:
			ring.append(xf*Vector3(w*p.x+offset,0,p.y))
		if not prev.is_empty(): BlockHead._strip(st,prev,ring)
		if s==0 or s==end:
			for i in ring.size():
				st.add_vertex(xf.origin*MM)
				st.add_vertex(ring[i]*MM)
				st.add_vertex(ring[(i+1)%ring.size()]*MM)
		prev = ring
	return MeshKit._finish(st)


func _etching(draw: float) -> ArrayMesh:
	var data := _range_mesh.duplicate()
	# Packed arrays alias their original buffers across a shallow Array copy.
	var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX].duplicate()
	var normals: PackedVector3Array = data[Mesh.ARRAY_NORMAL].duplicate()
	for i in vertices.size():
		var p := vertices[i]/MM
		var frame := _section(draw+p.y)
		vertices[i] = (frame*Vector3(p.x,0,p.z))*MM
		normals[i] = frame.basis*normals[i]
	data[Mesh.ARRAY_VERTEX] = vertices
	data[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return mesh


func install(model: EngineModel, metal: Material, yellow: Material, ink: Material) -> void:
	var handle := grip()
	_grip.append(model._add(&"block",handle.body,yellow,handle.pose,"DipstickHandle"))
	_grip.append(model._add(&"block",handle.print,ink,handle.pose,"DipstickLabel"))
	_blade = model._add(&"block",_strip(0),metal,Transform3D.IDENTITY,"DipstickBlade")
	_marks = model._add(&"block",_etching(0),ink,Transform3D.IDENTITY,"DipstickRange")
	_previous = 0


func withdraw(t: float) -> void:
	var draw := travel*smoothstep(.013,.26,t)
	if draw==_previous: return
	for item in _grip: item.position = (TOP+AXIS*draw)*MM
	_blade.mesh = _strip(draw)
	_marks.mesh = _etching(draw)
	_previous = draw
