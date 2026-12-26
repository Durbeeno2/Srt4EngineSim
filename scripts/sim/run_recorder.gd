## In-process test log shared by the live scope and CSV. The ring is bounded
## regardless of how long the engine runs. No filesystem I/O during sampling.
extends RefCounted
const S = preload("res://scripts/engine_state.gd")
const PCM = preload("res://scripts/sim/engine_controller.gd")
const Liquid = preload("res://scripts/sim/liquid_circuits.gd")
const Air = preload("res://scripts/sim/turbo_model.gd")
const Burn = preload("res://scripts/sim/combustion.gd")
const INTERVAL := .05
const CAPACITY := 1200
enum { TIME, RPM, TPS, MPH, TORQUE, HP, MAP, TIP, PSI, TARGET, WHEEL, AIR, METERED, FUEL,
	RAIL, PW, DUTY, AFR, AFR_TARGET, SHORT, LONG, SPARK, RETARD, BATTERY, FRONT, REAR,
	COOLANT, RETURN_TEMP, METAL, RADIATOR, PUMP, OIL_TEMP, PRESSURE, OIL, FAN, GATE, BYPASS,
	IAT, OUTLET, TPS_V, MAP_V, TIP_V, ECT_V, IAT_V, BARO, LEAK, RELIEF, THERMOSTAT, EXHAUST,
	EMAP, BURN_MASK, SPARK_MASK, FUEL_MASK, ECU_MAP, ECU_TEMP, HEAT_CLOCK, ACTIVE, MIL, BENCH, PCV, BREATHER, CASE_KPA, BLOWBY, COOLER, COOLER_KW, TURBO_WATER, TURBO_OIL, HEATER, BYPASS_WATER, TURBINE, GATE_GS, RECIRC,
	PURGE, PURGE_AIR, VAPOR, PURGE_TRIM, IDLE_CMD, IDLE_AREA, ECT_REF, MISS_A, MISS_B, KNOCK_V, OIL_V, PURGE_TEE, EJECTOR, EJECTOR_DRAW, COUNT }
const HEADINGS := [
	"time_s","rpm","pedal_pct","speed_mph","torque_lbft","power_hp","map_abs_kpa","tip_abs_kpa",
	"boost_psi","boost_target_psi","turbo_rpm","cylinder_air_g_s","estimated_air_g_s","fuel_g_s",
	"rail_gauge_kpa","injection_ms","injector_pct","afr","target_afr","stft_pct","ltft_pct",
	"advance_deg","retard_deg","battery_v","front_ngc_v","rear_ngc_v","coolant_c","return_c",
	"metal_c","radiator_l_min","pump_l_min","oil_c","gallery_kpa","oil_l_min","fan_pct",
	"gate_pct","bypass_pct","charge_c","compressor_out_c","throttle_v","map_v","tip_v",
	"ect_v","iat_v","baro_kpa","charge_leak_g_s","oil_relief_l_min","thermostat_pct",
	"egt_c","exhaust_abs_kpa","combustion_mask","ignition_mask","injection_mask",
	"pcm_map_kpa","pcm_ect_c","thermal_s","fault_count","mil","rig_rpm",
	"pcv_g_s","breather_g_s","crankcase_gauge_kpa","blowby_g_s","cooler_water_l_min","oil_to_coolant_kw",
	"turbo_water_l_min","turbo_oil_l_min","heater_l_min","bypass_water_l_min","turbine_g_s","wastegate_g_s","recirc_g_s",
	"purge_pct","purge_air_g_s","vapor_g_s","purge_adjust_pct","idle_request_mm2","idle_actual_mm2",
	"expected_coolant_c","misfire_200_pct","misfire_1000_pct","knock_v","oil_switch_v","purge_tee_g_s","ejector_drive_g_s","ejector_draw_g_s"]
var length:=0
var held:=false
var _next:=0
var _accumulator:=0.0
var _rows:Array[PackedFloat64Array]=[]


func _init() -> void:
	assert(HEADINGS.size()==COUNT)
	_rows.resize(CAPACITY)


func clear() -> void:
	length=0
	_next=0
	_accumulator=0
	held=false


