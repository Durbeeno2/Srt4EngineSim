## Directional 3D overlays follow the same hose and tube splines as the
## mechanical builders. Internal passages, core headers and short bridges
## between pressure nodes represent topology, not surveyed gallery drillings.
extends RefCounted

const Rad = preload("res://scripts/parts/radiator_hoses.gd")
const Heat = preload("res://scripts/parts/heater_hoses.gd")
const Purge = preload("res://scripts/parts/purge.gd")
const PCV = preload("res://scripts/parts/pcv_hose.gd")
const Water = preload("res://scripts/parts/water_pump.gd")
const Feed = preload("res://scripts/parts/fuel_feed.gd")
const Fuel = preload("res://scripts/parts/fuel_system.gd")
const Cooler = preload("res://scripts/parts/oil_cooler_lines.gd")
const Pump = preload("res://scripts/parts/oil_pump.gd")
const Pan = preload("res://scripts/parts/oil_pan.gd")
const COLORS := {"Oil":Color("#ffbc46"),"Coolant":Color("#4cdcff"),"Vacuum":Color("#b6ff91"),
	"Boost":Color("#ff7294"),"Fuel":Color("#43e4ab"),"Exhaust":Color("#efabff")}


static func _add(routes:Dictionary,group:String,rate:String,full_scale:float,mm:PackedVector3Array) -> void:
	var c:=Curve3D.new()
	# Screen arrows use centreline points only. Parallel transport of an
	# unused 3D up vector is singular at reversals and tiny hose segments.
	c.up_vector_enabled=false
	c.bake_interval=.009
	c.set_meta("channel",rate)
	c.set_meta("range",full_scale)
	for p in mm:
		var at:=Vector3(-p.x,p.y,p.z)*.001
		if c.point_count==0 or c.get_point_position(c.point_count-1).distance_squared_to(at)>1.e-10:
			c.add_point(at)
	routes[group].append(c)


static func build() -> Dictionary:
	var routes:={}
	for key in COLORS: routes[key]=[]
	_oil(routes)
	_coolant(routes)
	_air(routes)
	_fuel(routes)
	return routes


static func _oil(r:Dictionary) -> void:
	# Strainer, pickup, rotors, pressure column, pan gallery, filter, then
	# back up through the pump to the gallery boss. Hidden drillings are shown
	# as straight runs.
	var main:=PackedVector3Array([Pan.BELL,Vector3(-74,-145,-85),Vector3(-186,-144,-85),Vector3(-236,-130,-54),
		Pump.PICKUP,Vector3(-227,-20,-20),Vector3(-232,30,40),Vector3(-250,0,49.6),Vector3(-255.3,-60,50.2),
		Vector3(-256,-150,52),Vector3(-250,-158,82),BlockHead.OIL_ADAPTER_MOUNT,BlockHead.OIL_SEAT,
		BlockHead.OIL_SEAT+Vector3.BACK*45,BlockHead.OIL_SEAT+Vector3.UP*20,Vector3(-248,-122,86),Vector3(-247,-60,85.4),
		Vector3(-238,33,69),Vector3(-226,Pump.DISCHARGE.y,-Pump.DISCHARGE.x),Vector3(-205,Pump.DISCHARGE.y,-Pump.DISCHARGE.x),
		Vector3(162,Pump.DISCHARGE.y,-Pump.DISCHARGE.x)])
	_add(r,"Oil","gallery",40.,main)
	var feed:=TurboParts.oil_path()
	feed.append(TurboParts.OIL_PORT)
	feed.append(Vector3(TurboParts.OIL_PORT.x,Pump.DISCHARGE.y,-Pump.DISCHARGE.x))
	feed.reverse()
	var center:=TurboParts.CENTER
	feed.append(center+Vector3.UP*21.)
	_add(r,"Oil","turbo_oil",3.,feed)
	for x:float in [-9.,7.]:
		_add(r,"Oil","turbo_oil",3.,PackedVector3Array([feed[-1],center+Vector3(x,21,0),
			center+Vector3(x,0,0),center+Vector3.DOWN*5]))
	var drain:=PackedVector3Array([center+Vector3.DOWN*5])
	drain.append_array(TurboParts.drain_path())
	drain.append_array(TurboParts.drain_hose().slice(2))
	drain.append(TurboParts.DRAIN_PORT)
	_add(r,"Oil","turbo_oil",3.,drain)


