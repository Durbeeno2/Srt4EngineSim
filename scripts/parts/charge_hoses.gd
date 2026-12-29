## Charge air pipe, hoses and clamps of the 2004 SRT-4, PL 11-10 Figs. 15 and 16.
## Hot tube 5290252AE with its hose to the cooler (refs/30-charge-pipes/02, 03, 06) and the
## cold hose 5278973AF with the moulded insert for the temperature sensor and pressure line (08).
## The tube is one solution of its loose photo and Fig. 15 with both slots on the studs of the
## collar and the rubber end on the compressor (1 px and 1.4 px, about 4 mm).
extends RefCounted

const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const Cooler = preload("res://scripts/parts/charge_cooler.gd")
const Throttle = preload("res://scripts/parts/throttle_unit.gd")
const WALL := 5.6

## Middle of the cold hose from the lip of the throttle to the lip of the cooler. The loose hose
## is 391 mm long. It lies between the two necks as an elastic rod, held to both edges of the
## hose in PL 14-34. About 10 mm.
const COLD := [Vector3(466.7,-19.9,-176.5),Vector3(472.8,-26.2,-176.9),Vector3(478.2,-33.0,-177.3),Vector3(482.9,-40.4,-177.5),Vector3(486.6,-48.3,-176.6),
	Vector3(489.2,-56.3,-174.3),Vector3(490.9,-64.1,-170.9),Vector3(492.1,-72.0,-167.3),Vector3(493.2,-80.1,-164.3),Vector3(494.2,-88.6,-162.5),
	Vector3(495.0,-97.3,-161.7),Vector3(495.5,-106.0,-161.9),Vector3(495.8,-114.6,-163.2),Vector3(495.8,-122.9,-165.8),Vector3(495.6,-130.7,-169.7),
	Vector3(495.2,-137.8,-174.8),Vector3(494.7,-143.6,-181.3),Vector3(494.1,-148.0,-188.8),Vector3(493.4,-151.0,-197.0),Vector3(492.7,-152.9,-205.5),
	Vector3(492.0,-154.4,-214.0)]
## The insert is rigid. Its axis runs down the hose, the sensor and the fitting point to SIDE.
const AXIS := Vector3(0.7185,-0.6939,-0.0472)
const SIDE := Vector3(0.1932,0.2643,-0.9449)
## A point on the insert's axis midway between the crimp rings, 106 mm from the lip of the
## throttle, and distances from there.
const MIDDLE := Vector3(430.87,14.72,-174.16)
const RINGS := [-41.7,41.7]
const SENSOR := -10.7
const TAP := 18.7
const INSERT_R := 30.7
## The hose ends in front of the two screw heads of the throttle.
const THROTTLE_OVERLAP := 18.0
const COOLER_OVERLAP := 29.8
## Outside of the rubber: distance from the throttle's lip, radius. It swells over the bead of
## the cooler's neck.
const COLD_UPPER := [[-18,38.9],[-13,39.1],[-5,37.6],[15,35.3],[41,33.4],[55,34.2],[74,34.4]]
const COLD_LOWER := [[139,34.4],[158,34.0],[183,32.8],[245,32.6],[289,34.9],[320,36.8],[334,37.9],[340.6,41.9],[344.6,41.9],[350.1,39.6],[368.3,39.6]]

