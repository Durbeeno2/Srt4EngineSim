## 2003 VIN S Fig. 26, 2005 PL 9-115 / 11-13 Fig. 22 and EDV 4884296AC.
## MPx 2936 views 11051-58. 11053 establishes the front jogs, 11054/55
## the crossing, 11056 the head bracket and 11057 the two harness tabs.
## Coordinates and diameters scaled from the pictures, in build-frame mm.
const MM := MeshKit.MM
const PULL := Vector3(.058,-.004,.006)


## Slide both pipes behind the oil indicator as the head rises. Hoses
## follow the lateral motion until their sleeves clear the pipe beads.
static func withdrawal(t:float,travel:=PULL) -> Vector3:
	return Vector3((travel.x-.05)*minf(t/.028,1)+.026*t,travel.y*t,travel.z*minf(t/.22,1))

const TURBO_ROOT := Vector3(276,277,-34)
static var TURBO_AXIS := Vector3(-.10,.60,-.79).normalized()     # 9-121 Fig. 38
const OIL_ROOT := Vector3(240,232,72)
## Stub for the oil cooler. The hose end in 11 - 8 Fig. 11 fixes its direction.
static var OIL_AXIS := Vector3(-.55,-.32,.77).normalized()
const STUB := 44.0                          # length of the two side branches from the tube's axis
const TURBO_STUB := 46.0
## Straight piece of each tube round its branch, along the car from the branch's root. The
## branches lie flat against the tubes, their openings reach far to one side.
const TURBO_TEE := Vector2(-22,15)
const OIL_TEE := Vector2(-15,24)
const SMALL := 7.1
const LARGE := 9.2


static func supply_path() -> PackedVector3Array:
	# The front end sits where the hose shows between runners 1 and 2 in the
	# engine bay photo. The jog behind it is from the loose assembly.
	var p := PackedVector3Array([Vector3(-84,200,-163),Vector3(-63,191,-158)])
	MeshKit.append_bend(p,Vector3(-52,186,-155.5),Vector3(-47,180,-152),Vector3(-32,177.5,-148))
	p.append(Vector3(9,179,-143))
	MeshKit.append_bend(p,Vector3(28,181.4,-142),Vector3(38,186,-140),Vector3(54,188,-139))
	p.append(Vector3(224,209,-130))
	MeshKit.append_bend(p,Vector3(258,213,-128),Vector3(276,211,-116),Vector3(276,227,-97))
	MeshKit.append_bend(p,Vector3(276,251,-69),Vector3(276,277,-69),TURBO_ROOT+Vector3.BACK*TURBO_TEE.x)
	p.append(TURBO_ROOT+Vector3.BACK*TURBO_TEE.y)
	MeshKit.append_bend(p,Vector3(276,277,1),Vector3(266,268,6),Vector3(266,266,25))
	p.append(Vector3(266,262,112))
	return p


static func return_path() -> PackedVector3Array:
	var p := PackedVector3Array([Vector3(-19,151,-123),Vector3(5,158,-124)])
	MeshKit.append_bend(p,Vector3(23,163,-125),Vector3(23,169,-126),Vector3(47,169,-130))
	p.append(Vector3(144,169,-150))
	MeshKit.append_bend(p,Vector3(183,169,-158),Vector3(200,185,-162),Vector3(222,209,-162))
	MeshKit.append_bend(p,Vector3(241,230,-162),Vector3(246,249,-153),Vector3(246,265,-138))
	MeshKit.append_bend(p,Vector3(246,283,-121),Vector3(246,290,-114),Vector3(246,290,-88))
	p.append(Vector3(246,290,-43))
	MeshKit.append_bend(p,Vector3(246,290,9),Vector3(240,232,6),OIL_ROOT+Vector3.BACK*OIL_TEE.x)
	p.append(OIL_ROOT+Vector3.BACK*OIL_TEE.y)
	p.append(Vector3(240,232,124))
	return p


static func _collar(p: Vector3, d: Vector3, r: float) -> Array:
	var profile := PackedVector2Array([Vector2(r-.25,-2),Vector2(r+.7,-1.25),
		Vector2(r+.9,0),Vector2(r+.7,1.25),Vector2(r-.25,2)])
	return [MeshKit.lathe(profile,28),Transform3D(Basis(Quaternion(Vector3.UP,d)),p*MM)]


