## 2004 PL/SRT-4 2.4 turbo, Group 3, Figs 2/3/17, 33-45 and 48-55.
## Equal CV center spans, solid bars, no 2.0L tuned mass. Used OE LH
## eBay 313609332505 shows the three-lobed housing, folds and retainer hole.
## CARDONE 66-3421/3422 and GSP NCV12569 replacement references for counts
## and dimensions. Plunge, track profiles, cup depths and offsets are fits.
## Inner tripods and outer six-ball Rzeppas shown at zero steering angle.
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Q = preload("res://scripts/parts/t850_quaife.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const Fit = preload("res://scripts/parts/t850_fit.gd")
static var AXIS := Fit.axis(Vector3(0,Q.C.y,Q.C.z))
const LEFT_TIP := 316.6
const RIGHT_FACE := -148.0
const LEFT_COMPRESSED := 592.14
const RIGHT_COMPRESSED := 525.46
const PLUNGE := 14.0 # mm extended from catalog compressed condition
const SPAN := 344.0
const ABS_TEETH := 46
const OUTER_SPLINES := 26
const INPUT_SPLINES := 32
const BAR_RADIUS := 13.5
const LEFT_DEPTH := 144.0
const RIGHT_DEPTH := LEFT_DEPTH - (LEFT_COMPRESSED-RIGHT_COMPRESSED)
const STUB_END := LEFT_COMPRESSED + PLUNGE - LEFT_DEPTH - SPAN
const TULIP := Color("#534e4b")
const BOOT := Color("#23252a")
const STEEL := Color("#919697")
const GROUND := Color("#c4c5c1")
const PHOSPHATE := Color("#56575a")
const TRACK_R := 28.5
const BALL_R := 8.6
const NECK := 16.75

# All common profiles run towards the wheel along local +X. Bake the
# passenger half turn into its mesh to keep the animation axis identical.
static func _part(parent:Node3D, left:bool, id:String, pieces:Array, tint:Color, metal:=.72, rough:=.4) -> void:
	var out := MeshInstance3D.new()
	var depth := LEFT_TIP+LEFT_DEPTH if left else RIGHT_FACE-RIGHT_DEPTH
	var is_outer := id.begins_with("Outer")
	if is_outer: depth += SPAN if left else -SPAN
	if not left:
		var flip := Transform3D(Basis(-X,-Y,Z),Vector3.ZERO)
		for piece in pieces: piece[1] = flip * piece[1]
	out.name = ("LeftAxle" if left else "RightAxle") + id
	out.mesh = K.merge(pieces)
	out.position = (AXIS+X*depth)*K.MM
	out.material_override = EngineMaterial.make(tint,metal,rough)
	out.set_meta("opaque_mat",out.material_override)
	out.set_meta("explode",X*(.78 if left else -.54))
	out.set_meta("axle_side","left" if left else "right")
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(out)


static func _turn(profile:Array, at:=0.0, sides:=48) -> Array:
	return F.turn(profile,X*at,Q.AX,sides)


static func _teeth(n:int,minor:float,major:float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for j in 4*n:
		p.append(Vector2.from_angle(j*TAU/(4*n))*(major if j%4 in [1,2] else minor))
	return p


static func _spline(n:int,r0:float,r1:float,a:float,b:float) -> Array:
	return F.piece(K.extrude(_teeth(n,r0,r1),b-a),X*((a+b)*.5),Q.FACE)


# Return the radial bounds of a longitudinal ball groove. A negative
# direction selects the convex star inner edge instead of the bell race.
static func _track(a:float, base:float, direction:float) -> float:
	var phi := wrapf(a+PI/6,0,PI/3)-PI/6
	var d := (BALL_R+.25)**2 - (TRACK_R*sin(phi))**2
	if d<=0: return base
	var r := TRACK_R*cos(phi)+direction*sqrt(d)
	return maxf(r,base) if direction>0 else minf(r,base)


# Hollow closed annuli, lofted with corresponding angles at every station.
# The three open channels clear the complete tripod roller travel. The
# outer race and star are scalloped at the six actual ball positions.
enum Section { ROUND, LOBES, TRIPOD, BELL, STAR, BROACH }
static func _shell(stations:Array, count:=96) -> Array:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var prev := PackedVector3Array()
	for row in stations:
		var ring := PackedVector3Array()
		for j in count:
			var a := j*TAU/count
			var r:float = row[0]
			if row.size()>2:
				match row[2]:
					Section.LOBES:
						# Recessed flats between the three ways.
						var delta := absf(wrapf(a+PI/3,0,2*PI/3)-PI/3)
						r -= row[3]*smoothstep(.28,.78,delta)
					Section.TRIPOD:
						var delta := absf(wrapf(a+PI/3,0,2*PI/3)-PI/3)
						r = minf(r,maxf(21.8,11.98/maxf(.01,sin(delta))))
					Section.BELL:
						r = _track(a,r,1)
					Section.STAR:
						r = _track(a,r,-1)
					Section.BROACH:
						if j%4 in [1,2]: r += 1.05
			ring.append(Vector3(row[1],r*cos(a),r*sin(a)))
		if not prev.is_empty():
			# Terminate a blind bore with a fan, omitting the zero-area
			# triangles that a regular strip would put on the centerline.
			if ring[0] == ring[1] or prev[0] == prev[1]:
				for j in count:
					var k := (j+1)%count
					if ring[0] != ring[1]:
						st.add_vertex(prev[0]*K.MM)
						st.add_vertex(ring[j]*K.MM)
						st.add_vertex(ring[k]*K.MM)
					elif prev[0] != prev[1]:
						st.add_vertex(prev[j]*K.MM)
						st.add_vertex(ring[0]*K.MM)
						st.add_vertex(prev[k]*K.MM)
			else:
				BlockHead._strip(st,prev,ring)
		prev = ring
	return F.piece(K._finish(st))


static func _stub(parent:Node3D,left:bool) -> void:
	var parts := []
	if left:
		# Side gear centered at X342. The tip stops short of the spring cup.
		# The service ring compresses inside the side-gear broach. The
		# short pilot and groove stay on the shaft when it is withdrawn.
		parts.append(_turn([[0,0],[11.9,0],[12.6,.7],[12.6,1.3],[11,1.5],
				[11,3.5],[12.6,3.7],[12.6,4],[0,4]],-LEFT_DEPTH,32))
		var clip := PackedVector3Array()
		for j in 36: clip.append(X*(2.5-LEFT_DEPTH)+Y.rotated(X,.12+j*(TAU-.24)/35)*11.92)
		parts.append(F.piece(K.tube(clip,.8,8)))
		parts.append(F.piece(K.extrude(Q.side_profile(true),21),X*(14.5-LEFT_DEPTH),Q.FACE))
		parts.append(_turn([[0,-119],[13,-119],[13.6,-118],[13.6,-82],
				[15,-80],[15,-79],[19.1,-78],[19.90,-77],[19.90,-63],
				[20.8,-62],[22,-60],[22,-55],[0,-55]]))
	else:
		# Female coupling. Undo the passenger half turn for the socket only
		# so the spline flanks line up with the intermediate even at rest.
		var r := _teeth(INPUT_SPLINES,14.8,16.15)
		parts.append(F.piece(K.frame_plate(K.circle(21,Vector2.ZERO,r.size()),r,34),
				X*(20-RIGHT_DEPTH),Basis(-X,-Y,Z)*Q.FACE))
		parts.append(_turn([[17,0],[20,0],[21,1],[21,3],[16.3,3],[16.3,1],[17,0]],-RIGHT_DEPTH))
		parts.append(_turn([[16.3,37],[21,37],[21,46],[16.3,46],[16.3,37]],-RIGHT_DEPTH))
	_part(parent,left,"InnerStub",parts,STEEL)


static func _tripod(parent:Node3D,left:bool) -> void:
	_stub(parent,left)
	var bore := 0.0 if left else 21.15
	var shell := [[bore,-55],[22,-55],[30,-52,Section.LOBES,3.0],
				[39,-46,Section.LOBES,6.0],[41,-43,Section.LOBES,6.2],
				[41,3,Section.LOBES,6.2],[41,8],[41,14],[40.3,14],[40.3,18],
				[41,18],[41,23],[40,24],[37.5,24,Section.TRIPOD],
				[36.8,22,Section.TRIPOD],[36.8,-28,Section.TRIPOD]]
	if left:
		shell.append_array([[0,-28],[0,-55]])
	else:
		shell.append_array([[0,-28],[0,46-RIGHT_DEPTH],[bore,46-RIGHT_DEPTH],[bore,-55]])
	_part(parent,left,"InnerCup",[_shell(shell)],TULIP,.52,.53)
	var spider := [_shell([[11.65,-11,Section.BROACH],[17,-11],[19,-9],[19,9],[17,11],
			[11.65,11,Section.BROACH],[11.65,-11,Section.BROACH]])]
	var rollers := []
	for j in 3:
		var b := Basis(X,j*TAU/3)
		spider.append(F.turn([[0,15],[8,15],[8,18],[6.4,20],[6.4,34.5],[5.5,35],[0,35]],Vector3.ZERO,b,24))
		rollers.append(F.turn([[7.96,20.2],[10,20.2],[11.2,21.6],[11.45,24],
				[11.45,31],[10.8,33],[9.8,34],[7.96,34],[7.96,20.2]],Vector3.ZERO,b,28))
		for k in 26:
			var pivot := b*(Y*20.55+X.rotated(Y,k*TAU/26)*7.17)
			rollers.append(F.turn([[0,0],[.72,0],[.72,13.7],[0,13.7]],pivot,b,7))
	_part(parent,left,"InnerSpider",spider,STEEL)
	_part(parent,left,"InnerRollers",rollers,GROUND,.83,.27)


static func _bar(parent:Node3D,left:bool) -> void:
	# Broach and shaft use the same angular datum. Spring clips seat on
	# turned lands beyond the broaches. The bar is solid between boots.
	var parts := []
	for end in [0.0,SPAN]:
		var tooth := PackedVector2Array()
		for j in 96:
			var a := j*TAU/96
			var r := 12.55 if j%4 in [1,2] else 11.5
			tooth.append(Vector2(cos(a),sin(a))*r)
		parts.append(F.piece(K.extrude(tooth,23),X*end,Basis(Y,Z,X)))
		var dir := -1 if end==0 else 1
		parts.append(_turn([[0,11.5*dir],[11.2,11.5*dir],[11.2,13.3*dir],[12.2,13.3*dir],
				[12.2,15.0*dir],[11.4,15.5*dir],[0,15.5*dir]],end,32))
		var clip := PackedVector3Array()
		for j in 29: clip.append(X*(end+dir*12.4)+Y.rotated(X,.14+j*(TAU-.28)/28)*12.15)
		parts.append(F.piece(K.tube(clip,.82,8)))
	var profile := [[0,11.5],[12.55,11.5],[12.55,16],[BAR_RADIUS,20]]
	for seat in [109.0,SPAN-99.0]:
		profile.append_array([[BAR_RADIUS,seat-9],[14,seat-8],[14,seat-7],[13.35,seat-6],
				[13.35,seat+6],[14,seat+7],[14,seat+8],[BAR_RADIUS,seat+9]])
	profile.append_array([[BAR_RADIUS,SPAN-20],[12.55,SPAN-16],[12.55,SPAN-11.5],[0,SPAN-11.5]])
	parts.append(_turn(profile,0,36))
	_part(parent,left,"Bar",parts,PHOSPHATE,.64,.51)


# Tapered bellows with an open center, molded lip, large and small
# crimp bands. Inner edge-to-edge length 107 mm (Hytrel, Fig. 40).
static func _boot(parent:Node3D,left:bool,inner:bool) -> void:
	var pre := "Inner" if inner else "Outer"
	var start := 9.0 if inner else 5.0
	var neck := 109.0 if inner else 99.0
	var rad := 44.5 if inner else 47.5
	var sense := 1.0 if inner else -1.0
	var profile := [[rad-3.29,0],[rad-.4,0],[rad+.3,1],[rad+.3,2.3],[rad,2.6],
			[rad,12],[rad+.45,12.4],[rad+.45,15.5],[rad,16.7]]
	if inner:
		profile.append_array([[30,21],[29.5,23],[40.6,28.5],[41,31],[40.5,32.5],
			[25,38.5],[25,40.8],[35,46],[35,48.5],[34,49.5],[21,55],[21,57],
			[30,62.5],[30,64.5],[29,66],[18.5,71],[18.5,73],[25,77.5],[25,79.5],[24,80.5]])
	else:
		profile.append_array([[32,21],[32,23],[47,28.5],[48,30.5],[47.5,33],
			[28,40.5],[28,43],[42,48.5],[42.5,51],[41,53],[23,60],[23,62],
			[30,67],[30,69.5],[28,71]])
	var length := neck+7-start
	profile.append_array([[NECK,length-15],[NECK+.5,length-13],[NECK,length-12],[NECK,length-2],
			[NECK+.35,length-1.5],[NECK+.35,length],[14.19,length],[13.50,length-1.1],
			[13.50,length-12.9],[14.19,length-14]])
	# The reverse profile traces the inside of each convolution.
	for j in range(profile.size()-11,7,-1):
		profile.append([profile[j][0]-2.25,profile[j][1]])
	profile.append_array([[rad-3.29,16],[rad-3.29,8.6],[rad-3.75,8],[rad-3.75,5.9],[rad-3.29,5.4],[rad-3.29,0]])
	for row in profile: row[1] = (row[1]+start)*sense
	_part(parent,left,pre+"Boot",[_turn(profile)],BOOT,.025,.57)
	var bands := []
	for spec in [[start+7.25,rad,9.2],[neck,NECK,8.3]]:
		var at:float = spec[0]*sense
		var r:float = spec[1]+.095
		var w:float = spec[2]*.5
		bands.append(_turn([[r,-w],[r+.56,-w],[r+.72,-w+.2],[r+.72,w-.2],[r+.56,w],[r,w],[r,-w]],at))
		# Flattened ear with two pressed pawls along the strap.
		var b := Basis(X,.7 if r>30 else 1.4)
		bands.append(F.plate(2*w,11,.8,.8,X*at+b.y*(r+1.1),b*F.FLAT))
		for z in [-3,2]:
			bands.append(F.plate(w,2,.38,1.1,X*at+b.y*(r+1.9)+b.z*z,b*F.FLAT))
	_part(parent,left,pre+"Bands",bands,GROUND,.76,.34)


static func _rzeppa(parent:Node3D,left:bool) -> void:
	var bell := _shell([[33.5,-19,Section.BELL],[43,-19],[44,-18],[44,-14],[43.5,-13.8],
			[43.5,-9],[44,-8.8],[44,6],[42.1,6],[42.1,18],[40,21],[36,26],[25,32],
			[20,36],[19,36],[19,17],[32.6,17,Section.BELL],[32.6,-18,Section.BELL],[33.5,-19,Section.BELL]])
	# A solid neck closes the back of the bell behind the CV star.
	var web := _turn([[0,17],[19,17],[19,36],[0,36]])
	_part(parent,left,"OuterBell",[bell,web],TULIP,.6,.46)
	var star := _shell([[11.65,-11,Section.BROACH],[22,-11,Section.STAR],[24,-9,Section.STAR],
			[24.7,-6,Section.STAR],[24.7,6,Section.STAR],[24,9,Section.STAR],[22,11,Section.STAR],
			[11.65,11,Section.BROACH],[11.65,-11,Section.BROACH]])
	_part(parent,left,"OuterStar",[star],STEEL)
	var cage := []
	var balls := []
	for signum in [-1,1]:
		cage.append(_turn([[25.3,8.9*signum],[30.5,8.9*signum],[29.6,12.2*signum],
				[28.3,13.2*signum],[25.3,13.2*signum],[25.3,8.9*signum]]))
	for i in 6:
		var theta := i*TAU/6
		var arc := K.circle(31.7,Vector2.ZERO,5,theta+.34,theta+PI/3-.34)
		arc.append_array(K.circle(25.5,Vector2.ZERO,5,theta+PI/3-.34,theta+.34))
		cage.append(F.piece(K.extrude(arc,17.8),Vector3.ZERO,Basis(Y,Z,X)))
		var meridian := K.circle(BALL_R,Vector2.ZERO,10,-PI*.5,PI*.5)
		meridian[0] = Vector2(0,-BALL_R)
		meridian[-1] = Vector2(0,BALL_R)
		balls.append(F.piece(K.lathe(meridian,16),Y.rotated(X,theta)*TRACK_R))
	_part(parent,left,"OuterCage",cage,PHOSPHATE)
	_part(parent,left,"OuterBalls",balls,GROUND,.82,.24)
	var teeth := _teeth(ABS_TEETH,44.6,47.4)
	var ring := K.frame_plate(teeth,K.circle(42.25,Vector2.ZERO,teeth.size()),11.6)
	_part(parent,left,"OuterToneRing",[F.piece(ring,X*12,Q.FACE)],STEEL,.64,.41)


# Stud, cotter drilling, hub nut, wave washer and castellated lock cap
# following PL Fig. 3. Only the projecting thread is shown in full relief.
static func _hub_end(parent:Node3D,left:bool) -> void:
	var shoulder := _turn([[0,36],[18.5,36],[18.5,39],[16.4,40],[14.5,41],[0,41]])
	var stub := _turn([[0,78],[12.5,78],[11,80],[10.5,82],[10.5,STUB_END-1.4],[9.4,STUB_END],[0,STUB_END]])
	var pin_x := STUB_END-6
	var drill := F.port_shell(K.merge([stub]),[[X*pin_x,Y,1.95,-14.0,14.0]])
	var bore := K.tube(PackedVector3Array([X*pin_x-Y*10.45,X*pin_x+Y*10.45]),1.95,28,false)
	var parts := [shoulder,_spline(OUTER_SPLINES,12.9,14.3,41,78),F.piece(drill),F.piece(bore)]
	parts.append(F.piece(K.helix(10.5,7.5,5,1.0,5),X*82,Q.AX))
	parts.append(F.piece(K.helix(10.5,3,2,1.0,5),X*106.5,Q.AX))
	_part(parent,left,"OuterStub",parts,STEEL,.79,.35)
	var washer := _turn([[11.2,87],[20,87],[20,89.6],[11.2,89.6],[11.2,87]])
	var hex := 16.0/cos(PI/6)
	var nut := _turn([[12.8,89.6],[16.3,89.6],[hex,91],[hex,103],[16.3,104.6],[12.8,104.6],[12.8,89.6]],0,6)
	_part(parent,left,"OuterNut",[washer,nut],GROUND)
	var lock := [_turn([[11,104.6],[17,104.6],[17,105.8],[11,105.8],[11,104.6]]),
			_turn([[11.5,105.8],[18.8,105.8],[18.8,107.1],[11.5,107.1],[11.5,105.8]])]
	for j in 12:
		var a := (j+.5)*TAU/12
		var arc := K.circle(18.8,Vector2.ZERO,4,a-.135,a+.135)
		arc.append_array(K.circle(17.5,Vector2.ZERO,4,a+.135,a-.135))
		lock.append(F.piece(K.extrude(arc,7.5),X*110.85,Basis(Y,Z,X)))
	# The two legs pass through the slot and the cross-drilled tip.
	var wire := PackedVector3Array()
	for pt in [[-2.2,-24],[-.9,-20],[-.9,19],[-2.3,23],[-1.8,25],[0,26],[1.8,25],[2.3,23],[.9,19],[.9,-20],[7,-22],[8,-15]]:
		wire.append(Vector3(pin_x+pt[0],pt[1],0))
	lock.append(F.piece(K.tube(wire,.78,8)))
	_part(parent,left,"OuterRetainer",lock,STEEL)


static func build(parent:Node3D) -> void:
	for left in [true,false]:
		_tripod(parent,left)
		_boot(parent,left,true)
		_bar(parent,left)
		_rzeppa(parent,left)
		_boot(parent,left,false)
		_hub_end(parent,left)