## Corners of the tube from the compressor to its front lip, with the radius of each bend. The
## straight run passes under both studs of the collar and the ribs of the oil pan, and falls
## with the pan legs.
const RUN_X := 140.1
const RUN_Y := -177.7
const SLOPE := .0634
const CORNERS := [Vector3(194.2,146.7,389.1),Vector3(RUN_X,RUN_Y+SLOPE*235.0,235.0),Vector3(RUN_X,RUN_Y-SLOPE*156.7,-156.7)]
const BENDS := [107.8,107.0,99.5]
const TUBE_R := 31.0
## The turbo end is drawn down to fit the rubber end: distances past the compressor's lip.
const TUBE_NECK_R := 27.0
const TUBE_START := 24.0
## Front lip, and a point behind it on the same axis. A bead and a stop ring hold the hose.
const JOIN := Vector3(7.6,-185.5,-177.3)
const BEFORE_JOIN := Vector3(66.9,-186.5,-168.1)
const STOP := 28.2
## Middle of the hot hose from the lip of the tube to the lip of the cooler's left neck, solved
## the same way. The loose hose is 390 mm long, and its long straight end belongs to the tube.
const HOT := [Vector3(7.6,-185.5,-177.3),Vector3(-5.8,-185.3,-179.4),Vector3(-19.3,-185.1,-181.3),Vector3(-32.8,-185.1,-183.1),Vector3(-46.3,-185.2,-184.4),
	Vector3(-59.8,-185.6,-185.3),Vector3(-73.4,-186.1,-185.8),Vector3(-87.0,-186.8,-185.9),Vector3(-100.5,-187.6,-186.1),Vector3(-114.1,-188.4,-186.6),
	Vector3(-127.6,-189.0,-187.6),Vector3(-141.1,-189.6,-189.5),Vector3(-154.3,-189.9,-192.4),Vector3(-167.3,-189.9,-196.4),Vector3(-179.9,-189.7,-201.6),
	Vector3(-191.9,-189.2,-207.8),Vector3(-203.3,-188.4,-215.2),Vector3(-213.8,-187.2,-223.7),Vector3(-223.3,-185.7,-233.3),Vector3(-231.6,-183.8,-243.8),
	Vector3(-238.4,-181.5,-255.4),Vector3(-243.3,-178.8,-267.7),Vector3(-246.4,-175.8,-280.6),Vector3(-247.8,-172.5,-293.7),Vector3(-248.2,-169.1,-306.9)]
const HOT_START := -27.0
const HOT_OVERLAP := 26.5
const HOT_OUTSIDE := [[-27,36.4],[-4,36.4],[-1.5,37.4],[1.5,37.4],[5,36.2],[24,34.6],[46,34.0],[293,34.0],[312,35.4],[332,37.2],[340.1,41.8],[344.1,41.8],[349.6,39.5],[363.6,39.5]]
const BRAID := [44.0,293.0]
## Outside of the pipes the rubber sits on, from the lip inwards: radius over distance.
const THROTTLE_NECK := [[0,32.0],[1,32.7],[2,33.05],[4,33.05],[5,32.9],[6,32.2],[7,31.4],[8.2,31.08],[60,31.08]]
const COOLER_NECK := [[0,31.9],[1,34.3],[2,35.0],[3,36.1],[5,36.98],[7,37.08],[8,36.92],[9,36.52],[10,35.52],[11,34.8],[12.5,34.52],[60,34.52]]
const TUBE_END := [[0,31.4],[1,31.95],[4,31.95],[5.5,31.05],[60,31.05]]
const INSERT := [[0,28.8],[1.5,29.45],[60,29.45]]

## Rubber end of the tube on the compressor: outside, from its mouth to the crimped end.
const CUFF := [[30.4,0],[31.1,1.0],[31.4,6],[31.5,19],[33.1,32],[33.4,54],[34.9,55],[35.2,56.4],[35.2,72],[34.8,73.5],[31.6,74]]
const CUFF_FLEX := .010
const CUFF_SIDE := Vector3(0,TurboParts.COMPRESSOR_OUTLET_AXIS.z,-TurboParts.COMPRESSOR_OUTLET_AXIS.y)
const CUFF_OVERLAP := 18.0
const ELBOW_FLEX := .022


static func run_y(z:float) -> float:
	return RUN_Y+SLOPE*z


## Points with the way from the start of each, for the shape of the rubber.
static func _measured(path:PackedVector3Array,start:float) -> PackedFloat32Array:
	var out := PackedFloat32Array([start])
	for i in range(1,path.size()): out.append(out[-1]+path[i].distance_to(path[i-1]))
	return out


static func _along(rows:Array,d:float) -> float:
	for i in range(1,rows.size()):
		if d<=rows[i][0]: return lerpf(rows[i-1][1],rows[i][1],smoothstep(rows[i-1][0],rows[i][0],d))
	return rows[-1][1]


