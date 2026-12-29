## Battery, cables and wiring of the 2004 PL turbo. Every run comes from loom_paths.gd, where
## it is fitted to the stock engine bay photos or laid through the free space of the model.
## Order and ends: PL 8W-91 Figs 4, 8, 9, 15-18, 8W-80 connector faces, Powertrain
## Diagnostics 2.0 for the NGC colours, PL 8F for battery, starter, generator and grounds.
## Case profiles, tape stations and hidden stretches are estimates. Engine mm.
extends RefCounted
const MapSensor = preload("res://scripts/parts/map_sensor.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Loom = preload("res://scripts/parts/loom_paths.gd")
const Line = preload("res://scripts/parts/line_kit.gd")
const CarFit = preload("res://scripts/parts/car_fit.gd")
const VSS = preload("res://scripts/parts/t850_vss.gd")
const REV = preload("res://scripts/parts/t850_reverse_switch.gd")
const BoxFit = preload("res://scripts/parts/t850_fit.gd")
const Temperature = preload("res://scripts/parts/temperature_leads.gd")
const Sensors = preload("res://scripts/parts/service_sensors.gd")
const Position = preload("res://scripts/parts/position_sensors.gd")
const C101 = preload("res://scripts/parts/c101.gd")
const TMotion = preload("res://scripts/parts/t850_motion.gd")
const START = preload("res://scripts/parts/starter.gd")
const Boost = preload("res://scripts/parts/boost_control.gd")
const Air = preload("res://scripts/parts/air_cleaner.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const BLACK := Color("#1e2024")
const GRAY := Color("#35373a")
const LOOM := Color("#262729")
const STEEL := Color("#a7a6a1")
const RED := Color("#9e2720")
const COPPER := Color("#c7a676")
const CABLE_RED := Color("#862322")
## Group 26R case, PL 8F-6. Its front corners and posts are solved in three bay photos,
## about 6 mm across the line of sight. The tray and its clamp give the depth.
const BAT := Vector3(544,229.3,-60.5)
const Tray = preload("res://scripts/parts/battery_tray.gd")
const POS := BAT+Vector3(-85.5,182,52)
const NEG := BAT+Vector3(85.5,182,52)
const PDCUnit = preload("res://scripts/parts/service_pdc.gd")
const Controller = preload("res://scripts/parts/service_pcm.gd")
const Separation = preload("res://scripts/parts/air_separation.gd")
static var STARTER_POST := START.feed_post()
## Travel in the exploded view, metres.
const ENGINE_PULL := Vector3(.11,1.12,-.12)
const LOWER_PULL := Vector3(-.017,-.006,-.026)
const REVERSE_PULL := Vector3(.952,.01,-.20) # with the gearbox, the plug draws forward
const CABLE_PULL := Vector3(.20,.92,.10)
const GROUND_PULL := Vector3(.753,.806,.196)
const GENERATOR_TRAVEL := Vector3(.057,-.139,.241)
const UNLATCH := .015
const RELAX := .08
const BACK_OFF := 18.0
const EXIT := 26.0
## G105, a ledge of the left inner fender behind the fuse box (PL 8W-91 Fig. 9). The eyelet
## lies flat under a vertical screw. Tray frame, about 15 mm.
const BODY_GROUND := Vector3(834,350,-25)
const BODY_WAY := Vector3(-.80,.55,.24)

const MAIN_CABLES := ["BatteryFeeds","BatteryCableEyes","StarterFeed","StarterTail","StarterCableEye",
	"GeneratorFeed","GeneratorCableEye","EngineGround","BodyGround","BodyGroundEye",
	"StarterOutputNut","GeneratorOutputNut","GeneratorLink","FusibleLinkEye"]
const TRANS_LOOM := ["TransmissionHarness"]
const ENGINE_LOOM := ["EngineHarness","ControllerLoom","SolenoidBranch","TIPBranch","PDCBranch","MapWrap","IATLead",
	"LowerHarness","LowerHarnessTape","GeneratorField","DownstreamWrap","CoolantSensorLead",
	"TIPLeads","InjectorLeads","OxygenLeads","ThrottleTPSPlug","ThrottleIACPlug","ThrottleBranch"]


## Unseat both ends, pass outboard of the rising cam branch, then
## follow the valve cover. These offsets are for display in metres.
static func breather_release(t:float) -> Vector3:
	var release:=Vector3(.013,.003,.016)
	var lift:=Vector3(.058,.015,-.016)
	var dip:=Vector3(.0556,.001,-.0192)
	var around:=Vector3(.046,0,-.032)
	var settle:=Vector3(.016,0,-.003)
	if t<.01:return release*t/.01
	if t<.06:return release.lerp(lift,inverse_lerp(.01,.06,t))
	# Duck under the rising filter housing.
	if t<.064:return lift.lerp(dip,inverse_lerp(.06,.064,t))
	if t<.08:return dip.lerp(around,inverse_lerp(.064,.08,t))
	if t<.10:return around.lerp(settle,inverse_lerp(.08,.10,t))
	return settle*(1-smoothstep(.10,.15,t))


## Each plug and eye first backs off along its own axis (blend shape), then the run lifts
## away in one piece. Runs that end on a moving group follow the plug of that group.
static func cable_shift(piece:Node3D,shift:Vector3,t:float) -> Vector3:
	if piece is MeshInstance3D and piece.mesh and piece.mesh.get_blend_shape_count()>0 and not piece.name.begins_with("Throttle"):
		var hold:bool = piece.name in [&"LowerHarness",&"CoolantSensorLead",&"IATLead",&"GeneratorLink"]
		piece.set_blend_shape_value(0,smoothstep(0,.012,t)*(1.0 if hold else 1-smoothstep(.12,.24,t)))
	match piece.name:
		&"ControllerLoom": return _follow(piece,"../PCMPlugs")
		&"SolenoidBranch": return _follow(piece,"../../solenoids/SolenoidPlugs")
		&"TIPBranch",&"TIPLeads": return _follow(piece,"../../solenoids/TIPBoots")
		&"PDCBranch": return _follow(piece,"../PowerDistributionCenterLowerCover")
		&"StarterOutputNut": return TMotion.mounting_offset("starter","StarterTerminals",X*.174,Vector3.ZERO,t)-X*.030*smoothstep(0,.02,t)
		&"GeneratorOutputNut": return X*.017*smoothstep(0,.003,t)+GENERATOR_TRAVEL*t
	return shift


static func _follow(piece:Node3D,at:String) -> Vector3:
	var node := piece.get_node_or_null(at) as Node3D
	if node==null: return Vector3.ZERO
	var group := node.get_parent() as Node3D
	var own := piece.get_parent() as Node3D
	return group.position-own.position+node.position-Vector3(node.get_meta("home",Vector3.ZERO))


# Precompute cable flex once. Only pose weights change during travel.
static func _flex(piece:MeshInstance3D,moves:Array) -> void:
	var mesh:=ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
	var rest:=piece.mesh.surface_get_arrays(0)
	var poses: Array[Array]=[]
	for move:Callable in moves:
		var pose:=[]
		pose.resize(Mesh.ARRAY_MAX)
		var points:PackedVector3Array=rest[Mesh.ARRAY_VERTEX].duplicate()
		for i in points.size():
			points[i]=move.call(points[i]*1000)
		pose[Mesh.ARRAY_VERTEX]=points
		if rest[Mesh.ARRAY_TANGENT]!=null:
			pose[Mesh.ARRAY_TANGENT]=PackedFloat32Array()
			pose[Mesh.ARRAY_TANGENT].resize(points.size()*4)
		pose[Mesh.ARRAY_NORMAL]=PackedVector3Array()
		pose[Mesh.ARRAY_NORMAL].resize(points.size())
		mesh.add_blend_shape("Bend%d"%poses.size())
		poses.append(pose)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rest,poses)
	piece.mesh=mesh


static func _add(parent:Node3D,id:String,parts:Array,tint:Color,pull:Vector3,metal:=.025) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name=id
	node.mesh=K.merge(parts)
	node.material_override=EngineMaterial.make(tint,metal,.49)
	node.set_meta("opaque_mat",node.material_override)
	node.set_meta("explode",pull)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

static func _bolt(p:Vector3,axis:=Y) -> Array:
	return F.turn([[0,0],[6,0],[6,4],[5.5,5],[0,5]],p,Basis(Quaternion(Y,axis)),6)

# Group 26R footprint with the ledge at its base that the clamp of the tray holds.
# Installed refs 00/01,05,08 show the inboard positive boot and the strap handle of the
# battery across its two vent strips.
static func _power_boxes(parent:Node3D) -> void:
	var pull := Vector3(.54,.49,.04)
	var shell := [F.plate(204,169,8,161,BAT+Y*80.5,F.FLAT),
		F.plate(208,173,7,12,BAT+Y*6,F.FLAT),
		F.plate(208,173,7,5,BAT+Y*160,F.FLAT),
		F.plate(206,171,6,14,BAT+Y*169,F.FLAT)]
	var metal := []
	var lid := []
	# The handle is hooked into the ends of the case below the cover.
	var bar := PackedVector3Array()
	for v:Vector3 in [Vector3(-103,143,0),Vector3(-106,150,0),Vector3(-107,162,0),Vector3(-104.5,175,0),Vector3(-95,186,0),Vector3(-72,191.5,0),Vector3(0,193.5,0)]:
		bar.append(BAT+Z*10+v)
	for i in range(5,-1,-1): bar.append(BAT+Z*10+(bar[i]-BAT-Z*10)*Vector3(-1,1,1))
	var arch := K.spline(bar,6)
	for side:float in [-1,1]:
		var rail := arch.duplicate()
		for i in rail.size(): rail[i]+=Z*side*8.2
		shell.append(F.piece(K.sweep(rail,1.9,3.4,5,10,true,null,Z)))
	shell.append(F.piece(K.sweep(arch,1.2,9.0,5,10,true,null,Z)))
	for j in 7: shell.append(F.plate(2,16,.6,5,BAT+Vector3((j-3)*21,194,10),F.FLAT))
	for side:float in [-1,1]:
		var station := BAT+X*side*108
		var cap := K.rounded_rect(93,46,9,1)
		lid.append(F.piece(K.extrude(cap,9),BAT+Y*180.5+X*side*50-Z*14,F.FLAT))
		lid.append(F.piece(K.extrude(K.rounded_rect(97,50,10,1),2.2),BAT+Y*177.2+X*side*50-Z*14,F.FLAT))
		for j in 5:
			shell.append(F.plate(4,4,1,137,station-X*side*6+Y*86+Z*(j*31-62),F.FLAT))
		var p := POS if side<0 else NEG
		metal.append(F.turn([[0,-6],[9.4,-6],[8.5,13],[0,13]],p))
		metal.append(F.turn([[9,-5],[14,-5],[14,8],[9,9],[9,-5]],p))
		metal.append(F.plate(15,12,2,19,p-Z*16))
		metal.append(_bolt(p-Z*20+X*8,X))
	var cover := [F.plate(37,45,8,24,POS+X*2.5+Y*5-Z*6,F.FLAT)]
	metal.append(F.plate(19,3,1,1,POS+Y*17.5,F.FLAT))
	metal.append(F.plate(3,19,1,1,POS+Y*17.6,F.FLAT))
	metal.append(F.plate(15,2,.7,1,NEG+Y*13.5,F.FLAT))
	_add(parent,"Battery",shell,BLACK,pull)
	_add(parent,"BatteryCaps",lid,GRAY,pull)
	_add(parent,"BatteryPositiveCover",cover,RED,pull)
	_add(parent,"BatteryTerminals",metal,STEEL,pull,.64)
	var held := Tray.build()
	for id:String in held: _add(parent,id,[[held[id][0],Transform3D.IDENTITY]],held[id][1],held[id][3],held[id][2])
	PDCUnit.build(parent)

## A wire run in convolute tube. The ribs follow the arc length, both ends stay smooth for
## the tape. Plain runs are taped or sleeved.
static func _run(parts:Array,path:PackedVector3Array,r:float,ribbed:=true,sides:=12) -> void:
	parts.append(F.piece(K.tube(path,r,sides)))
	if not ribbed: return
	var step := maxf(5,r*.96)
	var total := Line.span(path)
	var s := 12.0
	var walked := 0.0
	for i in range(1,path.size()):
		var length := path[i-1].distance_to(path[i])
		if length<1e-4: continue
		var d := (path[i]-path[i-1])/length
		while s<walked+length and s<total-12:
			var p := path[i-1]+d*(s-walked)
			parts.append(F.piece(K.tube(PackedVector3Array([p-d*step*.26,p+d*step*.26]),r+.74,sides,false)))
			s+=step
		walked+=length


static func _lay(parts:Array,id:String,ribbed:=true,from:=0.0,to:=0.0) -> PackedVector3Array:
	var path := Line.cut(Loom.path(id),from,to)
	_run(parts,path,Loom.radius(id),ribbed)
	return path


## A few turns of tape where runs meet.
static func _tape(parts:Array,path:PackedVector3Array,at:float,length:float,r:float) -> void:
	parts.append(F.piece(K.tube(Line.cut(path,at,at+length),r,14)))


## Pose that backs every plug of a run off its socket.
static func _release(node:MeshInstance3D,ends:Array,near:=20.0,far:=70.0) -> void:
	_flex(node,[func(p:Vector3) -> Vector3:
		var best := 0.0
		var way := Vector3.ZERO
		for e in ends:
			var w := 1-smoothstep(near,far,p.distance_to(e[0]))
			if w>best:
				best=w
				way=e[1]
		return way*BACK_OFF*.001*best])


static func _plug(parts:Array,p:Vector3,axis:Vector3,w:=18.0,roll:=0.0,h:=11.0,depth:=18.) -> Vector3:
	var b := Basis(axis,roll)*Basis(Quaternion(Z,axis))
	parts.append(F.plate(w,h,2,depth,p+axis*(depth*.5-1),b))
	parts.append(F.plate(w+2,h+2,2,3,p+axis*3,b))
	parts.append(F.plate(w*.52,3,1,depth-6,p+axis*(depth*.5-1)+b.y*(h*.5+.5),b))
	return p+axis*(depth-2)


## Ring terminal under a nut or a screw head. The crimp stands off the seat by `lift`.
static func _eye(post:Vector3,axis:Vector3,tail:Vector3,depth:float,lift:=0.0,crimp:=0.0,reach:=22.0) -> Array:
	var frame := Basis(axis,tail.cross(axis),tail)
	var parts := [F.turn([[4.35,0],[8.55,0],[8.55,depth],[4.35,depth],[4.35,0]],
		post,Basis(Quaternion(Y,axis)),32),
		F.plate(depth,8,.5,reach-9,post+axis*(depth*.5)+tail*(6.5+(reach-9)*.5),frame)]
	if crimp>0:
		var at := post+axis*(depth*.5-lift)
		parts.append(F.piece(K.tube(PackedVector3Array([post+axis*depth*.5+tail*(reach-14),at+tail*(reach-9),at+tail*(reach+1)]),PackedFloat32Array([1.6,crimp,crimp]),16)))
	return parts


## Both cables on the battery post of the starter, PL 9-155 Fig. 124: the crimp points forward
## and a little down, then the cable turns back past the end of the starter and climbs into
## the lower loom. The fusible link of the generator shares the nut.
const LUG_WAY := Vector3(0,-.151,-.9885)
const LINK_WAY := Vector3(0,.30,-.9539)
static func starter_end() -> Vector3:
	return STARTER_POST-X*1.0+LUG_WAY*31


static func link_end() -> Vector3:
	return STARTER_POST-X*2.7+LINK_WAY*22


## End of the engine ground on the upper starter screw, PL 8F-40 Fig. 24: the crimp points to
## the rear and a little up, then the cable climbs.
const GROUND_TAIL := Vector3(0,.39,.9208)
static func ground_end() -> Vector3:
	return START.ground_seat()+X*3.3+GROUND_TAIL*20


static func _nut(parent:Node3D,id:String,p:Vector3,axis:Vector3) -> void:
	var b:=Basis(Quaternion(Y,axis))
	# Bored seat washer and hex. Both studs remain on the component.
	var parts := [F.turn([[4.35,0],[8,0],[8,.74],[7.7,1.06],[4.35,1.06],[4.35,0]],p,b,32),
		F.turn([[5,1.06],[7.5,1.06],[7.5,5.18],[6.55,5.7],[5,5.7],[5,1.06]],p,b,6)]
	_add(parent,id,parts,STEEL,axis*.071,.76)


## Both latches release before the loom lifts. Each plug backs straight out of
## its own socket, including the idle valve's independent extraction travel.
static func _unplug(idle:bool, t:float, intake:Vector3) -> Vector3:
	var move := intake+InductionParts.TB_TRAVEL*t
	if idle: move+=InductionParts.throttle_plate_xf().basis.x*.071*t
	return move+InductionParts.throttle_port(idle).basis.z*.016*minf(1,t/UNLATCH)


static func throttle_pull(piece:MeshInstance3D, t:float, intake:Vector3) -> Vector3:
	var pull := ENGINE_PULL*t
	var blend := smoothstep(UNLATCH,RELAX,t)
	if piece.name=="ThrottleBranch":
		var late := clampf(inverse_lerp(UNLATCH,RELAX,t),0,1)
		piece.set_blend_shape_value(0,(1-blend)*(minf(1,t/UNLATCH)-late))
		piece.set_blend_shape_value(1,(1-blend)*late)
		return pull
	if t>=RELAX: return pull
	return _unplug(piece.name=="ThrottleIACPlug",t,intake).lerp(pull,blend)


## Vertex colours keep each removable plug, seal and striped leads together
## as one selectable mesh. The stripe runs along one side of the insulation.
static func _paint(parts:Array, tint:Color, tracer:=Color.TRANSPARENT, side:=X) -> Array:
	var data := K.merge(parts).surface_get_arrays(0)
	var shades := PackedColorArray()
	shades.resize(data[Mesh.ARRAY_VERTEX].size())
	shades.fill(tint.srgb_to_linear())
	if tracer.a>0:
		var normals:PackedVector3Array = data[Mesh.ARRAY_NORMAL]
		for j in normals.size():
			if normals[j].dot(side)>.74: shades[j]=tracer.srgb_to_linear()
	data[Mesh.ARRAY_COLOR]=shades
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	return F.piece(mesh)


## PL 2004 Powertrain Diagnostics pp. 361 and 373, connector faces and
## turbo wire codes. Modern Performance TPS and Mopar idle-motor repair
## kits document the short, bent factory runs. Housing depths and bends
## are fitted to the modeled throttle sockets, in mm.
static func _throttle_plug(parent:Node3D,idle:bool) -> Vector3:
	var port := InductionParts.throttle_port(idle)
	var b := port.basis
	# Row of the terminals and the depth across it. PL 14-34 and three bays for the motor,
	# refs/21/07 and PL 14-34 for the sensor.
	var w := 17.5 if idle else 31.0
	var h := 14.3 if idle else 20.0
	var pins := InductionParts.throttle_pins(idle)
	var insert := K.rounded_rect(10.6 if idle else 23.4,8.1 if idle else 11.0,1.82 if idle else 4.9)
	var openings := []
	var body := []
	var seals := []
	var contacts := []
	var parts := []
	# K610 VT/GY, K961 BR/VT (18 AWG). K4 BK/LB, K22 OR/DB, K7 OR (20 AWG).
	var insulation := [Color("#784594"),Color("#7c462a")] if idle else [
		Color("#1e1f22"),Color("#f07922"),Color("#f07922")]
	var stripes := [Color("#aaaaab"),Color("#9045a4")] if idle else [
		Color("#589bd2"),Color("#203d74"),Color.TRANSPARENT]
	var run := Loom.path("IACLead" if idle else "TPSLead")
	var first := Line.cut(run,0,EXIT)
	var exit := first[-1]
	var onward := first[-1].direction_to(Line.cut(run,0,EXIT+4)[-1])
	# Transport the pin row around the bend so the insulated wire paths
	# stay side-by-side as the ribbon narrows into the taped branch.
	var center := port*Vector3(0,pins[0].y,44)
	var bend := center.direction_to(exit)
	var mid_row := Quaternion(b.z,bend)*b.x
	var end_row := Quaternion(bend,onward)*mid_row
	var wire_r := 1.02 if idle else .9
	for j in pins.size():
		var loc:Vector2 = pins[j]
		var p := port*Vector3(loc.x,loc.y,0)
		openings.append(BlockHead._at(K.rounded_rect(2.85,2.35,.35,2),loc))
		# The terminals surround the sensor blades. Neither insert fills the pins.
		var crimp := K.frame_plate(K.rounded_rect(2.52,1.94,.3),
			K.rounded_rect(1.9,1.4,.15),8.3)
		contacts.append(F.piece(crimp,p+b.z*16.5,b))
		seals.append(F.turn([[wire_r,37],[1.92,37],[1.92,38.7],[1.69,39],
			[1.9,39.6],[1.9,40.2],[1.55,40.8],[wire_r,40.8],[wire_r,37]],p,
			b*Basis(X,PI/2),16))
		var end := exit+end_row*loc.x*.57
		var mid := Line.cut(first,0,EXIT*.55)[-1]+mid_row*loc.x*.8
		var lead := K.spline(PackedVector3Array([p+b.z*38,p+b.z*44,
			mid,end,end+onward*3]),4)
		parts.append(_paint([[K.tube(lead,wire_r,14,false)]],insulation[j],stripes[j],-Z if idle else X))
	body.append(F.piece(BlockHead._drilled(insert,openings,10.5),port*Vector3(0,0,16),b))
	seals.append(F.piece(K.frame_plate(K.rounded_rect(11.05 if idle else 23.9,8.55 if idle else 11.5,1.93 if idle else 5.1),insert,2.8),
		port*Vector3(0,0,19),b))
	# The skirt slides over the socket. The body narrows towards the wire seal.
	var skirt := K.rounded_rect(w+1.5,h+2.4,3.4 if idle else 8.0)
	body.append(F.piece(K.frame_plate(skirt,K.rounded_rect(15.7 if idle else 29.7,15.2 if idle else 17.2,3.0 if idle else 7.0),15.5),port*Vector3(0,0,13.6),b))
	body.append(F.plate(w+1.5,h+2.4,3.4 if idle else 8.0,2,port*Vector3(0,0,22.1),b))
	body.append(F.plate(w,h,3,10,port*Vector3(0,0,27.9),b))
	body.append(F.plate(w-1.4,h-1,2.5,5,port*Vector3(0,0,35.2),b))
	# Windowed spring catch over the locking ramp, on the outer side of the motor's plug and
	# at the upper end of the sensor's.
	var turn := Basis.IDENTITY if idle else Basis(Z,-PI*.5)
	var edge := (h+2.4)*.5 if idle else (w+1.5)*.5
	var lock := func(x:float,y:float,z:float) -> Vector3: return port*(turn*Vector3(x,edge+y,z))
	var lb := b*turn
	for s:float in [-1,1]:
		body.append(F.plate(1.6,1.45,.42,18,lock.call(4.6*s,1.3,19.75),lb))
		body.append(F.plate(1.6,3.2,.4,3,lock.call(4.6*s,.1,26),lb))
	body.append(F.plate(10.8,1.45,.4,1.7,lock.call(0,2.0,10.6),lb))
	body.append(F.plate(10.8,1.45,.4,11,lock.call(0,1.3,26.5),lb))
	for k in 3:
		body.append(F.plate(10.6,.8,.35,.85,lock.call(0,2.3,28+1.6*k),lb))
	if idle:
		# Guard round the catch, open towards the wires, and the red position lock in it.
		var guard := PackedVector2Array([Vector2(-9.4,-1),Vector2(-9.4,8.2),Vector2(-7.6,10),Vector2(7.6,10),Vector2(9.4,8.2),Vector2(9.4,-1),Vector2(7.7,-1),Vector2(7.7,7.6),Vector2(7,8.3),Vector2(-7,8.3),Vector2(-7.7,7.6),Vector2(-7.7,-1)])
		body.append(F.piece(K.extrude(guard,20),lock.call(0,0,17),lb))
		var red := []
		for s:float in [-1,1]: red.append(F.plate(1.5,1.7,.4,9,lock.call(5.9*s,4.3,11.5),lb))
		red.append(F.plate(13.2,1.7,.5,2.2,lock.call(0,4.3,6.6),lb))
		parts.append(_paint(red,Color("#c9281d")))
		seals.append(F.plate(15,10.4,3.4,3.4,port*Vector3(0,0,39.2),b))
	parts.append(_paint(body,Color("#242528") if idle else Color("#cdcfae")))
	parts.append(_paint(seals,Color("#393636")))
	parts.append(_paint(contacts,Color("#c1ae81")))
	_add(parent,"ThrottleIACPlug" if idle else "ThrottleTPSPlug",parts,Color.WHITE,ENGINE_PULL)
	return exit


static func _controller(parent:Node3D) -> void:
	Controller.build(parent)
	# C1 and C3 belong to the body harness. C2 is the engine harness.
	var loom := []
	# One branch from splice S114 to C1, the leads of C3 join it below the plugs (Fig. 4).
	_lay(loom,"PCM1",true,12)
	_lay(loom,"PCM3",true,10)
	_tape(loom,Loom.path("PCM1"),36,18,9.4)
	_tape(loom,Loom.path("PCM1"),214,14,9.5)
	_tape(loom,Loom.path("PCM1"),-24,24,9.6)
	# The bare bundles between plug and conduit.
	for id in ["PCM1","PCM3"]: loom.append(F.piece(K.tube(Line.cut(Loom.path(id),-0.0,18),Loom.radius(id)*.82,14)))
	_add(parent,"ControllerLoom",loom,LOOM,Controller.PULL)
	# Down past the controller and along the lower crossmember to the radiator fans, taped and
	# tied as in Fig. 4. It goes on to the right-hand lamps, which are not drawn.
	var front := []
	_lay(front,"FrontTrunk")
	_lay(front,"FanLead",true,0,-14)
	front.append(F.piece(K.tube(Line.cut(Loom.path("FanLead"),-24,0),4.4,14)))
	for at:float in [0.,650.,1080.]: _tape(front,Loom.path("FrontTrunk"),at,30,10.2)
	_tape(front,Loom.path("FanLead"),0,16,6.1)
	_release(_add(parent,"FrontHarness",front,LOOM,ENGINE_PULL),[[Loom.path("FanLead")[-1],X]])
	var ties := []
	for at:float in [150.,598.,712.,812.,960.]:
		var run := Line.cut(Loom.path("FrontTrunk"),at,at+4.6)
		ties.append(F.piece(K.tube(run,11.2,18)))
	_add(parent,"FrontHarnessTies",ties,Color("#17181a"),ENGINE_PULL)


## The eye of the charging cable hangs forward and down from the B+ stud, clear of the field plug.
const GEN_RISE := Vector3(0,-.62,-.785)


static func _cable(parent:Node3D,id:String,tint:Color,pull:Vector3) -> MeshInstance3D:
	return _add(parent,id,[F.piece(K.tube(Loom.path(id),Loom.radius(id),14))],tint,pull)


static func _feeds(parent:Node3D) -> void:
	var alternator := Accessories.pulley_center("alternator")+Accessories.GEN_STUD+X*.03
	var up := CarFit.TRAY.basis.y
	# B+ to the fuse box stud. The cable passes the open wall behind the stud.
	var feed := PDCUnit.FEED+Y
	var lug := [F.turn([[4.2,-1],[9.5,-1],[9.5,1],[4.2,1],[4.2,-1]],feed),F.plate(9,2,1,19,feed+Z*15)]
	var main := _cable(parent,"BatteryFeeds",CABLE_RED,PDCUnit.FEED_TRAVEL)
	_release(main,[[CarFit.TRAY*(feed+Z*20),up]])
	_add(parent,"BatteryCableEyes",lug,COPPER,PDCUnit.FEED_TRAVEL,.71)
	var ground := _cable(parent,"BodyGround",BLACK,GROUND_PULL)
	_release(ground,[[Loom.path("BodyGround")[-1],up]])
	_add(parent,"BodyGroundEye",[F.turn([[4.1,-1.5],[10,-1.5],[10,1.5],[4.1,1.5],[4.1,-1.5]],BODY_GROUND),
		F.piece(K.tube(PackedVector3Array([BODY_GROUND+BODY_WAY*8,BODY_GROUND+BODY_WAY*20]),4.5,14)),_bolt(BODY_GROUND+Y*1.5)],COPPER,GROUND_PULL,.71)
	# A0 6 RD to the starter and Z0 6 BK to the upper starter bolt.
	# The first joins the lower loom behind the runners and comes out of it again above the
	# starter, PL 9-155 Fig. 124.
	_cable(parent,"StarterFeed",CABLE_RED,CABLE_PULL)
	var tail := _cable(parent,"StarterTail",CABLE_RED,LOWER_PULL)
	_release(tail,[[STARTER_POST+LUG_WAY*26,-X]],30,90)
	_add(parent,"StarterCableEye",_eye(STARTER_POST,-X,LUG_WAY,2.0,0,4.4,32),COPPER,LOWER_PULL-X*.018,.71)
	var earth := _add(parent,"EngineGround",[F.piece(K.tube(Loom.path("EngineGround"),Loom.radius("EngineGround"),14))]
		+_eye(START.ground_seat(),-X,GROUND_TAIL,1.98,4.3,4.6),BLACK,CABLE_PULL)
	_release(earth,[[Loom.path("EngineGround")[-1],-X]])
	# A11 6 BK climbs from the generator into the harness over the belt cover. The 10 DG
	# fusible link leaves the lower harness beside the starter (S125).
	var rise := GEN_RISE
	var feed_line := _cable(parent,"GeneratorFeed",BLACK,ENGINE_PULL)
	_release(feed_line,[[Loom.path("GeneratorFeed")[0],X]])
	_add(parent,"GeneratorCableEye",_eye(alternator+X*.2,X,rise,2.),COPPER,ENGINE_PULL,.71)
	var link := _cable(parent,"GeneratorLink",Color("#234832"),LOWER_PULL)
	_release(link,[[STARTER_POST+LINK_WAY*20,-X]],24,70)
	_add(parent,"FusibleLinkEye",_eye(STARTER_POST-X*2.02,-X,LINK_WAY,1.4,0,2.9,21),COPPER,LOWER_PULL-X*.018,.71)
	_nut(parent,"StarterOutputNut",STARTER_POST-X*3.45,-X)
	_nut(parent,"GeneratorOutputNut",alternator+X*2.23,X)


## Back-up lamp switch. The lead belongs to the body harness (PL 8W-91 Fig. 4).
static func _trans(parent:Node3D) -> void:
	var loom := []
	var frame := BoxFit.turn()*REV.PLUG
	var plug := _plug(loom,BoxFit.at(REV.SOCKET)+frame.z*29.55,frame.z,13,0.0,14.5)
	_lay(loom,"ReverseLead")
	_release(_add(parent,"TransmissionHarness",loom,BLACK,REVERSE_PULL),[[plug,frame.z]])


static func _throttle_branch(parent:Node3D) -> void:
	var tps := _throttle_plug(parent,false)
	var iac := _throttle_plug(parent,true)
	var parts := []
	_lay(parts,"TPSLead",true,EXIT)
	_lay(parts,"IACLead",true,EXIT)
	var taps := [Loom.path("TPSLead")[-1],Loom.path("IACLead")[-1]]
	var branch := _add(parent,"ThrottleBranch",parts,LOOM,ENGINE_PULL)
	# Two poses follow the straight pulls of both plugs before the manifold lifts. The taps on
	# the main loom stay where they are.
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var rest := branch.mesh.surface_get_arrays(0)
	var poses := []
	for t:float in [UNLATCH,RELAX]:
		var intake := InductionParts.early_intake(t)
		var a := _unplug(false,t,intake)-ENGINE_PULL*t
		var b := _unplug(true,t,intake)-ENGINE_PULL*t
		var pose := rest.duplicate()
		var vertices:PackedVector3Array = rest[Mesh.ARRAY_VERTEX].duplicate()
		for j in vertices.size():
			var mm := vertices[j]*1000
			var free := smoothstep(8,45,minf(mm.distance_to(taps[0]),mm.distance_to(taps[1])))
			vertices[j]+=a*(1-smoothstep(7,62,mm.distance_to(tps)))*free
			vertices[j]+=b*(1-smoothstep(7,62,mm.distance_to(iac)))*free
		pose[Mesh.ARRAY_VERTEX]=vertices
		pose[Mesh.ARRAY_INDEX]=null
		mesh.add_blend_shape("Unplug%d"%poses.size())
		poses.append(pose)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,rest,poses)
	branch.mesh=mesh


