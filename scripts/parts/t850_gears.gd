## 2004 PL 21-83 and Figs. 121, 147, 203–204. EDV DDR 2004 catalog
## pp. 251/253 and Modern Performance 04-05 T850 input/output diagrams.
## Axes are parallel to +X. The factory ratios constrain the pitch circles.
## Used gearset eBay 393083201803 and 404483473705, second 393083187452,
## MP 1901/5534 idler plate and the Autowerks T850 cluster photo. End view,
## external shoulders and idler seat compared against user photos 9460–62. Tooth
## counts combine photo estimates and ratio fits. All profiles are fitted.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const IN := Vector3.ZERO
const OUT := Vector3(0,-44,74)
const IDLER := Vector3(0,-54.59603,-32.85592)
const IDLER_TEETH := 39
const IDLER_LOCK_X := 481.8
const ALONG := Basis(Vector3.DOWN,Vector3.RIGHT,Vector3.BACK)
const STEEL := Color("#a2a7aa")
const GROUND := Color("#d6d7cd")
const DARK := Color("#575e64")
const BRONZE := Color("#d19c4d")
const BLACK := Color("#272c30")
const STATIONS := [359,403,423,465,484]
# Nine loose wheels in the takeout photo read approximately 39/45/45/30/38
# and 37/52/34/62 teeth. Complementary counts use PL 21-83 to two decimals.
const PAIRS := [[17,62],[22,45],[30,41],[38,37],[45,34]]
const HELICES := [.43,.52,.59,.59,.51]
const SECTION := Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)
const HUBS := [381,444,505]
const HUB_OD := [82,68,64]


static func _put(out:Dictionary,key:String,parts:Array,c:Color,d:Vector3,metal:=.73) -> void:
	out[key]=[K.merge(parts),c,metal,d*K.MM]


static func _p(axis:Vector3,x:float) -> Vector3:
	return axis+Vector3.RIGHT*x


static func _pull(axis:Vector3,x:float) -> Vector3:
	var lane := Vector3(0,54,-37) if axis==IN else Vector3(0,-48,52)
	if axis==IDLER: lane=Vector3(0,-129,-63)
	return lane+Vector3.RIGHT*((x-342)*.81)


static func _ring(p:Vector3,r:float,R:float,w:float,segments:=40) -> Array:
	var b := minf(.54,minf((R-r)*.28,w*.18))
	var h := w*.5
	return F.turn([[r,-h],[R-b,-h],[R,-h+b],[R,h-b],[R-b,h],[r,h],[r,-h]],p,ALONG,segments)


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


static func _rim(p:Vector3,n:int,r:float,bore:float,w:float,slope:float,phase:float,
		height:=0.82,lash:=.012,max_passes:=6) -> Array:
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


static func _clip(p:Vector3,r:float,clock:float,depth:=1.24) -> Array:
	var a := K.circle(r+2.3,Vector2.ZERO,56,clock+.12,clock+TAU-.12)
	var b := K.circle(r,Vector2.ZERO,56,clock+.12,clock+TAU-.12)
	b.reverse()
	a.append_array(b)
	return F.piece(K.extrude(a,depth),p,Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT))


static func _rollers(p:Vector3,r:float,w:float,n:int,rr:float) -> Array:
	var parts := []
	var pin: ArrayMesh = _ring(Vector3.ZERO,.0,rr,w,10)[0]
	for i in n:
		var radial := Vector3.UP.rotated(Vector3.RIGHT,TAU*i/n)
		# pin is the bare lathe mesh. Restore the shaft axis when placing it.
		parts.append(F.piece(pin,p+r*radial,ALONG))
	for s in [-1,1]:
		parts.append(_ring(p+Vector3.RIGHT*s*(w*.5+.40),r-rr*.8,r+rr*.8,.77,24))
	return parts


