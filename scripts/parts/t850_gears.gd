## 2004 PL 21-53 Fig. 1, 21-104 Fig. 121, 21-111 Fig. 147, 21-127 Figs. 203
## and 204. The three sections are drawn to scale, so every radius and
## station below is measured from them. The 86.09 mm between the input and
## intermediate axes sets the scale. The 23.8 mm input spline and the two
## 30 mm bearing bores then come out within 2 %. Owner photos 1000639460–62
## confirm the outlines, the hex of the fifth gear nut and the end view.
## Tooth counts combine photo counts with the PL 21-83 ratios. Helix angles,
## tooth forms and the angular position of slots and drillings are fitted.
## Axes are parallel to +X, millimetres in the unmirrored engine frame.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const Fit = preload("res://scripts/parts/t850_fit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const IN := Vector3.ZERO
const OUT := Vector3(0,-50.465,69.752)
const IDLER := Vector3(0,-51.42637,-37.62401)
const IDLER_TEETH := 39
const IDLER_LOCK_X := 522.5
# The lock screw of the idler shaft leans this much out of the horizontal,
# 1000639458 and 59.
const LOCK_LEAN := .0899
const ALONG := Basis(Vector3.DOWN,Vector3.RIGHT,Vector3.BACK)
const SECTION := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const STEEL := Color("#a2a7aa")
const GROUND := Color("#d6d7cd")
const DARK := Color("#575e64")
const BRONZE := Color("#d19c4d")
const BLACK := Color("#272c30")
# Mesh planes of the five pairs, reverse, and the synchronizer centers.
const STATIONS := [374.1,426.2,447.4,505.2,524.1]
const REVERSE_X := 576.5
const HUBS := [398.7,476.8,551.9]
# Nine loose wheels in the takeout photo read approximately 39/45/45/30/38
# and 37/52/34/62 teeth. Complementary counts use PL 21-83 to two decimals.
const PAIRS := [[17,62],[22,45],[30,41],[38,37],[45,34]]
const HELICES := [.43,.52,.59,.59,.51]
# Start and end of the teeth on the input and on the driven wheel.
const FACES := [[[361.6,384.0],[363.2,385.1]],[[416.4,437.1],[415.9,435.9]],
	[[438.0,458.0],[437.9,456.4]],[[497.3,514.2],[497.4,513.7]],[[515.4,531.7],[515.6,533.5]]]
# Cross drillings: station, outer radius and drill radius.
const OIL_IN := [[448.0,24.0,2.55],[478.1,24.2,2.55],[504.6,22.2,2.55]]
const OIL_OUT := [[376.4,24.3,1.5],[400.4,22.8,2.0],[423.4,21.2,2.35],[528.9,17.85,2.7],[553.6,18.4,2.5],[574.0,16.5,1.4]]
const GALLERY := 5.0
# Sealed end bearings. The input bearing measures as a 6306, 72 × 30 × 19.
const END_FACE := 605.7
const END_BORE := 15.0*Fit.TRUE
const END_R := [36.0*Fit.TRUE,33.0]
const END_W := [19.0*Fit.TRUE,17.0]
const END_CLIP_X := 602.2
# Final drive, PL 21-53 Fig. 1: from the intermediate shaft to the axle.
const FINAL_X := 326.0
const FINAL_DIR := Vector2(44.165,125.448)
const FINAL_GAP := 132.995
# Common synchronizer dimensions from Figs. 121, 147, 203 and 204.
const DOGS := 36
const SPLINE_R := 47.0
const SLEEVE_R := 56.0
const GROOVE_R := 50.4
const GROOVE_W := 8.4
const SLEEVE_W := 22.2


static func _put(out:Dictionary,key:String,parts:Array,c:Color,metal:=.73) -> void:
	out[key]=[K.merge(parts),c,metal,Vector3.ZERO]


static func _p(axis:Vector3,x:float) -> Vector3:
	return axis+Vector3.RIGHT*x


## Turned part. The profile lists radius and engine station.
static func _turned(axis:Vector3,profile:Array,segments:=64) -> Array:
	return F.turn(profile,axis,ALONG,segments)


static func _ring(axis:Vector3,r:float,R:float,a:float,b:float,segments:=48) -> Array:
	var c := minf(.5,minf((R-r)*.28,(b-a)*.2))
	return _turned(axis,[[r,a],[R-c,a],[R,a+c],[R,b-c],[R-c,b],[r,b],[r,a]],segments)


static func _join(st:SurfaceTool,a:PackedVector3Array,b:PackedVector3Array) -> void:
	for j in a.size():
		var k := (j+1)%a.size()
		st.add_vertex(a[j])
		st.add_vertex(b[j])
		st.add_vertex(b[k])
		st.add_vertex(a[j])
		st.add_vertex(b[k])
		st.add_vertex(a[k])


## Sample one flank in the transverse plane. Nominal 20 degree pressure angle
## assumed. Below the base circle ease the root towards the dedendum.
static func _tooth(n:int,r:float,root:float,tip:float,lash:float) -> Array:
	var angle := deg_to_rad(20.0)
	var base := r*cos(angle)
	var step := TAU/n
	var inv := tan(angle)-angle
	var flank := []
	for rr:float in [lerpf(root,r,.28),lerpf(root,r,.72),r,lerpf(r,tip,.54),tip]:
		var a := acos(clampf(base/rr,0,1))
		var span := .25-lash+(inv-(tan(a)-a))/step
		flank.append([minf(.39,span),rr])
	var foot := minf(.441,flank[0][0]+.048)
	var result := [[-foot,root]]
	for v in flank: result.append([-v[0],v[1]])
	flank.reverse()
	result.append_array(flank)
	result.append([foot,root])
	return result


