## TD04LR one-piece hot side. Owner photos, refs/22-turbo-manifold, bare casting views 1 and 3. Bake the joined shell once with tools/cast_manifold.py
## and tools/pack_cast.gd. The machined faces are kept at full resolution.
extends RefCounted

const SHELL := preload("res://assets/turbofold.res")


static func build() -> ArrayMesh:
	var mesh := SHELL.duplicate() as ArrayMesh
	var parts := []
	for c in 4:
		# The bolt ears reverse at the centre of the manifold.
		var side := 1 if c >= 2 else -1
		var ear := Vector2(30*side,25)
		var outline := Geometry2D.convex_hull(MeshKit.rounded_rect(58,43,10)
			+ MeshKit.circle(10,ear) + MeshKit.circle(10,-ear))
		outline.remove_at(outline.size()-1)
		var port := PackedVector2Array()
		for i in BlockHead.PORT_SECTIONS:
			port.append(BlockHead._port_offset(TAU*i/BlockHead.PORT_SECTIONS,Vector2(20,15)))
		var pad := BlockHead._drilled(outline,[port,MeshKit.circle(5.5,ear),MeshKit.circle(5.5,-ear)],11)
		var centre := Vector3(RotatingParts.cyl_x(c),TurboParts.PORT_Y,TurboParts.FLANGE_Z+5.5)
		parts.append([pad,Transform3D(Basis(),centre*MeshKit.MM)])
	# Stepped cartridge pilot. The heat shield registers on the outer shoulder.
	var pilot := PackedVector2Array([Vector2(26.1,6),Vector2(39,6),Vector2(39,9),
		Vector2(42,10),Vector2(42,11),Vector2(31,11),Vector2(31,9),
		Vector2(26.1,9),Vector2(26.1,6)])
	parts.append([MeshKit.lathe(pilot,96,false),Transform3D(RotatingParts.y_to_x(),TurboParts.turbine_center()*MeshKit.MM)])
	var face := TurboParts.TURBINE_OUTLET_FACE
	var axis := TurboParts.TURBINE_OUTLET_AXIS
	parts.append([TurboParts._exhaust_flange(10,true),
		Transform3D(InductionParts._basis_along(axis),(face-axis*5)*MeshKit.MM)])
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
