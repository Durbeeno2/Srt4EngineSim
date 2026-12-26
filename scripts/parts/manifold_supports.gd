## PL 9-155 Fig. 124 and 8F-40/41 Figs. 25–26. The short link pivots on
## the plenum fastener and shares the middle starter bolt at the bottom.
## Station spacing and gauge are fitted to the installed castings in mm.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const STRAP := 3.0
const STARTER_EYE := Starter.MOUNTS[1]
const LOWER := Vector3(Starter.FACE-25,STARTER_EYE.y,-STARTER_EYE.x)
const UPPER := LOWER+Vector3(0,34,-1.75)
const INTAKE_TIP := UPPER+Vector3.LEFT*(STRAP+7.5)


## Closed tapped pad with an inboard web tying the pad into the underside
## of the curved neck. The blind depth is fitted to the installed screw.
static func intake_lug() -> ArrayMesh:
	var section := PackedVector2Array([Vector2(5.25,0),Vector2(9.7,0),Vector2(10.4,1),
		Vector2(11,18),Vector2(10,22),Vector2(8,23),Vector2(0,23),
		Vector2(0,19.5),Vector2(5.25,18),Vector2(5.25,0)])
	var web := PackedVector2Array([Vector2(7,-5),Vector2(10,-5),Vector2(27,-1),
		Vector2(27,20),Vector2(15,16),Vector2(8,7)])
	return K.merge([[K.lathe(section,36), Transform3D(RotatingParts.y_to_x(),UPPER*K.MM)],
		[K.extrude(web,15),Transform3D(RotatingParts.yz_plane(),(UPPER+Vector3.RIGHT*11)*K.MM)]])


static func intake_stay() -> ArrayMesh:
	var length := UPPER.distance_to(LOWER)
	var frame := Basis(Vector3.RIGHT,atan2(UPPER.z-LOWER.z,UPPER.y-LOWER.y))*RotatingParts.yz_plane()
	var top := Vector2(0,length)
	var edge := K.circle(10.2,Vector2.ZERO,24,PI*.86,PI*2.14)
	for side in [1,-1]:
		if side<0: edge.append_array(K.circle(10.2,top,24,-.14*PI,PI*1.14))
		for i in range(1,12):
			var t := i/12.0 if side>0 else 1.0-i/12.0
			edge.append(Vector2(side*(10.2*cos(.14*PI)-3.3*sin(t*PI)),lerpf(4.34,length-4.34,t)))
	var plate := BlockHead._drilled(edge,[K.circle(5.5),K.circle(5.5,top)],STRAP)
	return K.merge([[plate,Transform3D(frame,(LOWER+Vector3.LEFT*STRAP*.5)*K.MM)]])


static func intake_screw() -> ArrayMesh:
	# 2004 EDV heat shields plate items 4–5. 5045004AA and 6500399.
	return K.merge([Bolt.place(Bolt.make(10,1.5,20,7.5,9.8),UPPER+Vector3.LEFT*STRAP,Vector3.LEFT)])


# PL 11-8 Fig. 11, 11-13 Figs. 23–24. The registered bare turbine feed
# gives the transverse eye. The block scan locates the drilled rail.
# The attachment assignment, link outlines and stand-offs are fits.
const TURBO := Vector3(94.4,252.62,242.86)
const TURBO_FOOT := Vector3(73,14.8,129)
const ELBOW := Vector3(19,156,240)
## The lower split-rail socket belongs to the shaft carrier (PL 3-8).
## The exposed stud is directly below the oil feed, PL 11-13 Fig. 24.
const ELBOW_FOOT := Vector3(-17,57,110.7)
const GAUGE := 4.5
const SHOULDER := 12.0
const ELBOW_SHOULDER := 14.0
const TURBO_SHOULDER := 8.0
const TURBO_REAR := 84.65


