## 2004 VIN S fuel and MAP interfaces in unmirrored engine millimetres.
## Intake Fig. 122, refs/00-engine-bay/01,08 and 20-intake-manifold/02.
## CS Performance Siemens 04891574AB views A/B/E and Mopar 05033224AB.
## Socket depths, clip travel, cast pads and harness ends are photo fits.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const MM := K.MM
const AXIS := Vector3(0,0.85,-0.526782688)
const MAP_FACE := Vector3(-96,192,-273)
const MAP_SCREW := 18.3
const RAIL_HEIGHT := 61.5
const FEED_Y := 290.0 + RAIL_HEIGHT * AXIS.y
const FEED_Z := -146.0 + RAIL_HEIGHT * AXIS.z
const FLAT := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const SOCKET_ANGLE := -56.0
const MAP_PLUG_AXIS := Vector3(0,0.34202014,0.93969262)


static func tip(c: int) -> Vector3:
	return Vector3(RotatingParts.cyl_x(c),290,-146)


static func aim(axis:Vector3) -> Basis:
	return Basis(Vector3.RIGHT,axis,Vector3.RIGHT.cross(axis))


static func socket_axis() -> Vector3:
	return aim(AXIS)*Vector3.UP.rotated(Vector3.RIGHT,deg_to_rad(SOCKET_ANGLE))


static func piece(mesh:Mesh, p:=Vector3.ZERO, rot:=Basis.IDENTITY) -> Array:
	return [mesh,Transform3D(rot,p*MM)]


static func turn(profile:Array, p:=Vector3.ZERO, rot:=Basis.IDENTITY, seg:=36) -> Array:
	var path := PackedVector2Array()
	for v in profile: path.append(Vector2(v[0],v[1]))
	return piece(K.lathe(path,seg,seg>8),p,rot)


static func plate(w:float,h:float,r:float,length:float,c:Vector3,b:=Basis.IDENTITY) -> Array:
	return piece(K.extrude(K.rounded_rect(w,h,r,4),length),c,b)


static func seal(radius:float,section:float,y:float) -> Array:
	var ring := K.circle(section,Vector2(radius,y),12)
	ring.append(ring[0])
	return piece(K.lathe(ring,40))


## Clip triangles against the finite tool cylinder, preserving the original
## interpolated normals. Cutting only the entering wall leaves the far wall intact.
static func port_shell(mesh:ArrayMesh, cuts:Array) -> ArrayMesh:
	# The plenum, rail and shield each have long triangles that can
	# span several ports. Feed the clipped faces into the next cut.
	if cuts.size()>1:
		for cut in cuts: mesh = port_shell(mesh,[cut])
		return mesh
	var src := mesh.surface_get_arrays(0)
	var verts:PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var norms:PackedVector3Array = src[Mesh.ARRAY_NORMAL]
	var indices := PackedInt32Array()
	if src[Mesh.ARRAY_INDEX]!=null:
		indices=src[Mesh.ARRAY_INDEX]
	else:
		indices.resize(verts.size())
		for i in indices.size(): indices[i]=i
	var tools := []
	for cut in cuts:
		var axis:Vector3 = cut[1]
		var center:Vector3 = cut[0]
		var r:float = cut[2]
		var d := axis.dot(center)
		var bounds := AABB(center+axis*cut[3],Vector3.ZERO).expand(center+axis*cut[4]).grow(r+0.01)
		var planes := [Plane(-axis,-d-cut[3]),Plane(axis,d+cut[4])]
		for k in 28:
			var n := Vector3.RIGHT.rotated(axis,k*TAU/28)
			planes.append(Plane(n,n.dot(center)+r))
		tools.append([bounds,planes])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in range(0,indices.size(),3):
		var a := verts[indices[j]]/MM
		var b := verts[indices[j+1]]/MM
		var c := verts[indices[j+2]]/MM
		var region := AABB(a,Vector3.ZERO).expand(b).expand(c)
		var clipped := false
		for tool in tools:
			if not region.intersects(tool[0]): continue
			var inside := PackedVector3Array([a,b,c])
			var saved := []
			for plane in tool[1]:
				var outside := Geometry3D.clip_polygon(inside,-plane)
				inside = Geometry3D.clip_polygon(inside,plane)
				if inside.size()<3: break
				if outside.size()>=3: saved.append(outside)
			if inside.size()<3: continue
			clipped = true
			for poly in saved:
				for t in range(2,poly.size()):
					for v in [poly[0],poly[t-1],poly[t]]:
						var w := Geometry3D.get_triangle_barycentric_coords(v,a,b,c)
						var normal := norms[indices[j]]*w.x+norms[indices[j+1]]*w.y+norms[indices[j+2]]*w.z
						st.set_normal(normal.normalized())
						st.add_vertex(v*MM)
			break
		if not clipped:
			for k in 3:
				st.set_normal(norms[indices[j+k]])
				st.add_vertex(verts[indices[j+k]])
	st.index()
	return st.commit()


