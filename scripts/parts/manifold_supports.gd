## PL 9-155 Fig. 124 and 8F-40/41 Figs. 25–26. The short link pivots on
## the plenum fastener and shares the middle starter bolt at the bottom.
## Station spacing and gauge are fitted to the installed castings in mm.
## The figures draw the link flat on an early manifold. The lug of the later casting sits 9 mm
## nearer to the gearbox than the starter's ear, so the link is set over by that much here (an
## inference). The parts book draws a longer angled bracket under the same number.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Bolt = preload("res://scripts/parts/flange_bolt.gd")
const Starter = preload("res://scripts/parts/starter.gd")
const STRAP := Starter.STAY
static var LOWER := Starter.stay_seat()
# Lug below the neck of the manifold, fitted to the bare casting and refs/20/04 (1 mm).
static var UPPER := Vector3(200.5,106.2,-236.5)
static var INTAKE_TIP := UPPER+Vector3.LEFT*(STRAP+7.5)


static func intake_stay() -> ArrayMesh:
	var along := Vector3(0,UPPER.y-LOWER.y,UPPER.z-LOWER.z)
	var length := along.length()
	along /= length
	var across := Vector3.RIGHT.cross(along)
	var over := UPPER.x-LOWER.x
	var base := LOWER+Vector3.LEFT*STRAP*.5
	var parts := []
	# Two drilled eyes and the waisted neck between them.
	for top in 2:
		var eye := K.circle(10.2,Vector2.ZERO,30,PI*.86,PI*2.14)
		eye.append_array(PackedVector2Array([Vector2(8.7,8.6),Vector2(-8.7,8.6)]))
		var turn := Basis(across,along,-Vector3.RIGHT) if top==0 else Basis(-across,-along,-Vector3.RIGHT)
		parts.append([BlockHead._drilled(eye,[K.circle(5.5)],STRAP),Transform3D(turn,(base+(along*length+Vector3.RIGHT*over if top==1 else Vector3.ZERO))*K.MM)])
	var left := []
	var right := []
	for i in 13:
		var t := i/12.0
		var p := base+along*lerpf(7.6,length-7.6,t)+Vector3.RIGHT*over*smoothstep(.08,.92,t)
		var half := 8.8-2.9*sin(t*PI)
		left.append(p-across*half)
		right.append(p+across*half)
	parts.append([ribbon(left,right,STRAP,2)])
	return K.merge(parts)


static func intake_screw() -> ArrayMesh:
	# 2004 EDV heat shields plate items 4–5. 5045004AA and 6500399.
	return K.merge([Bolt.place(Bolt.make(10,1.5,20,7.5,9.8),UPPER+Vector3.LEFT*STRAP,Vector3.LEFT)])


# Both stays are traced in 8W - 91 Fig. 16 together with 11 - 8 Fig. 11 (about 3 mm). The long
# stay stands on the block with its web to the rear and bolts to the inner face of the
# turbine lug. The short one hangs on a stud that points down out of the outlet elbow. Both feet share
# one stud and nut on the drilled block rail. Gauge and edge radii are estimates.
const GAUGE := 3.0
## Rear face of the turbine lug where the through bolt seats, and the face for the stay.
const TURBO := Vector3(94.4,252.56,242.85)
const TURBO_REAR := 84.0
const TURBO_FOOT := Vector3(73.2,15,129.1)
## Outer faces of the two feet on the shared stud.
const FOOT_STAY := 147.0
const FOOT_STRAP := FOOT_STAY+GAUGE
const SHOULDER := FOOT_STAY-GAUGE-129.1
## Lower face of the elbow's lug. The stud points straight down.
const ELBOW := Vector3(9,82,206.5)
## Plain stud below the turbo oil feed. It carries the bracket of the oil cooler supply tube.
const TUBE_STUD := Vector3(-17.5,57,110.9)
const STUD_SEAT := 114.1
## Rear face of the long stay: height, rearward position.
const WEB := [Vector2(-3,147),Vector2(24,147),Vector2(36.4,151),Vector2(50.6,159.5),Vector2(64.5,168.6),Vector2(79,178),Vector2(113,197.4),
	Vector2(147.6,215),Vector2(200,240.6),Vector2(240,260),Vector2(266,272.5)]
## Free edge of its side wall.
const WALL := [Vector2(30,146),Vector2(40,136),Vector2(52,133.5),Vector2(92,159),Vector2(156.6,188),Vector2(211,208),Vector2(234,222),Vector2(250,226),Vector2(266,234)]
const WEB_OUT := 84.0
const WEB_IN := 66.5


static func _at(rows:Array,y:float) -> float:
	for i in range(1,rows.size()):
		if y<=rows[i].x or i==rows.size()-1:
			return lerpf(rows[i-1].y,rows[i].y,clampf((y-rows[i-1].x)/(rows[i].x-rows[i-1].x),0,1))
	return rows[-1].y


## Point on the rear face of the long stay.
static func web(y:float) -> Vector3:
	return Vector3((WEB_OUT+WEB_IN)*.5,y,_at(WEB,y))