## The elbow gets its own drilled side lug. The root flares into the
## existing outer wall, clear of both the O2 pocket and the flange land.
static func elbow_lug(tube:ArrayMesh) -> ArrayMesh:
	var profile := PackedVector2Array([Vector2(0,15.5),Vector2(4.3,14.5),Vector2(4.3,0),
		Vector2(9.9,0),Vector2(10.4,.6)])
	var socket := K.lathe(profile,36)
	# End the flare on the actual wall. A flat-ended cylinder comes
	# through the inside of this tight bend before it joins all around.
	var tree := TriangleMesh.new()
	tree.create_from_faces(Transform3D(Basis().scaled(Vector3.ONE*1000),Vector3.ZERO)*tube.get_faces())
	var mouth := PackedVector3Array()
	var root := PackedVector3Array()
	for i in 36:
		var n := Vector3.FORWARD.rotated(Vector3.RIGHT,TAU*i/36)
		mouth.append(ELBOW+Vector3.RIGHT*.6+n*10.4)
		var rim := ELBOW+n*11.5
		var contact := tree.intersect_segment(rim,rim+Vector3.RIGHT*50)
		assert(not contact.is_empty())
		root.append(contact.position+Vector3.RIGHT*.05)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	BlockHead._strip(st,mouth,root)
	return K.merge([[socket,Transform3D(RotatingParts.y_to_x(),ELBOW*K.MM)],[K._finish(st)]])


## Fitted formed strip with a transverse eye and a folded, pierced foot.
## The shorter support doglegs below the elbow to leave oil-feed access.
static func _hot_stay(turbo:bool) -> ArrayMesh:
	var pos := TURBO if turbo else ELBOW
	var base := TURBO_FOOT if turbo else ELBOW_FOOT
	var width := 12.5 if turbo else 11.0
	var hand := 1.0 if turbo else -1.0
	var x := pos.x+hand*GAUGE*.5-(SHOULDER if not turbo else 0.0)
	var z := base.z+(TURBO_SHOULDER if turbo else ELBOW_SHOULDER)+GAUGE*.5
	# Carry the same metal gauge around a radiused 90° return.
	var inside := 2.5 if turbo else .9
	var offset := inside+GAUGE*.5
	var foot := K.circle(12,Vector2.ZERO,24,PI*.5,PI*1.5)
	foot.append(Vector2(x-base.x-offset,-12))
	foot.append(Vector2(x-base.x-offset,12))
	var pad := BlockHead._drilled(BlockHead._flange_boundary(foot),[K.circle(5.5)],GAUGE)
	var corner := K.circle(inside+GAUGE,Vector2.ZERO,12,-PI*.5,0)
	var inner := K.circle(inside,Vector2.ZERO,12,-PI*.5,0)
	inner.reverse()
	corner.append_array(inner)
	var bend := Transform3D(BlockHead.FLAT,Vector3(x-offset,base.y,z+offset)*K.MM)
	var mid := Vector2(-pos.z,pos.y)
	var outline := K.circle(width,mid,24,.125*PI,1.125*PI)
	var start := Vector2(-z,base.y)
	var bridge := PackedVector2Array([Vector2(-199,149),Vector2(-174,90)] if turbo else
		[Vector2(-201,124),Vector2(-170,92)])
	for i in bridge.size():
		outline.append(bridge[i]+Vector2(-width,3))
	outline.append(start+Vector2(-offset-10,12))
	outline.append(start+Vector2(-offset-3,-12))
	outline.append(start+Vector2(-offset,-12))
	outline.append(start+Vector2(-offset,12))
	for i in range(bridge.size()-1,-1,-1):
		outline.append(bridge[i]+Vector2(width,-3))
	var holes := [K.circle(5.5 if turbo else 4.5,mid,32)]
	var sheet := BlockHead._drilled(BlockHead._flange_boundary(outline),holes,GAUGE)
	return K.merge([[K.extrude(corner,24),bend],
		[sheet,Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*x*K.MM)],
		[pad,Transform3D(Basis.IDENTITY,Vector3(base.x,base.y,z)*K.MM)]])


