## TD04LR one-piece hot side. Owner photos, refs/22-turbo-manifold, bare casting views 1 and 3. Bake the joined shell once with tools/cast_manifold.py
## and tools/pack_cast.gd. The machined faces are kept at full resolution.
extends RefCounted

const SHELL := preload("res://assets/turbofold.res")


# The registration gives the diamond face and pad locations. Fit the
# inside of the casting between the two ears to the open poppet envelope.
# Preserve the full-depth screw lands and the flat elbow joint at +5 mm.
static func _outlet_land() -> ArrayMesh:
	var faces := TurboParts._exhaust_flange(10,true).get_faces()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for point in faces:
		if point.z < 0:
			var angle := rad_to_deg(atan2(point.y,point.x))
			var relief := smoothstep(19,32,angle)*(1.0-smoothstep(67,85,angle))
			point.z += relief*4.5*MeshKit.MM
		st.add_vertex(point)
	return MeshKit._finish(st)


static func build() -> ArrayMesh:
	var mesh := SHELL.duplicate() as ArrayMesh
	var parts := BlockHead.manifold_pads(false,false)
	# Stepped cartridge pilot. The heat shield registers on the outer shoulder.
	var pilot := PackedVector2Array([Vector2(26.1,6),Vector2(39,6),Vector2(39,9),
		Vector2(42,10),Vector2(42,11),Vector2(31,11),Vector2(31,9),
		Vector2(26.1,9),Vector2(26.1,6)])
	parts.append([MeshKit.lathe(pilot,96,false),Transform3D(RotatingParts.y_to_x(),TurboParts.turbine_center()*MeshKit.MM)])
	var face := TurboParts.TURBINE_OUTLET_FACE
	var axis := TurboParts.TURBINE_OUTLET_AXIS
	parts.append([_outlet_land(),
		Transform3D(InductionParts._basis_along(axis),(face-axis*5)*MeshKit.MM)])
	# The inward face of the closed poppet lies 5.8 mm ahead of the
	# spindle. Register the turned lip there, keeping the bypass open.
	var seat := PackedVector2Array([Vector2(9.5,-4),Vector2(13.8,-4),
		Vector2(13.8,-1),Vector2(12,0),Vector2(9.9,0),Vector2(9.5,-.4),Vector2(9.5,-4)])
	var port := TurboParts.WG_SHAFT + Vector3(-17,-17,-5.8)
	parts.append([MeshKit.lathe(seat,48,false),
		Transform3D(Basis(Vector3.RIGHT,PI/2),port*MeshKit.MM)])
	var trim := MeshKit.merge(parts)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,trim.surface_get_arrays(0))
	return mesh


static func register_ring() -> ArrayMesh:
	var profile := PackedVector2Array([Vector2(26,9),Vector2(30.9,9),Vector2(30.9,11),
		Vector2(42,11),Vector2(42,12),Vector2(26,12),Vector2(26,9)])
	return MeshKit.merge([[MeshKit.lathe(profile,96,false),
		Transform3D(RotatingParts.y_to_x(),TurboParts.turbine_center()*MeshKit.MM)]])


static func band() -> ArrayMesh:
	var parts := []
	var centre := TurboParts.turbine_center()+Vector3.RIGHT*11.5
	# V section wraps both tapers. Ends fold around the cross pins on top.
	var section := PackedVector2Array([Vector2(39.6,-5),Vector2(41,-6),Vector2(45,-3),
		Vector2(45,3),Vector2(41,6),Vector2(39.6,5),Vector2(42.2,2),Vector2(42.2,-2)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for i in 81:
		var a := lerpf(0.145,TAU-0.145,i/80.0)
		var ring := PackedVector3Array()
		for p in section:
			ring.append(centre+Vector3(p.y,p.x*cos(a),p.x*sin(a)))
		if i>0: BlockHead._strip(st,last,ring)
		last=ring
	parts.append([MeshKit._finish(st),Transform3D.IDENTITY])
	for s in [-1,1]:
		var pin := centre+Vector3(0,48,8*s)
		TurboParts._piece(parts,pin,Vector3.RIGHT,5.6,13)
		TurboParts._piece(parts,centre+Vector3(0,44,8*s),Vector3.UP,5.4,9)
	TurboParts._piece(parts,centre+Vector3(0,48,1),Vector3.BACK,2.8,36)
	TurboParts._piece(parts,centre+Vector3(0,48,16),Vector3.BACK,5.2,6,6)
	return MeshKit.merge(parts)