## Injector harness along the front of the head cover, under the trim (PL 8W-91 Fig. 17,
## 9-155 Fig. 125), and the MAP lead in its smooth grey sleeve.
static func _rail(parent:Node3D,loom:Array) -> void:
	const Head = preload("res://scripts/parts/cylinder_head.gd")
	var rail := _lay(loom,"Rail")
	_lay(loom,"RailLoop")
	# Push-on clip on the cover stud above runner 4, strapped to the loom.
	var stud := Vector3(Head.COVER_SCREWS[2].x,407,Head.COVER_SCREWS[2].y)
	var hold := Loom.path("Riser")[0]+X*10
	loom.append(F.turn([[3.05,0],[5.6,0],[6.1,.6],[6.1,8],[5.3,9],[3.05,9],[3.05,0]],stud))
	loom.append(F.piece(K.tube(PackedVector3Array([stud+Y*4.5-Z*4,hold+Z*7+Y*2]),2.4,12)))
	loom.append(F.turn([[9.7,-5],[11.4,-5],[11.4,5],[9.7,5],[9.7,-5]],hold,Basis(Z,X,Y)))
	# The same clip on the stud beside the coil pack takes the coil lead round the head.
	var tall := Vector3(Head.COVER_SCREWS[8].x,411.5,Head.COVER_SCREWS[8].y)
	loom.append(F.turn([[3.05,0],[5.6,0],[6.1,.6],[6.1,11],[5.3,12],[3.05,12],[3.05,0]],tall))
	loom.append(F.turn([[4.3,-4.5],[5.9,-4.5],[5.9,4.5],[4.3,4.5],[4.3,-4.5]],Vector3(248.4,417.6,13.7),Basis(Quaternion(Y,Vector3(.25,-.72,-.65).normalized()))))
	var map := []
	_run(map,Loom.path("MapLead"),Loom.radius("MapLead"),false,18)
	_release(_add(parent,"MapWrap",map,Color("#5b6268"),ENGINE_PULL),[[Loom.path("MapLead")[-1],MapSensor.plug_axis()]],24,90)
	# 8W-80-32/33. Individual injector drivers and the common DG/OR ASD feed.
	var drivers := [Color("#eae9dd"),Color("#c9a26b"),Color("#e6c83a"),Color("#81b2da")]
	var stripes := [Color("#202c6d"),Color.TRANSPARENT,Color("#eeede7"),Color("#815435")]
	var leads := []
	for i in 4:
		var tap := rail[0]
		for p in Line.even(rail,0,0,6):
			if absf(p.x-F.tip(i).x)<absf(tap.x-F.tip(i).x): tap=p
		var foot := Vector3(tap.x+15,388,-131)
		_run(loom,K.spline(PackedVector3Array([foot,foot+Vector3(3,6,1),tap+Vector3(11,-3,-2),tap]),5),2.65,false)
		for pin in 2:
			var p := F.injector_boot(i,pin)
			var bias := X*(.5-pin)*4.7
			var path := K.spline(PackedVector3Array([p-F.socket_axis()*.35,p+F.socket_axis()*1.35,p+F.socket_axis()*3.5,
				p+Vector3(3,9,-2),foot-X*5+bias*.6+Y*1.5,foot+bias*.47+Y*1.5]),5)
			leads.append(_paint([[K.tube(path,.80,12)]],drivers[i] if pin==0 else Color("#21573b"),
				stripes[i] if pin==0 else Color("#f18035"),-Z))
	# Natural three-way MAP connector (8W-80-44). The wires leave the middle of its top.
	var insulation := [Color("#24513a"),Color("#202125"),Color("#ed7935")]
	var tracers := [Color("#c43d39"),Color("#80bad3"),Color.TRANSPARENT]
	var sleeve := Loom.path("MapLead")
	var into := sleeve[-1].direction_to(sleeve[-2])
	var out := MapSensor.plug_axis()
	for i in 3:
		var p := MapSensor.outlet()+X*(1-i)*2.7
		var q := sleeve[-1]+X*(1-i)*2.0
		leads.append(_paint([[K.tube(K.spline(PackedVector3Array([p-out*2,p+out*3.5,p.lerp(q,.55),q-into*3,q+into*5]),5),.82,12)]],insulation[i],tracers[i],-Z))
	_release(_add(parent,"InjectorLeads",leads,Color.WHITE,ENGINE_PULL),[[MapSensor.outlet(),out]],10,60)