static func _nut(d:float) -> ArrayMesh:
	var bore := d*.5+.25
	var lip := K.lathe(PackedVector2Array([Vector2(bore,0),Vector2(d,0),
		Vector2(d*1.04,.5),Vector2(d*1.04,1.3),Vector2(d*.93,1.8),
		Vector2(bore,1.8),Vector2(bore,0)]),36)
	# A six-segment lathe also makes the bore hexagonal and traps the
	# thread crests. Keep the bore round through the milled portion.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var prev:=PackedVector3Array()
	for p in [Vector2(bore,1.8),Vector2(d*.94,1.8),Vector2(d*.94,d*.85),Vector2(d*.83,d*.92),
		Vector2(bore+.5,d*.92),Vector2(bore,d*.87),Vector2(bore,1.8)]:
		var ring:=PackedVector3Array()
		for i in 36:
			var a:=TAU*i/36
			var r:float=p.x
			if r>d*.75: r*=cos(PI/6)/cos(fposmod(a,PI/3)-PI/6)
			ring.append(Vector3(cos(a)*r,p.y,sin(a)*r))
		if prev.size(): BlockHead._strip(st,prev,ring)
		prev=ring
	return K.merge([[lip],[K._finish(st)]])


## Double-ended stud. The plain spacer bears against the mounting pad.
## Only the catalog overall length is used, shoulder split is illustrative.
static func _stud(p:Vector3,axis:Vector3,diameter:float,length:float,depth:float,a:=SHOULDER) -> ArrayMesh:
	var pitch := 1.5 if diameter==10 else 1.25
	var r := diameter*.5
	var root := r-pitch*.54
	var end := length-depth
	var flat := K.lathe(PackedVector2Array([Vector2(0,0),Vector2(diameter*.85,0),
		Vector2(diameter*.91,.5),Vector2(diameter*.91,a-.5),
		Vector2(diameter*.85,a),Vector2(0,a)]),6,false)
	# End the two flat faces at the thread runout, not the crest radius.
	var caps := K.merge([[K.lathe(PackedVector2Array([Vector2(0,-depth),Vector2(root,-depth)]),16)],
		[K.lathe(PackedVector2Array([Vector2(root,end),Vector2(0,end)]),16)]])
	var shaft := K.merge([[flat],[caps],[Bolt.thread(r,pitch,-depth,0,16)],
		[Bolt.thread(r,pitch,a,end,16)]])
	return K.merge([[shaft,Transform3D(Basis(Quaternion(Vector3.UP,axis)),p*K.MM)]])


static func _nut_at(p:Vector3,axis:Vector3,d:float) -> ArrayMesh:
	return K.merge([[_nut(d),Transform3D(Basis(Quaternion(Vector3.UP,axis)),p*K.MM)]])


static func hot() -> Dictionary:
	# The short grip of the through joint puts the nut much closer to
	# the head than in a typical tapped joint. Thread through the nut.
	var bolt := K.merge([[Bolt.make(10,0,16,8,10.3,true)],
		[Bolt.thread(5,1.5,13.4,43.08,16)],
		[K.lathe(PackedVector2Array([Vector2(5-1.5*.54,43.08),Vector2(0,43.08)]),16)]])
	var upper := K.merge([Bolt.place(bolt,TURBO+Vector3.RIGHT*GAUGE,Vector3.RIGHT)])
	return {"TurboSupport":_hot_stay(true),"ElbowSupport":_hot_stay(false),
		"TurboSupportUpper":upper,"TurboSupportLower":_stud(TURBO_FOOT,Vector3.BACK,10,36,13,TURBO_SHOULDER),
		"ElbowSupportUpper":_stud(ELBOW,Vector3.LEFT,8,49.9,14),
		"ElbowSupportLower":_stud(ELBOW_FOOT,Vector3.BACK,10,57,25,ELBOW_SHOULDER),
		"TurboSupportUpperNut":_nut_at(Vector3(TURBO_REAR,TURBO.y,TURBO.z),Vector3.LEFT,10),
		"TurboSupportLowerNut":_nut_at(TURBO_FOOT+Vector3.BACK*(TURBO_SHOULDER+GAUGE),Vector3.BACK,10),
		"ElbowSupportUpperNut":_nut_at(ELBOW+Vector3.LEFT*(SHOULDER+GAUGE),Vector3.LEFT,8),
		"ElbowSupportLowerNut":_nut_at(ELBOW_FOOT+Vector3.BACK*(ELBOW_SHOULDER+GAUGE),Vector3.BACK,10)}