# PL 21-71 Figs. 43/44, 21-103. The input runs directly in a
# case-mounted needle bearing. Only the intermediate has a pressed
# front inner race and journal snap ring (PL 21-119/120).
static func _input_needles(out:Dictionary) -> void:
	var p:=_p(IN,326.08)
	var d:=_pull(IN,326.08)
	_put(out,"TInputFrontBearing",[F.turn([[13.65,-10],[26.3,-10],[27,-9.2],
		[27,9.2],[26.3,10],[13.65,10],[13.65,8.45],[17.24,8.45],
		[17.24,-8.45],[13.65,-8.45],[13.65,-10]],p,ALONG,72)],STEEL,d)
	_put(out,"TInputFrontBearingRollers",_rollers(p,15.11,15.25,20,2.03),GROUND,d)


const END_X:=547.10
const END_CLIP_X:=551.12


static func _bearing(out:Dictionary,key:String,axis:Vector3,sealed:bool) -> void:
	var x:=END_X if sealed else 342.0
	var p := _p(axis,x)
	var d := _pull(axis,x)
	var outer := 30.0 if sealed and axis==IN else 27.0
	var land := 16.85 if sealed and axis==IN else 16.1
	var track := outer-3.1
	var roller := (track-land)*.5-.08
	var mid := .5*(land+track)
	var race := [[track,-4.7],[track+.35,-5],[outer-1,-5],[outer,-4]]
	if sealed:
		# The case clip engages the outside of the bearing, independently
		# of the inner snap ring on the end of the shaft. Figs. 56 and 61.
		race.append_array([[outer,3.49],[outer-.94,3.49],[outer-.94,4.55],[outer,4.55]])
		var od_clip:=_clip(_p(axis,END_CLIP_X),outer-.74,.65,.93)
		_put(out,("TInput" if axis==IN else "TIntermediate")+"EndCirclip",[od_clip],DARK,d+Vector3.RIGHT*23)
		# Two recessed seal lips, with the polished race visible on both faces.
		var seals := []
		for side in [-1,1]:
			var b := ALONG if side==1 else Basis(Vector3.UP,Vector3.LEFT,Vector3.BACK)
			seals.append(F.turn([[land+.08,3.91],[track-.08,3.91],[track-.08,4.56],
				[track-.58,4.68],[track-.88,4.47],[land+.85,4.47],
				[land+.56,4.75],[land+.19,4.75],[land+.08,4.5],[land+.08,3.91]],p,b,64))
		_put(out,key+"Seal",seals,Color("#151f2d") if axis==IN else BLACK,d+Vector3.RIGHT*10,.06)
		_put(out,key+"OilBore",[F.turn([[6.34,539],[6.34,547],[6.06,546.8],
			[5.97,540.5],[6.34,539]],axis,ALONG,44)],Color("#141519"),d,.08)
	race.append_array([[outer,4.7],[outer-.28,4.95],[track+.34,4.95],[track,4.52],[track,-4.7]])
	var inner:=F.turn([[13.07,-4.9],[13.4,-5.2],[land-.5,-5.2],[land,-4.7],
		[land,4.2],[land-.3,4.55],[land-.3,4.95],[land-.8,5.2],
		[13.35,5.2],[13.07,4.85],[13.07,-4.9]],p,ALONG,56)
	_put(out,key,[F.turn(race,p,ALONG,72)],STEEL,d)
	_put(out,key+"Inner",[inner],STEEL,d)
	_put(out,key+"Rollers",_rollers(p,mid,5.9 if sealed else 8,13 if roller>4.5 else 15,roller),GROUND,d)


# Sachs K70344-01 and MU72182-1. Share one 17-way clocking and
# 23.8 mm major diameter between the input shaft and the driven hub.
# Straight flank angles, root and running clearance are fitted.
const SPLINES:=17
const INPUT_MAJOR:=23.8


static func clutch_spline(hub:bool) -> ArrayMesh:
	var profile:=PackedVector2Array()
	var rim:=PackedVector2Array()
	var flank:=.29 if hub else .26
	var top:=.17 if hub else .14
	for i in SPLINES:
		for f:float in [-.5,-flank,-top,top,flank]:
			var dir:=Vector2.from_angle((i+f)*TAU/SPLINES)
			var r:=INPUT_MAJOR*.5 if absf(f)<=top else 10.65
			profile.append(dir*(r+(.18 if hub else 0.0)))
			rim.append(dir*(19.2 if hub else 10.46))
	return K.frame_plate(rim,profile,20) if hub else K.frame_plate(profile,rim,29)