## Toothed annulus. [param p] is the point of mesh, [param mid] moves the
## face along the axis without changing the helix there.
static func _rim(p:Vector3,n:int,r:float,bore:float,w:float,slope:float,phase:float,
		height:=0.82,lash:=.012,max_passes:=6,mid:=0.0) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var step := TAU/n
	var m := 2*r/n
	var tip := r+m*height
	var root := r-m*(height+.17)
	var h := w*.5
	var bev := minf(m*.25,w*.12)
	var prev := PackedVector3Array()
	var previous_bore := PackedVector3Array()
	var tooth := [[-.35+lash,root],[-.25+lash,r],[-.135+lash,tip],
		[.135-lash,tip],[.25-lash,r],[.35-lash,root]]
	if slope!=0.0: tooth = _tooth(n,r,root,tip,lash)
	# Subdivide long sweeps so that a helix cannot cut across its mating
	# flank at mid-face. The bore stays circular, even on a small pinion.
	var passes := clampi(ceili(absf(slope)*w/(r*.082)),2,max_passes)
	for pass_id in passes+3:
		var x := lerpf(-h+bev,h-bev,(pass_id-1.0)/passes)
		var edge := pass_id==0 or pass_id==passes+2
		if edge: x = -h if pass_id==0 else h
		x += mid
		var points := PackedVector3Array()
		var bore_points := PackedVector3Array()
		for i in n:
			for item in tooth:
				var a:float = phase+(i+item[0])*step+x*slope/r
				var radius:float = item[1]
				var radial := Vector3(0,cos(a),sin(a))
				var pos := p+Vector3.RIGHT*x
				points.append((pos+radial*(radius-(bev if edge else 0.0)))*K.MM)
				# Each cap follows the tooth face to avoid folded triangles at narrow roots.
				if edge or (slope!=0 and pass_id>1 and pass_id<=passes): bore_points.append((pos+radial*bore)*K.MM)
		if pass_id==0: _join(st,bore_points,points)
		else: _join(st,prev,points)
		if not bore_points.is_empty():
			if not previous_bore.is_empty(): _join(st,bore_points,previous_bore)
			previous_bore=bore_points
		prev=points
	_join(st,prev,previous_bore)
	return F.piece(K._finish(st))


## Teeth between two stations around a mesh plane.
static func _teeth(axis:Vector3,station:float,face:Array,n:int,r:float,bore:float,slope:float,phase:float) -> Array:
	return _rim(_p(axis,station),n,r,bore,face[1]-face[0],slope,phase,1.0,.014,8,(face[0]+face[1])*.5-station)


static func _clip(axis:Vector3,a:float,b:float,r:float,R:float,clock:float) -> Array:
	var rim := K.circle(R,Vector2.ZERO,56,clock+.12,clock+TAU-.12)
	var inner := K.circle(r,Vector2.ZERO,56,clock+.12,clock+TAU-.12)
	inner.reverse()
	rim.append_array(inner)
	return F.piece(K.extrude(rim,b-a),_p(axis,(a+b)*.5),SECTION)


## A row of rollers between two stations, drawn as plain prisms. Forty-odd
## needles per bearing would otherwise cost more than the gear around them.
static func _pins(axis:Vector3,a:float,b:float,pitch:float,rr:float,n:int,sides:=8) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var c := axis+Vector3.UP.rotated(Vector3.RIGHT,TAU*i/n)*pitch
		var near := PackedVector3Array()
		var far := PackedVector3Array()
		for j in sides:
			var o := c+Vector3.UP.rotated(Vector3.RIGHT,TAU*j/sides)*rr
			near.append((o+Vector3.RIGHT*a)*K.MM)
			far.append((o+Vector3.RIGHT*b)*K.MM)
		st.set_smooth_group(1)
		_join(st,near,far)
		st.set_smooth_group(-1)
		for j in range(1,sides-1):
			for v in [near[0],near[j],near[j+1],far[0],far[j+1],far[j]]: st.add_vertex(v)
	return F.piece(K._finish(st))


## Caged needle bearing: rows of rollers with the cage between and beside.
static func _needles(axis:Vector3,a:float,b:float,r:float,R:float,rr:float,n:int,rows:=1) -> Array:
	var parts := []
	var land := 1.6
	var row := (b-a-land*(rows+1))/rows
	for i in rows+1:
		var x := a+i*(row+land)
		parts.append(_ring(axis,r+.12,R-.12,x,x+land,40))
	for i in rows:
		var x := a+land+i*(row+land)
		parts.append(_pins(axis,x+.1,x+row-.1,(r+R)*.5,rr,n))
	return parts


