## A tap on a flexing hose must hit its current surface. The stock triangle
## mesh is built from the rest shape. Reconstruct only on a tap, then retain
## just the touched triangle's interpolated point for each morph target.
extends RefCounted

const MM:=1000.
const SCALE:=Transform3D(Basis(Vector3(MM,0,0),Vector3(0,MM,0),Vector3(0,0,MM)),Vector3.ZERO)


static func _vertices(mesh:ArrayMesh,surface:int,instance:MeshInstance3D) -> PackedVector3Array:
	var rest:PackedVector3Array=mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
	var points:=rest.duplicate()
	var targets:=mesh.surface_get_blend_shape_arrays(surface)
	var normalized:=mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for j in targets.size():
		var weight:=instance.get_blend_shape_value(j)
		if is_zero_approx(weight): continue
		var bent:PackedVector3Array=targets[j][Mesh.ARRAY_VERTEX]
		if normalized:
			for k in points.size(): points[k]+=(bent[k]-rest[k])*weight
		else:
			for k in points.size(): points[k]+=bent[k]*weight
	return points


static func faces(instance:MeshInstance3D) -> PackedVector3Array:
	var mesh:=instance.mesh as ArrayMesh
	var result:=PackedVector3Array()
	for i in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES: continue
		var v:=_vertices(mesh,i,instance)
		var ix=mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
		if ix==null or ix.is_empty():
			result.append_array(v)
		else:
			for k in ix: result.append(v[k])
	return result


static func shape(instance:MeshInstance3D) -> TriangleMesh:
	var posed:=TriangleMesh.new()
	posed.create_from_faces(SCALE*faces(instance))
	return posed


static func _point(v:PackedVector3Array,a:int,b:int,c:int,weights:Vector3) -> Vector3:
	return v[a]*weights.x+v[b]*weights.y+v[c]*weights.z


## First entry is the rest position. Remaining entries are relative motion
## per unit of each blend weight, even for absolute (normalized) shapes.
static func pin(instance:MeshInstance3D,face:int,hit:Vector3) -> PackedVector3Array:
	var mesh:=instance.mesh as ArrayMesh
	var result:=PackedVector3Array()
	if not mesh or face<0: return result
	var first:=face*3
	for i in mesh.get_surface_count():
		if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES: continue
		var arrays:=mesh.surface_get_arrays(i)
		var rest:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var ix=arrays[Mesh.ARRAY_INDEX]
		var indexed:bool=ix!=null and not ix.is_empty()
		var n:int=ix.size() if indexed else rest.size()
		if first>=n:
			first-=n
			continue
		var a:int=ix[first] if indexed else first
		var b:int=ix[first+1] if indexed else first+1
		var c:int=ix[first+2] if indexed else first+2
		var v:=_vertices(mesh,i,instance)
		var w:=Geometry3D.get_triangle_barycentric_coords(hit*MM,v[a]*MM,v[b]*MM,v[c]*MM)
		if not w.is_finite() or w==Vector3.ZERO: return result
		var origin:=_point(rest,a,b,c,w)
		result.append(origin)
		for target in mesh.surface_get_blend_shape_arrays(i):
			var offset:=_point(target[Mesh.ARRAY_VERTEX],a,b,c,w)
			if mesh.blend_shape_mode==Mesh.BLEND_SHAPE_MODE_NORMALIZED: offset-=origin
			result.append(offset)
		break
	return result


static func follow(instance:MeshInstance3D,anchor:PackedVector3Array) -> Vector3:
	var p:=anchor[0]
	for i in mini(instance.get_blend_shape_count(),anchor.size()-1):
		p+=anchor[i+1]*instance.get_blend_shape_value(i)
	return p