static func map_outline(margin:float) -> PackedVector2Array:
	var cloud := K.rounded_rect(25+2*margin,23+2*margin,5.5)
	for s in [-1,1]:
		cloud.append_array(K.circle(5.35+margin,Vector2(s*MAP_SCREW,0),24))
	var shape := Geometry2D.convex_hull(cloud)
	shape.resize(shape.size()-1)
	return shape


static func map_holes(center:float, hole:float) -> Array:
	return [K.circle(center,Vector2.ZERO,40),K.circle(hole,Vector2(-MAP_SCREW,0)),
		K.circle(hole,Vector2(MAP_SCREW,0))]


static func mounts() -> Array:
	var parts := []
	parts.append(piece(BlockHead._drilled(map_outline(1.5),map_holes(7.32,2.36),19),
		MAP_FACE-Vector3.UP*9.5,FLAT))
	for c in 4:
		parts.append(turn([[7.29,1.5],[9,1.5],[10.7,5],[11,14],[10.4,19.5],
			[9.6,20.5],[7.65,20.5],[7.29,19.7],[7.29,1.5]],tip(c),aim(AXIS)))
	return parts


## Functional socket mouldings. Local +Y is the plugging direction out of
## the socket. Return the open shroud and exposed pin row separately.
static func socket(body:Array, pins:Array, base:Vector3, b:Basis, count:int) -> void:
	var w := 15.0 if count==2 else 20.4
	var h := 13.0 if count==2 else 14.0
	var outer := K.rounded_rect(w,h,4.1)
	var inner := K.rounded_rect(w-2.7,h-2.7,2.75)
	body.append(piece(K.frame_plate(outer,inner,15),base+b.y*7.5,b*FLAT))
	body.append(plate(w,h,4.1,3.1,base-b.y*1.45,b*FLAT))
	for s in [-1.0,1.0]:
		var corner:Vector3 = base+b.x*s*(w*0.5-2.6)+b.z*(h*0.5-0.4)
		body.append(plate(1.45,1.65,0.56,14.55,corner+b.y*7.24,b*FLAT))
	# External locking ramp on the socket.
	body.append(plate(6.3,1.6,0.48,5.0,base+b.y*8.4-b.z*(h*0.5+0.32),b*FLAT))
	for i in count:
		var pt := base+b.x*(i-0.5*(count-1))*4.7
		pins.append(plate(1.45,0.65,0.18,10.4,pt+b.y*5,b*FLAT))


## Show the service connector and its short strain relief. The vehicle loom
## beyond each plug is outside this engine assembly.
static func plug(base:Vector3, b:Basis, count:int) -> Dictionary:
	var body := []
	var pins := []
	var boots := []
	var w := 14.6 if count==2 else 20.0
	var h := 12.6 if count==2 else 13.6
	var insert := K.rounded_rect(w-3.1,h-3.1,2.75)
	var cavities := []
	for i in count:
		var x := (i-0.5*(count-1))*4.7
		cavities.append(BlockHead._at(K.rounded_rect(2.7,2.1,0.46,2),Vector2(x,0)))
		pins.append(plate(2.4,1.8,0.35,2,base+b.x*x+b.y*13,b*FLAT))
		boots.append(turn([[.95,31],[2.05,31],[2.15,31.7],[2.15,32.4],[1.82,32.6],
			[1.82,33.4],[2.03,33.65],[2.03,34.25],[1.64,35],[.95,35],[.95,31]],base+b.x*x,b,20))
	body.append(piece(BlockHead._drilled(insert,cavities,12.4),base+b.y*8.7,b*FLAT))
	body.append(plate(w+1.9,h+2,3.8,11.5,base+b.y*20.85,b*FLAT))
	body.append(plate(w+2.35,h+2.45,3.5,1.7,base+b.y*16.1,b*FLAT))
	body.append(plate(w,h,3,5.1,base+b.y*29,b*FLAT))
	for s in [-1.0,1.0]:
		body.append(plate(1.45,2.2,0.54,15.6,base+b.y*13.0+b.x*s*4.1-b.z*(h/2+2.39),b*FLAT))
	body.append(plate(9.6,1.4,0.6,1.8,base+b.y*5.95-b.z*(h/2+2.39),b*FLAT))
	var lock := [plate(7.6,2.2,0.75,9,base+b.y*23-b.z*(h/2+2),b*FLAT),
		plate(11.5,3.1,0.8,2.6,base+b.y*27-b.z*(h/2+2.45),b*FLAT)]
	return {"plug":K.merge(body),"lock":K.merge(lock),"contacts":K.merge(pins),"boots":K.merge(boots)}