# Input bearing 5069049AA, Fig. 1 item 25 and the case drawing of the parts book. The drawn
# shell of the rollers, its flange and the guide tube of the release bearing are one piece
# with a lip seal in front of the rollers. The input shaft runs on the rollers.
static func _input_needles(out:Dictionary) -> void:
	var cage:=[_ring(IN,14.6,20.7,343.0,344.2),_ring(IN,14.6,20.7,357.5,358.2)]
	for i in 12:
		var b:=Basis(Vector3.RIGHT,TAU*(i+.5)/12)
		cage.append(F.piece(K.box(Vector3(13.4,3.0,.5)),IN+Vector3.RIGHT*350.85+b.y*18.4,b))
	_put(out,"TInputFrontBearing",[_turned(IN,[[12.4,283.5],[14.6,283.5],[15.5,283.9],[15.9,284.9],[15.9,331.9],[16.1,332.6],[16.8,332.95],
		[26.0,332.95],[26.6,333.55],[26.6,335.5],[26.0,336.1],[24.6,336.15],[23.6,337.2],[23.6,359.0],[23.1,359.5],[14.2,359.5],[14.2,358.3],
		[21.95,358.3],[21.95,334.6],[16.2,334.6],[14.9,334.1],[14.25,332.8],[14.25,285.6],[13.9,285.15],[12.4,285.15],[12.4,283.5]],72)],GROUND)
	_put(out,"TInputFrontBearingSeal",[_turned(IN,[[14.4,335.0],[21.9,335.0],[21.9,342.0],[20.4,342.0],[20.4,336.9],[16.2,336.9],[15.4,341.0],
		[14.0,341.9],[13.2,341.2],[13.5,339.5],[14.2,337.5],[14.4,335.0]],72)],Color("#262626"),.12)
	_put(out,"TInputFrontBearingCage",cage,STEEL)
	_put(out,"TInputFrontBearingRollers",[_pins(IN,344.4,357.4,17.65,4.2,12,14)],GROUND)


static func _bearing(out:Dictionary,axis:Vector3) -> void:
	var i := 0 if axis==IN else 1
	var key := ("TInput" if i==0 else "TIntermediate")+"EndBearing"
	var b := END_FACE
	var a:float = b-END_W[i]
	var R:float = END_R[i]
	var land := 20.0 if i==0 else 19.9
	var track := 30.7 if i==0 else 26.6
	var ball := 6.2 if i==0 else 4.76
	var pitch := 25.4 if i==0 else 23.2
	var mid := (a+b)*.5
	# Snap ring groove near the outer face, a shallow ball track inside.
	_put(out,key,[_turned(axis,[[track,a],[R-1.2,a],[R,a+1.2],[R,END_CLIP_X-.75],[R-2.1,END_CLIP_X-.75],
		[R-2.1,END_CLIP_X+.75],[R,END_CLIP_X+.75],[R,b-.7],[R-.7,b],[track,b],[track,mid+3.6],
		[track+1.0,mid+1.6],[track+1.0,mid-1.6],[track,mid-3.6],[track,a]],80)],STEEL)
	_put(out,key+"Inner",[_turned(axis,[[END_BORE+.02,a+.4],[END_BORE+.5,a],[land,a],[land,mid-3.6],[land-.9,mid-1.6],
		[land-.9,mid+1.6],[land,mid+3.6],[land,b],[END_BORE+.5,b],[END_BORE+.02,b-.4],[END_BORE+.02,a+.4]],64)],STEEL)
	var balls := []
	var n := 8 if i==0 else 10
	var arc := []
	for j in 9: arc.append([ball*sin(j*PI/8),-ball*cos(j*PI/8)])
	arc[0][0]=0.0
	arc[8][0]=0.0
	for j in n:
		balls.append(F.turn(arc,_p(axis,mid)+Vector3.UP.rotated(Vector3.RIGHT,TAU*j/n)*pitch,ALONG,14))
	for s in [-1,1]:
		balls.append(_ring(axis,pitch-1.7,pitch+1.7,mid+s*ball*.62-.35,mid+s*ball*.62+.35,40))
	_put(out,key+"Rollers",balls,GROUND)
	var seals := []
	for s in [-1.0,1.0]:
		var x:float = (b if s>0 else a)-s*1.1
		seals.append(_turned(axis,[[land+.06,x-.45],[track-.06,x-.45],[track-.06,x+.45],[land+.06,x+.45],[land+.06,x-.45]],64))
	_put(out,key+"Seal",seals,Color("#151f2d") if i==0 else BLACK,.06)
	# The case ring sits in that groove and bears on the end cover.
	# Figs. 31, 56 and 61. The shaft ring is separate, Figs. 122 and 199.
	_put(out,("TInput" if i==0 else "TIntermediate")+"EndCirclip",[_clip(axis,END_CLIP_X-.62,END_CLIP_X+.62,R-1.95,R+2.7,.93)],DARK)


# Sachs K70344-01 and MU72182-1. Share one 17-way clocking and
# 23.8 mm major diameter between the input shaft and the driven hub.
# Straight flank angles, root and running clearance are fitted.
const SPLINES:=17
const INPUT_MAJOR:=23.8


static func clutch_spline(hub:bool,length:=20.0,size:=1.0) -> ArrayMesh:
	var profile:=PackedVector2Array()
	var rim:=PackedVector2Array()
	var flank:=.29 if hub else .26
	var top:=.17 if hub else .14
	for i in SPLINES:
		for f:float in [-.5,-flank,-top,top,flank]:
			var dir:=Vector2.from_angle((i+f)*TAU/SPLINES)
			var r:=INPUT_MAJOR*.5 if absf(f)<=top else 10.65
			profile.append(dir*(r+(.18 if hub else 0.0))*size)
			rim.append(dir*(19.2 if hub else 10.3)*size)
	return K.frame_plate(rim,profile,length) if hub else K.frame_plate(profile,rim,length)