## A pressed strip of even gauge between two edges.
static func ribbon(left:Array,right:Array,gauge:float,seg:=4) -> ArrayMesh:
	var a:=K.spline(PackedVector3Array(left),seg)
	var b:=K.spline(PackedVector3Array(right),seg)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var prev:=PackedVector3Array()
	var first:=PackedVector3Array()
	for i in a.size():
		var j:=mini(i+1,a.size()-1)
		var h:=maxi(i-1,0)
		var n:=((a[j]+b[j])-(a[h]+b[h])).cross(b[i]-a[i]).normalized()*gauge*.5
		var w:=(b[i]-a[i]).normalized()*minf(.6,gauge*.2)
		var row:=PackedVector3Array([a[i]+n+w,b[i]+n-w,b[i]+n*.6,b[i]-n*.6,b[i]-n-w,a[i]-n+w,a[i]-n*.6,a[i]+n*.6,a[i]+n+w])
		if prev.is_empty(): first=row
		else: BlockHead._strip(st,prev,row)
		prev=row
	for end in 2:
		var row:=first if end==0 else prev
		var c:=Vector3.ZERO
		for k in 8: c+=row[k]/8
		for k in 8:
			for v in ([c,row[k+1],row[k]] if end==0 else [c,row[k],row[k+1]]): st.add_vertex(v*K.MM)
	return K._finish(st)


static func _pad(outline:PackedVector2Array,hole:Vector2,r:float,basis:Basis,origin:Vector3) -> Array:
	return [BlockHead._drilled(outline,[K.circle(r,hole,32)],GAUGE),Transform3D(basis,origin*K.MM)]


## Long stay 4884272AB.
static func turbo_stay() -> ArrayMesh:
	var left:=[]
	var right:=[]
	var edge:=[]
	var fold:=[]
	for y in [24.0,31.0,38.0,46.0,56.0,68.0,82.0,100.0,120.0,145.0,170.0,195.0,220.0,242.0,258.0]:
		var z:=_at(WEB,y)-GAUGE*.5
		left.append(Vector3(WEB_OUT-.2,y,z))
		right.append(Vector3(WEB_IN,y,z))
	for y in [30.0,36.0,43.0,52.0,64.0,78.0,92.0,112.0,134.0,157.0,180.0,200.0,218.0]:
		edge.append(Vector3(WEB_OUT-GAUGE*.5,y,_at(WALL,y)))
		fold.append(Vector3(WEB_OUT-GAUGE*.5,y,_at(WEB,y)-GAUGE*.6))
	# Drilled head of the side wall round the through bolt.
	var hole:=Vector2(-TURBO.z,TURBO.y)
	var head:=PackedVector2Array([Vector2(-_at(WEB,212)+1.2,212),Vector2(-_at(WALL,212),212),Vector2(-_at(WALL,234),234)])
	head.append_array(K.circle(16.5,hole,14,-.12*PI,.62*PI))
	head.append(Vector2(-_at(WEB,252)+1.2,252))
	var foot:=PackedVector2Array([Vector2(WEB_OUT,28),Vector2(WEB_OUT,3)])
	foot.append_array(K.circle(7,Vector2(WEB_OUT-7,3),7,0,-PI*.5))
	foot.append_array(K.circle(7,Vector2(66,3),7,-PI*.5,-PI))
	foot.append_array(PackedVector2Array([Vector2(59,18),Vector2(WEB_IN,28)]))
	return K.merge([[ribbon(left,right,GAUGE,2)],[ribbon(edge,fold,GAUGE,2)],
		_pad(head,hole,5.5,RotatingParts.yz_plane(),Vector3(WEB_OUT-GAUGE*.5,0,0)),
		_pad(foot,Vector2(TURBO_FOOT.x,TURBO_FOOT.y),5.5,Basis.IDENTITY,Vector3(0,0,FOOT_STAY-GAUGE*.5))])