## Plenum transducer 05033224AB. Two compression sleeves, pressure spigot,
## blue seal, top cap and keyed three-way harness connector.
static func map_parts() -> Dictionary:
	var body := []
	var pins := []
	var screws := []
	body.append(piece(BlockHead._drilled(map_outline(0),map_holes(6.55,4.08),6.6),Vector3.UP*3.3,FLAT))
	body.append(turn([[3.8,-12.6],[6,-12.6],[6.64,-12],[6.64,-8.25],[5,-8.25],
		[5,-5.35],[6.64,-5.35],[6.64,6.6],[3.8,6.6],[3.8,-12.6]]))
	body.append(plate(24.2,23,4.4,12.75,Vector3.UP*12.8,FLAT))
	body.append(plate(25.1,23.8,3,1.75,Vector3.UP*19.6,FLAT))
	for s in [-1.0,1.0]:
		var c:Vector3 = Vector3.RIGHT*s*MAP_SCREW
		pins.append(turn([[2.52,0],[4,0],[4,6.8],[2.52,6.8],[2.52,0]],c))
		screws.append(turn([[0,-10],[2.18,-10],[2.18,6.8],[4.83,6.8],[4.83,8],[0,8]],c))
		screws.append(turn([[0,8],[4.1,8],[4.1,11],[3.6,11.5],[0,11.5]],c,Basis.IDENTITY,6))
		body.append(plate(1.4,6.2,0.5,11,Vector3(11.5*s,11.9,6.8),FLAT))
	var base := Vector3(0,13,12)
	var b := aim(MAP_PLUG_AXIS)
	socket(body,pins,base,b,3)
	var result := plug(base,b,3)
	result.body = K.merge(body)
	result.pins = K.merge(pins)
	result.seal = K.merge([seal(5.95,1.21,-6.8)])
	result.screws = K.merge(screws)
	return result

## Fuel rail and injector service sequence. Heights are measured along the
## injector from the nozzle face. The O-ring lands and seats share one axis.
const TOP_RING := 52.0
const LOWER_RING := 6.8
const RETAINER := 43.2


static func rail() -> ArrayMesh:
	var beam := Vector3(0,FEED_Y,FEED_Z)
	var shell := K.tube(PackedVector3Array([beam-Vector3.RIGHT*171,beam+Vector3.RIGHT*194]),8.65,40,true)
	var parts := []
	var cuts := []
	for c in 4:
		var pos := tip(c)
		cuts.append([pos,AXIS,7.3,50.0,55.75])
		cuts.append([pos,AXIS,5.3,55.65,61.55])
		parts.append(turn([[7.24,44.7],[9.8,44.7],[10,45.1],[10,46.65],[9.1,47.0],
			[9.1,54.5],[10.3,56],[10.3,60.5],[5.15,60.5],[5.15,55.75],[7.24,55.75],
			[7.24,44.7]],pos,aim(AXIS)))
	parts.append(piece(port_shell(shell,cuts)))
	var end := beam-Vector3.RIGHT*171
	var path := PackedVector3Array([end,end+Vector3.LEFT*3])
	K.append_bend(path,end+Vector3(-12,0,1),end+Vector3(-13,1,6),end+Vector3(-13,5,12))
	var d := Vector3(0,0.6,0.8)
	path.append(path[-1]+d*19)
	parts.append(piece(K.tube(path,4.7,22,false)))
	parts.append(turn([[3.3,-4],[4.7,-4],[6,-3.6],[6,-1.8],[4.7,-1.5],[4.7,4],[3.3,4],[3.3,-4]],path[-1],aim(d)))
	for x in [-110.0,110.0]:
		var p:Vector3 = beam+Vector3.RIGHT*x
		parts.append(plate(19,4.4,2.0,17,p+Vector3(0,7.1,6)))
		parts.append(turn([[0,9],[5,9],[5,9.65],[3.5,9.65],[3.5,24],[2.75,25],[0,25]],p))
	return K.merge(parts)