# Drill each supported loose gear and synchro hub to the oil gallery.
# Match port_shell's tangent polygon at each curved mouth. Stations and
# diameters are read from Figs. 121 and 147. The clocking is fitted.
static func _oil_ways(journal:Array,axis:Vector3,drills:Array) -> Array:
	var tube:=K.merge([journal])
	var walls:=[]
	for drill in drills:
		var at:=_p(axis,drill[0])
		var outside:float=drill[1]
		var radius:float=drill[2]/cos(PI/28)
		tube=F.port_shell(tube,[[at,Vector3.UP,drill[2],-outside-1,outside+1]])
		for side in [-1,1]:
			var outer:=PackedVector3Array()
			var inner:=PackedVector3Array()
			for i in 28:
				var radial:=Vector3.RIGHT.rotated(Vector3.UP,(i+.5)*TAU/28)*radius
				var dz2:=radial.z*radial.z
				outer.append(at+radial+Vector3.UP*side*sqrt(outside*outside-dz2))
				inner.append(at+radial+Vector3.UP*side*sqrt(GALLERY*GALLERY-dz2))
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			BlockHead._strip(st,outer,inner)
			walls.append(F.piece(K._finish(st)))
	walls.append(F.piece(tube))
	return walls


static func _shaft(out:Dictionary) -> void:
	# First, second and the reverse pinion are cut on the input shaft.
	var journal := _turned(IN,[[0,238.5],[9.7,238.5],[10.38,239.6],[10.38,283.0],[10.3,283.4],[10.3,286],
		[11.9,294.5],[12.0,296],[12.0,329],[13.35,333],[13.35,361.3],[15.9,361.7],[15.9,383.9],[16.1,384.4],
		[16.1,411],[17.2,414],[20,416.2],[25.1,416.5],[25.1,437.15],[24.0,437.2],[24.0,466.6],
		[24.2,466.7],[24.2,486.2],[22.2,486.25],[22.2,532.5],[20.0,532.7],[20.0,554.2],
		[14.7,554.5],[14.7,585.5],[END_BORE,585.6],[END_BORE,605.85],[13.65,605.9],[13.65,607.6],[END_BORE,607.65],
		[END_BORE,609.5],[14.0,610.9],[10.3,610.9],[7.3,602.8],[6.0,600.1],[6.0,585],[5.0,584.2],[5.0,438],[0,434.9]],72)
	var drive := _oil_ways(journal,IN,OIL_IN)
	drive.append(F.piece(clutch_spline(false,43.2,Fit.TRUE),_p(IN,261.4),SECTION))
	_put(out,"TInputShaft",drive,STEEL)
	# The final drive pinion is cut on the intermediate shaft. PL 21-111.
	var secondary := _turned(OUT,[[5,313.5],[8,308.5],[24.6,308.45],[24.6,343.4],[24.7,343.5],[24.7,363.15],
		[23.3,363.2],[23.3,364.8],[24.3,364.85],[24.3,388.3],[22.8,388.4],[22.8,408.75],[20.5,408.8],[20.5,410.4],
		[21.2,410.45],[21.2,435.8],[20.9,435.9],[20.9,447.6],[19.1,449],[19.1,504],[17.9,505.5],[17.9,514.3],
		[16.8,514.4],[16.8,515.8],[17.85,515.9],[17.85,541.6],[18.4,541.7],[18.4,561.8],[15.6,561.9],[15.6,564],
		[16.5,564.1],[16.5,584.4],[END_BORE,584.5],[END_BORE,605.85],[13.4,605.9],[13.4,607.5],[END_BORE,607.55],[END_BORE,609],[14,610.3],
		[10,610.3],[7.5,605],[5.8,600.5],[5.8,588],[5,587.2],[5,313.5]],72)
	_put(out,"TIntermediateShaft",_oil_ways(secondary,OUT,OIL_OUT),STEEL)
	_put(out,"TIntermediatePinion",[_teeth(OUT,FINAL_X,[308.5,343.4],17,FINAL_GAP*17/77,24.5,.32,FINAL_DIR.angle())],GROUND)
	for axis in [IN,OUT]:
		_bearing(out,axis)
		_put(out,("TInput" if axis==IN else "TIntermediate")+"ShaftSnapRing",[_clip(axis,605.95,607.45,14.0,16.8,.7)],DARK)
	_input_needles(out)
	_front_roller(out)
	_put(out,"TIntermediateFrontCirclip",[_clip(OUT,363.3,364.7,23.4,27.8,.3)],DARK)
	# Fig. 147 item 21, outside the snap ring and against first gear.
	_put(out,"TIntermediateFirstThrust",[_ring(OUT,28.1,30.9,363.35,364.45)],GROUND)
	_put(out,"TIntermediateReverseThrust",[_ring(OUT,15.08,24.8,584.65,588.6)],GROUND)
	_put(out,"TIntermediateClusterSnapRing",[_clip(OUT,514.55,515.75,16.9,20.0,1.4)],DARK)
	_put(out,"TInputThirdThrust",[_ring(IN,25.25,31.3,437.25,439.8)],GROUND)
	# Fig. 1. Two tubes carry oil from the end plate into the galleries.
	for axis in [IN,OUT]:
		_put(out,("TInput" if axis==IN else "TIntermediate")+"OilTube",[_turned(axis,[[3.4,574.9],[4.85,574.9],[4.85,601.5],
			[5.6,603],[5.6,611.4],[16.8,611.6],[16.8,613.4],[4.6,613.4],[3.4,611.5],[3.4,574.9]],40)],Color("#1d1f23"),.05)
	_nut(out)


