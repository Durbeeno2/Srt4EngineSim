## Deterministic checks for the plant, controls, diagnostics and recorder.
## Run headless with --script res://tests/test_powertrain.gd
## Add -- --long for full-duration drive cycles, every scenario and code.
extends SceneTree

const Motor=preload("res://scripts/sim/engine_sim.gd")
const F=preload("res://scripts/sim/fluid_network.gd")
const Liquid=preload("res://scripts/sim/liquid_circuits.gd")
const Codes=preload("res://scripts/sim/diagnostics.gd")
const Log=preload("res://scripts/sim/run_recorder.gd")
const Routes=preload("res://scripts/ui/service_routes.gd")
const Cases=preload("res://scripts/sim/fault_cases.gd")
const Controller=preload("res://scripts/sim/engine_controller.gd")
var checks:=0
var failures:=0
var reached:Dictionary={}


func check(ok:bool,description:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		print("FAIL ",description)


func close(a:float,b:float,tolerance:float,description:String) -> void:
	check(is_finite(a) and absf(a-b)<=tolerance,description+" got "+str(a)+" expected "+str(b))


func start() -> Motor:
	var m:=Motor.new()
	m.loaded=true
	return m


func _initialize() -> void:
	var t:=Time.get_ticks_msec()
	_primitives()
	_budgets()
	_controller()
	_hydraulic()
	_rotor()
	_misfire()
	_trips()
	_rig()
	if "--long" in OS.get_cmdline_user_args():
		_long_cycles()
		_fault_matrix()
	print("Powertrain checks ",checks," failures ",failures," time ",(Time.get_ticks_msec()-t)*.001)
	quit(1 if failures else 0)


func _primitives() -> void:
	close(F.ambient(0.),101.325,1e-6,"sea-level pressure")
	close(F.ambient(3000.),70.1,.15,"3 km ambient")
	close(F.density(101.325,15.),1.225,.001,"kg/m³ equals g/L")
	close(F.port(100.,0.,26.85,0.,100.,1.),23.33,.02,"choked nozzle mass in g/s")
	close(F.port(210.,20.,60.,15.,20.),F.port(210.,109.,60.,15.,20.),1e-9,"choked plateau")
	close(F.port(135.,110.,80.,10.,50.),-F.port(110.,135.,10.,80.,50.),1e-9,"donor temperature on reversal")
	close(F.port(100.,100.,0.,200.,50.),0.,0.,"no pressure head")
	close(F.port(160.,105.,90.,33.,0.),0.,0.,"closed valve")
	for signum in [1,-1]:
		var a:=F.Volume.new(.29,230.,355.)
		var b:=F.Volume.new(.21,92.,-10.)
		var weight:=a.g+b.g
		var energy:=a.g*a.c+b.g*b.c
		if signum==1: F.exchange(a,b,5e5)
		else: F.exchange(b,a,-5e5)
		close(a.g+b.g,weight,1e-9,"mass kept on gas transfer")
		close(a.g*a.c+b.g*b.c,energy,1e-9,"inlet mixing uses donor enthalpy")
		close(a.kpa(),b.kpa(),1e-6,"cannot overshoot receiver pressure")
		check(a.g>0 and b.g>0,"finite positive mass")
	var q:=F.heat(2e6,120.,-10.,5.,1./16.,1./8.)
	close(120.-q/16.,-10.+q/8.,1e-8,"finite temperatures approach equilibrium")
	var h:=F.pump_head(112.,.008,8.9)
	close(h+.008*pow(8.9*sqrt(h),2),112.,1e-8,"pump and parallel branches intersect")


func _budgets() -> void:
	var m:=start()
	var l:=m.liquid
	var a:=m.turbo
	var before:=l.tank_l*Liquid.FUEL_G_L+l.rail_kpa*Liquid.RAIL_G_KPA
	var vapor:=l.canister_g
	var area:=m.recorder
	m.tick(3.)
	check(a.pcv_gs>0 and a.breather_gs>0,"idle make-up air enters cover")
	check(m.pcm.purge_duty==0. and l.purged_g==0.,"warm restart purge delay")
	m.tick(22.)
	check(m.pcm.purge_duty>0 and a.purge_tee_gs>0 and a.purge_suction_gs==0 and l.vapor_gs>0,"manifold purge opens in closed loop")
	close(l.canister_g+l.purged_g,vapor,1e-8,"bed vapor conservation")
	m.set_fault("purge_open",true)
	m.set_bench(3500.,1.,52.)
	m.tick(3.)
	check(a.pcv_gs==0. and a.breather_gs<0,"boost seats PCV and reverses breather")
	check(a.purge_tee_gs==0. and a.ejector_gs>0 and a.purge_suction_gs>0,"boost cannot pressurize canister")
	m.set_fault("pcv_open",true)
	m.tick(.25)
	check(a.pcv_gs<0. and a.crankcase.kpa()>a.baro,"failed plunger admits boost")
	m.set_fault("pcv_blocked",true)
	check(not m.faults.has("pcv_open"),"one physical state per valve")
	m.set_fault("boost_leak",true)
	m.tick(.25)
	check(a.pcv_gs==0 and a.charge_leak_gs>0,"blocked PCV and charge loss")
	m.set_fault("vacuum",true)
	m.tick(.2)
	check(a.vacuum_leak_gs<0,"an open vacuum port vents under boost")
	m.throttle=0.
	m.tick(.04)
	check(a.recirc_gs>0.,"pressure relief after a loaded lift")
	m.tick(.9)
	check(m.pcm.fuel_cut and l.fuel_gs==0 and is_nan(area.value(-1,Log.AFR)),"deceleration has no fuel ratio")
	m.set_bench(0,0)
	m.repair_all()
	m.tick(3.)
	close(l.fuel_error_g,0.,1e-7,"rail supply and metered fuel")
	close(l.tank_l*Liquid.FUEL_G_L+l.rail_kpa*Liquid.RAIL_G_KPA+l.fuel_used_g,before,1e-6,"tank, compliance and injected mass")
	close(a.residual_g,0.,1e-7,"gas inventory, including crankcase and purge")
	close(l.energy_error_kj,0.,1e-6,"liquid and wall heat")
	check(not m.set_fault("unknown",true) and m.faults.is_empty(),"reject unknown cases")
	var all:=Routes.build()
	for group in Routes.COLORS:
		check(all.has(group) and not all[group].is_empty(),"flow group "+group)
		for line in all[group]:
			var id:String=line.get_meta("channel")
			check(line.point_count>=2 and line.get_baked_length()>.001 and is_finite(Routes.rate(m,id)),"valid 3D flow "+id)
	close(Routes.rate(m,"rail0"),l.fuel_gs,.0002,"first rail segment carries four deliveries")
	check(area.HEADINGS.size()==Log.COUNT and area.length>0,"all recorded channels named")
	m.key_off()
	close(m.state.oil_lpm+m.state.coolant_lpm+m.state.fuel_gs,0.,0.,"key off drops pump commands immediately")
	check(m.state.burn_mask==0 and m.burn.spark_mask==0 and not m.state.mil,"key off clears visible outputs")
	m.free()


func _controller() -> void:
	var m:=start()
	m.tick(3.)
	close(m.state.rpm,784.,6.,"hot idle")
	close(m.turbo.boost_psi,-10.05,.35,"idle vacuum")
	check(m.pcm.closed_loop and m.burn.burn_mask==15,"all cylinders at warm idle")
	m.set_fault("map_hi",true)
	m.tick(1.65)
	check(m.pcm.fail_safe and m.pcm.map_v>4.92 and m.pcm.map_kpa<55.,"raw high input and substitute remain distinct")
	check(not m.obd.records.has("P0108"),"1.7 s MAP timer is not early")
	m.tick(.10)
	check(m.obd.mil and m.obd.records.has("P0108"),"MAP high matures")
	m.clear_codes()
	check(not m.obd.mil and not m.faults.is_empty() and m.obd.ready.is_empty(),"erase memory does not repair hardware")
	m.tick(1.8)
	check(m.obd.records.has("P0108"),"persistent failure detected again")
	m.repair_all()
	m.key_off()
	m.key_on()
	m.tick(.85)
	check(m.pcm.pump_relay and m.pcm.asd and not m.running,"key on prime")
	m.tick(.2)
	check(not m.pcm.pump_relay and not m.pcm.asd and m.liquid.pump_gs==0.,"no reference after a second")
	m.state.drive.gear=1
	check(not m.request_start(true),"in-gear cranking interlock")
	m.state.drive.gear=0
	m.pcm.battery_soc=0.
	check(not m.request_start(true),"discharged battery")
	m.pcm.battery_soc=.85
	check(m.request_start(true),"request start with charged battery")
	m.tick(.17)
	check(m.cranking and m.state.rpm>0 and not m.running,"cranking transition")
	m.tick(.45)
	check(m.running and m.pcm.crank_sync and m.pcm.cam_sync,"valid start")
	m.key_off()
	m.liquid.tank_l=0.
	m.request_start(true)
	m.tick(3.2)
	check(not m.running and not m.cranking and m.liquid.tank_l==0.,"empty tank")
	m.free()
	for altitude in [0.,2600.,3500.]:
		m=start()
		m.liquid.altitude_m=altitude
		m.liquid.ambient_c= -20.
		m.soak(true)
		m.set_bench(1600,.12,40.)
		m.tick(4.)
		m.set_bench(0.,0.)
		var healthy:=true
		for k in 35:
			m.tick(.05)
			if not m.running or m.state.afr<11.: healthy=false
		check(healthy and m.obd.records.is_empty(),"IAC dashpot at %d m"%altitude)
		m.free()


func _hydraulic() -> void:
	var l:=Liquid.new()
	for rpm in [0.,784.,3000.,6200.]:
		l.heat(.1,rpm,0.,0.,0.,{},1.)
		close(l.coolant_lpm,l.bypass_lpm+l.radiator_lpm+l.turbo_lpm+l.heater_lpm+l.cooler_lpm,1e-9,"coolant node")
		close(l.oil_pump_lpm,l.relief_lpm+l.head_lpm+l.jets_lpm+l.turbo_oil_lpm+l.bearings_lpm,1e-9,"oil node")
		if rpm==784.: check(l.oil_kpa>25.,"PL warm idle oil pressure")
		if rpm==3000.: check(l.oil_kpa>=170. and l.oil_kpa<=550.,"PL 3,000 rpm oil pressure")
		if rpm==6200.: check(l.relief_lpm>0.,"oil relief opens")
	var blocked:=Liquid.new()
	blocked.heat(.02,2200,0.,1.,0.,{"cooler_block":true},1.)
	l=Liquid.new()
	l.heat(.02,2200,0.,1.,0.,{},1.)
	check(blocked.cooler_lpm<l.cooler_lpm*.04 and blocked.cooler_kw<l.cooler_kw,"water restriction reduces heat transfer")
	l.reset(false)
	l.heat(.25,1200,0.,0.,0.,{},0.)
	check(l.radiator_lpm==0. and l.heater_lpm>0. and l.bypass_lpm>0.,"thermostat closes only the core branch")
	l.reset(true)
	l.oil_c=50.
	l.heat(.02,1200,0.,1.,0.,{},0.)
	check(l.cooler_kw<0.,"hot jacket warms cooler oil")
	var m:=start()
	m.tick(1.)
	check(not m.pcm.oil_closed and not m.obd.oil_lamp,"warm oil switch open")
	m.set_fault("pickup",true)
	m.tick(.2)
	check(m.obd.oil_lamp and m.pcm.oil_closed and not m.obd.records.has("P0522"),"real low oil pressure distinct from grounded wire")
	m.repair_all()
	m.set_fault("oil_wire",true)
	m.tick(.6)
	check(not m.pcm.oil_closed and m.obd.oil_lamp and m.obd.records.has("P0522"),"sender fault with healthy oil pressure")
	m.liquid.coolant_c=107.
	m.tick(.1)
	check(m.pcm.fan_stage==2 and m.liquid.fan>0. and m.state.fan_angle>0.,"fan command reaches model")
	m.set_fault("fan_high",true)
	m.tick(.1)
	check(m.pcm.fan_drive<1. and m.obd.records.has("P0481"),"high relay fault reduces response")
	m.free()
	_factory_points()


## PL 7-23, 7-30, 14-20 and 14-21. Printed temperatures, times and timing.
func _factory_points() -> void:
	var c:=Controller.new()
	for row in [[1.67,38.],[10.,15.],[75.,3.],[110.,3.],[-20.,38.],[42.5,9.]]:
		close(Controller.loop_wait(row[0]),row[1],.02,"closed-loop wait at %s °C"%row[0])
	var air:=preload("res://scripts/sim/turbo_model.gd").new()
	var l:=Liquid.new()
	for row in [[30.,0.,96.9,0,0],[30.,0.,97.1,0,1],[30.,0.,94.1,1,1],[30.,0.,93.9,1,0],
			[46.,0.,103.9,0,0],[46.,0.,104.1,0,1],[46.,0.,97.1,1,1],[46.,0.,96.9,1,0],
			[30.,1.,112.,1,0],[30.,1.,113.1,0,2]]:
		c.fan_stage=row[3]
		c.tps=row[1]
		c.ect_c=row[2]
		c.ect_v=1.
		c._feedback(.004,1600.,row[0]*.44704,air,l,false)
		check(c.fan_stage==row[4],"fan chart %s got %d"%[row,c.fan_stage])
	l.coolant_c=88.
	l.thermostat=0.
	l._hydraulics(60.,1500.,{})
	close(l.thermostat,0.,.001,"thermostat shut at 88 °C")
	l.coolant_c=104.
	l._hydraulics(60.,1500.,{})
	close(l.thermostat,1.,.001,"thermostat wide open at 104 °C")
	var m:=start()
	m.key_off()
	m.request_start(true)
	m.tick(.25)
	check(m.cranking and m.pcm.advance_deg==9.,"9 degrees while cranking")
	m.free()
	# MHI lists 190,000 rpm and a 2.9 pressure ratio for the TD04 frame. The
	# 56 mm wheel reaches that head at a lower speed than the smaller wheels.
	var turbo:=preload("res://scripts/sim/turbo_model.gd")
	var share:=0.
	while turbo.ratio_at(share*turbo.ROTOR_ENERGY_J,298.15)<2.9 and share<1.: share+=.001
	var limit:=turbo.S.TURBO_MAX_RPM*sqrt(share)
	check(limit>160000. and limit<180000.,"TD04 pressure ratio limit at %.0f rpm"%limit)
	close(turbo.ratio_at(0.,298.15),1.,1e-9,"a stopped wheel adds no head")
	var p:=start()
	p.bench_rpm=3500.
	p.bench_mph=50.
	p.throttle=1.
	p.tick(5.)
	close(p.turbo.boost_psi,15.,.4,"boost for the speed check")
	check(p.turbo.turbo_rpm>130000. and p.turbo.turbo_rpm<146000.,"turbo at %.0f rpm on 15 psi"%p.turbo.turbo_rpm)
	p.free()


func _rotor() -> void:
	var a:=start()
	var b:=start()
	b.slowmo=.02
	for m in [a,b]:
		m.set_bench(3000,1.,55.)
	a.tick(4.)
	for i in 240: b.tick(1./60.)
	close(a.state.power_hp,b.state.power_hp,.1,"render cadence and slow motion don't alter power")
	close(a.turbo.boost_psi,b.turbo.boost_psi,.001,"frame-size independence")
	close(a.liquid.fuel_used_g,b.liquid.fuel_used_g,.001,"fuel clock")
	close(a.state.torque_lbft,250.,3.,"2004 loaded plateau")
	close(a.turbo.boost_psi,15.,.35,"2004 boost")
	check(a.turbo.intake_air_temp_c>a.turbo.intercooler_out_temp_c and a.turbo.intercooler_out_temp_c>a.liquid.ambient_c,"compressor and core heat")
	check(a.state.crank_cycles>b.state.crank_cycles and a.obd.window_revs()==b.obd.window_revs(),"independent visual clock")
	a.set_bench(5300,1.,55.)
	a.tick(4.)
	close(a.state.power_hp,230.,4.,"reference crank hp")
	check(a.obd.records.is_empty(),"healthy pull")
	b.set_fault("seized",true)
	b.tick(1.)
	check(b.turbo.turbo_rpm<500. and b.turbo.boost_psi<.2,"stationary shaft removes boost")
	a.free()
	b.free()


func _misfire() -> void:
	# Verify the exact event boundaries independently of the plant.
	var d:=Codes.new()
	d._frame={"time":1.,"map":80.,"rpm":3600.,"ect":95.}
	for i in 1999:
		d._misfire([0,2,3,1][i%4],14 if i%100==0 else 15,true)
	check(d.records.is_empty() and not d.ready.has("Misfire"),"one event short of type B")
	d._misfire(1,15,true)
	check(d.ready.has("Misfire") and d.recent_miss_pct==1. and d.records.is_empty(),"strict one percent threshold")
	d.clear(90.)
	for i in 400:
		d._misfire([0,2,3,1][i%4],14,true)
	check(d.flashing and not d.mil and d.records.has("P0301") and d.pending==1,"type A flashes on first failure")
	for i in 1600:
		d._misfire([0,2,3,1][i%4],14,true)
	check(d.records.P0301.trips==1 and d.history.size()==1,"one failure per trip across two windows")
	check(d.opportunities==PackedInt32Array([500,500,500,500]),"firing opportunities in 1,000 revolutions")
	d.finish_trip()
	d.key_on(90.)
	for i in 400: d._misfire([0,2,3,1][i%4],14,true)
	check(d.confirmed==1 and d.mil and d.records.P0301.trips==2,"type A second trip")
	d.finish_trip()
	d.key_on(90.)
	for i in 2000: d._misfire([0,2,3,1][i%4],15,true)
	d.finish_trip()
	check(d.records.P0301.good==1 and d.mil,"clean similar-load interval")
	d.key_on(25.)
	d._frame.ect=30.
	for i in 2000: d._misfire([0,2,3,1][i%4],15,true)
	d.finish_trip()
	check(d.records.P0301.good==1,"cold trip is not a similar warm trip")
	var m:=start()
	m.set_bench(4000,.6,40.)
	m.set_fault("plug2",true)
	m.tick(18.)
	check(m.obd.records.has("P0302") and not m.obd.records.has("P0202") and not m.obd.flashing,"intermittent plug trips type B only")
	close(m.obd.recent_miss_pct,2.5,.1,"one spark in ten on one of four cylinders")
	m.free()


func _trips() -> void:
	var m:=start()
	m.key_off()
	m.set_fault("ckp",true)
	m.request_start(true)
	m.tick(.65)
	check(not m.obd.records.has("P0335"),"eight cam edges required")
	m.tick(2.6)
	check(not m.running and m.obd.records.has("P0335"),"no-start DTC")
	m.repair_all()
	m.key_off()
	m.key_on()
	m.tick(.2)
	m.key_off()
	check(m.obd.records.P0335.good==0 and not m.state.mil,"key flick is not a good trip")
	for i in 3:
		m.request_start(true)
		m.tick(3.)
		check(m.running and m.obd._pass_time.has("P0335"),"a brief synchronized crank qualifies the CKP signal")
		if i==0:
			m.key_off()
			check(m.obd.records.P0335.good==0,"short run does not count towards lamp-out")
			m.request_start(true)
			m.tick(2.)
		m.pcm.run_s=120.
		m.tick(.1)
		m.key_off()
		check(m.obd.records.P0335.good==i+1 and m.obd.mil==(i<2),"lamp-out after three repaired trips")
	for i in 40:
		m.soak(false)
		m.tick(.5)
		m.liquid.coolant_c=80.
		m.tick(.12)
		m.key_off()
		if i==38: check(m.obd.records.has("P0335"),"stored through 39 qualifying warm-ups")
	check(m.obd.records.is_empty() and m.obd.freeze.is_empty(),"40 warm-ups clear record and frame")
	m.free()
	m=start()
	m.set_fault("fan_low",true)
	m.tick(.15)
	check(m.obd.freeze.get("code")=="P0480","electrical freeze frame")
	var first:Dictionary=m.obd.freeze.duplicate()
	m.set_fault("plug2",true)
	m.set_bench(4000,.6,40.)
	m.tick(18.)
	check(m.obd.records.has("P0302") and not m.obd.flashing and m.obd.freeze==first,"pending type B misfire preserves higher priority")
	m.soak(true)
	m.set_bench(4000,.6,40.)
	m.tick(18.)
	check(m.obd.freeze.get("code")=="P0302" and m.obd.freeze.trip==1,"confirmed misfire takes priority and retains onset")
	m.free()
	m=start()
	m.set_fault("injector2",true)
	m.tick(.15)
	check(m.obd.freeze.get("code")=="P0202","injector circuit frame")
	m.set_bench(2600,.2,25.)
	m.tick(7.)
	check(m.obd.flashing and not m.obd.records.P0302.confirmed and m.obd.freeze.get("code")=="P0302","catalyst-damaging misfire ranks first on its first trip")
	m.free()
	_erase_rules()


## PL 25-4, 25-5 and 25-20. Printed limits, checked without the plant.
func _erase_rules() -> void:
	for row in [["P0480",40],["P0171",80],["P0302",80]]:
		var d:=Codes.new()
		d.records[row[0]]={"code":row[0],"trips":2,"confirmed":true,"frame":{},"good":3,"warmups":0,"current":false,"priority":3}
		for i in row[1]-1:
			d._warm=true
			d.finish_trip()
		check(d.records.has(row[0]),"%s kept through %d warm-ups"%[row[0],row[1]-1])
		d._warm=true
		d.finish_trip()
		check(not d.records.has(row[0]),"%s erased after %d warm-ups"%row)
	var near:=Codes.new()
	near._frame={"time":1.,"map":80.,"rpm":3000.,"ect":95.}
	near._observe("P0171",true,true)
	near._failed.clear()
	for row in [[3374.,95.,true],[3376.,80.,false],[3000.,97.,false],[2626.,65.,true]]:
		near._pass_time.clear()
		near._frame.rpm=row[0]
		near._frame.map=row[1]
		near._dt=1.
		near._observe("P0171",true,false)
		check(near._pass_time.has("P0171")==row[2],"similar conditions %d rpm %d kPa"%[row[0],row[1]])
	# 40 front switches in a test. 23 rear switches is 58%, 28 is 70%.
	for row in [[23,1,false,true],[26,1,false,false],[28,2,false,false],[28,3,true,true]]:
		var d:=Codes.new()
		d._frame={"time":1.,"map":45.,"rpm":1600.,"ect":95.}
		d._dt=.02
		for test in row[1]:
			for i in 1000:
				var front:=3.2 if (i/25)%2==0 else 2.7
				var rear:=3.2 if int(i*row[0]/1000.)%2==0 else 2.7
				d._catalyst(true,front,rear)
		check(d.records.has("P0420")==row[2] and d.ready.has("Catalyst")==row[3],"catalyst ratio %d of 40, %d tests"%[row[0],row[1]])


func _rig() -> void:
	var m:=start()
	m.state.drive.speed=6.
	check(not m.set_bench(2300.,.1) and not m.soak(false),"no stand while moving")
	m.state.drive.speed=0.
	m.state.drive.target=2
	check(not m.dyno.start(m),"no stand during shift")
	m.state.drive.target=0
	check(m.dyno.start(m),"start speed sweep")
	m.tick(16.)
	var series:=m.dyno.results
	check(not m.dyno.active and m.bench_rpm==0 and series.size()==48,"sweep completes and releases")
	var last:=0.
	var peak:=0.
	for v in series:
		check(v.x>last and v.y>0. and v.z>0.,"positive monotonically sampled pull")
		peak=maxf(peak,v.z)
		last=v.x
	close(peak,230.,5.,"sweep peak")
	m.dyno.save_reference()
	m.dyno.start(m)
	m.tick(1.)
	m.set_fault("filter",true)
	m.tick(.04)
	check(not m.dyno.active and m.dyno.reference.size()==48 and m.bench_rpm==0.,"changed fault aborts sweep and preserves baseline")
	var r:=m.recorder
	var n:=r.length
	r.held=true
	m.tick(.21)
	check(r.length==n,"hold trace")
	r.clear()
	for i in Log.CAPACITY+7:
		m.elapsed+=.05
		r.sample(.05,m)
	check(r.length==Log.CAPACITY and is_nan(r.value(-Log.CAPACITY-1,0)),"ring buffer bounds")
	close(r.value(-1,Log.TIME)-r.value(0,Log.TIME),59.95,1e-6,"oldest to newest")
	var lines:=r.csv().split("\n",false)
	check(lines.size()==Log.CAPACITY+1 and lines[-1].split(",").size()==Log.COUNT,"CSV includes full named channel set")
	check(not r.csv().to_lower().contains(",nan") and r.save("").is_empty(),"undefined ratios stay blank and no implicit write")
	m.free()


func _long_cycles() -> void:
	for setup in [[0.,25.,false],[3500.,-25.,true],[1800.,48.,false]]:
		var m:=start()
		m.liquid.altitude_m=setup[0]
		m.liquid.ambient_c=setup[1]
		m.liquid.heater=setup[2]
		m.liquid.thermal_rate=30.
		m.soak(false)
		m.set_bench(1600.,.18,35.)
		m.tick(135.)
		check(m.obd.records.is_empty() and m.running,"healthy cruise "+str(setup))
		if setup[0]==0.: check(m.obd.ready.size()==Codes.READINESS.size(),"all readiness groups completed")
		close(m.turbo.residual_g,0.,1e-7,"integrated gas balance")
		close(m.liquid.energy_error_kj,0.,1e-6,"integrated heat balance")
		m.free()
	var m:=start()
	m.set_fault("ckp",true)
	m.key_off()
	m.request_start(true)
	m.tick(3.2)
	m.key_off()
	m.repair_all()
	for i in 3:
		m.request_start(true)
		m.tick(121.)
		m.key_off()
		check(m.obd.records.P0335.good==i+1,"full-length good trip "+str(i+1))
	check(not m.obd.mil,"MIL after full trips")
	m.free()


# Test oracle. The monitors never read this table or a scenario ID.
const EXPECTED := {
	"vacuum":["P0507"],"hose_gate":["P0234"],"hose_tip":["P1188"],"hose_booster":["P0507"],"wastegate":["P0234"],"wg_coil":["P0243"],"bypass":["P0033"],
	"iac_open":["P0507"],"iac_shut":["P0506"],"plug2":["P0302"],
	"injector1":["P0201","P0301"],"injector2":["P0202","P0302"],"injector3":["P0203","P0303"],"injector4":["P0204","P0304"],
	"coil14":["P2302","P0300","P0301","P0304"],"coil23":["P2305","P0300","P0302","P0303"],
	"compression":["P0303"],"clog":["P0302"],"weak_pump":["P0171"],"regulator":["P0172"],
	"thermostat_open":["P0128"],"fan_low":["P0480"],"fan_high":["P0481"],
	"map_hi":["P0108"],"map_lo":["P0107"],"tip_hi":["P1190"],"tip_lo":["P1189"],
	"tps_hi":["P0123"],"tps_lo":["P0122"],"iat_hi":["P0113"],"iat_lo":["P0112"],"ect_hi":["P0118"],"ect_lo":["P0117"],
	"knock":["P0325"],"knock_low":["P0325"],"oil_wire":["P0522"],"ckp":["P0335"],"cmp":["P0340"],
	"fuel_relay":["P0627"],"generator":["P0622"],"front_low":["P0131"],"rear_low":["P0137"],
	"front_high":["P0132"],"rear_high":["P0138"],"cat":["P0420"],"purge_coil":["P0443"]}


func _fault_matrix() -> void:
	var done:Dictionary={}
	for group in Cases.CASES:
		for row in group:
			var id:String=row[0]
			var m:=start()
			check(not done.has(id) and m.set_fault(id,true),"unique and reachable fault "+id)
			done[id]=true
			check(m.obd.records.is_empty(),"no direct DTC from "+id)
			if id in ["cmp","ckp","fuel_relay"]:
				m.key_off()
				m.request_start(true)
			if (group==Cases.CASES[0] and id not in ["vacuum","iac_open","iac_shut","hose_booster"]) or id in ["octane","restriction"]:
				m.set_bench(3800.,1.,48.)
			if id in ["water_pump","fan_low","fan_high","thermostat_shut","rad_block"]:
				m.set_bench(3200.,.45)
				m.liquid.thermal_rate=30.
			if id=="thermostat_open":
				m.liquid.thermal_rate=30.
				m.soak(false)
				m.set_bench(2100.,.22,45.)
			if id=="cat": m.set_bench(1600.,.18,35.)
			if id=="plug2": m.set_bench(3100.,.2,50.)
			var seconds:=165 if id=="cat" else 135 if id in ["front_high","rear_high"] else (38 if id in ["regulator","thermostat_open","plug2"] else 21 if id.begins_with("coil") else 17) # 200 turns at idle take 16 s
			m.tick(seconds)
			check(is_finite(m.state.afr) and m.liquid.rail_kpa>=0 and m.state.rpm>=0,"finite physical state "+id)
			close(m.turbo.residual_g,0.,1e-7,"gas budget "+id)
			close(m.liquid.energy_error_kj,0.,1e-6,"heat budget "+id)
			for code in EXPECTED.get(id,[]):
				if m.obd.records.has(code): reached[code]=true
				check(m.obd.records.has(code),"%s requires %s, got %s"%[id,code,m.obd.records.keys()])
			if not EXPECTED.has(id): check(m.obd.records.is_empty(),"unmonitored mechanical fault "+id)
			if id=="clog": check(not m.obd.records.has("P0202"),"clog is not an open circuit")
			if id=="generator": check(m.pcm.battery_v<13.,"field loss lowers voltage")
			if id=="octane": check(m.pcm.knock_retard>6.,"spark responds to knock risk")
			if id=="purge_open": check(m.liquid.purged_g>0.,"uncommanded vapor")
			m.free()
	# Circuits without a workshop case are cut in the loom itself.
	for row in [["open","O2F.2",0.,"P0031"],["open","O2R.2",0.,"P0037"],["ground","AAT.1","BODY","P0072"],["open","AAT.1",0.,"P0073"],
			["open","IAC.2",0.,"P0508"],["winding","IAC",2.,"P0509"],["ground","BTS.1","BODY","P0516"],["open","BTS.1",0.,"P0517"],
			["open","GEN.B",0.,"P0562"],["open","PDC.38",0.,"P0685"],["relay","ASD","open","P0688"],["open","TIPS.1",0.,"P1105"]]:
		var m:=start()
		if row[3]=="P0562": m.pcm.battery_soc=.12
		m.wiring.fault(row[0],row[1],row[2])
		m.tick(14.)
		if m.obd.records.has(row[3]): reached[row[3]]=true
		check(m.obd.records.has(row[3]),"%s at %s requires %s, got %s"%[row[0],row[1],row[3],m.obd.records.keys()])
		close(m.liquid.energy_error_kj,0.,1e-6,"heat budget "+row[3])
		m.free()
	# Hoses pulled off on the 3D model. 11-3 gives the boost to expect.
	for row in [["WastegateSignal",17.,30.,"P0234"],["SurgeSignal",4.,9.,""],["TIPSignal",14.,16.,"P1188"],["SurgeSupply",4.,9.,""]]:
		var m:=start()
		m.set_hose(row[0],"off")
		m.set_bench(3500.,1.)
		m.tick(5.)
		check(m.turbo.boost_psi>row[1] and m.turbo.boost_psi<row[2],"%s off gives %.1f psi"%[row[0],m.turbo.boost_psi])
		if row[3]:
			check(m.obd.records.has(row[3]),"%s off requires %s, got %s"%[row[0],row[3],m.obd.records.keys()])
			reached[row[3]]=true
		m.set_hose(row[0],"")
		m.tick(4.)
		check(absf(m.turbo.boost_psi-15.)<.6,"%s back on restores %.1f psi"%[row[0],m.turbo.boost_psi])
		check(absf(m.turbo.residual_g)<1e-3,"gas mass with %s off"%row[0])
		m.free()
	for code in Codes.DATA: check(reached.has(code),"code exercised through plant "+code)
	print("Plant exercised ",done.size()," cases and ",reached.size()," codes")