# PL 21-104 Fig. 121 / 21-111 Fig. 147. Cross-drill from each
# supported loose gear and synchro hub to the longitudinal oil gallery.
# Match port_shell's tangent polygon at each curved mouth. Radial
# clocking and drill diameters are model fits to the sections.
static func _oil_ways(journal:Array,axis:Vector3,stations:Array) -> Array:
	var tube:=K.merge([journal])
	var walls:=[]
	var radius:=1.5/cos(PI/28)
	for station in stations:
		var at:=_p(axis,station)
		tube=F.port_shell(tube,[[at,Vector3.UP,1.5,-14,14]])
		for side in [-1,1]:
			var outer:=PackedVector3Array()
			var inner:=PackedVector3Array()
			for i in 28:
				var radial:=Vector3.RIGHT.rotated(Vector3.UP,(i+.5)*TAU/28)*radius
				var dz2:=radial.z*radial.z
				outer.append(at+radial+Vector3.UP*side*sqrt(169-dz2))
				inner.append(at+radial+Vector3.UP*side*sqrt(9-dz2))
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			BlockHead._strip(st,outer,inner)
			walls.append(F.piece(K._finish(st)))
	walls.append(F.piece(tube))
	return walls


static func _shaft(out:Dictionary) -> void:
	# Splines stop just behind the clutch boss. Relief, polished bearing
	# journal and thickened shoulder occupy the long neck ahead of first.
	var journal := F.turn([[0,245],[9.7,245],[10.52,246.3],[10.52,275.8],
		[10.45,276.2],[10.45,280],[10.8,281],[12.1,282],[12.4,283],
		[12.4,308],[12.1,308.6],[12.1,310.2],[13,311],[13,348.7],[14.7,349.3],[15.4,350.2],[15.4,367],
		[14.2,368],[14.2,392],[15.5,393.5],[15.5,410],[13,412.4],
		[13,493],[12.7,494],[12.7,502],[13,502.5],[13,552.35],[12.52,552.35],
		[12.52,553.13],[13,553.13],[12.6,553.32],[8.4,553.32],[7,551.6],[7,548.2],[6.4,547.5],[6.4,538],[3,536],
		[3,413],[0,411]],IN,ALONG,56)
	var drive:=_oil_ways(journal,IN,[423,444,465])
	drive.append(F.piece(clutch_spline(false),_p(IN,261.25),Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)))
	_put(out,"TInputShaft",drive,STEEL,_pull(IN,342))
	var secondary := F.turn([[3,316],[11.9,316],[13,317],[13,347.3],
		[12.55,347.3],[12.55,348.7],[13,348.7],[13,552.35],[12.52,552.35],
		[12.52,553.13],[13,553.13],[12.6,553.32],[9.3,553.32],[8.65,552.5],
		[8.65,550.2],[7.1,549.7],[6.4,548.9],[6.4,539],[3,537],[3,316]],OUT,ALONG,52)
	_put(out,"TIntermediateShaft",_oil_ways(secondary,OUT,[359,381,403,484,505,526]),STEEL,_pull(OUT,342))
	var theta := atan2(131.0,2.0)
	_put(out,"TIntermediatePinion",[_rim(_p(OUT,326),17,sqrt(17165.0)*17/77,13,18,.32,theta)],
		GROUND,_pull(OUT,342))
	for axis in [IN,OUT]:
		var name := "TInput" if axis==IN else "TIntermediate"
		_bearing(out,name+"EndBearing",axis,true)
		_put(out,name+"ShaftSnapRing",[_clip(_p(axis,552.74),12.65,.6,.70)],DARK,_pull(axis,556))
	_input_needles(out)
	_bearing(out,"TIntermediateFrontBearing",OUT,false)
	_put(out,"TIntermediateFrontCirclip",[_clip(_p(OUT,348),12.68,.3)],DARK,_pull(OUT,348))
	# PL Fig. 147 no. 13 and Fig. 198 no. 4. Thrust washer between
	# reverse and the sealed bearing, not the bearing's retaining ring.
	_put(out,"TIntermediateReverseThrust",[_ring(_p(OUT,540.9),13.1,20.25,1.9,48)],GROUND,_pull(OUT,540))
	var web := [F.turn([[13,-17.1],[28.4,-17.1],[28.4,-15.2],
		[27.9,-14.6],[26.2,-13.9],[25.1,-12.9],[24.3,-11.5],
		[23.8,-9.6],[23.8,9.6],[24.3,11.5],[25.1,12.9],[26.2,13.9],
		[27.9,14.6],[28.4,15.2],[28.4,17.1],[13,17.1],[13,-17.1]],_p(OUT,444),ALONG,64)]
	_put(out,"TIntermediateClusterWeb",web,STEEL,_pull(OUT,444))
	_put(out,"TIntermediateClusterSnapRing",[_clip(_p(OUT,473.5),13,1.4)],DARK,_pull(OUT,474)+Vector3.BACK*26)
	_put(out,"TInputThirdThrust",[_ring(_p(IN,413),13,21,1.6)],GROUND,_pull(IN,412))
	_put(out,"TIntermediateFirstThrust",[_ring(_p(OUT,349.8),13,23,1.4)],GROUND,_pull(OUT,350))
	_put(out,"TIntermediateFifthThrust",[_ring(_p(OUT,475),13,20,1)],GROUND,_pull(OUT,475))
	var nut := [F.piece(BlockHead._drilled(K.circle(20,Vector2.ZERO,6),
		[K.circle(13.08,Vector2.ZERO,40)],9),_p(IN,498),SECTION),_ring(_p(IN,493),13.08,22,1,48)]
	# Four punch impressions on the formed collar (PL Fig. 146).
	var lip:=[K.circle(13.08,Vector2.ZERO,52)]
	for i in 4:
		var v:=Vector2.from_angle(i*PI/2)*14.55
		lip.append(K.circle(1,v,16))
		nut.append(F.turn([[0,0],[1,0],[1.04,.25],[.92,1.24],[.43,.68],[0,.68]],
			Vector3(502.5,v.x,v.y),ALONG,16))
	nut.append(F.piece(BlockHead._drilled(K.circle(15.94,Vector2.ZERO,52),lip,1.2),_p(IN,503.1),SECTION))
	_put(out,"TInputFifthStakeNut",nut,GROUND,_pull(IN,499))


