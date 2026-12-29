## Moulded insert of the cold charge hose 5278973AF, PL 14-46 and 11-10 Figs. 15 and 27.
## Measured on the loose hose in refs/30-charge-pipes/08: rings 90 mm apart, sensor nearer to the
## throttle, pressure fitting 29 mm further down. Plug views: Modern Performance 220273, 701162.
extends RefCounted

const H = preload("res://scripts/parts/charge_hoses.gd")
const K = preload("res://scripts/parts/mesh_kit.gd")
const Line = preload("res://scripts/parts/line_kit.gd")
const F = preload("res://scripts/parts/fuel_system.gd")
const PLASTIC := Color("#272a2d")
const RUBBER := Color("#38393c")
const TIN := Color("#b9b6ab")
const AXIAL := F.FLAT
## The sensor's socket stands this much above the seat drawn below, and its plug with it.
const LIFT := 3.8
## Length of the pressure fitting and the place of the sensor's wires above the insert.
const TAP_LENGTH := 20.1
const WIRES := 41.2+LIFT


## Local +Y goes out of the insert. The red lock faces up the hose.
static func _frame() -> Basis:
	return Basis(H.SIDE.cross(H.AXIS),H.SIDE,H.AXIS)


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
	var side := H.SIDE
	var along := Basis(Quaternion(Vector3.UP,H.AXIS))
	# Bore, the two ends inside the hoses, a pair of stop ribs next to each and the smooth middle.
	var sleeve := F.turn([[27.4,-59],[28.7,-59],[29.35,-57.5],[29.35,-33],[34.2,-33],[34.5,-32.4],[34.5,-29],[34,-28.5],[32,-28.4],[32,-27],
		[33,-26.9],[33.4,-26.4],[33.4,-23.6],[33,-23.1],[30.4,-22.8],[29.9,-22],[29.9,30.4],[30.4,31],[33,31.1],[33.4,31.6],[33.4,34.2],[33,34.6],
		[32,34.7],[32,35.7],[34,35.8],[34.5,36.3],[34.5,37.9],[34.2,38.5],[29.35,38.5],[29.35,63.5],[28.7,65],[27.4,65],[27.4,-59]],H.MIDDLE,along,64)
	var cuts := [[H.tap_seat(),side,1.9,-7,6],[H.sensor_seat(),side,6.75,-7,6]]
	out["ChargeInsert"] = [F.port_shell(K.merge([sleeve]),cuts),PLASTIC,.07]
	var rings := []
	for s:float in H.RINGS:
		rings.append(F.turn([[35.02,-8.4],[37.4,-8.4],[40.2,-5.6],[41,-4.3],[41,4.3],[40.2,5.6],[37.4,8.4],[35.02,8.4],[35.02,-8.4]],H.MIDDLE+H.AXIS*s,along,64))
	out["ChargeFerrules"] = [K.merge(rings),Color("#1c2023"),.34]
	# Fitting below the temperature sensor. The pressure transducer itself is remote,
	# connected through the red hose of solenoid 1.
	var tap := F.turn([[1.9,-.45],[5.2,-.45],[5.2,.5],[4,1.1],[3.4,1.9],[3.4,16.8],[3.75,17.5],[3.75,18.9],[3.2,TAP_LENGTH],[1.9,TAP_LENGTH],[1.9,-.45]],
		H.tap_seat(),_frame(),28)
	out["ChargePressureTap"] = [K.merge([tap]),PLASTIC,.08]


## The last 18 mm of the red line carry the rubber elbow, pushed 8 mm further over the barb.
## A rolled lip sits over the barb and the neck grips the line.
static func tip_boot(points:PackedVector3Array) -> ArrayMesh:
	var run := Line.flip(points)
	var path := PackedVector3Array([run[0]+run[1].direction_to(run[0])*8])
	path.append_array(run)
	path = Line.even(path,0,26,2.6)
	var start := path[0]
	var end := path[-1]
	var axis := path[-2].direction_to(end)
	var collar := F.turn([[3.45,0],[5.3,0],[5.7,.45],[5.7,1.55],[5.35,1.95],
		[5.35,3.5],[5.05,4.13],[3.45,4.13],[3.45,0]],start,_frame(),24)
	var neck := F.turn([[2,0],[4.17,0],[4.5,.35],[4.5,1.25],[4.12,1.7],
		[3.45,2.65],[2.1,2.65],[2,2.45],[2,0]],end-axis*.35,
		Basis(Quaternion(Vector3.UP,axis)),24)
	path = path.slice(1)
	# Stretched over the fitting's barb, then down to the size of the line.
	var radii := PackedFloat32Array()
	var bore := PackedFloat32Array()
	for k in path.size():
		var d := float(k)/(path.size()-1)
		radii.append(lerpf(5.2,4.15,smoothstep(.35,.7,d)))
		bore.append(lerpf(3.45,2.6,smoothstep(.35,.7,d)))
	var tube := K.tube(path,radii,24,false)
	path.reverse()
	bore.reverse()
	return K.merge([collar,F.piece(tube),F.piece(K.tube(path,bore,24,false)),neck])


## The OEM push-in probe has a windowed cage, a blue bead thermistor,
## and a flanged barrel retained in rubber. The cage sits inside the bore.
static func _sensor(out:Dictionary) -> void:
	var grommet := F.turn([[5.55,-4],[7.75,-4],[8.15,-3.6],[8.15,-2.7],
		[6.75,-1.5],[6.75,.25],[10.6,.25],[10.8,.7],[10.2,2.4],[8.9,4.2],[7.7,5.2],
		[5.55,5.2],[5.55,-4]])
	out["IATGrommet"] = [[grommet],RUBBER,.0]
	var body := [F.turn([[0,-9.5],[5.45,-9.5],[6.15,-8.3],[6.15,-7.8],
		[5.55,-7.45],[5.55,5.2],[6.6,5.2],[6.6,6],[4.7,6.6],[4.7,9.2+LIFT],[0,9.2+LIFT]])]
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
	F.socket(body,pins,Vector3.UP*(10+LIFT),Basis.IDENTITY,2)
	for s in [-1.0,1.0]:
		body.append(F.plate(.95,1.45,.35,5.8,Vector3(5.15*s,22+LIFT,-6.2),AXIAL))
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
## signal and K4 sensor ground. The two leads in temperature_leads.gd
## seat in these seals when both groups are visible.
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
	var fixed := parts.keys()
	_plug(parts)
	var mount := Transform3D(_frame(),H.sensor_seat()*K.MM)
	for key in parts:
		var place := mount if key in fixed else mount.translated_local(Vector3.UP*LIFT*K.MM)
		var pieces:Array = parts[key][0]
		for piece in pieces:
			piece[1] = place*piece[1]
		parts[key][0] = K.merge(pieces)
	_insert(parts)
	return parts