static func _straight(rows:Array,d:float) -> float:
	for i in range(1,rows.size()):
		if d<=rows[i][0]: return lerpf(rows[i-1][1],rows[i][1],clampf(inverse_lerp(rows[i-1][0],rows[i][0],d),0,1))
	return rows[-1][1]


## The same path with a point every 1.5 mm where a pipe begins under the rubber.
static func _fine(line:PackedVector3Array,start:float,seats:Array) -> PackedVector3Array:
	if seats.is_empty(): return line
	var way := _measured(line,start)
	var out := PackedVector3Array([line[0]])
	for i in range(1,line.size()):
		var near := false
		for seat:Array in seats: near=near or way[i-1]<seat[0]+15 and way[i]>seat[0]-15
		var steps := maxi(1,ceili((way[i]-way[i-1])/1.5)) if near else 1
		for k in range(1,steps+1): out.append(line[i-1].lerp(line[i],float(k)/steps))
	return out


## A length of the path between two distances, with a point at both ends.
static func _cut(path:PackedVector3Array,way:PackedFloat32Array,from:float,to:float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in path.size():
		var d := way[i]
		if d>from+.5 and d<to-.5: out.append(path[i])
		if i+1<path.size():
			for edge:float in [from,to]:
				if edge>=d-.5 and edge<way[i+1]-.5:
					var p := path[i].lerp(path[i+1],clampf((edge-d)/(way[i+1]-d),0,1))
					if edge==from: out.insert(0,p)
					else: out.append(p)
	if absf(way[-1]-to)<.6: out.append(path[-1])
	return out


## Whole cold hose with both overlaps, from inside the throttle's end to inside the cooler's.
static func cold_line() -> PackedVector3Array:
	var lip := Throttle.FACE+Throttle.DIR*Throttle.LIP
	var out := PackedVector3Array([lip-Throttle.DIR*THROTTLE_OVERLAP,lip-Throttle.DIR*14,lip])
	# Free rubber between the two rigid ends.
	var start := MIDDLE-AXIS*44.0
	for i in range(1,8): out.append(lip.bezier_interpolate(lip+Throttle.DIR*23,start-AXIS*23,start,i/8.0))
	for d:float in [-44,-32,-18,0,18,32,44]: out.append(MIDDLE+AXIS*d)
	for p:Vector3 in COLD: out.append(p)
	var end := Cooler.neck(1.0)
	out.append(end[0]+end[1]*4)
	out.append(end[0])
	out.append(end[0]-end[1]*COOLER_OVERLAP)
	return out


static func hot_line() -> PackedVector3Array:
	var ahead := BEFORE_JOIN.direction_to(JOIN)
	var out := PackedVector3Array([JOIN+ahead*HOT_START])
	for p:Vector3 in HOT: out.append(p)
	var end := Cooler.neck(-1.0)
	out.append(end[0]+end[1]*11)
	out.append(end[0])
	out.append(end[0]-end[1]*HOT_OVERLAP)
	return out


## Open rubber hose with its wall. rows gives the outer radius along the way.
## Each seat is [station of a pipe's lip, +1 or -1 for the way it reaches, its profile]: the bore
## follows that pipe over the overlap.
static func hose(line:PackedVector3Array,start:float,rows:Array,wall:=WALL,sides:=44,folds:=0.0,seats:=[]) -> ArrayMesh:
	var path := _fine(line,start,seats)
	var way := _measured(path,start)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := path.size()
	var tangent := path[0].direction_to(path[1])
	var normal := tangent.cross(Vector3.UP)
	if normal.length()<.1: normal=tangent.cross(Vector3.RIGHT)
	normal=normal.normalized()
	var outer:Array[PackedVector3Array] = []
	var inner:Array[PackedVector3Array] = []
	for i in count:
		var next := path[maxi(i-1,0)].direction_to(path[mini(i+1,count-1)])
		normal=Basis(Quaternion(tangent,next))*normal if tangent.distance_to(next)>1e-5 else normal
		tangent=next
		var across := tangent.cross(normal).normalized()
		var r := _along(rows,way[i])
		var bore := r-wall
		for seat:Array in seats:
			var d:float = (way[i]-seat[0])*seat[1]
			if d>=-.01: bore=_straight(seat[2],d)
			elif d>-9.0: bore=lerpf(bore,seat[2][0][1],1+d/9.0)
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		for k in sides:
			var turn := TAU*k/sides
			var out := normal*cos(turn)+across*sin(turn)
			a.append(path[i]+out*(r+(folds if k%2==0 else -folds)))
			b.append(path[i]+out*bore)
		outer.append(a)
		inner.append(b)
	st.set_smooth_group(0)
	for i in count-1:
		BlockHead._strip(st,outer[i+1],outer[i])
	st.set_smooth_group(1)
	for i in count-1:
		BlockHead._strip(st,inner[i],inner[i+1])
	st.set_smooth_group(-1)
	BlockHead._strip(st,outer[0],inner[0])
	BlockHead._strip(st,inner[-1],outer[-1])
	st.generate_normals()
	return st.commit()


## Rubber of the cold hose: the cuff on the throttle and the long elbow, both crimped on the insert.
static func cold_hose() -> ArrayMesh:
	var line := _dense(cold_line())
	var way := _measured(line,-THROTTLE_OVERLAP)
	return K.merge([[hose(_cut(line,way,-THROTTLE_OVERLAP,74),-THROTTLE_OVERLAP,COLD_UPPER,WALL,44,0.0,[[0.0,-1,THROTTLE_NECK],[47.5,1,INSERT]])],
		[hose(_cut(line,way,139,way[-1]),139,COLD_LOWER,WALL,44,0.0,[[171.5,-1,INSERT],[way[-1]-COOLER_OVERLAP,1,COOLER_NECK]])]])


static func _dense(line:PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array([line[0]])
	for i in range(1,line.size()):
		var steps := maxi(1,ceili(line[i].distance_to(line[i-1])/8.0))
		for k in range(1,steps+1): out.append(line[i-1].lerp(line[i],float(k)/steps))
	return out


static func hot_hose() -> ArrayMesh:
	var line := _dense(hot_line())
	return _slide(hose(line,HOT_START,HOT_OUTSIDE,5.4,44,0.0,[[0.0,-1,TUBE_END],[_measured(line,HOT_START)[-1]-HOT_OVERLAP,1,COOLER_NECK]]))


## Knitted cover of the hot hose, sewn over its middle and drawn into lengthwise folds.
static func hot_braid() -> ArrayMesh:
	var line := _dense(hot_line())
	var way := _measured(line,HOT_START)
	return _slide(hose(_cut(line,way,BRAID[0],BRAID[1]),BRAID[0],[[BRAID[0],34.5],[BRAID[0]+4,34.8],[BRAID[1]-4,34.8],[BRAID[1],34.6]],.7,76,.45))


## The cooler's end of the hose lets go backwards while the tube's end stays put.
static func _slide(part:ArrayMesh) -> ArrayMesh:
	var end := Cooler.neck(-1.0)
	return flex_end(part,end[1],end[0]+end[1]*26,44,end[1]*ELBOW_FLEX)


## Screw side of the clamps: on the throttle from PL 14-34, on the cooler's right neck from the
## loose hose, on the hot hose from its photo.
static func cold_clamps() -> ArrayMesh:
	var frame := Throttle.frame()
	var turn := deg_to_rad(-160)
	var side := (frame.x*cos(turn)+frame.y*sin(turn)).normalized()
	var parts := worm_clamp(Throttle.FACE+Throttle.DIR*58.2,Throttle.DIR,side,39.35,6.5)
	var end := Cooler.neck(1.0)
	parts.append_array(worm_clamp(end[0]-end[1]*13,-end[1],Vector3.DOWN.slide(end[1]).normalized(),39.65,6.5))
	return K.merge(parts)


static func hot_clamps() -> ArrayMesh:
	var ahead := BEFORE_JOIN.direction_to(JOIN)
	var end := Cooler.neck(-1.0)
	var parts := worm_clamp(JOIN-ahead*13,ahead,Vector3.BACK.slide(ahead).normalized(),36.45,6.5)
	parts.append_array(worm_clamp(end[0]-end[1]*10.2,-end[1],Vector3.LEFT.slide(end[1]).normalized(),39.65,6.5))
	return _slide(K.merge(parts))


## Its screw stands where PL 11-10 Fig. 15 shows it.
static func outlet_clamp() -> ArrayMesh:
	var axis := TurboParts.COMPRESSOR_OUTLET_AXIS.normalized()
	return K.merge(worm_clamp(TurboParts.COMPRESSOR_OUTLET_LIP-axis*9,axis,(Vector3.RIGHT*.58+CUFF_SIDE*.81).normalized(),31.5,6.5))


## Worm-drive band with a saddle, barrel and slotted hex head.
static func worm_clamp(at:Vector3,axis:Vector3,side:Vector3,r:float,half:float) -> Array:
	var parts := [F.turn([[r,-half],[r+.9,-half],[r+.9,half],[r,half],[r,-half]],at,Basis(Quaternion(Vector3.UP,axis)),56)]
	var along := axis.cross(side)
	var cover := PackedVector2Array()
	for i in 13:
		var a := lerpf(-.27,.2,i/12.0)
		cover.append(Vector2.from_angle(a)*(r+2.1))
	for i in 13:
		var a := lerpf(.2,-.27,i/12.0)
		cover.append(Vector2.from_angle(a)*(r+.8))
	parts.append(K.plate(cover,half*2-1.4,Transform3D(Basis(side,along,axis),at)))
	var home := at+side*(r+5.2)
	parts.append(F.turn([[0,-10],[2.4,-10],[3.3,-9],[4.3,-8.2],[4.3,6.5],[2.6,6.8],[2.6,8.6],[0,8.6]],home,Basis(side.cross(along),along,side)*Basis(Vector3.UP,.3),18))
	var head := Basis(side.cross(along),along,side)
	parts.append(F.turn([[0,8.6],[4.6,8.6],[4.6,12.2],[4.1,12.7],[0,12.7]],home,head,6))
	parts.append(F.turn([[0,8.5],[6.1,8.5],[6.1,9.5],[0,9.5]],home,head,24))
	for s:float in [-1,1]:
		var half_disc := PackedVector2Array()
		for i in 13:
			half_disc.append(Vector2.from_angle(lerpf(.16,PI-.16,i/12.0))*4.0*Vector2(1,s) if s>0 else Vector2.from_angle(lerpf(PI+.16,TAU-.16,i/12.0))*4.0)
		parts.append(K.plate(half_disc,1.1,Transform3D(Basis(head.x,head.z,-head.y),home+along*13.2)))
	return parts


## Corner of radius r between the end of the path and a point ahead.
static func _corner(out:PackedVector3Array,corner:Vector3,ahead:Vector3,r:float) -> void:
	var u := corner.direction_to(out[-1])
	var v := corner.direction_to(ahead)
	var half := u.angle_to(v)*.5
	var middle := corner+(u+v).normalized()*r/sin(half)
	var from := corner+u*r/tan(half)-middle
	var to := corner+v*r/tan(half)-middle
	for i in 15: out.append(middle+from.slerp(to,i/14.0))


## Middle of the steel tube from its drawn-down end behind the compressor to the front lip.
static func tube_line() -> PackedVector3Array:
	var mouth := TurboParts.COMPRESSOR_OUTLET_LIP
	var tube := PackedVector3Array()
	for d:float in [TUBE_START,44,62,66,70,74,78]: tube.append(mouth+mouth.direction_to(CORNERS[0])*d)
	for i in 3: _corner(tube,CORNERS[i],CORNERS[i+1] if i<2 else JOIN,BENDS[i])
	tube.append(JOIN)
	return tube


static func hot_tube() -> ArrayMesh:
	var line := tube_line()
	var radii := PackedFloat32Array()
	for i in line.size(): radii.append([TUBE_NECK_R,TUBE_NECK_R,TUBE_NECK_R,TUBE_NECK_R+.7,TUBE_NECK_R+2,TUBE_NECK_R+3.3,TUBE_R][mini(i,6)])
	var back := JOIN.direction_to(BEFORE_JOIN)
	var frame := Basis(Quaternion(Vector3.UP,back))
	# Rolled bead, stop ring and the bore behind the lip.
	return K.merge([[K.tube(line,radii,36,false)],
		F.turn([[29.4,0],[31.2,0],[31.8,.5],[31.9,1.4],[31.6,2.4],[31,3.2]],JOIN,frame,48),
		F.turn([[30.9,STOP-1.6],[32.9,STOP-1.2],[33.5,STOP-.4],[33.5,STOP+1.4],[32.9,STOP+2.2],[30.9,STOP+2.6]],JOIN,frame,48),
		F.turn([[29.4,70],[29.4,0]],JOIN,frame,36)])


## Air from the compressor to the cooler, and from there to the throttle.
static func hot_path() -> PackedVector3Array:
	var line := PackedVector3Array([TurboParts.COMPRESSOR_OUTLET_LIP])
	line.append_array(tube_line())
	line.append_array(hot_line().slice(3))
	return line


static func cold_path() -> PackedVector3Array:
	var line := cold_line()
	line.reverse()
	return line


static func sensor_seat() -> Vector3:
	return MIDDLE+AXIS*SENSOR+SIDE*INSERT_R


static func tap_seat() -> Vector3:
	return MIDDLE+AXIS*TAP+SIDE*INSERT_R


## The compressor end stays on the lower pipe as it drops off the two collar studs. Its rubber
## bends between the clamp and the crimped end without shearing either seat.
static func outlet_cuff() -> ArrayMesh:
	var axis := TurboParts.COMPRESSOR_OUTLET_AXIS.normalized()
	var mouth := TurboParts.COMPRESSOR_OUTLET_LIP-axis*CUFF_OVERLAP
	# Drawn tight behind the bead of the outlet, wide again beyond its lip.
	var bead := TurboParts.COMPRESSOR_OUTLET_BEAD_R+.05
	var rows := [[25.65,0]]
	rows.append_array(CUFF)
	rows.append_array([[TUBE_NECK_R+.05,74],[TUBE_NECK_R+.05,46],[bead,36],[bead,CUFF_OVERLAP-1],[bead,CUFF_OVERLAP-3.6],[25.65,CUFF_OVERLAP-6],[25.65,0]])
	return flex_end(K.merge([F.turn(rows,mouth,Basis(Quaternion(Vector3.UP,axis)),48)]),axis,mouth+axis*20,34,CUFF_SIDE*CUFF_FLEX)


## Offset the free end as a unit up to the end of the band. Smooth the transition in rubber
## only. Apply the inverse transpose of that local deformation to each normal. Distances in
## mm, display shift in metres.
static func flex_end(part:ArrayMesh,axis:Vector3,edge:Vector3,length_mm:float,shift:Vector3) -> ArrayMesh:
	var home := part.surface_get_arrays(0)
	var bent := home.duplicate()
	var verts:PackedVector3Array = home[Mesh.ARRAY_VERTEX].duplicate()
	var normals:PackedVector3Array = home[Mesh.ARRAY_NORMAL].duplicate()
	var length := length_mm*K.MM
	for i in verts.size():
		var u := clampf((verts[i]-edge*K.MM).dot(axis)/length,0,1)
		verts[i]+=shift*(1-smoothstep(0,1,u))
		var slope := -6*u*(1-u)/length
		normals[i]=(normals[i]-axis*slope*normals[i].dot(shift)/(1+slope*axis.dot(shift))).normalized()
	bent[Mesh.ARRAY_VERTEX]=verts
	bent[Mesh.ARRAY_NORMAL]=normals
	bent[Mesh.ARRAY_INDEX]=null
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_blend_shape("Dislodge")
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,home,[bent])
	return mesh