## 1st and 2nd speed gears receive the three reactor tabs in alternating
## pockets. Recess the pocket floor into the side facing the synchronizer.
static func _web(p:Vector3,bore:float,rim:float,side:float,pockets:bool) -> Array:
	var normal := Vector3.RIGHT*side
	var parts := []
	if pockets:
		# Six blind drive slots, the flat bottom is integral with the wheel.
		parts.append(_ring(p-normal*2.4,bore,rim+.04,4.4,48))
		parts.append(_ring(p+normal*3.55,bore,23.7,7.5,48))
		parts.append(_ring(p+normal*3.4,30.0,34.5,7.2,48))
		parts.append(_ring(p+normal*2.0,34.5,rim+.04,4.4,48))
		for i in 6:
			var theta := TAU*i/6
			var a := theta+.14
			var b := theta+TAU/6-.14
			var sector := K.circle(30,Vector2.ZERO,8,a,b)
			var inside := K.circle(23.7,Vector2.ZERO,8,a,b)
			inside.reverse()
			sector.append_array(inside)
			parts.append(F.piece(K.extrude(sector,7.2),p+normal*3.4,SECTION))
	else:
		var land := minf(bore+4,rim-3)
		var outer := minf(land+1.5,rim-1.2)
		# Turned recess on each web, raised bearing boss and tapered shoulder.
		parts.append(F.turn([[bore,-7.6],[land-.6,-7.6],[land,-7.0],[land,-5.2],
			[outer,-4.15],[rim-1,-4.15],[rim,-5.25],[rim,-6.8],[rim+.25,-6.8],
			[rim+.25,6.8],[rim,6.8],[rim,5.25],[rim-1,4.15],[outer,4.15],
			[land,5.2],[land,7],[land-.6,7.6],[bore,7.6],[bore,-7.6]],p,ALONG,56))
	return parts