## Short strap 4884412AA from the elbow stud to the shared foot. It crosses behind the long
## stay, lies flat on its web and hooks round its outer wall.
static func elbow_strap() -> ArrayMesh:
	var top:=ELBOW.y-GAUGE
	var out:=GAUGE*.5+.25
	var behind:=func(x:float,y:float)->Vector3: return Vector3(x,y,_at(WEB,y)+out)
	var low:=[Vector3(16.5,top+1.2,198.4),Vector3(20.8,top-1.6,195.4),Vector3(27,72.5,189.6),Vector3(42,63.4,176),behind.call(54.0,57.2),behind.call(62.0,50.4),
		behind.call(70.0,42.0),behind.call(76.0,35.0),behind.call(81.0,29.0),behind.call(85.0,22.0)]
	var high:=[Vector3(21.5,top+6.8,197.5),Vector3(27.5,top+5.2,192.5),Vector3(34,79.8,186),Vector3(46.5,73.8,178.2),behind.call(57.5,68.2),behind.call(64.5,61.6),
		behind.call(71.5,55.0),behind.call(78.0,48.6),behind.call(83.0,44.0),behind.call(86.6,40.0)]
	var fold:=[]
	var edge:=[]
	for y in [1.5,8.0,16.0,24.0,30.0,35.0,40.0]:
		fold.append(Vector3(WEB_OUT+out,y,_at(WEB,y)+out))
		edge.append(Vector3(WEB_OUT+out,y,lerpf(131.2,134.2,clampf((y-5.7)/19.7,0,1))+(maxf(y-25.4,0)*.52 if y<33 else 3.8+(y-33)*2.0)))
	var pad:=PackedVector2Array([Vector2(22,ELBOW.z-6),Vector2(16,ELBOW.z+13)])
	pad.append_array(K.circle(13,Vector2(ELBOW.x,ELBOW.z),18,PI*.5,PI*1.5))
	pad.append(Vector2(14,ELBOW.z-13))
	var foot:=PackedVector2Array([Vector2(WEB_OUT+out,24.5),Vector2(WEB_OUT+out,1.5),Vector2(79,1.5)])
	foot.append_array(K.circle(13.5,Vector2(TURBO_FOOT.x,TURBO_FOOT.y),16,-PI*.46,-PI*1.3))
	foot.append(Vector2(74,24.5))
	return K.merge([[ribbon(low,high,GAUGE)],[ribbon(edge,fold,GAUGE)],
		_pad(pad,Vector2(ELBOW.x,ELBOW.z),5.5,BlockHead.FLAT,Vector3(0,top+GAUGE*.5,0)),
		_pad(foot,Vector2(TURBO_FOOT.x,TURBO_FOOT.y),5.5,Basis.IDENTITY,Vector3(0,0,FOOT_STRAP-GAUGE*.5+.1))])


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
	var upper := K.merge([Bolt.place(Bolt.make(10,1.5,30,8,10.3),TURBO,Vector3.RIGHT)])
	return {"TurboSupport":turbo_stay(),"ElbowSupport":elbow_strap(),
		"TurboSupportUpper":upper,"TurboSupportLower":_stud(TURBO_FOOT,Vector3.BACK,10,57,25,SHOULDER),
		"ElbowSupportUpper":_stud(ELBOW,Vector3.DOWN,10,52,16,.01),
		"TurboSupportUpperNut":_nut_at(Vector3(TURBO_REAR-GAUGE,TURBO.y,TURBO.z),Vector3.LEFT,10),
		"TurboSupportLowerNut":_nut_at(Vector3(TURBO_FOOT.x,TURBO_FOOT.y,FOOT_STRAP),Vector3.BACK,10),
		"ElbowSupportUpperNut":_nut_at(ELBOW+Vector3.DOWN*GAUGE,Vector3.DOWN,10)}


static func hot_tip(key:String) -> Vector3:
	match key:
		"TurboSupportUpper": return TURBO+Vector3.RIGHT*8
		"TurboSupportLower": return TURBO_FOOT+Vector3.BACK*32
		"ElbowSupportUpper": return ELBOW+Vector3.DOWN*36
		"TurboSupportUpperNut": return Vector3(TURBO_REAR-GAUGE-9.2,TURBO.y+6.6,TURBO.z)
		"TurboSupportLowerNut": return Vector3(TURBO_FOOT.x,TURBO_FOOT.y+6.6,FOOT_STRAP+9.2)
		"ElbowSupportUpperNut": return ELBOW+Vector3(6.6,-GAUGE-9.2,0)
	return Vector3.ZERO


## Parent-relative motion. The parent rises and backs away with the manifold. The shared
## stud stays on the block, so both feet first come straight off it. The strap goes before the
## stay, its nut before both.
static func pose(key:String,t:float,exhaust:Vector3) -> Transform3D:
	var free:=smoothstep(.10,.2,t)
	var hold:=Vector3.UP*-exhaust.y*(1-free)
	var out:=Vector3.ZERO
	match key:
		"TurboSupport": out=hold+Vector3(.085,-.10,.045)*smoothstep(.12,.55,t)
		"ElbowSupport": out=hold+Vector3.BACK*.03*smoothstep(0,.09,t)+Vector3(.012,-.165,.075)*smoothstep(.12,.55,t)
		"TurboSupportUpper": out=Vector3.RIGHT*(.045*smoothstep(.0,.08,t)+.06*smoothstep(.15,.48,t))
		"TurboSupportUpperNut": out=Vector3.LEFT*(.02*smoothstep(0,.06,t)+.04*smoothstep(.15,.48,t))
		"TurboSupportLower": out=Vector3.BACK*.035*smoothstep(.2,.45,t)-exhaust
		"TurboSupportLowerNut": out=Vector3.BACK*(.05*smoothstep(0,.05,t)+.05*t)+hold+Vector3(.012,-.165,.11)*smoothstep(.12,.55,t)
		"ElbowSupportUpper": out=Vector3.DOWN*.022*smoothstep(.2,.55,t)
		"ElbowSupportUpperNut": out=Vector3.DOWN*(.045*smoothstep(0,.06,t)+.08*smoothstep(.12,.55,t))
	if key.begins_with("ElbowSupportUpper"):
		# The stud stays coaxial with the outlet elbow as it lowers away from the turbine.
		out+=Vector3.DOWN*.064*smoothstep(.22,.64,t)
	return Transform3D(Basis.IDENTITY,out)