static func _coolant(r:Dictionary) -> void:
	var rad:=Rad.route(true)
	rad.append(Rad.CarFit.FRONT*(Rad.Core.INLET-Vector3.UP*70))
	rad.append(Rad.CarFit.FRONT*(Rad.Core.OUTLET+Vector3.UP*70))
	var lower:=Rad.route(false)
	lower.reverse()
	rad.append_array(lower)
	rad.append(BlockHead.INLET_ELBOW)
	_add(r,"Coolant","radiator",75.,rad)
	_add(r,"Coolant","jacket",130.,PackedVector3Array([BlockHead.INLET_ELBOW,Water.axis(),
		Vector3(-136,114,0),Vector3(135,133,0),Vector3(120,270,0),Vector3(-150,270,0),rad[0]]))
	_add(r,"Coolant","bypass",35.,PackedVector3Array([Vector3(-150,270,0),Vector3(-153,208,-93),BlockHead.INLET_ELBOW]))
	var heater:=Heat.pipe(true)
	heater.append_array(Heat.route(true).slice(4))
	var core:=Heat.Core.CENTER
	heater.append_array(PackedVector3Array([core+Vector3(105,50,0),core+Vector3(-105,50,0),
		core+Vector3(-105,-35,0),core+Vector3(105,-35,0)]))
	var back:=Heat.pipe(false)
	back.append_array(Heat.route(false).slice(4))
	back.reverse()
	heater.append_array(back)
	_add(r,"Coolant","heater",16.,heater)
	var jacket:=TurboParts.water_path()
	jacket.append(TurboParts.WATER_PORT)
	jacket.reverse()
	for p in [Vector3(0,-13,41),Vector3(0,-13,17.8),Vector3(0,13,17.8),Vector3(0,13,41)]:
		jacket.append(TurboParts.CENTER+p)
	jacket.append_array(TurboParts.return_path())
	jacket.append_array(TurboParts.return_hose().slice(2))
	jacket.append(TurboParts.Heater.TURBO_ROOT)
	_add(r,"Coolant","water",8.,jacket)
	var cooler:=Cooler.supply_flow()
	cooler.append_array(Cooler.return_flow())
	_add(r,"Coolant","cooler",6.,cooler)


static func _air(r:Dictionary) -> void:
	var air:=PackedVector3Array()
	air.append_array(InductionParts.clean_air_path())
	air.append(TurboParts.compressor_center())
	air.append(TurboParts.COMPRESSOR_OUTLET_LIP)
	_add(r,"Boost","compressor",200.,air)
	var charge:=InductionParts.Hoses.hot_path()
	charge.append(InductionParts.Cooler.PLACE)
	charge.append_array(InductionParts.Hoses.cold_path())
	charge.append(InductionParts.TB_FACE)
	_add(r,"Boost","throttle",200.,charge)
	_add(r,"Boost","recirc",95.,PackedVector3Array([TurboParts.COMPRESSOR_OUTLET_LIP,
		TurboParts.SURGE_SEAT-TurboParts.SURGE_NORMAL*10.,TurboParts.compressor_inlet()-Vector3(20.,0,0)]))
	_add(r,"Vacuum","pcv",1.5,PCV.path())
	_add(r,"Vacuum","breather",1.5,InductionParts.breather_path())
	# Reference and trunk are built starting at the throttle. Follow
	# the vapor from the purge valve towards whichever check is open.
	var lines:=Purge.routes()
	for name in ["PurgeTrunk","PurgeReference"]: lines[name].reverse()
	_add(r,"Vacuum","purge",.85,lines.PurgeTrunk)
	_add(r,"Vacuum","purge_tee",.85,lines.PurgeReference)
	_add(r,"Vacuum","purge_suction",.25,lines.PurgeSuction)
	_add(r,"Vacuum","jet",.65,lines.EjectorFeed)
	_add(r,"Vacuum","jet_return",.85,lines.EjectorReturn)
	var hot:=TurboParts.loop_path()
	hot.append(TurboParts.turbine_center())
	hot.append_array(TurboParts.turbine_discharge_path())
	_add(r,"Exhaust","turbine",180.,hot)
	for c in 4: _add(r,"Exhaust","exhaust",220.,TurboParts.runner_path(c))
	var gate:=TurboParts.exhaust_flow_paths()["wastegate"] as Curve3D
	var bypass:=PackedVector3Array()
	for i in 6: bypass.append(gate.get_point_position(i)*1000.)
	_add(r,"Exhaust","gate",110.,bypass)
	var down:=TurboParts.outlet_path()
	down.append_array(TurboParts.downpipe_path())
	_add(r,"Exhaust","tail",220.,down)