static func _gears(out:Dictionary) -> void:
	for j in 5:
		var pair:Array = PAIRS[j]
		var x:float = STATIONS[j]
		var pitch := OUT.length()/float(pair[0]+pair[1])
		for axis in [IN,OUT]:
			var input:bool = axis==IN
			var n:int = pair[0 if input else 1]
			var radius := pitch*n
			var name := ("TInputGear" if input else "TIntermediateGear")+str(j+1)
			var phase := atan2(OUT.z,OUT.y)+(0.0 if input else PI+PI/n)
			var p := _p(axis,x)
			var free:bool = input==(j==2 or j==3)
			var bore := 17.0 if free else (14.0 if input and j<2 else 13.0)
			var body := []
			var disc := radius-pitch*4.15
			if disc>bore+7:
				body.append_array(_web(p,bore,disc,1 if j%2==0 else -1,free and j<2))
			else: disc=bore
			# The engine scene is reflected about X at display time.
			var helix:float = HELICES[j]*(-1 if input else 1)
			body.append(_rim(p,n,radius,disc,16,helix,phase))
			_put(out,name,body,STEEL,_pull(axis,x))
			if free: _put(out,name+"Needles",_rollers(p,15,13,22,1.94),GROUND,_pull(axis,x)-Vector3.RIGHT*12)
	_reverse(out)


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
	return F.piece(K._finish(st))


static func _reverse(out:Dictionary) -> void:
	var a := atan2(IDLER.z,IDLER.y)
	var b := atan2(OUT.z-IDLER.z,OUT.y-IDLER.y)
	var idler_phase := a+PI+PI/IDLER_TEETH
	# The two angular offsets at the second pitch contact sum to a half pitch.
	var driven := b+PI-(PI-(b-idler_phase)*IDLER_TEETH)/52.0
	var pitch := IDLER.length()/(15+IDLER_TEETH)
	# Widen the integral reverse pinion without disturbing the common
	# meshing plane. Its teeth and the driven wheel share the same hand.
	var pin := _rim(_p(IN,524.5),15,15*pitch,13,29,.36,a-1.5*.36/(15*pitch))
	_put(out,"TInputReversePinion",[pin],STEEL,_pull(IN,526))
	var p := _p(IDLER,526)
	# Flat outer face and counterbored washer pocket. The idler turns
	# around the fixed shaft and the loose caged needles.
	var idler := [F.turn([[15,-7.8],[20,-7.8],[20.8,-7],[21.4,-5.3],
		[39,-5.3],[40.2,-7.8],[IDLER_TEETH*pitch-4.9,-7.8],
		[IDLER_TEETH*pitch-4.9,7.7],[20.4,7.7],[19,6.4],[19,5.8],
		[15,5.8],[15,-7.8]],p,ALONG,72)]
	idler.append(_rim(p,IDLER_TEETH,IDLER_TEETH*pitch,IDLER_TEETH*pitch-5,16,-.36,idler_phase))
	_put(out,"TReverseIdler",idler,GROUND,_pull(IDLER,526))
	var stem := [F.turn([[0,475],[9.8,475],[11,476.2],[11,543.5],[10.5,543.9],
		[10.5,545.4],[11,545.8],[11,549],[10.2,549.8],[0,549.8]],
		IDLER,ALONG,48),_ring(_p(IDLER,517),11,16,1.75),
		_ring(_p(IDLER,543.31),11.05,14.99,.35,48)]
	# Extend the fixed end into the main case. Leave the blind cross
	# bore visible on the withdrawn shaft, independent of the rollers.
	var cut:=[[IDLER+Vector3.RIGHT*IDLER_LOCK_X,Vector3.FORWARD,5.18,-6.35,13]]
	stem[0]=F.piece(F.port_shell(K.merge([stem[0]]),cut))
	stem.append(_lock_bore())
	_put(out,"TReverseIdlerShaft",stem,DARK,_pull(IDLER,501))
	var washer := [_ring(_p(IDLER,533.9),11.05,18.6,1.92,56),
		_ring(_p(IDLER,539),11.05,14.85,8.1,56),
		_clip(_p(IDLER,544.65),10.65,2.45)]
	for ear in [2.27,2.63]:
		var at := _p(IDLER,544.65)+Vector3.UP.rotated(Vector3.RIGHT,ear)*13.43
		washer.append(_ring(at,.67,1.54,1.3,18))
	_put(out,"TReverseIdlerRetainer",washer,GROUND,_pull(IDLER,551))
	_put(out,"TReverseIdlerNeedles",_rollers(_p(IDLER,525),13,11.8,18,1.94),GROUND,_pull(IDLER,516))
	var gear := _p(OUT,526)
	var reverse := [F.turn([[17,-7.6],[26,-7.6],[27.4,-6.4],[28.5,-5.65],
		[51,-5.65],[53,-6.7],[54,-7.8],[52*pitch-4.9,-7.8],
		[52*pitch-4.9,7.8],[51.2,7.8],[50.4,6.55],[50.4,5.3],
		[34,5.3],[32,5.7],[31,6.2],[30,7.4],[29,9.6],
		[28,11.5],[21,11.5],[20.6,13.9],[17,13.9],[17,-7.6]],gear,ALONG,72)]
	reverse.append(_rim(gear,52,52*pitch,52*pitch-5,16,.36,driven))
	_put(out,"TIntermediateReverse",reverse,STEEL,_pull(OUT,526))
	_put(out,"TIntermediateReverseNeedles",_rollers(gear,15,13,22,1.94),GROUND,_pull(OUT,516))