## Fig. 121 item 6 and photo 1000639461. Round flange against fifth gear,
## 49 mm hex and a thin collar with four stakes, Fig. 146.
static func _nut(out:Dictionary) -> void:
	var nut := [_turned(IN,[[20.1,532.7],[30.6,532.7],[31.2,533.3],[31.2,535.9],[30.6,536.5],[20.1,536.5],[20.1,532.7]],64)]
	nut.append(F.piece(BlockHead._drilled(K.circle(28.3,Vector2.ZERO,6),[K.circle(20.1,Vector2.ZERO,48)],8.3),_p(IN,540.6),SECTION))
	nut.append(_turned(IN,[[20.1,544.6],[24,544.6],[22.4,545.8],[21.8,547.4],[21.8,553.6],[21.4,554.2],[20.1,554.2],[20.1,544.6]],56))
	for i in 4:
		var v := Vector3.UP.rotated(Vector3.RIGHT,i*PI/2+.3)
		nut.append(F.turn([[0,-.02],[1.5,-.02],[1.75,.12],[1.2,.3],[0,-.35]],_p(IN,551)+v*21.72,Basis(Quaternion(Vector3.UP,v)),12))
	_put(out,"TInputFifthStakeNut",nut,GROUND)


## Fig. 147 item 2. The race stays in the case, PL 21-70 Fig. 41. The
## inner ring, rollers and cage are pressed onto the shaft.
static func _front_roller(out:Dictionary) -> void:
	_put(out,"TIntermediateFrontBearing",[_turned(OUT,[[39.75,344.0],[42.2,344.0],[42.7,344.5],[42.7,362.5],[42.2,363],[39.75,363],[39.75,344.0]],80)],STEEL)
	_put(out,"TIntermediateFrontBearingInner",[_turned(OUT,[[24.72,343.6],[33.6,343.6],[33.6,345.6],[31.3,345.8],[31.3,361],[33.6,361.2],[33.6,363.1],[24.72,363.1],[24.72,343.6]],72)],STEEL)
	_put(out,"TIntermediateFrontBearingRollers",[_pins(OUT,346.4,360.7,35.5,4.05,20,12),
		_ring(OUT,34.0,39.0,344.6,346.2),_ring(OUT,34.0,39.0,360.9,362.5)],GROUND)


## Wheel bodies as (radius, station). Fig. 121 items 3–5 and Fig. 147
## items 5, 7, 8, 14 and 17, from bore to bore around the web.
const BODY_IN := {
	3:[[26.5,439.9],[31.6,439.9],[31.6,438.0],[32.6,438.0],[32.6,458.0],[29.7,458.0],[29.7,466.6],[26.5,466.6],[26.5,439.9]],
	4:[[24.6,488.5],[28.9,488.5],[28.9,495.2],[43.2,495.2],[44.2,496.1],[44.2,497.35],[40.0,497.35],[40.0,514.2],[24.6,514.2],[24.6,488.5]],
	5:[[22.24,514.3],[33.3,514.3],[33.3,515.4],[34.4,517.8],[39.8,517.8],[41.6,515.4],[45.6,515.4],[45.6,531.7],[41.6,531.7],
		[39.8,529.3],[34.4,529.3],[33.3,531.7],[33.3,532.5],[22.24,532.5],[22.24,514.3]]}
const BODY_OUT := {
	1:[[27.4,364.7],[36.8,364.1],[39.0,367.0],[54.4,367.0],[55.6,365.9],[55.6,363.2],[64.0,363.2],[64.0,385.1],[57.4,385.1],
		[56.6,379.5],[54.4,377.3],[35.0,377.3],[34.6,383.2],[32.4,383.7],[32.4,388.3],[27.4,388.3],[27.4,364.7]],
	2:[[23.6,408.9],[30.5,408.9],[30.5,413.4],[32.4,413.9],[35.0,414.3],[35.0,420.9],[49.6,420.9],[51.0,419.6],[51.3,415.9],[53.8,415.9],
		[53.8,435.9],[51.0,435.9],[50.4,432.8],[49.4,431.6],[32.0,431.6],[30.9,432.8],[30.9,435.85],[23.6,435.85],[23.6,408.9]],
	3:[[20.94,435.95],[30.2,435.95],[30.6,437.9],[31.6,440.9],[38.4,440.9],[39.5,437.9],[45.9,437.9],[45.9,456.4],[39.5,456.4],
		[38.4,453.4],[31.6,453.4],[30.4,456.4],[20.7,456.4],[20.7,448.4],[20.94,447.8],[20.94,435.95]],
	4:[[20.6,497.4],[38.9,497.4],[38.9,513.7],[30.9,513.7],[30.3,514.4],[18.1,514.4],[18.1,505.8],[19.6,504.2],[20.6,503.8],[20.6,497.4]],
	5:[[20.1,516.0],[31.0,516.0],[31.0,515.6],[33.6,515.6],[33.6,533.5],[30.6,533.5],[29.0,536.4],[29.0,541.6],[20.1,541.6],[20.1,516.0]]}
