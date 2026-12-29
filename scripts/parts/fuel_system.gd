## 2004 VIN S fuel interfaces in unmirrored engine millimetres. The MAP sensor is in map_sensor.gd.
## Intake Fig. 122, refs/00-engine-bay/01,08 and 20-intake-manifold/02.
## CS Performance Siemens 04891574AB views A/B/E.
## Socket depths, clip travel and harness ends are photo fits.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const MM := K.MM
## The injectors point into the notch in the roof of each port, 33 degrees above level.
const AXIS := Vector3(0,.54221,-.84025)
const RAIL_HEIGHT := 61.5
## Middle of the rail. Five photos solved together: loose stock manifolds and
## two engines with the trim cover off (refs/20 and 00-engine-out, 1-2 mm).
const FEED_Y := 346.5
const FEED_Z := -158.4
const RAIL_LEFT := -161.8
const RAIL_RIGHT := 158.4
const RAIL_R := 9.5
# Common male stem datum for the rail and 5278963AC quick fitting.
const FEED_AXIS := Vector3(.06,.94557,.31984)
const FEED_STEM := Vector3(-175.9,381.7,-127.7)
const FLAT := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
# PL 8W-91 Fig. 17, 9-155 Fig. 125 and refs/00-engine-out/00.
# The electrical end faces up behind the rail. Clock only the socket
# and its mating plug. Keep the fork, seals and spray axis in their seats.
const SOCKET_FRAME := Basis(Vector3.UP,PI)*Basis(Vector3.RIGHT,deg_to_rad(-74.0))


static func tip(c: int) -> Vector3:
	return Vector3(RotatingParts.cyl_x(c),FEED_Y,FEED_Z)-AXIS*RAIL_HEIGHT


static func aim(axis:Vector3) -> Basis:
	return Basis(Vector3.RIGHT,axis,Vector3.RIGHT.cross(axis))


static func socket_axis() -> Vector3:
	return aim(AXIS)*SOCKET_FRAME.y


static func injector_boot(c:int, pin:int) -> Vector3:
	var row := aim(AXIS)*SOCKET_FRAME.x
	return tip(c)+AXIS*26.3+socket_axis()*(10.4+35.0)+row*(pin-.5)*4.7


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
		var radial := Vector3.RIGHT if is_zero_approx(axis.x) else Vector3.UP.cross(axis).normalized()
		for k in 28:
			var n := radial.rotated(axis,k*TAU/28)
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


## The harness joins the two-way connector at the rear of each wire seal.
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


## Fuel rail and injector service sequence. Heights are measured along the
## injector from the nozzle face. The O-ring lands and seats share one axis.
const TOP_RING := 52.0
const LOWER_RING := 6.8
const RETAINER := 43.2


## 2004 Mopar fuel rail plate, PL 9-155/156 and refs/00-engine-out/00 and 08. Two equal
## stamped brackets stand on the ears of the manifold, pass under the tube and
## are brazed to its front. Above the stud they turn upright and carry the clips
## of the injector harness. Gauge and bend radii are estimates.
const EAR_FRAME := Basis(Vector3.RIGHT,Vector3(0,.84025,.54221),Vector3(0,-.54221,.84025))
## The profile of a bracket: x away from the ear, y up along its seat, extruded along the crank.
const FOLD := Basis(Vector3(0,.54221,-.84025),Vector3(0,.84025,.54221),Vector3.RIGHT)
const EAR_X := 116.1
const STRAP_GAUGE := 2.5
const TUBE_IN_FOLD := Vector2(28.2,-22.35)
const BRACKET_BEND := 13.8                 # height of the bend above the stud
const BRACKET_LEAN := .5760                # brings the upper plate upright
const CLIP_HOLE := 13.4                    # along the upper plate from the bend
## The trim cover is pulled straight off these ball studs (PL 9-154 Fig. 122).
const STUD_BALL := 25.0


static func rail_seat(side: float) -> Vector3:
	return Vector3(side*EAR_X,350.0,-122.6)


## Middle of the ball of a trim cover stud.
static func stud_ball(side: float) -> Vector3:
	return rail_seat(side)-EAR_FRAME.z*STUD_BALL


## Hole for a clip of the injector harness in the upper plate of a bracket.
static func harness_hole(side: float) -> Vector3:
	return rail_seat(side)+FOLD*Vector3(STRAP_GAUGE*.5+sin(BRACKET_LEAN)*CLIP_HOLE,BRACKET_BEND+cos(BRACKET_LEAN)*CLIP_HOLE,0)