func sample(dt:float,sim:Node) -> void:
	if held: return
	_accumulator+=dt
	if _accumulator+1e-9<INTERVAL: return
	_accumulator-=INTERVAL
	var a:Air=sim.turbo
	var p:PCM=sim.pcm
	var l:Liquid=sim.liquid
	var s:S=sim.state
	var b:Burn=sim.burn
	_rows[_next]=PackedFloat64Array([sim.elapsed,s.rpm,sim.throttle*100.,sim.air_speed_mph(),
		s.torque_lbft,s.power_hp,a.manifold.kpa(),a.charge.kpa(),a.boost_psi,p.desired_boost,
		a.turbo_rpm,a.cylinder_gs,p.air_estimate_gs,l.fuel_gs,l.rail_kpa,p.pulse_ms,p.duty*100.,
		b.afr if l.fuel_gs>0. else NAN,p.target_afr,p.stft*100.,p.ltft*100.,p.advance_deg,
		p.knock_retard,p.battery_v,p.o2_front_v,p.o2_rear_v,l.coolant_c,l.radiator_c,l.metal_c,
		l.radiator_lpm,l.coolant_lpm,l.oil_c,l.oil_kpa,l.oil_pump_lpm-l.relief_lpm,l.fan*100.,
		a.wastegate_open*100.,a.bypass_open*100.,a.intercooler_out_temp_c,a.intake_air_temp_c,
		p.throttle_v,p.map_v,p.tip_v,p.ect_v,p.iat_v,a.baro,a.charge_leak_gs,l.relief_lpm,
		l.thermostat*100.,a.exhaust_gas_temp_c,a.exhaust.kpa(),b.burn_mask,b.spark_mask,b.fuel_mask,
		p.map_kpa,p.ect_c,l.thermal_seconds,sim.faults.size(),int(sim.obd.illuminated),sim.bench_rpm,
		a.pcv_gs,a.breather_gs,a.crankcase.kpa()-a.baro,a.blowby_gs,l.cooler_lpm,l.cooler_kw,
		l.turbo_lpm,l.turbo_oil_lpm,l.heater_lpm,l.bypass_lpm,a.turbine_gs,a.gate_gs,a.recirc_gs,
		p.purge_duty*100.,a.purge_air_gs,l.vapor_gs,(p.purge_multiplier-1.)*100.,p.idle_area,a.idle_actual_mm2,p.reference_c,
		sim.obd.severe_miss_pct,sim.obd.recent_miss_pct,p.knock_v,p.oil_v,a.purge_tee_gs,a.ejector_gs,a.purge_suction_gs])
	_next=(_next+1)%CAPACITY
	length=mini(length+1,CAPACITY)


## 0 is always the oldest remaining sample. Negative indices count back.
func value(at:int,channel:int) -> float:
	if at<0: at+=length
	if at<0 or at>=length or channel<0 or channel>=COUNT: return NAN
	return _rows[(_next+CAPACITY-length+at)%CAPACITY][channel]


func csv() -> String:
	var rows:=PackedStringArray([",".join(HEADINGS)])
	for i in length:
		var row:=PackedStringArray()
		for n in _rows[(_next+CAPACITY-length+i)%CAPACITY]:
			row.append(String.num(n,5) if is_finite(n) else "")
		rows.append(",".join(row))
	return "\n".join(rows)+"\n"


static func filename() -> String:
	return "SRT4-"+Time.get_datetime_string_from_system().replace(":","-")


## On Android, destination can be a content:// URI returned by the native
## create-document picker. Keep the snapshot taken when Save was pressed.
static func write_snapshot(destination:String,contents:String) -> bool:
	if contents.is_empty() or (not destination.is_absolute_path() and not destination.begins_with("content://")):
		return false
	var out:=FileAccess.open(destination,FileAccess.WRITE)
	if not out: return false
	var success:=out.store_string(contents)
	out.flush()
	var err:=out.get_error()
	out.close()
	return success and err==OK


## User-initiated local export only. Never overwrite an earlier capture.
func save(folder:String) -> String:
	if length==0 or not folder.is_absolute_path() or not DirAccess.dir_exists_absolute(folder): return ""
	var name:=filename()
	var file:=folder.path_join(name+".csv")
	var suffix:=1
	while FileAccess.file_exists(file):
		file=folder.path_join(name+"-%d.csv"%suffix)
		suffix+=1
	return file if write_snapshot(file,csv()) else ""