static func _fuel(r:Dictionary) -> void:
	var supply:=Feed.supply()
	supply.append(Feed.FIREWALL)
	supply.reverse()
	supply.append(Fuel.FEED_STEM+Fuel.FEED_AXIS*13.)
	supply.append(Fuel.FEED_STEM)
	supply.append(Vector3(-184,Fuel.FEED_Y,Fuel.FEED_Z))
	_add(r,"Fuel","feed",18.,supply)
	for i in 4:
		var at:=Fuel.tip(i)+Fuel.AXIS*Fuel.RAIL_HEIGHT
		_add(r,"Fuel","rail"+str(i),18.,PackedVector3Array([supply[-1],at]))
		_add(r,"Fuel","injector"+str(i),4.5,PackedVector3Array([at,Fuel.tip(i)]))
		supply.append(at)


static func rate(s:EngineSim,channel:String) -> float:
	if not is_instance_valid(s): return 0.
	var l:=s.liquid
	var a:=s.turbo
	match channel:
		"gallery": return l.oil_pump_lpm-l.relief_lpm
		"turbo_oil": return l.turbo_oil_lpm
		"radiator": return l.radiator_lpm
		"jacket": return l.coolant_lpm
		"bypass": return l.bypass_lpm
		"heater": return l.heater_lpm
		"water": return l.turbo_lpm
		"cooler": return l.cooler_lpm
		"compressor": return a.compressor_gs
		"throttle": return a.throttle_gs
		"recirc": return a.recirc_gs
		"pcv": return a.pcv_gs
		"breather": return -a.breather_gs
		"purge": return a.purge_air_gs
		"purge_tee": return a.purge_tee_gs
		"purge_suction": return a.purge_suction_gs
		"jet": return a.ejector_gs
		"jet_return": return a.ejector_gs+a.purge_suction_gs
		"turbine": return a.turbine_gs
		"gate": return a.gate_gs
		"exhaust": return a.exhaust_in_gs
		"tail": return a.turbine_gs+a.gate_gs
		"feed": return l.pump_gs-l.fuel_return_gs
	if channel.begins_with("injector") or channel.begins_with("rail"):
		var index:=int(channel.right(1))
		var delivery:=s.burn.fuel_gs[index]
		if channel.begins_with("rail"):
			for i in range(index+1,4): delivery+=s.burn.fuel_gs[i]
		return delivery
	return 0.


static func caption(s:EngineSim,group:String) -> String:
	if not is_instance_valid(s): return group
	var l:=s.liquid
	var a:=s.turbo
	match group:
		"Oil": return "Oil  ·  %.0f kPa  ·  Turbo feed %.2f L/min" % [l.oil_kpa,l.turbo_oil_lpm]
		"Coolant": return "Coolant  ·  %.1f °C  ·  Radiator %.1f L/min" % [l.coolant_c,l.radiator_lpm]
		"Vacuum": return "PCV %+.2f  ·  Breather %+.2f  ·  Purge %.2f g/s" % [a.pcv_gs,a.breather_gs,a.purge_air_gs]
		"Boost": return "Charge air  ·  %+.1f psi  ·  Throttle %.1f g/s" % [a.boost_psi,a.throttle_gs]
		"Fuel": return "Fuel  ·  %.0f kPa  ·  Injectors %.2f g/s" % [l.rail_kpa,l.fuel_gs]
		"Exhaust": return "Exhaust  ·  Turbine %.1f  ·  Wastegate %.1f g/s" % [a.turbine_gs,a.gate_gs]
	return group
