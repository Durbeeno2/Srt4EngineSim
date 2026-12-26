## PL/SRT-4 0 and 7, 9-108/145, 14-3/4. Owner's manual p.165.
## Reduced hydraulic / thermal plant. Flow coefficients, pump curves, wall
## capacities and heat fractions are calibration assumptions. No CFD mesh.
extends RefCounted

const F = preload("res://scripts/sim/fluid_network.gd")
const FUEL_L := 47.5
const COOLANT_L := 7.7  # total including bottle and heater at MAX
const OIL_L := 4.8      # with filter
const RAIL_KPA := 400.0 # returnless regulator in tank, gauge relative to atmosphere
const FUEL_G_L := 745.0
const FUEL_KJ_G := 43.0
const RAIL_G_KPA := .002 # effective fuel line compliance
const OIL_RELIEF_KPA := 460.0
# PL 7-23. The wax element holds 88 to 93 °C and is wide open near 104 °C.
const STAT_OPENS := 88.0
const STAT_WIDE := 104.0
# kJ/K. Fixed coolant volume split excludes still bottle from circulating mass.
const WALL_C := 66.0
const JACKET_C := 4.75*3.72
const RAD_C := 2.15*3.72+1.6
const OIL_C := OIL_L*.86*2.0

var ambient_c := 25.0
var altitude_m := 0.0
var thermal_rate := 1.0
var heater := false
var rail_kpa := RAIL_KPA
var tank_l := FUEL_L*.5
var fuel_used_g := 0.0
var canister_g:=6.0 # initially adsorbed vapor, separate from liquid in tank
var vapor_gs:=0.
var purged_g:=0.
var pump_gs := 0.0
var fuel_return_gs := 0.0
var fuel_gs := 0.0
var fuel_lph := 0.0
var metal_c := 98.0
var coolant_c := 93.333
var oil_c := 95.0
var radiator_c := 81.0
var coolant_kpa := 0.0
var coolant_lpm := 0.0
var bypass_lpm := 0.0
var heater_lpm := 0.0
var turbo_lpm := 0.0
var cooler_lpm := 0.0
var cooler_kw := 0.0 # signed from oil to coolant
var radiator_lpm := 0.0
var thermostat := 0.0
var fan := 0.0
var fan_angle := 0.0
var radiator_kw := 0.0
var heater_kw := 0.0
var oil_kpa := 0.0
var oil_pump_lpm := 0.0
var relief_lpm := 0.0
var head_lpm := 0.0
var bearings_lpm := 0.0
var turbo_oil_lpm := 0.0
var jets_lpm := 0.0
var thermal_seconds := 0.0
var energy_error_kj := 0.0
var fuel_error_g := 0.0


func reset(warm:bool) -> void:
	metal_c=98.0 if warm else ambient_c
	coolant_c=93.333 if warm else ambient_c
	radiator_c=81.0 if warm else ambient_c
	oil_c=95.0 if warm else ambient_c
	rail_kpa=RAIL_KPA
	fuel_used_g=0
	pump_gs=0
	fuel_return_gs=0
	fuel_gs=0
	fuel_lph=0
	thermostat=smoothstep(STAT_OPENS,STAT_WIDE,coolant_c)
	thermal_seconds=0
	fan=0
	fan_angle=0
	radiator_kw=0
	cooler_kw=0
	heater_kw=0
	energy_error_kj=0
	fuel_error_g=0
	_hydraulics(0,0,{})


## The pressure regulator sits in the fuel module. Pump surplus returns
## locally. Only rail replenishment leaves the tank, not the bypass flow.
func fuel(dt:float,demand_gs:float,relay:bool,voltage:float,faults:Dictionary,purge_air_gs:=0.) -> void:
	if dt<=0: return
	# Finite carbon bed. Concentration falls as filtered air sweeps
	# vapor out. No replenishment or evaporative losses during a run.
	var vapor:=canister_g*(1.-exp(-.006*maxf(purge_air_gs,0.)*dt))
	canister_g-=vapor
	purged_g+=vapor
	vapor_gs=vapor/dt
	var available:=tank_l*FUEL_G_L
	var enabled:=relay and not faults.has("fuel_relay") and available>0.0
	var max_flow:=36.*clampf((voltage-5.0)/8.4,0.,1.1) if enabled else 0.0
	var setpoint:=RAIL_KPA
	if faults.has("weak_pump"):
		setpoint=205.
		max_flow*=.30
	elif faults.has("regulator"):
		setpoint=670.
	var stored:=rail_kpa*RAIL_G_KPA
	var requested:=minf(available,max_flow*dt)
	# Above the regulator's setpoint the check valve holds residual pressure.
	var supply:=minf(requested,maxf(0.,setpoint*RAIL_G_KPA-stored+dt*demand_gs))
	var used:=clampf(demand_gs*dt,0.,supply+stored)
	rail_kpa=(stored+supply-used)/RAIL_G_KPA
	tank_l=maxf(0.,tank_l-supply/FUEL_G_L)
	fuel_error_g+=supply-used-(rail_kpa*RAIL_G_KPA-stored)
	fuel_used_g+=used
	fuel_gs=used/dt
	fuel_lph=fuel_gs*3600./FUEL_G_L
	pump_gs=requested/dt
	fuel_return_gs=(requested-supply)/dt


