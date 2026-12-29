## Small helpers for hose and wire paths. A path is a polyline in engine mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")


static func span(path:PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1,path.size()): total+=path[i-1].distance_to(path[i])
	return total


## The stretch between two distances from the start. Negative values count from the end.
static func cut(path:PackedVector3Array,from:float,to:float) -> PackedVector3Array:
	var total := span(path)
	var a := clampf(from if from>=0 else total+from,0,total)
	var b := clampf(to if to>0 else total+to,0,total)
	var out := PackedVector3Array()
	var s := 0.0
	for i in range(1,path.size()):
		var step := path[i-1].distance_to(path[i])
		if step<1e-5: continue
		if out.is_empty() and s+step>=a: out.append(path[i-1].lerp(path[i],(a-s)/step))
		if not out.is_empty() and s+step>=b:
			out.append(path[i-1].lerp(path[i],(b-s)/step))
			return out
		if not out.is_empty() and s+step>a+1e-4: out.append(path[i])
		s+=step
	return out


## Even samples of the same stretch, for sleeves with a shaped wall.
static func even(path:PackedVector3Array,from:float,to:float,step:=2.0) -> PackedVector3Array:
	var part := cut(path,from,to)
	var total := span(part)
	var n := maxi(1,ceili(total/step))
	var out := PackedVector3Array([part[0]])
	for i in range(1,n): out.append(cut(part,0,total*i/n)[-1])
	out.append(part[-1])
	return out


static func flip(path:PackedVector3Array) -> PackedVector3Array:
	var out := path.duplicate()
	out.reverse()
	return out


## Rubber end over a hose or barb. The path runs from the mouth to the neck. A rolled lip
## sits at the mouth and the neck closes on the thinner line.
static func boot(path:PackedVector3Array,r:float,neck:float) -> Array:
	var line := even(path,0,span(path))
	var total := span(line)
	var radii := PackedFloat32Array()
	var s := 0.0
	for i in line.size():
		if i: s+=line[i-1].distance_to(line[i])
		radii.append(r+.4 if i==1 else (r if s<total-3 else lerpf(r,neck,(s-total+3)/3)))
	return [K.tube(line,radii,18,false),Transform3D.IDENTITY]


## Woven sleeve. The weave is carried along the bend and every other strand sits high.
static func knit(path:PackedVector3Array,r:float,pitch:=2.0,n:=30) -> Array:
	var line := even(path,0,0,pitch)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var last := line[0].direction_to(line[1])
	var side := last.cross(Vector3.UP if absf(last.y)<.9 else Vector3.RIGHT).normalized()
	for i in line.size():
		var axis := line[maxi(0,i-1)].direction_to(line[mini(line.size()-1,i+1)])
		side = Quaternion(last,axis)*side
		last = axis
		for j in n:
			var d := side.rotated(axis,TAU*(j+.5*i)/n)
			var high:bool = (j+(i>>1))%2==0
			st.set_normal((d+axis*(.16 if high else -.16)).normalized())
			st.add_vertex((line[i]+d*(r+(.18 if high else -.18)))*K.MM)
			if i==0: continue
			var a := (i-1)*n+j
			var b := (i-1)*n+(j+1)%n
			for id:int in [a,b,a+n,b,b+n,a+n]: st.add_index(id)
	return [st.commit(),Transform3D.IDENTITY]