## PL 8W-80-46. Four harness-side leads per sensor. 1/1 comes over the belt cover, 1/2
## and the purge valve hang on the branch that goes down to C106 (PL 8W-91 Figs 4, 16, 18).
static func _oxygen(parent:Node3D) -> void:
	var down := []
	for id in ["C106Trunk","DownstreamWrap","PurgeLead"]: _lay(down,id)
	_tape(down,Loom.path("C106Trunk"),0,20,7.6)
	_tape(down,Loom.path("C106Trunk"),-34,34,7.6)
	var branch := _add(parent,"DownstreamWrap",down,LOOM,ENGINE_PULL)
	_release(branch,[[Loom.path("DownstreamWrap")[-1],Y],[Loom.path("PurgeLead")[-1],CarFit.LEVEL*-Z]])
	var leads := []
	for end:Vector3 in [Sensors.UPPER,Sensors.LOWER]:
		var upper := end==Sensors.UPPER
		var colors := [Color("#202125"),Color("#714132"),Color("#203564"),Color("#202125") if upper else Color("#c6a276")]
		var stripes := [Color.TRANSPARENT,Color("#ed7332") if upper else Color("#84529b"),
			Color("#21533d"),Color("#21533d") if upper else Color("#ebeae2")]
		for pin in 4:
			var offset := Sensors.oxygen_cavity(pin)
			var p := end+offset
			var path := K.spline(PackedVector3Array([p+Y*.54,p+Y*6,end+offset*.69+Y*13,end+offset*.50+Y*20]),5)
			leads.append(_paint([[K.tube(path,.80,12)]],colors[pin],stripes[pin],X))
	_release(_add(parent,"OxygenLeads",leads,Color.WHITE,ENGINE_PULL),[[Sensors.UPPER+Y*10,Y],[Sensors.LOWER+Y*10,Y]])


