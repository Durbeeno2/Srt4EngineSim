## Plain 18 psi pressure cap with four grips and a centre rivet, as on the
## stock engine bay photo. Envelope, valve diameter and seat depth are those of
## the ST18 catalogue cap, the dish and the rivet are scaled from the photo.
## Local Y is the filler axis, zero at the sealing lip.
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
			[27.5,3.2,1],[27.3,4.1,0.96],[26.7,4.9,0.74],[25.5,5.4,0.25],
			[23.6,5.6,0],[21.4,5.4,0],[19.8,4.6,0],[17.4,3.0,0],[15.8,2.6,0],[6.4,2.6,0],[6.4,1.6,0],[16.0,1.6,0],[18.0,2.0,0],[20.4,3.6,0],
			[21.8,4.4,0],[25.7,4.3,0]]:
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


static func build() -> Dictionary:
	var metal := [[_shell()]]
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
		[17,-18],[17,-16],[18.9,-16],[18.9,-12],[18.1,-12],[18.1,-15],[6,-15],[6,-14],[3,-14],[3,1.6],[0,1.6]])])
	metal.append([_turned([[4,0.9],[14,0.9],[21,1.5],[24,2.7],[24,3.4],[4,3.4],[4,0.9]])])
	metal.append([MeshKit.helix(10.9,15.4,4.2,1.9,12),Transform3D(Basis(),Vector3.DOWN*14.7*MM)])
	metal.append([_turned([[0,-22.6],[1.5,-22.6],[1.5,-21.75],[0,-21.75]])])
	var rivet := _turned([[0,1.2],[6.4,1.2],[7.0,2.6],[7.0,3.4],[6.2,4.4],[4.0,4.9],[0,5.0]])
	var seals := [[_turned([[15.2,0],[24.7,0],[24.7,1.65],[15.2,1.65],[15.2,0]])],
		[_turned([[9,SEAT],[19.56,SEAT],[19.56,-16],[9,-16],[9,SEAT]])]]
	return {"RadiatorCap":MeshKit.merge(metal),"RadiatorCapSeals":MeshKit.merge(seals),"RadiatorCapRivet":rivet}