## OE Siemens Deka 04891574AB for the 2004 Neon. Eight
## orifices on the tip, blue lower band, clip groove and angled two-way.
static func injector() -> Dictionary:
	var body := []
	var steel := []
	var clips := []
	var blue := []
	body.append(turn([[0,14],[6.8,14],[7.15,15],[7.15,34.9],[6.5,35.7],[6.36,42.6],
		[5.68,42.6],[5.68,43.8],[6.43,43.8],[6.43,49.25],[6.14,49.8],[4.45,49.8],
		[4.45,53.9],[4.9,53.9],[4.9,55.15],[3.1,55.15],[3.1,40],[0,40]]))
	blue.append(turn([[0,8.6],[6,8.6],[6.3,8.85],[6.3,12.2],[7.15,12.9],[7.15,17.4],[0,17.4]]))
	blue.append(seal(5.64,1.39,TOP_RING))
	steel.append(turn([[2.24,54.9],[3.15,54.9],[3.15,55.18],[2.24,55.18],[2.24,54.9]]))
	steel.append(turn([[0,2.3],[2.45,2.3],[2.45,1.1],[3.32,1.1],[3.32,3.35],[5.15,3.45],[5.15,4.3],
		[4.35,4.3],[4.35,9.1],[0,9.1]]))
	# Recessed strainer at the inlet and a shadowed sac behind the plate.
	body.append(turn([[0,1.92],[2.44,1.92],[2.44,2.24],[0,2.24]]))
	for i in range(-3,4):
		var span := sqrt(2.24**2-(i*.55)**2)*2
		for cross in [false,true]:
			var p := Vector3(0,54.68,i*.55) if cross else Vector3(i*.55,54.74,0)
			var w := span if cross else .11
			var h := .11 if cross else span
			steel.append(piece(K.box(Vector3(w,.1,h)),p))
	var orifices := []
	for i in 8:
		var q := Vector2.from_angle(i*PI/4)*1.96
		orifices.append(K.circle(.235,q,8))
	steel.append(piece(BlockHead._drilled(K.circle(3.32,Vector2.ZERO,32),orifices,1.1),Vector3.UP*.55,FLAT))
	var b := Basis(Vector3.RIGHT,deg_to_rad(SOCKET_ANGLE))
	var base := Vector3(0,26.3,0)+b.y*10.4
	body.append(plate(15,13,3.3,9.5,base-b.y*5.1,b*FLAT))
	socket(body,steel,base,b,2)
	# Spring plate engages the injector groove. The windows in the two
	# ears straddle the rolled lip on the rail cup.
	var fork := K.rounded_rect(20.8,21.55,2.25)
	var mouth := BlockHead._at(K.rounded_rect(23,11.75,5.82),Vector2(5.6,0))
	var shape := Geometry2D.clip_polygons(fork,mouth)
	clips.append(K.plate(shape[0],0.88,Transform3D(FLAT,Vector3.UP*RETAINER)))
	var ear := K.frame_plate(K.rounded_rect(17.5,7,1.1),K.rounded_rect(12.6,3.1,0.9),.82)
	for s in [-1,1]:
		clips.append(piece(ear,Vector3(0,46.3,s*10.48)))
		clips.append(plate(17.5,0.85,0.35,2.1,Vector3(0,49.8,s*11.0)))
	var result := plug(base,b,2)
	result.body = K.merge(body)
	result.steel = K.merge(steel)
	result.blue = K.merge(blue)
	result.seal = K.merge([seal(5.61,1.41,LOWER_RING)])
	result.clip = K.merge(clips)
	return result