## Unwrap the straight 30 mm of pipe around the takeoff. Each point on
## the smaller tube meets the parent cylinder at a different depth. Use
## that same contour to trim the parent wall and start the angled branch.
static func _tee(root: Vector3, axis: Vector3, r: float, branch: float, inside: bool, tip: float, strip: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var frame := Basis(Quaternion(Vector3.UP,axis))
	var seam := snappedf(atan2(axis.y,axis.x),TAU/32)
	var flat := PackedVector2Array()
	var pts := PackedVector3Array()
	for i in range(-16,17):
		var a := i*TAU/32.0
		for k in 13:
			var z := lerpf(strip.x,strip.y,k/12.0)
			var offset := Vector3(r*cos(seam+a),r*sin(seam+a),z)
			if offset.dot(axis)>0 and offset.cross(axis).length()<branch+.9: continue
			flat.append(Vector2(r*a,z))
			pts.append(root+Vector3(r*cos(seam+a),r*sin(seam+a),z))
	var hole := PackedVector2Array()
	var saddle := PackedVector3Array()
	var straight := PackedVector3Array()
	var radial := Vector2(axis.x,axis.y)
	var far := 0.0
	for i in 32:
		var a := i*TAU/32
		var off := frame*Vector3(cos(a)*branch,0,sin(a)*branch)
		var v := Vector2(off.x,off.y)
		var b := v.dot(radial)
		var t := (sqrt(b*b+radial.length_squared()*(r*r-v.length_squared()))-b)/radial.length_squared()
		var contact := off+axis*t
		hole.append(Vector2(r*wrapf(atan2(contact.y,contact.x)-seam,-PI,PI),contact.z))
		saddle.append(root+contact)
		straight.append(root+off)
		far=maxf(far,t)
	# The plain tube of the branch begins outside its opening.
	far+=1.5
	for i in straight.size(): straight[i]+=axis*far
	flat.append_array(hole)
	pts.append_array(saddle)
	var tris := Geometry2D.triangulate_delaunay(flat)
	for i in range(0,tris.size(),3):
		var mid := (flat[tris[i]]+flat[tris[i+1]]+flat[tris[i+2]])/3
		if not Geometry2D.is_point_in_polygon(mid,hole):
			for j in 3:
				var pt := pts[tris[i+j]]
				st.set_normal(Vector3(pt.x-root.x,pt.y-root.y,0).normalized())
				st.add_vertex(pt*MM)
	# The cylindrical faces meet at a crease. Do not average normals
	# across it, otherwise a reflection looks like a dent in the tube.
	var tube := SurfaceTool.new()
	tube.begin(Mesh.PRIMITIVE_TRIANGLES)
	BlockHead._strip(tube,saddle,straight)
	var turned := PackedVector2Array([Vector2(branch,far),Vector2(branch,tip)])
	if not inside:
		turned = PackedVector2Array([Vector2(branch,far),Vector2(branch,tip-7),Vector2(branch+1,tip-5),
			Vector2(branch+1,tip-3),Vector2(branch,tip),Vector2(branch-1.05,tip)])
	st.index()
	return MeshKit.merge([[st.commit()],[MeshKit._finish(tube)],[MeshKit.lathe(turned,32),Transform3D(frame,root*MM)]])


static func _pipe(p: PackedVector3Array, r: float, root: Vector3, axis: Vector3, branch: float) -> ArrayMesh:
	var strip := TURBO_TEE if r==SMALL else OIL_TEE
	var split := p.find(root+Vector3.BACK*strip.y)
	var front := p.slice(0,split)
	front.reverse()
	var rear := p.slice(split)
	var parts := []
	for inset in [0.0,1.05]:
		for half in [front,rear]:
			# Start both halves parallel to Z so the first rings register with the saddle.
			var run: PackedVector3Array = half.duplicate()
			run.insert(1,run[0]+Vector3.BACK*signf(run[0].z-root.z))
			parts.append([MeshKit.tube(run,r-inset,32,false)])
		parts.append([_tee(root,axis,r-inset,branch-inset,inset>0,TURBO_STUB if r==SMALL else STUB,strip)])
	for end in [0,-1]:
		var d := (p[1 if end==0 else -2]-p[end]).normalized()
		parts.append(_collar(p[end]+d*3.5,d,r))
		if r==SMALL or end==0:
			parts.append(_collar(p[end]+d*23,d,r))
		var edge := PackedVector2Array([Vector2(r-1.05,0),Vector2(r,0)])
		parts.append([MeshKit.lathe(edge,32),Transform3D(Basis(Quaternion(Vector3.UP,d)),p[end]*MM)])
	# The brazed bead stands where the branch has left the tube on all sides.
	parts.append(_collar(root+axis*((r+branch*absf(axis.z))/Vector2(axis.x,axis.y).length()+3.2),axis,branch+.55))
	return MeshKit.merge(parts)


## Thin pressed end plate and the return pipe's bent support shelf.
static func _brackets() -> ArrayMesh:
	var yz := RotatingParts.yz_plane()
	var edge := PackedVector2Array([Vector2(76,250),Vector2(82,252),Vector2(96,264),
		Vector2(110,279),Vector2(122,295),Vector2(134,315),Vector2(139,328)])
	edge.append_array(MeshKit.circle(12,Vector2(128,333),22,-.4,2.83))
	edge.append_array(PackedVector2Array([Vector2(112,328),Vector2(105,321),Vector2(98,316),
		Vector2(90,313),Vector2(76,313)]))
	edge.append_array(MeshKit.circle(9,Vector2(76,304),14,1.58,3.8))
	edge.append_array(PackedVector2Array([Vector2(73,293),Vector2(75,286),Vector2(75,278),Vector2(73,272),
		Vector2(69,273),Vector2(65,275),Vector2(27,275),Vector2(27,267),
		Vector2(49,250),Vector2(63,250),Vector2(70,250)]))
	var slot := PackedVector2Array([Vector2(86,295),Vector2(88,297),Vector2(103,310),Vector2(106,311),
		Vector2(109,309),Vector2(109,306),Vector2(93,285),Vector2(90,283),Vector2(87,284)])
	var holes := [slot,MeshKit.circle(7.6,Vector2(128,333)),MeshKit.circle(4.2,Vector2(76,304)),
		MeshKit.circle(4.2,Vector2(76,259))]
	var parts := [[BlockHead._drilled(edge,holes,3),Transform3D(yz,Vector3.RIGHT*223.5*MM)]]
	var fold := PackedVector3Array([Vector3(223.5,274,-46),Vector3(224,277,-46),
		Vector3(226,279,-46),Vector3(230,280,-46),Vector3(246,280,-46)])
	parts.append([MeshKit.sweep(fold,19,1.5,5,16,true,null,Vector3.RIGHT)])
	# Pierced bridge across the rear pair, and one loom ear on each front run.
	var rear := Vector3(26,32,0)
	var bridge := BlockHead._drilled(MeshKit.rounded_rect(16,rear.length()-14.8,2),[MeshKit.circle(2.35,Vector2(0,6))],2)
	parts.append([bridge,Transform3D(Basis(Vector3.BACK, rear.normalized(), Vector3.BACK.cross(rear.normalized())),
		Vector3(253.6,248.5,84)*MM)])
	var tab := BlockHead._drilled(MeshKit.rounded_rect(15,26,3),[MeshKit.circle(2.35,Vector2(0,-5))],1.8)
	# The first punched ear has a spot weld on either side in view 11057. It stands beside the
	# dipstick tube, 16 mm from the place scaled off that view.
	var tab_basis := Basis(Vector3.BACK,.14)*Basis(Vector3.RIGHT,.40)
	var centre := Vector3(-16,168.8,-154.6)
	parts.append([tab,Transform3D(tab_basis,centre*MM)])
	for x in [-7.4,7.4]:
		var weld := centre+tab_basis*Vector3(x,10,.8)
		parts.append([MeshKit.tube(PackedVector3Array([weld+tab_basis.z*2,weld-tab_basis.z*1.8]),
			PackedFloat32Array([2.45,1.4]),16),Transform3D.IDENTITY])
	parts.append([tab,Transform3D(Basis(Vector3.RIGHT,-.51),Vector3(41,160,-119)*MM)])
	return MeshKit.merge(parts)


static func sleeve(path: PackedVector3Array, outer: float, start: float, end: float) -> ArrayMesh:
	var inner := PackedFloat32Array()
	for i in path.size():
		inner.append(lerpf(start,end,smoothstep(.2,.8,float(i)/(path.size()-1))))
	var parts := [[MeshKit.tube(path,outer,24,false)],[MeshKit.tube(path,inner,24,false)]]
	for i in [0,-1]:
		var d := (path[1 if i==0 else -2]-path[i]).normalized()
		var edge := PackedVector2Array([Vector2(inner[i],0),Vector2(outer,0)])
		parts.append([MeshKit.lathe(edge,24),Transform3D(Basis(Quaternion(Vector3.UP,d)),path[i]*MM)])
	return MeshKit.merge(parts)


static func build(th: Dictionary) -> Dictionary:
	var feed := supply_path()
	var back := return_path()
	var bolts := []
	for y in [259,304]:
		BlockHead._water_bolt(bolts,Vector3(225,y,-76),Vector3.RIGHT,3.9,9.5)
	var hoses := []
	var bands := []
	for side in [[feed,th.supply_tip,th.supply_axis],[back,th.return_tip,th.return_axis]]:
		var path: PackedVector3Array = side[0]
		var tip: Vector3 = side[1]
		var axis: Vector3 = side[2]
		var d := (path[1]-path[0]).normalized()
		var hose := PackedVector3Array([tip-axis*16,tip+axis*4])
		if path==feed: hose.append_array(MeshKit.spline(PackedVector3Array([hose[-1],Vector3(-127,235.5,-162),Vector3(-112,222.5,-168.5),Vector3(-98,210.5,-167.5),path[0]]),5).slice(1))
		else: MeshKit.append_bend(hose,tip+axis*14,path[0]-d*14,path[0])
		hose.append(path[0]+d*20)
		hoses.append([sleeve(hose,12,9.3 if path==feed else 8.7,SMALL if path==feed else LARGE)])
		bands.append([BlockHead._hose_clamp(hose[0]+axis*5,axis,12,Vector3.FORWARD)])
		bands.append([BlockHead._hose_clamp(hose[-1]-d*6,d,12,Vector3.UP)])
	return {"HeaterSupplyTube":_pipe(feed,SMALL,TURBO_ROOT,TURBO_AXIS,5.65),
		"HeaterReturnTube":_pipe(back,LARGE,OIL_ROOT,OIL_AXIS,5.9),
		"HeaterBracket":_brackets(),"HeaterBolts":MeshKit.merge(bolts),
		"HeaterHoses":MeshKit.merge(hoses),"HeaterClamps":MeshKit.merge(bands)}