const WEB_CLUSTER := [[20.6,456.4],[27.6,456.4],[25.2,457.6],[24.5,460.2],[24.5,493.6],[25.2,496.2],[27.6,497.4],[20.6,497.4],[20.6,456.4]]
const BODY_REVERSE := [[20.2,564.3],[29.1,564.3],[29.1,570.8],[44.1,570.8],[44.1,572.6],[50.9,572.6],[50.9,568.6],[57.5,568.6],
	[57.5,584.5],[50.2,584.5],[49.4,582.6],[28.0,582.6],[27.2,584.5],[20.2,584.5],[20.2,564.3]]
# Needle bearings: start, end, inner and outer radius, roller radius, count, rows.
const NEEDLES := {"TInputGear3":[439.95,466.55,24.05,26.45,1.08,48,1],"TInputGear4":[488.6,514.1,22.25,24.55,1.05,46,1],
	"TIntermediateGear1":[364.9,388.2,24.35,27.35,1.42,38,2],"TIntermediateGear2":[410.6,435.7,21.25,23.55,1.05,44,1],
	"TIntermediateGear5":[516.1,541.5,17.9,20.05,1.0,38,1],"TIntermediateReverse":[564.4,584.3,16.55,20.15,1.62,24,1]}


static func _gears(out:Dictionary) -> void:
	for j in 5:
		var pair:Array = PAIRS[j]
		var pitch := OUT.length()/float(pair[0]+pair[1])
		for axis in [IN,OUT]:
			var input:bool = axis==IN
			var n:int = pair[0 if input else 1]
			var radius := pitch*n
			var name := ("TInputGear" if input else "TIntermediateGear")+str(j+1)
			var phase := atan2(OUT.z,OUT.y)+(0.0 if input else PI+PI/n)
			var bodies:Dictionary = BODY_IN if input else BODY_OUT
			var parts := []
			var bore := 25.0 if j==1 else 15.8
			if bodies.has(j+1):
				var profile:Array = bodies[j+1]
				parts.append(_turned(axis,profile,72))
				bore = 0.0
				for v in profile: bore = maxf(bore,v[0])
				if input and j==3: bore = 40.0
				bore -= .15
			# The engine scene is reflected about X at display time.
			parts.append(_teeth(axis,STATIONS[j],FACES[j][0 if input else 1],n,radius,bore,HELICES[j]*(-1 if input else 1),phase))
			_put(out,name,parts,STEEL)
	_put(out,"TIntermediateClusterWeb",[_turned(OUT,WEB_CLUSTER,64)],STEEL)
	_reverse(out)
	for key:String in NEEDLES:
		var v:Array = NEEDLES[key]
		_put(out,key+"Needles",_needles(IN if key.begins_with("TInput") else OUT,v[0],v[1],v[2],v[3],v[4],v[5],v[6]),GROUND)


# Match port_shell's 28 tangent planes. The blind hole ends at a
# flat bottom and the lip follows the curved shaft instead of stopping
# at the narrowest section, which would leave an open crescent.
static func _lock_bore() -> Array:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var floor_ring:=PackedVector3Array()
	var mouth:=PackedVector3Array()
	var center:=IDLER+Vector3.RIGHT*IDLER_LOCK_X
	var r:=5.18/cos(PI/28)
	for i in 28:
		var a:=TAU*(i+.5)/28
		var b:=TAU*(i+1.5)/28
		for j in 4:
			var xy:=Vector2.from_angle(a).lerp(Vector2.from_angle(b),j*.25)*r
			var wall:=center+Vector3(xy.x,xy.y,0)
			floor_ring.append(wall+Vector3.BACK*6.35)
			mouth.append(wall+Vector3.FORWARD*sqrt(121-xy.y*xy.y))
	BlockHead._strip(st,floor_ring,mouth)
	for i in floor_ring.size():
		st.add_vertex(floor_ring[i]*K.MM)
		st.add_vertex(floor_ring[(i+1)%floor_ring.size()]*K.MM)
		st.add_vertex((center+Vector3.BACK*6.35)*K.MM)
	var lean:=Basis(Vector3.RIGHT,LOCK_LEAN)
	return F.piece(K._finish(st),center-lean*center,lean)


