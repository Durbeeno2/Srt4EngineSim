## Display flex for short rubber couplings. The inlet follows its
## mesh transform and the outlet tracks a separate mating part. The two
## sockets translate rigidly. Only the rubber between them can stretch.
## Use the same influence on the spring bands so they stay on the rubber.
extends RefCounted

const REACH := .12


static func coupling(mesh:ArrayMesh,origin:Vector3,axis:Vector3,length:float,
		turn_center:=Vector3.ZERO) -> ArrayMesh:
	var rest:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=rest[Mesh.ARRAY_VERTEX]
	var result:=ArrayMesh.new()
	result.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var poses:=[]
	var dirs:=[Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]
	# Two extra terms undo an X rotation at the stationary end only.
	for n in (6 if turn_center==Vector3.ZERO else 8):
		var shifted:=vertices.duplicate()
		for i in shifted.size():
			var distance:=(vertices[i]*1000-origin).dot(axis)
			var direction:Vector3
			if n<6:
				direction=dirs[n]*REACH
			else:
				var tangent:=Vector3.RIGHT.cross(vertices[i]-turn_center*.001)
				direction=tangent if n==6 else Vector3.RIGHT.cross(tangent)
			shifted[i]+=direction*smoothstep(0,length,distance)
		var pose:=rest.duplicate()
		pose[Mesh.ARRAY_VERTEX]=shifted
		pose[Mesh.ARRAY_INDEX]=null
		result.add_blend_shape("Release%d"%poses.size())
		poses.append(pose)
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rest,poses)
	return result


static func pose(part:MeshInstance3D,delta:Vector3,angle:=0.0) -> void:
	for i in 3:
		part.set_blend_shape_value(2*i,maxf(0,delta[i]/REACH))
		part.set_blend_shape_value(2*i+1,maxf(0,-delta[i]/REACH))
	if part.mesh.get_blend_shape_count()==8:
		part.set_blend_shape_value(6,sin(angle))
		part.set_blend_shape_value(7,1-cos(angle))