## A belt-driven centrifugal water pump with parallel branches, and a
## crank-driven positive-displacement oil pump with a spring relief bypass.
func _hydraulics(dt:float,rpm:float,faults:Dictionary) -> void:
	var opening:=smoothstep(STAT_OPENS,STAT_WIDE,coolant_c)
	if faults.has("thermostat_open"): opening=1.
	if faults.has("thermostat_shut"): opening=0.
	thermostat+=(opening-thermostat)*(1.0-exp(-dt/2.4))
	var rad_c:=9.5*thermostat*(.12 if faults.has("rad_block") else 1.)
	var bypass_c:=4.5-3.7*thermostat
	var cooler_c:=.7*(.02 if faults.has("cooler_block") else 1.)
	var heater_c:=1.65
	var turbo_c:=.92
	var total:=bypass_c+rad_c+heater_c+turbo_c+cooler_c
	var head:=112.*pow(rpm/3000.,2)*(.003 if faults.has("water_pump") else 1.)
	coolant_kpa=F.pump_head(head,.008,total)
	var scale:=sqrt(coolant_kpa)
	radiator_lpm=rad_c*scale
	bypass_lpm=bypass_c*scale
	heater_lpm=heater_c*scale
	turbo_lpm=turbo_c*scale
	cooler_lpm=cooler_c*scale
	coolant_lpm=total*scale

	# PL 9-145. Gallery branches include #5 head restrictor, #1 balance
	# shaft feed grouped with mains, piston jets and the turbo feed.
	var viscosity:=clampf(exp((95.-oil_c)*.019),.38,9.)
	var delivery:=.0107*rpm
	if faults.has("pickup"): delivery*=.11
	var resistance:=10.4*viscosity
	if faults.has("bearings"): resistance*=.38
	var opening_kpa:=48. if faults.has("relief") else OIL_RELIEF_KPA
	var pressure:=delivery*resistance
	# A linear spring valve adds conductance above its cracking pressure.
	if pressure>opening_kpa:
		pressure=(delivery+opening_kpa*.72)/(1./resistance+.72)
	oil_kpa=pressure
	oil_pump_lpm=delivery
	var gallery:=oil_kpa/resistance
	relief_lpm=maxf(0.,delivery-gallery)
	head_lpm=.22*gallery
	turbo_oil_lpm=.07*gallery
	jets_lpm=.12*gallery*smoothstep(60.,150.,pressure)
	bearings_lpm=gallery-head_lpm-turbo_oil_lpm-jets_lpm


## Cancel mechanical delivery immediately at shut-down, including
## when the time base is paused. Retain thermal and rail storage.
func at_rest() -> void:
	vapor_gs=0.
	_hydraulics(0.,0.,{})
	pump_gs=0.
	fuel_return_gs=0.
	fuel_gs=0.
	fuel_lph=0.


func stored_kj() -> float:
	return WALL_C*metal_c+JACKET_C*coolant_c+RAD_C*radiator_c+OIL_C*oil_c


## Conservative pairwise heat transfer. The accelerated laboratory clock
## advances thermal masses only. Fuel consumption and OBD clocks stay real.
func heat(dt:float,rpm:float,road_mps:float,burned_fraction:float,fan_command:float,
		faults:Dictionary,animation_scale:float) -> void:
	var h:=dt*thermal_rate
	thermal_seconds+=h
	_hydraulics(h,rpm,faults)
	fan+=(fan_command-fan)*(1.0-exp(-dt*3.6))
	fan_angle=fposmod(fan_angle+fan*dt*animation_scale*TAU*33.,TAU)
	if h<=0: return
	var before:=stored_kj()
	var energy:=h*(fuel_gs+vapor_gs)*FUEL_KJ_G*clampf(burned_fraction,0,1)
	var to_wall:=.245*energy
	var to_oil:=.042*energy
	metal_c+=to_wall/WALL_C
	oil_c+=to_oil/OIL_C
	var flow_kw:=coolant_lpm*3.72/60.
	var exchange:=F.heat(h,metal_c,coolant_c,.07+flow_kw*1.08,1./WALL_C,1./JACKET_C)
	metal_c-=exchange/WALL_C
	coolant_c+=exchange/JACKET_C
	# Limit the exchanger by the smaller capacity rate. The fixed
	# term accounts for contact conduction when circulation stops.
	var oil_kw_k:=.007*(oil_pump_lpm-relief_lpm)
	var water_kw_k:=cooler_lpm*3.72/60.
	exchange=F.heat(h,oil_c,coolant_c,.036+minf(oil_kw_k,water_kw_k),1./OIL_C,1./JACKET_C)
	cooler_kw=exchange/h
	oil_c-=exchange/OIL_C
	coolant_c+=exchange/JACKET_C
	exchange=F.heat(h,coolant_c,radiator_c,radiator_lpm*3.72/60.,1./JACKET_C,1./RAD_C)
	coolant_c-=exchange/JACKET_C
	radiator_c+=exchange/RAD_C
	# Fin-side convection, natural losses, speed and puller fans.
	var air:=.046+1.12*fan+2.9*(1.0-exp(-road_mps/19.))
	var rad_heat:=F.heat(h,radiator_c,ambient_c,air*F.ambient(altitude_m)/F.SEA,1./RAD_C)
	var cabin:=F.heat(h,coolant_c,ambient_c,minf(.082,heater_lpm*.028) if heater else .002,1./JACKET_C)
	var surface:=F.heat(h,metal_c,ambient_c,.012+.0005*road_mps,1./WALL_C)
	var pan:=F.heat(h,oil_c,ambient_c,.005+.0006*road_mps,1./OIL_C)
	radiator_c-=rad_heat/RAD_C
	coolant_c-=cabin/JACKET_C
	metal_c-=surface/WALL_C
	oil_c-=pan/OIL_C
	radiator_kw=rad_heat/h
	heater_kw=cabin/h
	energy_error_kj+=stored_kj()-before-to_wall-to_oil+rad_heat+cabin+surface+pan
