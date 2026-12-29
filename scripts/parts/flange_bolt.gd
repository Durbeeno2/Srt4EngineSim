## PL hardware shown in installed millimetres. Local +Y goes into the
## joint. Hex, lead-in and runout dimensions are illustrative. Do not
## infer a thread pitch for catalog lines giving only diameter and length.
extends RefCounted
const K = preload("res://scripts/parts/mesh_kit.gd")

# One right-hand thread swept about the local Y axis. The model's Factory
# reflection reverses the winding in vehicle space. Fade into the lead-in.
static func thread(radius: float, pitch: float, start: float, end: float, count: int, diameter_taper:=0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := ceili((end-start)/pitch*5)
	var prev := PackedVector3Array()
	for row in rows+1:
		var y := lerpf(start,end,float(row)/rows)
		var fade := minf(1,minf(y-start,end-y)/pitch)
		var ring := PackedVector3Array()
		for i in count:
			var f := float(i)/count
			var phase := fposmod((y-start)/pitch-f,1)
			var r := radius-(y-start)*diameter_taper*.5-pitch*.54*(1-fade*clampf(1.28-absf(phase-.5)*3,0,1))
			ring.append(Vector3(cos(TAU*f)*r,y,sin(TAU*f)*r))
		if row: BlockHead._strip(st,prev,ring)
		prev=ring
	return K._finish(st)


## SIZE corrects a screw that is scaled again with the part around it.
static func place(mesh: ArrayMesh, seat: Vector3, outward: Vector3, size := 1.0) -> Array:
	return [mesh,Transform3D(Basis(Quaternion(Vector3.UP,-outward)).scaled(Vector3.ONE*size),seat*K.MM)]


static func make(diameter:float,pitch:float,length:float,head:float,flange:float,coned:=false) -> ArrayMesh:
	var r:=diameter*.5
	var lip:=head*.24
	var corner:=diameter*.94
	var sections:=[]
	# Chamfered six-flat head. The flange or washer bears on the y=0 plane.
	sections.append([K.lathe(PackedVector2Array([Vector2(0,-head),Vector2(corner*.87,-head),
		Vector2(corner,-head*.91),Vector2(corner,-lip),Vector2(0,-lip)]),6,false)])
	if coned:
		sections.append([K.lathe(PackedVector2Array([Vector2(r+.15,-lip),Vector2(flange*.73,-lip),
			Vector2(flange,-lip*.55),Vector2(flange,-.16),Vector2(flange-.3,0),
			Vector2(flange*.85,0),Vector2(r+.15,-lip*.46),Vector2(r+.15,-lip)]),24)])
	else:
		sections.append([K.lathe(PackedVector2Array([Vector2(0,-lip),Vector2(flange-.45,-lip),
			Vector2(flange,-lip+.35),Vector2(flange,-.18),Vector2(flange-.25,0),Vector2(0,0)]),24)])
	var shoulder:=-lip if coned else 0.0
	var end:=length+shoulder
	var first:=maxf(1.5,end-2.25*diameter)
	var root:=r-pitch*.54
	if pitch>0:
		sections.append([K.lathe(PackedVector2Array([Vector2(0,shoulder),Vector2(r,shoulder),
			Vector2(r,first-.5),Vector2(root,first),Vector2(0,first)]),16)])
		sections.append([thread(r,pitch,first,end,16)])
		sections.append([K.lathe(PackedVector2Array([Vector2(0,end),Vector2(root,end),
			Vector2(root,end-.15),Vector2(0,end-.15)]),16)])
	else:
		sections.append([K.lathe(PackedVector2Array([Vector2(0,shoulder),Vector2(r,shoulder),
			Vector2(r,end-.7),Vector2(r-.7,end),Vector2(0,end)]),16)])
	return K.merge(sections)
