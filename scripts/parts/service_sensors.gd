## PL/SRT-4 Group 8I pp.10-11 Figs.21–23 (bolt-through knock pickup),
## 8W-80 oil pressure signal G6, Group 14 heated oxygen sensor procedure
## (M18 x 1.5), Modern Performance 221179 rear oil pressure switch and
## MPx elbow/downpipe. Axial dimensions other than O2 threads, connector
## clocking, block pad centres and lead bends are visual estimates in mm.
extends RefCounted

const F = preload("res://scripts/parts/fuel_system.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
## Harness ends at the upper rear timing-cover corner and the left body
## branch at the tunnel. PL/SRT-4 8W-91 Figs 4,16,18 and 14-43 Fig 49.
## Connector of the upstream sensor beside the head's rear corner. It and the lead are solved from
## 8W - 91 Fig. 16 and 14 - 43 Fig. 49 together (about 5 mm).
const UPPER := Vector3(-183.5,351.4,150)
const UPPER_LEAD := [Vector3(-97.8,201,193.6),Vector3(-105,214.6,190),Vector3(-113,229,186.5),Vector3(-125,245,184),Vector3(-140,259.5,181.5),
	Vector3(-155,267.8,177),Vector3(-168,276.4,168.5),Vector3(-178,287,159.8),Vector3(-182.6,300,153),Vector3(-183.3,310,150.8)]
const LOWER := Vector3(188,47,535)
## Bore centres are read from the figures below, not measured OEM coordinates.
## PL 9-148/149 Figs 103–104 and the registered rear casting. The
## one-way green socket is called out on PL 8W-91-3, Fig 15. 4608303AB,
## 3/8–18 NPTF by replacement cross-reference, projection is a visual fit.
const SWITCH_PORT := Vector3(163,92,82)
const SWITCH := SWITCH_PORT+Vector3.BACK*62.
const SWITCH_OD := 17.145
const SWITCH_PITCH := 25.4/18.
## Threaded boss on the front of the measured block. The plug points to the timing
## side, as it shows between runners 2 and 3 in the engine bay photo.
const KNOCK_SEAT := Vector3(-.3,219.1,-91.3)
const KNOCK := KNOCK_SEAT+Vector3(-60,-3,-18)
const Y := Vector3.UP


static func _assembly(parent: Node3D, label: String, shift: Vector3) -> Node3D:
	var part := Node3D.new()
	part.name = label
	part.set_meta("explode",shift*K.MM)
	parent.add_child(part)
	return part


static func _mesh(part: Node3D, label: String, pieces: Array, mat: Material) -> void:
	var n := MeshInstance3D.new()
	n.name = label
	n.mesh = K.merge(pieces)
	n.material_override = mat
	n.set_meta("opaque_mat",n.material_override)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.add_child(n)


## 2004 EDV 56029049AA / 5033200AA product photos, 8W-80-46 face views.
## Both black shrouds have a rectangular side catch and a yellow insert.
## Numbered from the latch on the mating face in the mirrored assembly.
static func oxygen_cavity(pin:int) -> Vector3:
	return Vector3(-2.6 if pin%2==0 else 2.6,0,-2.6 if pin<2 else 2.6)


## The harness half exits on +Y at the 2 × 2 cavity centers used by the loom.
static func _oxygen_plug(part:Node3D,end:Vector3,m:Dictionary) -> void:
	var b := InductionParts._basis_along(Y)
	var shell := [F.plate(18,17,3,13,end-Y*27.5,b),
		F.plate(20,19,3,2,end-Y*22,b),F.plate(19,18,3,18,end-Y*9,b),
		F.plate(21,20,3,2,end-Y*3,b),F.plate(21,19,3,2,end-Y*17,b)]
	# The raised side clip is a loop, with daylight through the window.
	var loop := K.frame_plate(K.rounded_rect(12,18,2),K.rounded_rect(8,13.5,1),2)
	shell.append(F.piece(loop,end+Vector3(0,-17,-13)))
	for side in [-1,1]:
		shell.append(F.plate(2,5,.6,5,end+Vector3(5*side,-23,-10.5)))
		shell.append(F.plate(1.8,3,.45,10,end+b*Vector3(9.4*side,2,-10),b))
	for k in 3:
		shell.append(F.plate(9,1,.4,1.6,end+Vector3(0,-14+2*k,-14.4)))
	var seals := [F.plate(19,18,3,1,end-Y*18.5,b)]
	for i in 4:
		var p := end+oxygen_cavity(i)
		seals.append(F.turn([[.99,0],[2.1,0],[2.1,.7],[1.75,1.1],[2,1.4],
			[2,2],[1.72,2.6],[.99,2.6],[.99,0]],p,Basis.IDENTITY,12))
		seals.append(F.turn([[.93,-36],[1.9,-36],[2.15,-34],[.93,-34],[.93,-36]],p,Basis.IDENTITY,12))
	var key := [F.plate(17.8,16.6,3,2,end-Y*20,b),
		F.plate(5,2,.7,3.5,end+Vector3(0,-19.5,-9.8))]
	_mesh(part,"Connector",shell,m.nylon)
	_mesh(part,"Seals",seals,m.rubber)
	_mesh(part,"SlideLock",key,EngineMaterial.make(Color("#dfbc4a"),.02,.47))


## Plug rear face at the loom hand-off. Separate perimeter seal and slide lock.
static func _plug(part: Node3D, end: Vector3, axis: Vector3, ways: int, m: Dictionary) -> void:
	var b := InductionParts._basis_along(axis)
	var w := 14 if ways == 1 else 19
	var h := 13
	var nylon := [
		F.plate(w,h,3,19,end-axis*9.5,b),
		F.plate(w+2,h+2,3,2,end-axis*3,b),
		F.plate(w+1,h+1,3,3,end-axis*17,b),
		F.plate(7,3,1,12,end+b*Vector3(0,h*.5+1,-11),b)]
	var seals := [F.plate(w+.4,h+.4,3,1.5,end-axis*14.5,b)]
	for i in ways:
		var p := end+b*Vector3(0 if ways==1 else (-2.6 if i==0 else 2.6),0,0)
		seals.append(F.turn([[0,0],[2.1,0],[2.1,1],[1.8,1.5],[1.8,2.6],[0,2.6]],p,TurboParts._duct_basis(axis),12))
	_mesh(part,"Connector",nylon,EngineMaterial.make(Color("#2e674e"),.05,.5) if ways==1 else m.nylon)
	_mesh(part,"Seals",seals,m.rubber)
	_mesh(part,"SlideLock",[F.plate(4,2,.4,5,end+b*Vector3(0,h*.5+3,-8),b)],m.lock)


## Keep the four sensor-side leads and sleeve on one draw call. Colors are
## taken from the sensor pigtails, before the engine-harness color change.
static func _colored(parts:Array,tint:Color) -> Array:
	var a := K.merge(parts).surface_get_arrays(0)
	var color := PackedColorArray()
	color.resize(a[Mesh.ARRAY_VERTEX].size())
	color.fill(tint.srgb_to_linear())
	a[Mesh.ARRAY_COLOR]=color
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return F.piece(mesh)


static func _pigtail(part:Node3D,lead:PackedVector3Array,upper:bool,jacket:Array) -> void:
	var exit := lead.size()-5
	var sleeve := lead.slice(5,exit+1)
	jacket.append(F.piece(K.tube(sleeve,3.7,12)))
	# Fig 48 shows the upstream band. Body clip stations on the tunnel
	# are illustrative, as the manual only identifies the route.
	for i in ([19] if upper else [13,24]):
		var b := Basis(Quaternion(Y,lead[i].direction_to(lead[i+1])))
		jacket.append(F.turn([[3.6,-3],[4.8,-3],[4.8,3],[3.6,3],[3.6,-3]],lead[i],b,16))
		jacket.append(F.plate(4,6,.8,3,lead[i]+b.z*5,b))
	var parts := [_colored(jacket,Color("#25262a"))]
	var colors := ["#d8d5ca","#d8d5ca","#939392","#222225"]
	var start := InductionParts._basis_along(lead[0].direction_to(lead[1]))
	var finish := InductionParts._basis_along(Y)
	for i in 4:
		var q := finish.inverse()*oxygen_cavity(i)*(1.17/2.6)
		var sensor := lead.slice(0,7)
		var plug := lead.slice(exit-1)
		for j in sensor.size(): sensor[j]+=start*q
		for j in plug.size():
			var offset := q.lerp(q*(2.6/1.17),smoothstep(1,plug.size()-2,j))
			plug[j]+=finish*offset
		parts.append(_colored([F.piece(K.tube(sensor,.97,8,false)),F.piece(K.tube(plug,.8,10,false))],Color(colors[i])))
	_mesh(part,"BootAndLead",parts,EngineMaterial.make(Color.WHITE,.025,.64))


static func _oxygen(parent: Node3D, upper: bool, m: Dictionary) -> void:
	var a := TurboParts.oxygen_axis(upper)
	var c := TurboParts.oxygen_seat(upper)
	var b := TurboParts._duct_basis(a)
	var part := _assembly(parent,"UpstreamO2" if upper else "DownstreamO2",
		Vector3(-240,190,330) if upper else Vector3(-95,-130,240))
	var thread := [[0,-26],[5,-26],[6,-24],[6,-14],[8.2,-14]]
	for i in 8:
		var t := -14.0+i*1.5
		thread.append([9,t+.6])
		thread.append([8.2,t+1.5])
	thread.append_array([[8.2,0],[11,0],[11,1.4],[0,1.4]])
	var steel := [F.turn(thread,c,b),F.turn([[0,1.4],[12.7,1.4],[12.7,10],[0,10]],c,b,6),
		F.turn([[0,10],[10,10],[10,12],[8,14],[8,25],[7,26],[7,28],[7.6,29],[7.6,33],
			[7,34],[7,36],[7.6,37],[7.6,39],[6.5,42],[0,42]],c,b)]
	var jacket := [F.turn([[0,42],[5.6,42],[5,47],[4,48],[0,48]],c,b)]
	# Tip slots stay on the heated probe when its pigtail is isolated.
	var slots := []
	for i in 8:
		var d := b*Vector3(cos(i*PI/4),0,sin(i*PI/4))
		slots.append(F.plate(2,6,.9,.4,c-a*19+d*6,Basis(a.cross(d),a,d)))
	var end := UPPER if upper else LOWER
	var lead := PackedVector3Array([c+a*47,c+a*59])
	if upper:
		# Over the top of the generator's heat shield, 14 - 43 step 2.
		lead.append_array(PackedVector3Array(UPPER_LEAD))
		lead.append(end-Vector3.UP*34)
		lead=K.spline(lead,4)
	else:
		# Slack loop on the driver's side of the converter, drawn free of it. An estimate.
		lead.append_array(PackedVector3Array([Vector3(211,58,570),Vector3(228,48,564),Vector3(237,28,557),Vector3(235,2,549),Vector3(222,-20,542),
			Vector3(204,-27,537),Vector3(191,-14,535)]))
		lead.append(end-Vector3.UP*34)
		lead=K.spline(lead,4)
	_mesh(part,"Probe",[_colored(steel,Color("#a09a91")),_colored(slots,Color("#25262a"))],
		EngineMaterial.make(Color.WHITE,.78,.34))
	_pigtail(part,lead,upper,jacket)
	_oxygen_plug(part,end,m)
	if upper:
		# 8W-91 Fig 16 shows the connector retained at the rear corner.
		# Fit the folded tab to the existing head boss. The tab profile
		# and choice of fixing are estimates, not dimensioned by the FSM.
		var boss := Vector3(-193,335,110)
		var frame := Basis(Vector3.RIGHT,PI*.5)
		var foot := BlockHead._drilled(K.rounded_rect(16,22,5),[K.circle(3.65,Vector2(0,-3))],1.6)
		var bracket := [F.piece(foot,boss+Vector3(0,3,.8)),
			F.turn([[0,-7],[3.3,-7],[3.3,1.6],[7,1.6],[7,2.8],[0,2.8]],boss,frame,16),
			F.turn([[0,2.8],[5.6,2.8],[5.6,7],[0,7]],boss,frame,6),
			F.plate(15,25,1.3,1.6,Vector3(-188.5,346.5,122.8),F.FLAT),
			F.plate(7,26,1.2,1.6,end+Vector3(0,-18,-15.8)),
			F.plate(6,1.65,.4,4.2,end+Vector3(0,-11.2,-13.9))]
		_mesh(part,"OxygenRetainer",bracket,m.steel)


static func build(parent: Node3D) -> void:
	var m := {
		"rubber":EngineMaterial.make(Color("#242428"),.02,.73),
		"nylon":EngineMaterial.make(Color("#333338"),.05,.39),
		"steel":EngineMaterial.make(Color("#a09a91"),.78,.34),
		"lock":EngineMaterial.make(Color("#b52e22"),.03,.48)}
	for upper in [true,false]:
		_oxygen(parent,upper,m)
	var switch := _assembly(parent,"OilPressureSwitch",Vector3(0,0,125))
	var c := SWITCH_PORT
	var b := TurboParts._duct_basis(Vector3.BACK)
	const Fastener = preload("res://scripts/parts/flange_bolt.gd")
	var thread:=Fastener.thread(SWITCH_OD*.5,SWITCH_PITCH,0.,11.4,28,1./16.)
	_mesh(switch,"SwitchBody",[
		[thread,Transform3D(Basis(Vector3.RIGHT,-PI*.5),c*K.MM)],
		F.turn([[0,-3],[1.55,-3],[1.55,-11.7],[1.9,-12],[6.8,-12],[7.48,-11.4],
			[7.35,-11.3],[7.35,-1],[7.9,0],[10.7,0],[11,1.1],[11,2.6],[0,2.6]],c,b),
		F.turn([[0,2.6],[13.3,2.6],[15.5,3.9],[15.5,14.7],[13.4,16],[0,16]],c,b,6),
		F.turn([[0,16],[14.2,16],[14.2,18],[13.8,18.5],[14.2,19],[14.2,20],[13,21],[0,21]],c,b)],m.steel)
	_mesh(switch,"SwitchSocket",[
		F.turn([[0,21],[12,21],[12,26],[9,30],[9,33],[0,33]],c,b),
		F.plate(16,15,4,12,c+Vector3.BACK*38)],m.nylon)
	_plug(switch,SWITCH,Vector3.BACK,1,m)
	var knock := _assembly(parent,"KnockSensor",Vector3(-78,-20,-123))
	c = KNOCK_SEAT
	b = TurboParts._duct_basis(Vector3.FORWARD)
	_mesh(knock,"PiezoRing",[
		F.turn([[7,0],[14,0],[16,3],[16,15],[14,18],[7,18],[7,0]],c,b),
		F.plate(16,13,3,31,KNOCK+Vector3(34.5,1.5,6.5),InductionParts._basis_along(Vector3.LEFT))],m.nylon)
	_mesh(knock,"SleeveAndBolt",[
		F.turn([[0,-11],[4,-11],[4,-1],[13,-1],[13,0],[7,0],[7,18],[10,18],[10,20],[0,20]],c,b),
		F.turn([[0,20],[7.5,20],[7.5,25],[0,25]],c,b,6)],m.steel)
	_plug(knock,KNOCK,Vector3.LEFT,2,m)
