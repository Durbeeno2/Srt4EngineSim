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
	travel = route.get_baked_length()+294
	_range_mesh = _range().surface_get_arrays(0)


## T handle: an open channel 56 mm long whose two side walls run down into the
## neck, with a web between them and a collar that sits on the guide. Sizes
## come from seven photographs (1 mm). The plug inside the tube is an estimate.
const GRIP_TOP := 35.0
const GRIP_HALF := 28.1
const GRIP_NECK := 6.7
const GRIP_COLLAR := 8.4
const GRIP_WALL := 1.9


## Half width of the bar in plan: 9.6 mm at its ends, 12.6 mm in the middle.
static func _barrel(x: float) -> float:
	return 6.3-1.5*(x/GRIP_HALF)**2


static func _bar(inset: float, sides := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for side in [-1.,1.]:
		for i in 15:
			var x: float = lerpf(-GRIP_HALF,GRIP_HALF,i/14.)*-side
			out.append(Vector2(x*(GRIP_HALF-inset)/GRIP_HALF,side*(_barrel(x)-inset)*sides))
	return out


## Lower edge of a side wall: level under the bar, then a fillet into the neck.
static func _hem(x: float) -> float:
	var a := absf(x)
	if a<=GRIP_NECK: return 2.6
	var low := GRIP_TOP-8.0-.8*(1.0-a/GRIP_HALF)
	var r := 4.6
	if a>=GRIP_NECK+r: return low
	return low-r+sqrt(maxf(0,r*r-(GRIP_NECK+r-a)**2))


static func grip() -> Dictionary:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for step in [[1.0,GRIP_TOP-2.2],[0.0,GRIP_TOP-2.0],[0.0,GRIP_TOP-.7],[.7,GRIP_TOP]]:
		var row := PackedVector3Array()
		for p in _bar(step[0]): row.append(Vector3(p.x,step[1],p.y))
		if not prev.is_empty(): BlockHead._strip(st,prev,row)
		prev = row
	var yellow := [[MeshKit._finish(st)]]
	for q in [[1.0,GRIP_TOP-2.2],[.7,GRIP_TOP]]:
		yellow.append(MeshKit.plate(_bar(q[0]),.06,Transform3D(BlockHead.FLAT,Vector3.UP*(q[1]-.03))))
	var columns := PackedFloat32Array()
	for x in [GRIP_HALF-.4,26,22,17,12.5,11.3,10.2,9,8,7.3,6.95,GRIP_NECK+.02,GRIP_NECK,4.5,2.2]: columns.append(-x)
	for i in range(columns.size()-1,-1,-1): columns.append(-columns[i])
	for side in [-1.,1.]:
		var wall := SurfaceTool.new()
		wall.begin(Mesh.PRIMITIVE_TRIANGLES)
		wall.set_smooth_group(-1)
		prev = PackedVector3Array()
		for x in columns:
			var z := _barrel(x)
			# The ends of the walls slope inwards towards the hem.
			var tuck: float = .8*maxf(0,(absf(x)-22)/6.0)*signf(x)
			var hem := _hem(x)
			var ring := PackedVector3Array([Vector3(x,GRIP_TOP-1.0,side*z),Vector3(x-tuck,hem,side*z),
				Vector3(x-tuck,hem,side*(z-GRIP_WALL)),Vector3(x,GRIP_TOP-1.0,side*(z-GRIP_WALL))])
			if side>0: ring.reverse()
			if not prev.is_empty(): BlockHead._strip(wall,prev,ring)
			if prev.is_empty() or x==columns[-1]:
				var order := [0,1,2,0,2,3] if prev.is_empty() else [0,2,1,0,3,2]
				for id in order: wall.add_vertex(ring[id]*MM)
			prev = ring
		yellow.append([MeshKit._finish(wall)])
	yellow.append([MeshKit.box(Vector3(2.4,GRIP_TOP-4.4,9.6),Vector3(0,(GRIP_TOP+.4)*.5,0))])
	var plug := PackedVector2Array([Vector2(0,-PLUG),Vector2(2.9,-PLUG),Vector2(3.32,-15),
		Vector2(3.32,-12.3),Vector2(3.64,-11.75),Vector2(3.64,-10.4),Vector2(3.2,-10.4),
		Vector2(3.2,-7.2),Vector2(3.64,-6.8),Vector2(3.64,-5.3),Vector2(3.22,-5.3),
		Vector2(3.22,0),Vector2(GRIP_COLLAR-.5,0),Vector2(GRIP_COLLAR,.5),Vector2(GRIP_COLLAR,2.4),
		Vector2(GRIP_COLLAR-.6,3.0),Vector2(3.0,3.0),Vector2(3.0,GRIP_TOP-2.2),Vector2(0,GRIP_TOP-2.2)])
	yellow.append([MeshKit.lathe(plug,36)])
	var print_mesh := MeshKit.arc_text("ENGINE OIL",35,4.55,0,0,GRIP_TOP+.12)
	var pose := Transform3D(FRAME*Basis(Vector3.UP,.105),TOP*MM)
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