static func _reverse(out:Dictionary) -> void:
	var a := atan2(IDLER.z,IDLER.y)
	var b := atan2(OUT.z-IDLER.z,OUT.y-IDLER.y)
	var idler_phase := a+PI+PI/IDLER_TEETH
	# The two angular offsets at the second pitch contact sum to a half pitch.
	var driven := b+PI-(PI-(b-idler_phase)*IDLER_TEETH)/52.0
	var pitch := IDLER.length()/(15+IDLER_TEETH)
	# The pinion runs from the nut to the sealed bearing (Fig. 121). Its
	# tips stay below the 40 mm thread so that the nut passes over them.
	_put(out,"TInputReversePinion",[_teeth(IN,REVERSE_X,[554.6,585.4],15,15*pitch,14.8,.36,a)],STEEL)
	# PL 21-73/74 Figs. 50–54 and photo 1000639462: fixed shaft, needle
	# bearing, gear with a deep counterbore, flat washer and wave washer.
	var x := REVERSE_X
	var R := IDLER_TEETH*pitch
	var idler := [_turned(IDLER,[[15,x-7.8],[20,x-7.8],[21.4,x-6.6],[R-4.2,x-6.6],[R-3,x-7.8],[R-2.7,x-7.8],[R-2.7,x+7.8],
		[20.4,x+7.8],[19,x+6.4],[19,x+5.8],[15,x+5.8],[15,x-7.8]],72)]
	idler.append(_teeth(IDLER,x,[x-8,x+8],IDLER_TEETH,R,R-2.9,-.36,idler_phase))
	_put(out,"TReverseIdler",idler,GROUND)
	var stem := [_turned(IDLER,[[0,515.6],[9.8,515.6],[11,516.8],[11,597.0],[10.5,597.25],[10.5,598.8],[11,599.1],[11,602],[10.2,602.8],[0,602.8]],48),
		_ring(IDLER,11,16,566.0,567.8)]
	# The fixed end enters the main case. The blind cross bore for its
	# screw stays visible on the withdrawn shaft.
	var cut:=[[IDLER+Vector3.RIGHT*IDLER_LOCK_X,Vector3.FORWARD.rotated(Vector3.RIGHT,LOCK_LEAN),5.18,-6.35,13]]
	stem[0]=F.piece(F.port_shell(K.merge([stem[0]]),cut))
	stem.append(_lock_bore())
	_put(out,"TReverseIdlerShaft",stem,DARK)
	var washer := [_ring(IDLER,11.05,18.6,x+6.0,x+7.7),_ring(IDLER,11.05,14.9,x+8.1,597.2),
		_clip(IDLER,597.35,598.7,10.65,13.6,2.45)]
	_put(out,"TReverseIdlerRetainer",washer,GROUND)
	_put(out,"TReverseIdlerNeedles",_needles(IDLER,x-7.6,x+5.6,11.05,14.95,1.85,18),GROUND)
	_put(out,"TIntermediateReverse",[_turned(OUT,BODY_REVERSE,72),
		_teeth(OUT,x,[568.6,584.5],52,52*pitch,57.3,.36,driven)],STEEL)


## Sector of a ring between two angles, extruded along the axis.
static func _sector(axis:Vector3,a:float,b:float,r:float,R:float,from:float,to:float,seg:=20) -> Array:
	var poly := K.circle(R,Vector2.ZERO,seg,from,to)
	var inner := K.circle(r,Vector2.ZERO,seg,from,to)
	inner.reverse()
	poly.append_array(inner)
	return F.piece(K.extrude(poly,b-a),_p(axis,(a+b)*.5),SECTION)


static func _block(axis:Vector3,x:float,angle:float,r:float,size:Vector3) -> Array:
	var b := Basis(Vector3.RIGHT,angle)
	return F.piece(K.box(size),_p(axis,x)+b.y*r,b)


static func _sync(out:Dictionary,index:int) -> void:
	var prefix:String = ["TSync12","TSync34","TSync5R"][index]
	var axis := IN if index==1 else OUT
	var x:float = HUBS[index]
	var bore:float = [22.85,24.25,18.45][index]
	var boss:float = [30.4,30.4,29.4][index]
	# Hub. Boss, thin web and a splined rim with three key slots. A radial
	# bore under each key holds its spring.
	var body := _turned(axis,[[bore,x-10.2],[boss,x-10.2],[boss,x-5.2],[boss+1.1,x-4.1],[39.2,x-4.1],[39.2,x+4.1],
		[boss+1.1,x+4.1],[boss,x+5.2],[boss,x+10.2],[bore,x+10.2],[bore,x-10.2]],72)
	var cuts := []
	var hub := []
	var springs := []
	var keys := []
	var balls := []
	for i in 3:
		var a := i*TAU/3
		var b := Basis(Vector3.RIGHT,a)
		cuts.append([_p(axis,x),b.y,2.7,31.4,40.0])
		hub.append(F.turn([[0,31.4],[2.7,31.4],[2.7,39.15],[2.95,39.15],[2.95,31.2],[0,31.2]],_p(axis,x),b,14))
		var gap := 5.4/45.0
		hub.append(_sector(axis,x-4.1,x+4.1,39.1,43.2,a+gap,a+TAU/3-gap))
		hub.append(_sector(axis,x-10.9,x+10.9,43.0,45.8,a+gap,a+TAU/3-gap))
		var key := BlockHead._drilled(K.rounded_rect(9.4,9.4,1.2),[K.circle(2.35,Vector2.ZERO,20)],4.7)
		keys.append(F.piece(key,_p(axis,x)+b.y*41.4,Basis(b.x,-b.z,b.y)))
		springs.append(F.piece(K.helix(2.02,10.0,7,.55,6),_p(axis,x)+b.y*31.7,b))
		var arc := []
		for j in 7: arc.append([2.5*sin(j*PI/6),-2.5*cos(j*PI/6)])
		arc[0][0]=0.0
		arc[6][0]=0.0
		balls.append(F.turn(arc,_p(axis,x)+b.y*44.1,b,14))
	hub.append(F.piece(F.port_shell(K.merge([body]),cuts)))
	for j in DOGS:
		if j%12==0 or j%12==11: continue
		hub.append(_block(axis,x,TAU*(j+.5)/DOGS,46.8,Vector3(21.6,2.2,3.7)))
	_put(out,prefix+"Hub",hub,DARK)
	_put(out,prefix+"Springs",springs,GROUND)
	_put(out,prefix+"Keys",keys,STEEL)
	_put(out,prefix+"Balls",balls,GROUND)
	# Sleeve with the two rails that carry the fork, 8.4 mm apart.
	var h := SLEEVE_W*.5
	var g := GROOVE_W*.5
	var sleeve := [_turned(axis,[[48.3,x-h],[49.9,x-h],[50.5,x-h+.6],[50.5,x-g-3],[55.4,x-g-3],[56,x-g-2.4],[56,x-g-.6],[55.4,x-g],
		[GROOVE_R,x-g],[50.2,x],[GROOVE_R,x+g],[55.4,x+g],[56,x+g+.6],[56,x+g+2.4],[55.4,x+g+3],[50.5,x+g+3],[50.5,x+h-.6],
		[49.9,x+h],[48.3,x+h],[48.3,x-h]],96)]
	var point := PackedVector2Array([Vector2(-h,0),Vector2(-h+1.9,-1.85),Vector2(h-1.9,-1.85),Vector2(h,0),Vector2(h-1.9,1.85),Vector2(-h+1.9,1.85)])
	var spline := K.extrude(point,2.2)
	for j in DOGS:
		if j%12==0: continue
		var b := Basis(Vector3.RIGHT,TAU*j/DOGS)
		sleeve.append(F.piece(spline,_p(axis,x)+b.y*47.35,Basis(b.x,b.z,-b.y)))
	_put(out,prefix+"Sleeve",sleeve,GROUND)
	var ring:Array = [[408.95,410.3,20.6,23.5],[486.45,488.2,22.3,24.7],[562.05,563.9,15.7,19.0]][index]
	_put(out,prefix+"SnapRing",[_clip(axis,ring[0],ring[1],ring[2],ring[3],.8)],DARK)
	for s in [-1.0,1.0]:
		_cones(out,prefix+("Low" if s<0 else "High"),axis,x,s,index==0)


