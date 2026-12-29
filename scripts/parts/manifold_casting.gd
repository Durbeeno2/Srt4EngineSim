## TD04LR one-piece hot side: exhaust manifold and turbine housing in one casting, measured
## on the part (cast skin, machined faces, bores, threads, throat and pilot). The passages
## behind its openings and one strip of wall above the outlet flange are estimates.
extends RefCounted

const CASTING := preload("res://assets/manifold.res")
## Clamp joint: end of the housing's lip, the groove behind it, and the lip's radius.
const LIP_X := 132.15
const GROOVE_X := 127.4
const LIP_R := 35.1


static func build() -> ArrayMesh:
	return CASTING


const BAND_CLOCK := .96
## V clamp over the housing's lip and the flange of the centre housing. The factory treats
## the turbocharger and manifold as one assembly (PL 11-5). Opening this band is an
## inspection animation, not a service procedure.
static func band() -> ArrayMesh:
	var rest := _band_pose(0)
	var open := _band_pose(4.6)
	open[Mesh.ARRAY_INDEX]=null
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_blend_shape("Open")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rest,[open])
	return mesh


static func _band_pose(spread:float) -> Array:
	var parts := []
	var centre := Vector3(LIP_X,TurboParts.CENTER.y,TurboParts.CENTER.z)
	# The V wraps both tapers, its ends fold round the cross pins on top. Keep the
	# developed length at mid-section when the gap opens instead of stretching metal.
	var mean := 36.4
	var gap := PI-(PI-.17)*mean/(mean+spread)
	var section := PackedVector2Array([Vector2(33.4,-5.6),Vector2(34.4,-6.6),Vector2(38.0,-4.2),
		Vector2(38.0,3.2),Vector2(35.5,4.5),Vector2(34.5,3.8),Vector2(36.2,2.5),Vector2(36.2,-3.4)]) # short lip beside the centre housing
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := PackedVector3Array()
	for i in 81:
		var a := lerpf(gap,TAU-gap,i/80.0)
		var ring := PackedVector3Array()
		for p in section:
			ring.append(centre+Vector3(p.y,(p.x+spread)*cos(a),(p.x+spread)*sin(a)))
		if i>0: BlockHead._strip(st,last,ring)
		last=ring
	parts.append([MeshKit._finish(st),Transform3D.IDENTITY])
	var end := Vector3(0,cos(gap),sin(gap))*(mean+spread)
	var rest := Vector3(0,cos(.17),sin(.17))*mean
	var shift := end-rest
	for s in [-1,1]:
		var pin := centre+Vector3(0,42.6+shift.y,(8+shift.z)*s)
		TurboParts._piece(parts,pin,Vector3.RIGHT,5.2,12)
		TurboParts._piece(parts,pin-Vector3.UP*2.4,Vector3.UP,5.0,6.8)
	TurboParts._piece(parts,centre+shift+Vector3(0,42.6,1),Vector3.BACK,2.8,34)
	TurboParts._piece(parts,centre+shift+Vector3(0,42.6,15.6),Vector3.BACK,5.2,5.4,6)
	# The loose turbo from above: the bolt lies high on the firewall side.
	var turn := Transform3D(Basis(Vector3.RIGHT,BAND_CLOCK),centre*MeshKit.MM)*Transform3D(Basis.IDENTITY,-centre*MeshKit.MM)
	return MeshKit.merge([[MeshKit.merge(parts),turn]]).surface_get_arrays(0)