static func _sync(out:Dictionary,index:int) -> void:
	var prefix:String = ["TSync12","TSync34","TSync5R"][index]
	var axis := IN if index==1 else OUT
	var x:float = HUBS[index]
	var p := _p(axis,x)
	var d := _pull(axis,x)
	var r:float = HUB_OD[index]*.5
	var h:float = r-7
	# Slotted hub, three 120 degree pockets around the radial keys.
	var hub := [_ring(p,13,16,11)]
	var springs := []
	var keys := []
	var balls := []
	for i in 3:
		var a := i*TAU/3
		var b := Basis(Vector3.RIGHT,a)
		var poly := K.circle(h-1,Vector2.ZERO,22,a+.175,a+TAU/3-.175)
		var inner := K.circle(15.9,Vector2.ZERO,22,a+.25,a+TAU/3-.25)
		inner.reverse()
		poly.append_array(inner)
		hub.append(F.piece(K.extrude(poly,10),p,Basis(Vector3.UP,Vector3.BACK,Vector3.RIGHT)))
		var key := p+b.y*(h-4.5)
		keys.append(F.plate(10.1,3.5,1,5,key,b))
		var spring := K.helix(1.65,h-22.9,4,.52,6)
		springs.append(F.piece(spring,p+b.y*16.4,b))
		var section := K.circle(1.65,Vector2.ZERO,12,-PI/2,PI/2)
		section[0].x=0
		section[-1].x=0
		balls.append(F.piece(K.lathe(section,12),p+b.y*(h-1.25),b))
	# Hub splines share the pitch of the sleeve. Leave three key openings.
	for j in 36:
		if j%12==0 or j%12==11: continue
		var b := Basis(Vector3.RIGHT,TAU*(j+.5)/36)
		hub.append(F.piece(K.box(Vector3(9.3,1.4,1.75)),p+b.y*(h-.69),b))
	_put(out,prefix+"Hub",hub,DARK,d)
	_put(out,prefix+"Springs",springs,GROUND,d+Vector3.RIGHT*4)
	_put(out,prefix+"Keys",keys,STEEL,d+Vector3.RIGHT*11)
	_put(out,prefix+"Balls",balls,GROUND,d+Vector3.RIGHT*15)
	var sleeve := [F.turn([[h+.5,-6],[r-.7,-6],[r,-5.3],[r,-4],[r-3,-3.5],
		[r-3,-2.8],[r-3.25,-2.55],[r-3.25,2.55],[r-3,2.8],[r-3,3.5],
		[r,4],[r,5.3],[r-.7,6],[h+.5,6],[h+.5,-6]],p,ALONG,60)]
	# Internal sleeve teeth interrupt the annulus at each key pocket.
	var chamfer := PackedVector2Array([Vector2(-5.76,0),Vector2(-4.95,-.75),
		Vector2(4.95,-.75),Vector2(5.76,0),Vector2(4.95,.75),Vector2(-4.95,.75)])
	var spline := K.extrude(chamfer,1.36)
	for j in 36:
		if j%12==0: continue
		var b := Basis(Vector3.RIGHT,TAU*j/36)
		sleeve.append(F.piece(spline,p+b.y*(h-.14),Basis(b.x,b.z,-b.y)))
	_put(out,prefix+"Sleeve",sleeve,GROUND,d+Vector3.RIGHT*21)
	_put(out,prefix+"SnapRing",[_clip(_p(p,6.2),13,.8)],DARK,d-Vector3.RIGHT*7)
	for direction in [-1.0,1.0]:
		var side:String = prefix+("Low" if direction<0 else "High")
		var dir:Vector3 = Vector3.RIGHT*direction
		var c:Vector3 = p+dir*8.3
		var shift:Vector3 = d+dir*29
		var dogs:float = h-.68
		var inner := dogs-3.0
		var blocker := [_rim(c,36,dogs,inner,3.2,0,PI/36,.54)]
		for j in 3:
			var b := Basis(Vector3.RIGHT,TAU*j/3)
			blocker.append(F.piece(K.box(Vector3(2.1,1.6,4.4)),c-dir*2.6+b.y*(inner+1),b))
		_put(out,side+"Blocker",blocker,BRONZE,shift)
		var length:float = 4.0 if index==0 else 3.0
		var mid:Vector3 = p+dir*(10+length*.5)
		var teeth := [_rim(mid,36,dogs,inner,length,0,PI/36,.54)]
		var cone_r:float = inner-1.45
		var basis := ALONG if direction>0 else Basis(Vector3.UP,Vector3.LEFT,Vector3.BACK)
		if index==0:
			# Concentric tapered rings. Reactor lugs engage the free gear pockets.
			var reactor := [F.turn([[25.2,6.4],[26.4,6.4],[27.3,13.6],
				[26.1,13.6],[25.2,6.4]],p,basis,48)]
			for j in 6:
				var b := Basis(Vector3.RIGHT,TAU*j/6)
				reactor.append(F.piece(K.box(Vector3(5.5,1.4,4.3)),p+dir*16.15+b.y*26.7,b))
			_put(out,side+"Reactor",reactor,STEEL,shift+dir*6)
			var friction := [F.turn([[26.55,6.4],[27.55,6.4],[28.45,13.6],[27.45,13.6],
				[26.55,6.4]],p,basis,48)]
			_put(out,side+"FrictionCone",friction,BRONZE,shift+dir*12)
		# The dogs are part of the gear, with a turned shoulder joining its web.
		var neck := 14.7 if index==0 else 17.2
		var cone := F.turn([[cone_r-.84,6.7],[cone_r+.45,6.7],[inner,10],[inner,12.9],
			[inner+.72,13.0],[inner+.72,neck],[cone_r,neck],[cone_r-.84,6.7]],p,basis,48)
		teeth.append(cone)
		_put(out,side+"Dogs",teeth,STEEL,shift+dir*18)


static func build() -> Dictionary:
	var out := {}
	_shaft(out)
	_gears(out)
	for i in 3: _sync(out,i)
	return out
