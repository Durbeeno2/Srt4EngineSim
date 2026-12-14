## 2004 PL VIN S, charge air cooler to throttle body Figs. 15 & 27.
## refs/30-charge-pipes/08, Modern Performance 220273 (installed and
## loose) and 701162 connector views. Scaled to the existing hose diameter.
## Locations and dimensions are photo fits, not factory tolerances.
extends RefCounted

const I = preload("res://scripts/parts/induction.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const PLASTIC := Color("#272a2d")
const RUBBER := Color("#38393c")
const TIN := Color("#b9b6ab")
const AXIAL := F.FLAT


## Local +Y goes out of the insert. The red lock faces up the hose.
static func _frame() -> Basis:
	var normal := I.COLD_INSERT_AXIS.normalized()
	var side := I._basis_along(normal).x
	return Basis(normal.cross(side),side,-normal)


static func pull(key:String) -> Vector3:
	var side := _frame().y
	match key:
		"IATGrommet": return side*.013
		"IATSensor","IATContacts","IATProbe": return side*.050
		"IATPlug","IATLock","IATSeals","IATTerminals","IATRetainer": return side*.092
	return Vector3.ZERO


## Pivot at the end of the solenoid's upper rubber boot. First pull the
## lower hose off its barb, then swing behind the IAT plug as the bank rises.
static func release(group:Node3D, port:Vector3, t:float) -> void:
	var pivot := (port+Vector3.LEFT*8)*K.MM
	var tilt := Vector3.DOWN.cross(_frame().y)*.045*minf(t/.008,1.0)
	tilt += Vector3(-.088,0,.035)*smoothstep(.007,.03,t)
	tilt *= 1.0-smoothstep(.05,.12,t)
	# Allow the upper harness to rise past the air cleaner outlet.
	tilt += Vector3(.108,0,-.072)*smoothstep(.30,.69,t)
	var angle := tilt.length()
	var rot := Basis(tilt.normalized(),angle) if angle>0 else Basis.IDENTITY
	var xf := Transform3D(rot,pivot-rot*pivot)
	for key in ["TIPSupply","TIPHoseElbow"]:
		group.get_node(key).transform = xf


static func _insert(out:Dictionary) -> void:
	var side := _frame().y
	var bore := I._basis_along(I.COLD_INSERT_AXIS)*Basis(Vector3.RIGHT,PI/2)
	var end := I.COLD_INSERT_LENGTH
	var sleeve := F.turn([[30.9,0],[31.9,0],[32.6,1],[32.6,9.2],[32.1,10.2],
		[32.1,end-10.2],[32.6,end-9.2],[32.6,end-1],[31.9,end],[30.9,end]],
		I.COLD_INSERT_START,bore,48)
	var cuts := [[I.cold_tap(),side,1.65,-7,6],[I.cold_iat(),side,6.75,-7,6]]
	out["ChargeInsert"] = [F.port_shell(K.merge([sleeve]),cuts),PLASTIC,.07]
	var rings := []
	for s in [0.0,end-9.0]:
		rings.append(F.turn([[32.4,0],[34,0],[34.75,.65],[34.75,1.35],[34.4,1.75],
			[34.4,7.25],[34.75,7.65],[34.75,8.35],[34,9],[32.4,9],[32.4,0]],
			I.COLD_INSERT_START+bore.y*s,bore,48))
	out["ChargeFerrules"] = [K.merge(rings),Color("#1c2023"),.34]
	# Hollow take-off under the temperature sensor. The pressure transducer
	# itself is remote, connected through the red #1 solenoid.
	var tap := F.turn([[1.65,-.45],[4.7,-.45],[4.7,1.8],[3.7,2.7],[2.85,3.1],
		[2.85,10.3],[3.3,10.8],[3.3,11.6],[2.75,13],[1.65,13],[1.65,-.45]],
		I.cold_tap(),_frame(),24)
	out["ChargePressureTap"] = [K.merge([tap]),PLASTIC,.08]


## The last nine samples are the hose end and belong to the solenoid
## harness. A rolled lip sits over the barb and the neck grips the red line.
static func tip_boot(points:PackedVector3Array) -> ArrayMesh:
	var path := points.slice(-9)
	path.reverse()
	var start := path[0]
	var end := path[-1]
	var axis := path[-2].direction_to(end)
	var collar := F.turn([[2.85,0],[4.7,0],[5.1,.45],[5.1,1.55],[4.75,1.95],
		[4.75,3.5],[4.4,4.13],[2.85,4.13],[2.85,0]],start,_frame(),24)
	var neck := F.turn([[2,0],[4.17,0],[4.5,.35],[4.5,1.25],[4.12,1.7],
		[3.45,2.65],[2.1,2.65],[2,2.45],[2,0]],end-axis*.35,
		I._basis_along(axis)*Basis(Vector3.RIGHT,PI/2),24)
	path = path.slice(3)
	var tube := K.tube(path,PackedFloat32Array([4.45,4.58,4.6,4.55,4.4,4.15]),24,false)
	path.reverse()
	return K.merge([collar,F.piece(tube),F.piece(K.tube(path,2.6,24,false)),neck])


## The OEM push-in probe has a windowed cage, a blue bead thermistor,
## and a flanged barrel retained in rubber. The cage sits inside the bore.
static func _sensor(out:Dictionary) -> void:
	var grommet := F.turn([[5.55,-4],[7.75,-4],[8.15,-3.6],[8.15,-2.7],
		[6.75,-1.5],[6.75,1.05],[8.5,1.05],[8.7,1.5],[8.7,2.1],[8.2,2.6],
		[5.55,2.6],[5.55,-4]])
	out["IATGrommet"] = [[grommet],RUBBER,.0]
	var body := [F.turn([[0,-9.5],[5.45,-9.5],[6.15,-8.3],[6.15,-7.8],
		[5.55,-7.45],[5.55,2.6],[8.65,2.6],[8.85,3.05],[8.85,4],[8.15,4.55],
		[6.45,4.55],[6.45,9.2],[0,9.2]])]
	var pins := []
	for s in [-1.0,1.0]:
		body.append(F.plate(1.15,3.35,.5,11,Vector3(2.35*s,-14.85,0),AXIAL))
		pins.append(F.piece(K.tube(PackedVector3Array([Vector3(s,-9,0),
			Vector3(s,-14,0),Vector3(.45*s,-16.7,0)]),.33,8)))
	var arch := PackedVector3Array()
	for j in 13:
		var a := j*PI/12
		arch.append(Vector3(2.35*cos(a),-20.3-2.35*sin(a),0))
	body.append(F.piece(K.tube(arch,.59,12,false,null,2.65)))
	body.append(F.plate(5.2,3.35,1.25,1.45,Vector3(0,-14.4,0),AXIAL))
	var bead := F.turn([[0,-19],[.85,-18.7],[1.2,-18],[1.2,-16.9],[.9,-16],[0,-15.7]],
		Vector3.ZERO,Basis.IDENTITY,16)
	out["IATProbe"] = [[bead],Color("#489bc4"),.06]
	F.socket(body,pins,Vector3.UP*10,Basis.IDENTITY,2)
	for s in [-1.0,1.0]:
		body.append(F.plate(.95,1.45,.35,5.8,Vector3(5.15*s,22,-6.2),AXIAL))
	out["IATSensor"] = [body,PLASTIC,.06]
	out["IATContacts"] = [pins,TIN,.71]


## Open-sided latch window and continuous curved skirt over the socket.
static func _shroud() -> Array:
	var p := PackedVector2Array([Vector2(-9.4,-6.7),Vector2(-7.7,-10.6),
		Vector2(-6.1,-10.6),Vector2(-6.1,-8.65),Vector2(-7.95,-5.4)])
	p.append_array(K.circle(3.7,Vector2(-4.25,3.75),6,PI,PI/2))
	p.append_array(K.circle(3.7,Vector2(4.25,3.75),6,PI/2,0))
	p.append_array(PackedVector2Array([Vector2(7.95,-5.4),Vector2(6.1,-8.65),
		Vector2(6.1,-10.6),Vector2(7.7,-10.6),Vector2(9.4,-6.7)]))
	p.append_array(K.circle(5.15,Vector2(4.25,3.75),6,0,PI/2))
	p.append_array(K.circle(5.15,Vector2(-4.25,3.75),6,PI/2,PI))
	return F.piece(K.extrude(p,14.5),Vector3.UP*21.75,AXIAL)


## 2004 Powertrain Diagnostics p. 361, black 2-way connector. K21 IAT
## signal and K4 sensor ground. Stop at the wire seals like the injector
## plugs. The vehicle-side loom is outside the engine assembly.
static func _plug(out:Dictionary) -> void:
	var body := [_shroud(),F.plate(17.8,16.25,4.75,5,Vector3.UP*27.6,AXIAL),
		F.plate(12,10,3.9,8,Vector3.UP*33.8,AXIAL),
		F.plate(13.8,11.2,3.8,1.45,Vector3.UP*37.7,AXIAL),
		F.plate(10.6,6.6,1.9,1.65,Vector3.UP*38.8,AXIAL)]
	var latch := [F.plate(9.4,2,.9,6,Vector3(0,29.2,-10),AXIAL),
		F.plate(10.5,2.4,.85,1.7,Vector3(0,32.2,-10.8),AXIAL)]
	var apertures := []
	var sockets := []
	var seals := []
	for s in [-1.0,1.0]:
		# Raised protective cheeks and guides beside the sliding latch.
		body.append(F.plate(1.45,1.35,.52,13.8,Vector3(9.42*s,21.75,2.9),AXIAL))
		body.append(F.plate(1.75,6.9,.7,9,Vector3(6.9*s,32.2,-7.55),AXIAL))
		body.append(F.plate(1.3,2.4,.4,14,Vector3(4.4*s,23.1,-8.95),AXIAL))
		body.append(F.plate(4.3,1.25,.5,7.6,Vector3(2.55*s,32.6,-7.8),AXIAL))
		latch.append(F.plate(1.15,1.8,.43,10,Vector3(5.34*s,26,-9.95),AXIAL))
		var x:float = s*2.35
		apertures.append(BlockHead._at(K.rounded_rect(2.2,1.4,.3,3),Vector2(x,0)))
		sockets.append(F.plate(2.15,1.33,.24,2,Vector3(x,21.3,0),AXIAL))
		seals.append(F.turn([[.93,38],[2.12,38],[2.12,39.1],[1.83,39.4],
			[1.83,39.9],[2.04,40.1],[2.04,40.8],[1.6,41.2],[.93,41.2],[.93,38]],
			Vector3.RIGHT*x,Basis.IDENTITY,16))
	body.append(F.plate(9.75,1.45,.6,1.75,Vector3(0,16.75,-9.1),AXIAL))
	body.append(F.plate(14.3,1.5,.65,7.3,Vector3(0,18.2,-10.25),AXIAL))
	apertures.append(BlockHead._at(K.rounded_rect(3.6,1.55,.35,3),Vector2(0,2.75)))
	var retainer := BlockHead._drilled(K.rounded_rect(11.55,9.5,2.65),apertures,12.8)
	out["IATRetainer"] = [[F.piece(retainer,Vector3.UP*18.85,AXIAL)],Color("#c5c1b4"),.02]
	out["IATLock"] = [latch,Color("#c34333"),.04]
	out["IATPlug"] = [body,Color("#32353a"),.07]
	out["IATSeals"] = [seals,Color("#191d20"),.01]
	out["IATTerminals"] = [sockets,TIN,.71]


static func build() -> Dictionary:
	var parts := {}
	_sensor(parts)
	_plug(parts)
	var mount := Transform3D(_frame(),I.cold_iat()*K.MM)
	for key in parts:
		var pieces:Array = parts[key][0]
		for piece in pieces:
			piece[1] = mount*piece[1]
		parts[key][0] = K.merge(pieces)
	_insert(parts)
	return parts
