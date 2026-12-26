## PL turbo air cleaner. Loose refs/31-airbox/03,10 show the stepped
## lower bucket, flanged elbow and two rubber seats. Installed 04,08 and
## K&N 57-1535 removal photos 2–10 show the smooth notched lid, five
## screws, separate panel filter and four-fastener outlet. Sizes are
## scaled to the existing clean-air cuff, not production tooling data.
## Installed views 00/05,09 and 31/08 show the leading lip sweeping back
## toward the fender. The rear solenoid recess stays square to the tray.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const I = preload("res://scripts/parts/induction.gd")
const C := I.AIRBOX
const FLAT := Basis(Vector3.RIGHT,Vector3.BACK,Vector3.DOWN)
const SCREWS := [Vector2(-132,-99),Vector2(17,-118),Vector2(134,-42),Vector2(62,72),Vector2(-18,116)]
const LID_PULL := Vector3(0,.135,0)

# Keep the molded ribs, flange and lid webs on the same swept front edge.
static func _front(x:float) -> float:
	return -135.0+(x+125.0)*.16


# The recessed corner lets all three valves hang *outside* the filter.
static func outline() -> PackedVector2Array:
	var corners := PackedVector2Array([Vector2(-125,_front(-125)),Vector2(43,_front(43)),
		Vector2(91,-89),Vector2(126,-55),Vector2(126,64),Vector2(18,64),Vector2(-9,110),
		Vector2(-49,110),Vector2(-49,15),Vector2(-125,15)])
	var rim := PackedVector2Array()
	for i in corners.size():
		var c := corners[i]
		var r := 6.0 if i in [7,8,9] else 13.0
		var a := c+c.direction_to(corners[i-1])*r
		var b := c+c.direction_to(corners[(i+1)%corners.size()])*r
		for j in 6:
			var t := j/5.0
			rim.append(a.lerp(c,t).lerp(c.lerp(b,t),t))
	return rim


static func _profile(scale:float) -> PackedVector2Array:
	var rim := outline()
	for i in rim.size(): rim[i] *= scale
	return rim