## Lower harness: from the riser behind the runners to the knock and crank sensors, the
## starter trigger, the A/C compressor and round the plenum's end to the coolant sensor.
static func _lower(parent:Node3D) -> void:
	var lower := []
	var ends := []
	var ac := Accessories.pulley_center("ac")
	var crank := Position.CKP+Vector3(-25.05,-9.5,-14)
	ends.append([_plug(lower,crank,-X,18,PI/2),-X])
	ends.append([_plug(lower,ac+Vector3(95,85.2,-47),Y,11,0,8.8),Y])
	ends.append([_plug(lower,ac+Vector3(203.2,12,-24),X,10.5,0,11,12),X])
	ends.append([_plug(lower,START.start_blade(),-X,11),-X])
	_run(lower,Loom.path("LowerTrunk"),Loom.radius("LowerTrunk"),false,18)
	for id in ["CrankLead","StartLead","LeftBranch","ClutchLead","PressureLead","KnockLead"]: _lay(lower,id)
	for side:float in [-1,1]:
		var seal := Sensors.KNOCK+Z*2.6*side
		_run(lower,K.spline(PackedVector3Array([seal-X*2.7,seal-X*6,Sensors.KNOCK-X*11+Z*side]),5),.85,false)
	ends.append([Sensors.KNOCK-X*8,-X])
	_release(_add(parent,"LowerHarness",lower,LOOM,LOWER_PULL),ends)
	# White tape marker, plain to see between runners 3 and 4 in the engine bay photo.
	var mark := []
	_tape(mark,Loom.path("LowerTrunk"),192,7,Loom.radius("LowerTrunk")+.35)
	_add(parent,"LowerHarnessTape",mark,Color("#cfcfca"),LOWER_PULL)