static func rail_screws() -> ArrayMesh:
	# 2004 EDV fuel rail plate, item 7. 6101506 coned washer M8 x 1.25 x 18. The body
	# runs out into a ball for the trim cover, as on both exposed engines.
	const Bolt = preload("res://scripts/parts/flange_bolt.gd")
	var stem := Bolt.make(8,1.25,18,6.2,8.2,true)
	var body := K.lathe(PackedVector2Array([Vector2(0,-15.6),Vector2(5.4,-15.6),Vector2(6.35,-15.0),Vector2(6.35,-1.5),Vector2(0,-1.5)]),6,false)
	var ball := PackedVector2Array([Vector2(0,-(STUD_BALL-STRAP_GAUGE+4.0))])
	for i in range(1,15):
		var t := i*PI/15
		var q := Vector2(sin(t)*4.0,-(STUD_BALL-STRAP_GAUGE)-cos(t)*4.0)
		if i>7 and q.x<2.7: break
		ball.append(q)
	ball.append_array(PackedVector2Array([Vector2(2.7,-18.6),Vector2(4.6,-15.6),Vector2(0,-15.6)]))
	var stud := K.merge([[stem],[body],[K.lathe(ball,24)]])
	var parts := []
	for side in [-1,1]:
		parts.append(Bolt.place(stud,rail_seat(side)-EAR_FRAME.z*STRAP_GAUGE,-EAR_FRAME.z))
	return K.merge(parts)


## Strip of sheet along a polyline of the bracket's side view.
static func _fold(line:PackedVector2Array,gauge:float,width:float) -> ArrayMesh:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in line.size():
		var a := (line[i]-line[maxi(i-1,0)]).normalized()
		var b := (line[mini(i+1,line.size()-1)]-line[i]).normalized()
		if i==0: a=b
		if i==line.size()-1: b=a
		var n := (a+b).normalized().orthogonal()
		var w := gauge*.5/maxf(n.dot(a.orthogonal()),.5)
		left.append(line[i]+n*w)
		right.append(line[i]-n*w)
	right.reverse()
	left.append_array(right)
	return K.extrude(left,width)


static func _rail_bracket(parts:Array,side:float) -> void:
	var p := rail_seat(side)
	var mid := STRAP_GAUGE*.5
	var half := 9.5
	# Plate on the ear, with the stud hole.
	var base := PackedVector2Array([Vector2(-half,-10),Vector2(half,-10),Vector2(half,BRACKET_BEND-3),Vector2(-half,BRACKET_BEND-3)])
	parts.append(piece(BlockHead._drilled(base,[K.circle(4.35)],STRAP_GAUGE),p-EAR_FRAME.z*mid,EAR_FRAME))
	# Rounded bend, then the upright plate with the harness clip hole.
	var bend := PackedVector2Array([Vector2(mid,BRACKET_BEND-3.02)])
	for i in 6:
		var t := BRACKET_LEAN*i/5.
		bend.append(Vector2(mid+4.6*(1-cos(t)),BRACKET_BEND-2.0+4.6*sin(t)))
	var up := Vector2(sin(BRACKET_LEAN),cos(BRACKET_LEAN))
	bend.append(bend[-1]+up*1.0)
	parts.append(piece(_fold(bend,STRAP_GAUGE,half*2),p,FOLD))
	var from := (bend[-1]-Vector2(mid,BRACKET_BEND)).dot(up)
	var top := PackedVector2Array([Vector2(-half,from-.02),Vector2(half,from-.02)])
	top.append_array(K.circle(half,Vector2(0,14.6),18,0,PI))
	var lean := EAR_FRAME*Basis(Vector3.RIGHT,-BRACKET_LEAN)
	parts.append(piece(BlockHead._drilled(top,[K.circle(3.3,Vector2(0,CLIP_HOLE),20)],STRAP_GAUGE),
		p+FOLD*Vector3(mid,BRACKET_BEND,0),lean))
	# Down behind the tube, round its underside and up its front.
	var r := RAIL_R+mid
	var start := Vector2(mid,-9.0)
	var to := TUBE_IN_FOLD-start
	var drop := to.angle()-asin(r/to.length())
	var touch := start+Vector2.from_angle(drop)*sqrt(to.length_squared()-r*r)
	var line := PackedVector2Array([Vector2(mid,-10+.02)+Vector2(0,1.0),start,touch])
	var first := (touch-TUBE_IN_FOLD).angle()
	var bottom := line.duplicate()
	for i in range(1,8): bottom.append(TUBE_IN_FOLD+Vector2.from_angle(lerpf(first,-1.35,i/7.))*r)
	parts.append(piece(_fold(bottom,STRAP_GAUGE,half*2),p,FOLD))
	# The front flap is wider than the bracket and stepped at its gearbox end.
	for flap in [[-13.4,4.6,-.30],[4.58,9.2,-.86]]:
		var wrap := PackedVector2Array()
		for i in 9: wrap.append(TUBE_IN_FOLD+Vector2.from_angle(lerpf(-1.37,flap[2],i/8.))*r)
		parts.append(piece(_fold(wrap,STRAP_GAUGE,flap[1]-flap[0]),p+Vector3.RIGHT*(flap[0]+flap[1])*.5,FOLD))


