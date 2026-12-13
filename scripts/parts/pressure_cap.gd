## MotoRad ST18, motorad.com/part/st18/ (front, top, bottom and angled views),
## MP 1871/5407 and installed 10241. VIN S Radiator Cap cross-section.
## Local Y is the filler axis, zero at the sealing lip. X follows the handle.
## The catalogue gives the envelope, valve diameter and seat depth. The four
## lobes, folded stops, spring, pivot and print are scaled from those views.
const MM := MeshKit.MM
static var AXIS := BlockHead.FILLER_AXIS
static var BASE := BlockHead.FILLER_LIP
static var FRAME := Basis(Quaternion(Vector3.UP,AXIS))*Basis(Vector3.UP,BlockHead.CAP_CLOCK)
const RADIUS := 60.71/2
const SEAT := -18.54


static func _turned(profile: Array) -> ArrayMesh:
	var p := PackedVector2Array()
	for xy in profile:
		p.append(Vector2(xy[0],xy[1]))
	return MeshKit.lathe(p,64)


static func _shell() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	# Variable draw depth of the stamping around the four grips.
	for step in [[25.7,4.3,0],[26.5,4,0.3],[26.7,-4.6,1],[27.5,-4.6,1],
			[27.5,3.2,1],[27.3,4.1,0.96],[26.7,4.9,0.74],[25.5,5.2,0.25],
			[24.7,5.5,0],[24.0,5.2,0],[23.7,4.9,0],[23.7,4.3,0],[25.7,4.3,0]]:
		var row := PackedVector3Array()
		for i in 160:
			var a := TAU*i/160
			var lobe := 1.0-smoothstep(0.155,0.34,absf(wrapf(a,-PI/4,PI/4)))
			var r: float = step[0] + (RADIUS-27.5)*step[2]*lobe
			row.append(Vector3(r*cos(a),step[1],r*sin(a)))
		if not prev.is_empty():
			BlockHead._strip(st,prev,row)
		prev=row
	return MeshKit._finish(st)


static func _lever() -> ArrayMesh:
	var path := PackedVector3Array()
	var w := PackedFloat32Array()
	var h := PackedFloat32Array()
	# Rounded hinge block, ramp, widening paddle and turned-down end.
	for v in [[-8,9,5.1,3.8],[-7.5,9,5.5,4.4],[-6.8,9,5.6,4.58],[4.8,9,5.6,4.58],
			[6,9,5.6,4.58],[9,9.5,5.6,4.05],[12,10.6,5.6,2.91],
			[15,10.2,5.6,1.7],[19,10.1,6.1,1.65],[26,9.9,7.2,1.65],
			[29,9.5,7.75,1.6],[31,8.6,8.0,1.45],[32.6,7.2,8.1,1.22],
			[33.6,5.3,8.1,0.96],[34.2,3.6,7.8,0.78],[34.4,3.1,7.2,0.58]]:
		path.append(Vector3(v[0],v[1],0))
		w.append(v[2])
		h.append(v[3])
	return MeshKit.sweep(path,w,h,7,24)


## Wrap the actual glyph contours onto two concentric arcs. Text faces
## the mirrored factory camera. Positive radius is the upper line.
static func _print_line(words: String, width: float, height: float, z: float,
		radius := 0.0, y := 5.32, x := 0.0, raised := false) -> ArrayMesh:
	var letters := TextMesh.new()
	letters.font=preload("res://assets/fonts/ChakraPetch-Bold.ttf")
	letters.font_size=96
	letters.depth=0.04 if raised else 0.0
	letters.text=words
	var box := letters.get_aabb()
	var faces := letters.get_faces()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for pt in faces:
		var u: float = (pt.x-box.get_center().x)*width/box.size.x
		var v: float = (pt.y-box.get_center().y)*height/box.size.y
		var a := u/radius if radius!=0 else 0.0
		var px := (radius+v)*sin(a) if radius!=0 else u
		var relief := (pt.z-box.end.z)*0.34/box.size.z if raised else 0.0
		st.add_vertex(Vector3(x+px,y+relief,z+(radius+v)*cos(a))*MM)
	return MeshKit._finish(st)