static func _engine(parent:Node3D) -> void:
	var loom := []
	var ends := []
	var cam := Valvetrain.cam_center(true)
	var out := Vector3(0,-.9,.436).normalized()
	ends.append([_plug(loom,Vector3(BlockHead.Head.SENSOR_FACE+7.4,cam.x,cam.y)+out*40.05,out,18,-PI/2),out])
	ends.append([_plug(loom,BlockHead.Head.COIL+Vector3(65.5,21.4,0),X),X])
	var speed := BoxFit.dir(VSS.AXIS)
	ends.append([_plug(loom,BoxFit.at(VSS.SOCKET)+speed*28.85,speed),speed])
	for id in ["EngineTrunk","RearTrunk","BodyLink","CoilLead","CamLead","OilLead","VSSLead","O2FLead"]: _lay(loom,id)
	loom.append(Line.knit(Loom.path("Riser"),Loom.radius("Riser")))
	for joint in [["EngineTrunk",2,20,9.4],["Riser",-16,16,10.4],["RearTrunk",0,14,10.2],["RearTrunk",142,24,9.6],["RearTrunk",-18,18,9.0]]: _tape(loom,Loom.path(joint[0]),joint[1],joint[2],joint[3])
	# Terminal seal of the oil pressure switch between the green shell and the wrap.
	_run(loom,PackedVector3Array([Sensors.SWITCH+Z*2.62,Sensors.SWITCH+Z*12]),1.1,false)
	ends.append([Sensors.SWITCH+Z*11,Z])
	ends.append([Loom.path("O2FLead")[-1],Y])
	loom.append(C101.build())
	_rail(parent,loom)
	_release(_add(parent,"EngineHarness",loom,LOOM,ENGINE_PULL),ends)
	_lower(parent)
	var ect := []
	Temperature.coolant(ect,Loom.path("ECTLead"),Loom.radius("ECTLead"))
	_release(_add(parent,"CoolantSensorLead",ect,LOOM,LOWER_PULL),[[Temperature.ECT-X*20,-X*1.3]],24,90)
	var iat := []
	var way := Temperature.inlet(iat,Loom.path("IATLead"),Loom.radius("IATLead"))
	_release(_add(parent,"IATLead",iat,LOOM,InductionParts.COOLER_TRAVEL+Temperature.Charge.pull("IATSeals")),[[Loom.path("IATLead")[0],Vector3.ZERO],[way,Vector3.ZERO]])
	_oxygen(parent)
	var field := []
	var alt := _plug(field,Accessories.pulley_center("alternator")+Accessories.GEN_FIELD+X*21.2,X,18,.32)
	_lay(field,"FieldLead")
	_release(_add(parent,"GeneratorField",field,LOOM,ENGINE_PULL),[[alt,X]])
	_solenoids(parent)


