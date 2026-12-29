## How the T850 sits on the 2.4. The gearbox and starter scripts are drawn
## in the frame of the box, with its shift deck level and the input shaft on
## X. On the engine the whole box is turned about the crankshaft, so that the
## differential hangs lower. Angle and scale come from the bell housing holes
## measured on the block and bedplate, 1 mm rms. A factory drawing of block,
## pan and gearbox gives the same place within about 4 mm.
extends RefCounted
const ROLL := .135612 # 7.77 degrees
const SCALE := 1.0184 # the photos behind the box scripts read this much small
const TRUE := 1.0/SCALE # for parts of a known size, such as screws and bearings
const RAW := 215.0 # bell face in the frame of the box
const FACE := BlockHead.BELL_X+BlockHead.REAR_PLATE_THICKNESS


static func turn() -> Basis:
	return Basis(Vector3.RIGHT,ROLL)


## Point of the gearbox in engine axes, mm.
static func at(p:Vector3) -> Vector3:
	return turn()*p*SCALE+Vector3.RIGHT*(FACE-RAW*SCALE)


## The same point back in the frame of the box.
static func box(p:Vector3) -> Vector3:
	return turn().transposed()*(p-Vector3.RIGHT*(FACE-RAW*SCALE))/SCALE


## Shaft line through (Y, Z), without a station along X.
static func axis(p:Vector3) -> Vector3:
	return turn()*Vector3(0,p.y,p.z)*SCALE


## Direction of the gearbox in engine axes.
static func dir(v:Vector3) -> Vector3:
	return turn()*v


## Station along the crankshaft.
static func station(x:float) -> float:
	return FACE+(x-RAW)*SCALE


static func frame() -> Transform3D:
	return Transform3D(turn().scaled(Vector3.ONE*SCALE),Vector3.RIGHT*(FACE-RAW*SCALE)*.001)


## Point on the bell face given as (Y, Z), seen toward the engine as (−Z, Y).
static func face(p:Vector2) -> Vector2:
	var v:=axis(Vector3(0,p.x,p.y))
	return Vector2(-v.z,v.y)


static func _turned(mesh:ArrayMesh) -> ArrayMesh:
	var out:=ArrayMesh.new()
	var b:=turn()
	var f:=frame()
	for i in mesh.get_surface_count():
		var a:=mesh.surface_get_arrays(i)
		var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		for k in points.size(): points[k]=f*points[k]
		a[Mesh.ARRAY_VERTEX]=points
		if a[Mesh.ARRAY_NORMAL]:
			var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
			for k in normals.size(): normals[k]=b*normals[k]
			a[Mesh.ARRAY_NORMAL]=normals
		if a[Mesh.ARRAY_TANGENT]:
			var t:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
			for k in range(0,t.size(),4):
				var v:=b*Vector3(t[k],t[k+1],t[k+2])
				t[k]=v.x; t[k+1]=v.y; t[k+2]=v.z
			a[Mesh.ARRAY_TANGENT]=t
		out.add_surface_from_arrays(mesh.surface_get_primitive_type(i),a)
	return out


## Meshes of one gearbox script on the engine. Parts named by FIXED are
## already in engine axes. Pulls keep the axes of the box.
static func build(source:Callable,fixed:=Callable()) -> Dictionary:
	var parts:Dictionary=source.call()
	for id in parts:
		if fixed.is_valid() and fixed.call(String(id)): continue
		if parts[id] is Array: parts[id][0]=_turned(parts[id][0])
		else: parts[id]=_turned(parts[id])
	return parts