static func build() -> Dictionary:
	var slot := MeshKit.rounded_rect(22,11.8,0.8)
	var metal := [[_shell()], [BlockHead._drilled(MeshKit.circle(25.8,Vector2.ZERO,80),[slot],0.9),
		Transform3D(BlockHead.FLAT,Vector3.UP*4.45*MM)]]
	for signum in [-1,1]:
		var lip := PackedVector2Array()
		for j in 11:
			var a := PI/4+(j-5)*0.045
			lip.append(Vector2(cos(a),sin(a))*27.4)
		for j in range(10,-1,-1):
			var a := PI/4+(j-5)*0.045
			lip.append(Vector2(cos(a),sin(a))*23.1)
		var turn := Basis(Vector3.UP,PI if signum<0 else 0.0)
		metal.append(MeshKit.plate(lip,1.1,Transform3D(turn*BlockHead.FLAT,Vector3.DOWN*4.56)))
	metal.append([_turned([[0,-21.9],[2,-21.9],[2,-21.2],[8,-21.2],[10,-20],[10,-18],
		[17,-18],[17,-16],[18.9,-16],[18.9,-12],[18.1,-12],[18.1,-15],[6,-15],[6,-14],[3,-14],[3,7],[0,7]])])
	metal.append([_turned([[4,0.9],[14,0.9],[21,1.5],[24,2.7],[24,3.4],[4,3.4],[4,0.9]])])
	metal.append([MeshKit.helix(10.9,15.4,4.2,1.9,12),Transform3D(Basis(),Vector3.DOWN*14.7*MM)])
	metal.append([_turned([[0,-22.6],[1.5,-22.6],[1.5,-21.75],[0,-21.75]])])
	metal.append([_turned([[0.63,-6],[1.22,-6],[1.22,6],[0.63,6],[0.63,-6]]),
		Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(0,7.35,0)*MM)])
	var seals := [[_turned([[15.2,0],[24.7,0],[24.7,1.65],[15.2,1.65],[15.2,0]])],
		[_turned([[9,SEAT],[19.56,SEAT],[19.56,-16],[9,-16],[9,SEAT]])]]
	var label := BlockHead._drilled(MeshKit.circle(23.6,Vector2.ZERO,88),[slot],0.26)
	# Raised mould lettering follows the flat hinge and the sloping end of the lever.
	var marks := [[_print_line("CAUTION",10.8,2.2,0,0,13.72,-.8,true)]]
	var tilt := Basis(Vector3.BACK,-0.037)
	var lift := _print_line("LIFT UP",9.8,2.5,0,0,0,0,true)
	marks.append([lift,Transform3D(tilt*Basis(Vector3.UP,PI/2),Vector3(23,11.76,0)*MM)])
	var arrow := PackedVector2Array([Vector2(0,-3),Vector2(2,0),Vector2(0,3),Vector2(.9,0)])
	marks.append(MeshKit.plate(arrow,.52,Transform3D(Basis(Vector3.BACK,-.15)*BlockHead.FLAT,Vector3(27,11.35,0))))
	var blue := [[_print_line("LIFT LEVER TO UNLOCK CAP",45.1,2.65,0,20.6)],
		[_print_line("18 LBS",10.4,2.75,12.6)],[_print_line("125 KPA",12.0,2.75,8.9)],
		[_print_line("TEST OR REPLACE WHEN CHANGING COOLANT",46.6,1.95,0,-21.0)]]
	var red := [[_print_line("DO NOT",11.6,2.65,-9.1)],[_print_line("OPEN WHEN HOT",24,2.65,-12.65)]]
	return {"RadiatorCap":MeshKit.merge(metal),"RadiatorCapSeals":MeshKit.merge(seals),
		"RadiatorCapFace":MeshKit.merge([[label,Transform3D(BlockHead.FLAT,Vector3.UP*5.04*MM)]]),
		"RadiatorCapLever":_lever(),"RadiatorCapEmboss":MeshKit.merge(marks),"RadiatorCapBlue":MeshKit.merge(blue),
		"RadiatorCapWarning":MeshKit.merge(red)}