## Front lamp harness side: three legs from the boost valves, the air temperature and TIP
## leads and the fuse box harness, all to the joint in front of the controller.
static func _solenoids(parent:Node3D) -> void:
	var valves := []
	for i in 3:
		var leg := "SolenoidLeg%d"%i
		_lay(valves,leg,true,16)
		_tape(valves,Loom.path(leg),14,24,Loom.radius(leg)+.5)
		# Bare wires between the plug and the tape.
		for s:float in [-1,1]:
			var line := Line.cut(Loom.path(leg),0,18)
			for k in line.size(): line[k]+=(CarFit.PACK.basis*Z)*s*lerpf(2.35,1.0,float(k)/(line.size()-1))
			valves.append(F.piece(K.tube(line,.95,8)))
	_lay(valves,"SolenoidLoom")
	_tape(valves,Loom.path("SolenoidLoom"),0,16,9.2)
	_tape(valves,Loom.path("SolenoidLoom"),-22,22,9.2)
	_add(parent,"SolenoidBranch",valves,LOOM,ENGINE_PULL)
	var tip := []
	_lay(tip,"TIPBranch",true,0,-20)
	_lay(tip,"AirTempLead",false,5)
	_add(parent,"TIPBranch",tip,LOOM,ENGINE_PULL)
	# PL Powertrain Diagnostics p. 372, natural 3-way TIP, latch up.
	# K153 18 LB, K167 20 BR/YL, K6 18 VT/WT, 4.7 mm pitch as in F.plug().
	var wires := []
	var jackets := [Color("#64a9dc"),Color("#794527"),Color("#874ba5")]
	var stripes := [Color.TRANSPARENT,Color("#efc53a"),Color("#efece4")]
	var level := CarFit.LEVEL
	var run := Line.flip(Loom.path("TIPBranch"))
	for i in 3:
		var line := PackedVector3Array([level*(Boost.TIP+Vector3(-52,0,(1-i)*4.7))])
		for p in Line.even(run,3,26,4):
			line.append(p+level*Z*(1-i)*lerpf(4.7,1.7,clampf(line.size()/5.0,0,1)))
		wires.append(_paint([[K.tube(line,.81 if i==1 else .9,14)]],jackets[i],stripes[i],(Y+Z).normalized()))
	# K145 BR/OR and K167 BR/YL of the ambient temperature sensor in the air duct.
	for s:float in [-1,1]:
		var line := Line.cut(Loom.path("AirTempLead"),0,9)
		for k in line.size(): line[k]+=X*s*lerpf(2.35,.9,float(k)/(line.size()-1))
		wires.append(_paint([[K.tube(line,.85,10)]],Color("#6d4a33"),Color("#e07b30") if s<0 else Color("#e2c43c"),(Y+Z).normalized()))
	_add(parent,"TIPLeads",wires,Color.WHITE,ENGINE_PULL)
	var power := []
	_lay(power,"PDCBranch")
	# Rearward past the inner side of the strut tower to the grommet in the dash panel
	# (PL 8W-91 Fig. 4, two bay photos show it beside the battery post). C101 hangs on it.
	_lay(power,"BodyTrunk")
	_lay(power,"C101Lead")
	_tape(power,Loom.path("PDCBranch"),16,30,10.6)
	_tape(power,Loom.path("PDCBranch"),-26,26,10.6)
	_tape(power,Loom.path("BodyTrunk"),-22,22,9.7)
	_tape(power,Loom.path("BodyTrunk"),440,26,9.7)
	_tape(power,Loom.path("C101Lead"),0,16,6.8)
	# Grommet of the dash panel, about 100 mm across in Fig. 4.
	power.append(F.turn([[9.1,-16],[12.5,-16],[14,-7],[31,-5],[47,-4],[50,-1.5],[50,1.5],[47,4],[31,4.5],[22,16],[18,34],[9.1,34],[9.1,-16]],
		Loom.path("BodyTrunk")[-1],CarFit.LEVEL*Basis(X,PI*.5),40))
	_release(_add(parent,"PDCBranch",power,LOOM,PDCUnit.PULL),[[Loom.path("C101Lead")[0],CarFit.LEVEL*Z]])