## One side of a synchronizer. Stations are distances from the hub center.
static func _cones(out:Dictionary,side:String,axis:Vector3,x:float,s:float,dual:bool) -> void:
	# Turned profiles are written for the high side and mirrored with
	# their order reversed so that the surfaces keep facing outward.
	var turned := func(profile:Array,n:=64) -> Array:
		var rows := []
		for v in profile: rows.append([v[0],x+s*v[1]])
		if s<0: rows.reverse()
		return _turned(axis,rows,n)
	var teeth := func(a:float,b:float,root:float) -> Array:
		return _rim(_p(axis,x+s*(a+b)*.5),DOGS,SPLINE_R,root,b-a,0,PI/DOGS,.36,.012,2)
	# Blocker ring. Teeth stand at the gear end, three lugs fill the key slots.
	var blocker := [turned.call([[37.9,5.4],[43,5.4],[43,12.3],[44.7,12.3],[44.7,14.3],[39.6,14.3],[37.9,5.4]]),teeth.call(12.5,14.2,44.5)]
	for j in 3:
		blocker.append(_block(axis,x+s*9.2,TAU*j/3,43.6,Vector3(7.4,1.7,9.6)))
	_put(out,side+"Blocker",blocker,BRONZE)
	if not dual:
		# Fig. 203. The cone, neck and clutch teeth are one ring pressed
		# onto the gear and turn with it.
		_put(out,side+"Dogs",[turned.call([[32,5.0],[37.2,5.0],[38.9,14.9],[38.9,15.1],[45,15.1],[45,18.7],[29.8,18.7],[29.8,10.6],[32,10.6],[32,5.0]]),
			teeth.call(15.2,18.6,44.8)],STEEL)
		return
	# Fig. 204. Reactor ring keyed to the hub, friction cone keyed to the
	# gear and the blocker outside. Three rings, two working cones.
	var reactor := [turned.call([[31.6,4.5],[35.0,4.5],[36.5,14.4],[33.9,14.4],[33.1,7.1],[31.6,7.0],[31.6,4.5]])]
	for j in 3:
		reactor.append(_block(axis,x+s*5.8,TAU*(j+.5)/3,30.2,Vector3(2.5,4.6,11.5)))
	_put(out,side+"Reactor",reactor,STEEL)
	var friction := [turned.call([[35.15,5.2],[37.7,5.2],[39.45,14.3],[36.6,14.3],[35.15,5.2]])]
	for j in 6:
		friction.append(_block(axis,x+s*17.2,TAU*(j+.5)/6,38.2,Vector3(6.4,2.6,8.0)))
	_put(out,side+"FrictionCone",friction,BRONZE)
	# Clutch teeth on the gear, with a slotted plate for those six tabs.
	var dogs := [turned.call([[41.9,15.4],[45,15.4],[45,21.9],[41.9,21.9],[41.9,15.4]]),teeth.call(15.5,18.9,44.8)]
	var holes := []
	for j in 6:
		var slot := K.rounded_rect(4.4,9.0,.6)
		for i in slot.size(): slot[i]=(slot[i]+Vector2(38.2,0)).rotated(TAU*(j+.5)/6)
		holes.append(slot)
	holes.append(K.circle(35.2,Vector2.ZERO,64))
	dogs.append(F.piece(BlockHead._drilled(K.circle(42,Vector2.ZERO,72),holes,.8),_p(axis,x+s*15.9),SECTION))
	_put(out,side+"Dogs",dogs,STEEL)


static func build() -> Dictionary:
	var out := {}
	_shaft(out)
	_gears(out)
	for i in 3: _sync(out,i)
	return out
