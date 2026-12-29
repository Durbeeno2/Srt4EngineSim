## Pump geometry stays with its original visibility group. Only the drive
## train rotates. Exploded offsets are for inspection, not service steps.
const Oil = preload("res://scripts/parts/oil_pump.gd")
const Water = preload("res://scripts/parts/water_pump.gd")
const Gear = preload("res://scripts/parts/gerotor.gd")
const M = preload("res://scripts/parts/engine_material.gd")
const S = preload("res://scripts/engine_specs.gd")
const MM := MeshKit.MM

var _inner: MeshInstance3D
var _ring: MeshInstance3D
var _oil: Array[MeshInstance3D] = []
var _water: Array[MeshInstance3D] = []
var _spin: Array[MeshInstance3D] = []


func _part(model: EngineModel, name: String, mesh: Mesh, mat: Material, travel: Vector3,
		xf := Transform3D.IDENTITY, oil := true) -> MeshInstance3D:
	var piece := model._add(&"block" if oil else &"belt",mesh,mat,xf,name)
	piece.set_meta("pump_origin",xf.origin)
	piece.set_meta("pump_travel",travel*MM)
	if oil: _oil.append(piece)
	else: _water.append(piece)
	return piece


func install_oil(model: EngineModel) -> void:
	var pump := Oil.build()
	var alloy := M.make(Oil.CAST,.59,.49,true,.24)
	var iron := M.make(Color("#777675"),.66,.42)
	var steel := M.make(M.MACHINED_STEEL,.77,.29)
	var dark := M.make(Color("#34353b"),.54,.42)
	var rubber := M.make(Color("#211f21"),.02,.57)
	_part(model,"OilPumpCover",pump.housing,alloy,Vector3.LEFT*109)
	_part(model,"OilPumpBolts",pump.mounts,steel,Vector3.LEFT*137)
	_part(model,"OilPumpPlate",pump.plate,iron,Vector3.LEFT*31)
	_part(model,"OilPumpScrews",pump.screws,dark,Vector3.LEFT*12)
	_part(model,"OilPumpSockets",pump.sockets,rubber,Vector3.LEFT*12)
	_part(model,"OilPumpSeal",pump.seal,rubber,Vector3.LEFT*133)
	_part(model,"OilPumpORing",pump.oring,M.make(Color("#793a38"),.03,.46),Vector3.LEFT*64)
	var internal := M.make(M.MACHINED_STEEL,.77,.29,false)
	var xf := Transform3D(RotatingParts.yz_plane(),Vector3.RIGHT*Gear.ROTOR_X*MM)
	_inner = _part(model,"OilPumpInner",Gear.inner_mesh(),internal,Vector3.LEFT*54,xf)
	xf.origin += Vector3(0,Gear.CENTER.y,-Gear.CENTER.x)*MM
	_ring = _part(model,"OilPumpOuter",Gear.ring_mesh(),M.make(Color("#aea695"),.78,.35,false),Vector3.LEFT*79,xf)
	var at := Transform3D(Basis(),Oil.RELIEF*MM)
	_part(model,"OilPumpPlunger",pump.valve.plunger,internal,Vector3(-109,-84,0),at)
	_part(model,"OilPumpSpring",pump.valve.spring,M.make(Color("#777675"),.66,.42,false),Vector3(-109,-112,0),at)
	_part(model,"OilPumpPlug",pump.valve.plug,steel,Vector3(-109,-135,0),at)
	_part(model,"OilPumpClip",pump.valve.clip,dark,Vector3(-109,-148,0),at)


func install_water(model: EngineModel, drive: Node3D) -> void:
	var pump := Water.build()
	var alloy := M.make(Color("#a5a6a5"),.57,.47,true,.22)
	var steel := M.make(M.MACHINED_STEEL,.76,.36)
	var rubber := M.make(Color("#22222a"),.06,.53)
	for row in [["WaterPump",pump.body,alloy,29],["WaterPumpBolts",pump.bolts,steel,3],
			["WaterPumpGasket",pump.seal,rubber,62],["WaterPumpBearing",pump.bearing,steel,51],
			["WaterPumpPacking",pump.packing,rubber,67],
			["WaterPumpSeat",pump.ring,M.make(Color("#bab6a5"),.04,.39),81]]:
		_part(model,row[0],row[1],row[2],Vector3.RIGHT*row[3],Transform3D.IDENTITY,false)
	var shaft := model._child(drive,Water.shaft(),M.make(M.MACHINED_STEEL,.76,.36,false))
	shaft.name = "WaterPumpShaft"
	var impeller := model._child(drive,Water.impeller(),M.make(Color("#989791"),.71,.37,false))
	impeller.name = "WaterPumpImpeller"
	_spin = [shaft,impeller]


func rotate(degrees: float, cycles: int) -> void:
	var phase := fposmod((degrees+720.0*(cycles%Gear.RING))*Gear.INNER/Gear.RING,360.0)
	_inner.basis = Basis(Vector3.RIGHT,S.TURN*deg_to_rad(degrees))*RotatingParts.yz_plane()
	_ring.basis = Basis(Vector3.RIGHT,S.TURN*deg_to_rad(phase))*RotatingParts.yz_plane()


func separate(t: float, isolated_water := false, register := 0.) -> void:
	var pull := maxf(0,(t-.032)/.968)
	for piece in _oil:
		# Stay coaxial with the descending crank as the pump comes off.
		var travel: Vector3 = piece.get_meta("pump_travel")
		piece.position = Vector3(piece.get_meta("pump_origin"))+travel*pull+EngineModel.EXPLODE[&"rotating"]*t
		if piece.name=="OilPumpBolts":
			# Extract the shanks from both webs before the crank drops.
			# Hold them clear until the timing belt passes the heads.
			var clear := -.00825*smoothstep(0,.002,t)
			piece.position.x = lerpf(clear,travel.x,maxf(0,(t-.092)/.908))
	# The installed stack stays in the space ahead of the steering bracket.
	# The isolated bench view gives each element a separate axial station.
	var spread := t if isolated_water else t*.29
	for piece in _water:
		# Leave the backplate with the belt. Slide the four screws clear
		# before separating the bearing and face seal from the impeller.
		piece.position = Vector3(piece.get_meta("pump_origin"))+Vector3(piece.get_meta("pump_travel"))*spread
		piece.position.x-=register
		# Keep the casting clear of the bearing shoulder in the compact
		# belt stack. The isolated view has room for full axial travel.
		if piece.name=="WaterPump" and not isolated_water:
			piece.position.x -= .0055*t
	_spin[0].position = Vector3.RIGHT*.009*spread
	_spin[1].position = Vector3.RIGHT*.103*spread