## Noise capacitor 4606866AA on the coil supply, cars built after March 1st 2004. 8W - 91
## Fig. 15 gives its place across the view. The depth (30 mm) and what it is
## fastened to are not shown, so it hangs free here.
const CAPACITOR := Vector3(262,360.5,90)


static func _capacitor(parent:Node3D) -> void:
	var up := Vector3(.47,.88,0).normalized()
	var b := Basis(Z,up,Z.cross(up).normalized())
	var can := [F.plate(21,14,3,27,CAPACITOR,b*F.FLAT),F.turn([[4.4,0],[8.6,0],[8.6,1.6],[4.4,1.6],[4.4,0]],CAPACITOR-up*18-b.z*6.2,b*Basis(X,-PI/2)),
		F.plate(13,9,2,1.6,CAPACITOR-up*14.5-b.z*5.4,b)]
	_add(parent,"NoiseCapacitor",can,Color("#8f9293"),ENGINE_PULL,.62)
	var foot := CAPACITOR-up*13
	var end := Vector3(300,288,64)
	var tail := [F.plate(15,11,2,17,CAPACITOR+up*20.5,b*F.FLAT),
		F.piece(K.tube(K.spline(PackedVector3Array([CAPACITOR+up*27,CAPACITOR+up*35-b.z*2,CAPACITOR+up*33-b.z*12,CAPACITOR+up*6-b.z*18,foot-b.z*15+Vector3(0,-12,-2),Vector3(279,312,74),Vector3(292,296,67),end]),5),2.6,12))]
	_release(_add(parent,"NoiseCapacitorLead",tail,LOOM,ENGINE_PULL),[])


static func build(parent:Node3D) -> void:
	_capacitor(parent)
	_power_boxes(parent)
	_controller(parent)
	_feeds(parent)
	_trans(parent)
	_throttle_branch(parent)
	_engine(parent)