static func hot_tip(key:String) -> Vector3:
	match key:
		"TurboSupportUpper": return TURBO+Vector3.RIGHT*(GAUGE+8)
		"TurboSupportLower": return TURBO_FOOT+Vector3.BACK*23
		"ElbowSupportUpper": return ELBOW+Vector3.LEFT*35.9
		"ElbowSupportLower": return ELBOW_FOOT+Vector3.BACK*32
		"TurboSupportUpperNut": return Vector3(TURBO_REAR-9.2,TURBO.y+6.6,TURBO.z)
		"TurboSupportLowerNut": return TURBO_FOOT+Vector3(0,6.6,TURBO_SHOULDER+GAUGE+9.2)
		"ElbowSupportUpperNut": return ELBOW+Vector3(-SHOULDER-GAUGE-7.36,5.28,0)
		"ElbowSupportLowerNut": return ELBOW_FOOT+Vector3(0,6.6,ELBOW_SHOULDER+GAUGE+9.2)
	return Vector3.ZERO


## Parent-relative motion. During the first draw the upper joint moves
## with the exhaust, while the foot must slide on a fixed block stud.
## Solve the pitch around the transverse eye so the foot stays on axis.
static func pose(key:String,t:float,exhaust:Vector3) -> Transform3D:
	var turbo:=key.begins_with("Turbo")
	var release:=minf(1,t/.048)
	var unlock:=smoothstep(.125,.242,t)
	var shift:=Vector3.ZERO
	var turn:=Basis.IDENTITY
	if key.ends_with("Support"):
		var top:=(TURBO if turbo else ELBOW)*K.MM
		var lower:=(TURBO_FOOT if turbo else ELBOW_FOOT)+Vector3.BACK*((TURBO_SHOULDER if turbo else ELBOW_SHOULDER)+GAUGE*.5)
		var span:=(top-lower*K.MM).slide(Vector3.RIGHT)
		var tilt:=asin((span.y+minf(.011,exhaust.y))/span.length())-asin(span.y/span.length())
		turn=Basis(Vector3.LEFT,tilt*(1-smoothstep(.155,.245,t)))
		# Pause the long link while the oil drain swings past the lower bend.
		var aim:=Vector3(.068,-.032,.036) if turbo else Vector3(-.064,-.026,.048)
		var reach:=.024*smoothstep(.105,.198,t)+.044*smoothstep(.39,.56,t) if turbo else aim.x*unlock
		shift=top-turn*top+Vector3.RIGHT*reach+Vector3(0,aim.y,aim.z)*smoothstep(.245,.56,t)
	elif key.ends_with("UpperNut"):
		shift=Vector3.LEFT*(.017*release if turbo else .053*release+.116*unlock)
		if turbo:
			# Once clear of its bolt, allow the four elbow screws past it.
			shift.y+=.025*(smoothstep(.25,.364,t)-smoothstep(.46,.57,t))
	elif key.ends_with("Upper"):
		shift=Vector3.RIGHT*(.052*smoothstep(.036,.117,t)+.082*smoothstep(.152,.48,t)) if turbo else Vector3.LEFT*.028*smoothstep(.28,.6,t)
	elif key.ends_with("LowerNut"):
		var draw:=.018*smoothstep(.122,.205,t)+.106*smoothstep(.233,.47,t) if turbo else .124*smoothstep(.102,.305,t)
		shift=Vector3.BACK*(.055*release+draw)-exhaust
	elif key.ends_with("Lower"):
		var draw:=.057*smoothstep(.13,.219,t) if turbo else .084*smoothstep(.145,.231,t)
		shift=Vector3.BACK*(draw+(.066 if turbo else .039)*smoothstep(.232,.46,t))-exhaust
	if not turbo and key.begins_with("ElbowSupportUpper"):
		# Both pieces remain coaxial with the separate oxygen sensor
		# housing as it lowers away from the turbine outlet.
		shift+=Vector3.DOWN*.064*smoothstep(.22,.64,t)
	return Transform3D(turn,shift)