# Join successive contour rings. End plates only at the outside base and
# roof so the cavity and filter remain exposed as the lid lifts.
static func _shell(levels:Array, cap_y:float, cap_scale:float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for step in levels:
		var ring := PackedVector3Array()
		for p in _profile(step[1]):
			ring.append((C+Vector3(p.x,step[0],p.y))*K.MM)
		for j in prev.size():
			var k := (j+1)%ring.size()
			for q in [prev[j],ring[j],ring[k],prev[j],ring[k],prev[k]]:
				st.add_vertex(q)
		prev = ring
	var floor_mesh := K.extrude(_profile(cap_scale),3.0)
	return K.merge([F.piece(K._finish(st)),F.piece(floor_mesh,C+Vector3.UP*cap_y,FLAT)])


static func _screw(c:Vector3, r:float, axis:=Basis.IDENTITY, reach:=8.0) -> Array:
	return [F.turn([[0,-reach],[2.5,-reach],[2.5,0],[r+2,0],[r+2,1.25],[0,1.25]],c,axis,24),
		F.turn([[0,1.24],[r,1.24],[r,4.7],[r-.55,5.2],[0,5.2]],c,axis,6)]


## PL 9-113/114 Fig. 17, 2004 EDV air cleaner catalog items 9 and 10.
## The front screw and outboard nut bear on the isolator sleeves.
const FRONT := C+Vector3(-143,20,-69)
const OUTBOARD := C+Vector3(137,20,45)


static func mount_tips() -> PackedVector3Array:
	return PackedVector3Array([FRONT+Vector3.UP*13,OUTBOARD+Vector3(4.2,15.2,0)])


static func mount_hit(p:Vector3) -> Dictionary:
	var d := p-FRONT
	if d.y>=-22.1 and d.y<=13.1 and Vector2(d.x,d.z).length()<(6.9 if d.y>=7.98 else 3.2):
		return {"title":"Air cleaner front screw","detail":"M6.3 × 1.81 × 30 mm • 6102039AA • 7.3 N·m"}
	d=p-OUTBOARD
	if d.y>=7.98 and d.y<=15.25 and Vector2(d.x,d.z).length()<8.2:
		return {"title":"Air cleaner side nut","detail":"M6 × 1 • 34201358 • 7.3 N·m"}
	return {}


# Each row gives the outside and inside edge of the bend in profile,
# then its half width and superellipse exponent. Start on the round roof
# port, flatten over the lid, then roll down beside the fender. The last
# two rings form the return lip at the open end.
static func _snorkel() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev := PackedVector3Array()
	for s in [[68,68,110,68,21,2],[71,69,112,68,23,2.45],[79,73,114,68,26,3],
			[92,82,117,68,28,4],[104,87,120,68,30,4],[115,88,124,67,30,4.5],
			[121,88,126,66,30,4.5],[122,90,127,64,32,4.5],[126,90,129,63,32,4.5],
			[127,88,130,64,30,4.5],[139,87,134,62,30,4],[153,82,137,58,30,3.6],
			[167,73,139,51,30,3.1],[179,58,140,40,30,2.7],[184,36,140,30,30,2.5],
			[186,9,138,9,30,2.3],[187,-52,137,-52,30,2.2],[185,-52,139,-52,28,2.2],
			[184,8,140,8,28,2.3]]:
		var ring := PackedVector3Array()
		for j in 40:
			var v := Vector2.from_angle(j*TAU/40)
			var t := .5-.5*signf(v.x)*pow(absf(v.x),2.0/s[5])
			var lateral := signf(v.y)*pow(absf(v.y),2.0/s[5])
			ring.append((C+Vector3(lerpf(s[0],s[2],t),lerpf(s[1],s[3],t),-4+s[4]*lateral))*K.MM)
		for j in prev.size():
			var k := (j+1)%ring.size()
			for p in [prev[j],ring[j],ring[k],prev[j],ring[k],prev[k]]: st.add_vertex(p)
		prev = ring
	return K._finish(st)


static func build() -> Dictionary:
	var base := []
	var lid := []
	var bolts := []
	var hardware := []
	var feet := []
	var media := []
	var mat := []
	var lower := _shell([[-131,.40],[-127,.44],[-86,.49],[-82,.64],[-76,.92],
		[12,.94],[34,1.0],[39,1.0],[39,1.035],[45,1.035],[45,.969],
		[34,.969],[12,.91],[-73,.89],[-79,.61],[-83,.46],[-128,.375]],-129.5,.40)
	var outlet := I.airbox_outlet_path()
	var seat := C+Vector3(-82,-31,0)
	# The clean side leaves the lower shell below the panel, not the roof.
	lower = F.port_shell(lower,[[seat,Vector3.BACK,30,-20,36]])
	base.append(F.piece(lower))
	var neck := F.port_shell(K.tube(outlet,34.5,40,false),
		[[I.BREATHER_NIPPLE,Vector3.BACK,5.5,-39,0]])
	base.append(F.piece(neck))
	base.append(F.turn([[5.5,-34],[8,-34],[9,-27],[9,-15],[7,-14],[7,-4],
		[7.7,-3],[7,0],[5.5,0],[5.5,-34]],I.BREATHER_NIPPLE,F.aim(Vector3.BACK)))
	var holes := [K.circle(30)]
	for x in [-31,31]:
		for y in [-30,30]:
			holes.append(K.circle(3,Vector2(x,y)))
			hardware.append_array(_screw(seat+Vector3(x,y,17),5.65,F.aim(Vector3.BACK),14))
	base.append(F.piece(BlockHead._drilled(K.rounded_rect(79,76,8),holes,9),seat+Vector3.BACK*12.5))
	# Draft ribs on the tub and stop pads on the bottom of the sump.
	for x in [-93,-61,26]:
		var rail := PackedVector3Array()
		for s in [[.92,-76],[.94,12],[1,34],[1,40]]:
			rail.append(C+Vector3(x*s[0],s[1],_front(x)*s[0]))
		base.append(F.piece(K.sweep(rail,5.0,1.55,6,12,true,null,Vector3.RIGHT)))
	for x in [-28,26]:
		base.append(F.plate(14,39,3,4,C+Vector3(x,-132,-20),FLAT))
	# Front and outboard isolation lugs.
	for p in [FRONT,OUTBOARD]:
		var side := signf(p.x-C.x)
		var lug := BlockHead._drilled(K.rounded_rect(54,29,10),[K.circle(9.6,Vector2(12*side,0))],6)
		base.append(F.piece(lug,p-Vector3.RIGHT*side*12,FLAT))
		feet.append(F.turn([[5,-6],[12,-6],[12,-3],[9.6,-3],[9.6,3],[12,3],[12,7],[5,7],[5,-6]],p))
		hardware.append(F.turn([[3.8,-6],[5,-6],[5,7],[8,7],[8,8],[3.8,8],[3.8,-6]],p))
	hardware.append(I.FlangeBolt.place(I.FlangeBolt.make(6.3,1.81,30,5,6.8),FRONT+Vector3.UP*8,Vector3.UP))
	hardware.append(F.piece(I.stud_m6(),OUTBOARD+Vector3.UP*8))
	hardware.append(F.piece(I.washer_nut_m6(false),OUTBOARD+Vector3.UP*8))
	# Two-level sealing rim. The thin frame is captured between both flanges.
	var roof := _shell([[48,.968],[48,1.035],[53,1.035],[53,1.0],[62,.986],
		[66,.967],[68,.94],[65,.932],[63,.945],[60,.959],[52,.968],[48,.968]],66.5,.94)
	var mouth := C+Vector3(89,67,-4)
	lid.append(F.piece(F.port_shell(roof,[[mouth,Vector3.UP,21,-6,4]])))
	# Thick pads under the two bracket ears, drilled for the fasteners.
	for z in [32,94]:
		lid.append(F.turn([[2.5,49],[7.5,49],[7.5,69],[2.5,69],[2.5,49]],C+Vector3(-47,0,z)))
	for p in SCREWS:
		var c := C+Vector3(p.x,0,p.y)
		base.append(F.turn([[2.5,23],[6,23],[9,38],[9,45],[2.5,45],[2.5,23]],c))
		lid.append(F.turn([[3,47],[9,47],[9,54],[7,56],[3,56],[3,47]],c))
		# The lid alone spans 9 mm. Extend into the lower threaded boss.
		bolts.append_array(_screw(c+Vector3.UP*56,4.62,Basis.IDENTITY,20))
	for i in 3:
		var shape := _profile(1.005)
		var path := PackedVector3Array()
		for v in shape: path.append(C+Vector3(v.x,45.5+i,v.y))
		path.append(path[0])
		mat.append(F.piece(K.tube(path,1.6,8,false)))
	var paper := _profile(.93)
	media.append(F.piece(K.extrude(paper,12),C+Vector3.UP*39,FLAT))
	# Clip every pleat to the concave panel, including the solenoid notch.
	for x in range(-112,116,5):
		var cuts := PackedFloat32Array()
		for j in paper.size():
			var a := paper[j-1]
			var b := paper[j]
			if (a.x<=x) != (b.x<=x):
				cuts.append(lerpf(a.y,b.y,(x-a.x)/(b.x-a.x)))
		cuts.sort()
		for j in range(0,cuts.size(),2):
			var ridge := PackedVector2Array([Vector2(-2.35,44.5),Vector2(0,48),Vector2(2.35,44.5)])
			media.append(F.piece(K.extrude(ridge,cuts[j+1]-cuts[j]),C+Vector3(x,0,(cuts[j]+cuts[j+1])*.5)))
	mat.append(F.piece(K.frame_plate(_profile(1.003),paper,3),C+Vector3.UP*45.5,FLAT))
	lid.append(F.piece(_snorkel()))
	# Raised rim webbing under the five captive screw ears.
	for i in range(-103,34,19):
		lid.append(F.piece(K.box(Vector3(2.3,7,9),C+Vector3(i,55,_front(i)+1))))
	return {"Airbox":K.merge(base),"AirboxMounts":K.merge(feet),"AirboxHardware":K.merge(hardware),
		"AirboxLid":K.merge(lid),"AirboxScrews":K.merge(bolts),
		"AirFilterSeal":K.merge(mat),"AirFilter":K.merge(media)}