## Third strap beside cylinder 3. It hugs the front of the tube with two ribs and
## ends in a free tab behind it.
static func _rail_tab(parts:Array) -> void:
	var c := Vector3(81.1,FEED_Y,FEED_Z)
	var side := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)      # x to the front, y up
	var r := RAIL_R+1.0
	var tip := Vector2(-21.4,30.5)
	var lean := tip.angle()-acos(r/tip.length())
	var line := PackedVector2Array()
	for i in 13: line.append(Vector2.from_angle(lerpf(-1.75,lean,i/12.))*r)
	var out := line[-1].direction_to(tip)
	line.append(tip-out*6)
	line.append(tip+Vector2(-1.2,0))
	parts.append(piece(_fold(line,2.0,19.3),c,side))
	for x in [-4.7,4.7]:
		var rib := PackedVector3Array()
		for i in 11: rib.append(c+Vector3(x,sin(lerpf(-.55,lean-.1,i/10.))*(r+.75),-cos(lerpf(-.55,lean-.1,i/10.))*(r+.75)))
		parts.append(piece(K.tube(rib,1.25,10,true)))


static func rail() -> ArrayMesh:
	var beam := Vector3(0,FEED_Y,FEED_Z)
	var left := Vector3(RAIL_LEFT,FEED_Y,FEED_Z)
	var shell := K.tube(PackedVector3Array([left,Vector3(RAIL_RIGHT,FEED_Y,FEED_Z)]),RAIL_R,40,true)
	var parts := []
	var cuts := []
	for c in 4:
		var pos := tip(c)
		cuts.append([pos,AXIS,7.3,49.0,55.75])
		cuts.append([pos,AXIS,5.3,55.65,61.55])
		parts.append(turn([[7.24,44.7],[9.8,44.7],[10,45.1],[10,46.65],[9.1,47.0],
			[9.1,56],[8.6,60.5],[5.15,60.5],[5.15,55.75],[7.24,55.75],
			[7.24,44.7]],pos,aim(AXIS)))
	parts.append(piece(port_shell(shell,cuts)))
	# Machined inlet at the timing end. The steel stem rises behind it.
	var along := Basis(Vector3.UP,Vector3.LEFT,Vector3.BACK)
	parts.append(turn([[0,-1],[RAIL_R+.35,-1],[RAIL_R+.35,1.2],[9.2,1.8],[9.2,12.5],[7.4,16.2],[0,16.2]],left,along))
	var root := left+Vector3(-9.6,0,0)
	var path := PackedVector3Array([root+Vector3(0,1.5,2),root+Vector3(-.4,2.4,10)])
	K.append_bend(path,root+Vector3(-1.2,3.6,17),FEED_STEM-FEED_AXIS*31,FEED_STEM-FEED_AXIS*22)
	path.append(FEED_STEM)
	parts.append(piece(K.tube(path,4.7,22,false)))
	parts.append(turn([[3.3,-4],[4.7,-4],[6,-3.6],[6,-1.8],[4.7,-1.5],[4.7,4],[3.3,4],[3.3,-4]],FEED_STEM,aim(FEED_AXIS)))
	# Collar and test port at the other end.
	parts.append(turn([[0,-1.5],[10.3,-1.5],[10.6,-1],[10.6,7.4],[10.1,8.2],[5.1,8.2],[5.1,16],[4.6,16.4],[4.6,26],[0,26]],
		Vector3(RAIL_RIGHT,FEED_Y,FEED_Z),Basis(Vector3.UP,Vector3.RIGHT,Vector3.FORWARD)))
	for side in [-1.,1.]: _rail_bracket(parts,side)
	_rail_tab(parts)
	return K.merge(parts)


## Black cap of the test port, as on refs/00-engine-out/08.
static func rail_cap() -> ArrayMesh:
	var at := Vector3(RAIL_RIGHT,FEED_Y,FEED_Z)
	var along := Basis(Vector3.UP,Vector3.RIGHT,Vector3.FORWARD)
	var skirt := turn([[4.75,15.2],[7.2,15.2],[7.7,15.8],[7.7,18.0],[4.75,18.0],[4.75,15.2]],at,along,28)
	var hex := turn([[4.75,17.9],[8.6,17.9],[8.6,29.8],[7.3,32.4],[0,32.4],[0,27],[4.75,27],[4.75,17.9]],at,along,6)
	return K.merge([skirt,hex])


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
	var b := SOCKET_FRAME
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
