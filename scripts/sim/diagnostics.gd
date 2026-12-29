## A trip-aware subset of 2004 PL NGC diagnostics. Only signals, commands
## and measured plant output enter these tests, never the fault selector.
## Each row holds display name, enable/test description, trips to confirm,
## printed page of the PL Powertrain Diagnostic Procedures (PDF index − 5).
## * denotes a teaching threshold/timing, not a recovered calibration.
extends RefCounted

const PCM = preload("res://scripts/sim/engine_controller.gd")
const Liquid = preload("res://scripts/sim/liquid_circuits.gd")
const Air = preload("res://scripts/sim/turbo_model.gd")
const Combustion = preload("res://scripts/sim/combustion.gd")
const F = preload("res://scripts/sim/fluid_network.gd")
const INJECTOR_TEST := "No flyback with ASD on, above 10 V and below 3,000 rpm."
const MISFIRE_TEST := "Over 1% in 1,000 rev. Severe misses* in 200 rev flash the MIL on trip one."
const SHORT_EVENTS := 400 # PL 25-22. Two firing opportunities per crank revolution.
const LONG_EVENTS := 2000
const SEVERE_MISSES := 40 # 10% teaching threshold. The damage map is not published.
const COMPONENT_S := 120. # PL 25-20/21 alternate good trip
const HOT_C := (160.-32.)/1.8
const WARM_UP_C := 40./1.8
# PL 25-4. Count switches for 20 s. With a manual transaxle the rear must
# stay under 60% of the front to pass and fails from 70%. Three failed
# tests make one failure, and a pass ends testing for the trip.
const CAT_TEST_S := 20.
const CAT_PASS := .6
const CAT_FAIL := .7
const CAT_TESTS := 3
const O2_LOW := "Signal below 2.402 V for 9 s while running."
const O2_HIGH := "Signal above 3.9902 V after 119 s with heater above 350 °C and supply above 10.99 V."
const DATA := {
	"P0031":["Front O₂ heater low","Heater on with no current, ASD powered and supply above 10.6 V.",1,36],
	"P0037":["Rear O₂ heater low","Heater on with no current, ASD powered and supply above 10.6 V.",1,36],
	"P0033":["Surge valve circuit","Driver feedback mismatch above 10 V.",1,40],
	"P0072":["Ambient sensor low","Key on, ambient temperature signal below 0.04 V.",1,52],
	"P0073":["Ambient sensor high","Key on, ambient temperature signal above 4.9 V.",1,54],
	"P0107":["MAP signal low","Below 0.782 V for 1.7 s with TPS below 1.2 V and supply above 10 V.",1,55],
	"P0108":["MAP signal high","Above 4.92 V for 1.7 s with TPS below 1.2 V and supply above 10 V.",1,58],
	"P0112":["IAT signal low","Key on, intake temperature signal below 0.1 V.",1,64],
	"P0113":["IAT signal high","Key on, intake temperature signal above 4.9 V.",1,66],
	"P0117":["ECT signal low","Key on, coolant temperature signal below 0.1 V.",1,71],
	"P0118":["ECT signal high","Key on, coolant temperature signal above 4.9 V.",1,73],
	"P0122":["TPS signal low","Below 0.0978 V with supply above 10 V.",1,75],
	"P0123":["TPS signal high","Above 4.4721 V with supply above 10 V.",1,78],
	"P0128":["Thermostat rationality","Cold start. Measured and predicted* coolant differ by over 10 °C.",2,83],
	"P0131":["Front O₂ low",O2_LOW,2,92], "P0132":["Front O₂ high",O2_HIGH,2,95],
	"P0137":["Rear O₂ low",O2_LOW,2,92], "P0138":["Rear O₂ high",O2_HIGH,2,95],
	"P0171":["Fuel system lean","Closed loop. Combined trims above +23%* for 10 s*, tank above 15%.",2,103],
	"P0172":["Fuel system rich","Closed loop. Combined trims and purge correction below −19%* for 30 s.",2,108],
	"P0201":["Injector 1 circuit",INJECTOR_TEST,1,112],"P0202":["Injector 2 circuit",INJECTOR_TEST,1,112],
	"P0203":["Injector 3 circuit",INJECTOR_TEST,1,112],"P0204":["Injector 4 circuit",INJECTOR_TEST,1,112],
	"P0234":["Excess boost","Measured throttle inlet pressure above 18 psi gauge* under load.",1,115],
	"P0243":["Wastegate circuit","Driver feedback mismatch above 10 V.",1,119],
	"P0300":["Multiple misfire",MISFIRE_TEST,2,122],
	"P0301":["Cylinder 1 misfire",MISFIRE_TEST,2,122],"P0302":["Cylinder 2 misfire",MISFIRE_TEST,2,122],
	"P0303":["Cylinder 3 misfire",MISFIRE_TEST,2,122],"P0304":["Cylinder 4 misfire",MISFIRE_TEST,2,122],
	"P0325":["Knock circuit","Below speed-dependent minimum* or near 5 V at idle.",1,132],
	"P0335":["No crank signal","No CKP while cranking through at least eight cam signal edges.",1,135],
	"P0340":["No cam signal","CKP present without CMP for 2.5 revolutions or 5 s, supply above 10 V.",1,144],
	"P0420":["Catalyst efficiency","Rear switches at 70% of front in three 20 s tests. Run over 90 s, ECT over 70 °C, 20–55 mph, 1,216–1,952 rpm.",1,153],
	"P0443":["EVAP purge circuit","Purge driver feedback mismatch with key on above 10 V.",1,166],
	"P0480":["Fan 1 control","Relay driver open or shorted with supply above 10 V.",1,179],
	"P0481":["Fan 2 control","Turbo high-speed relay circuit mismatch above 10 V.",1,181],
	"P0506":["Idle below target","Idle over 150 rpm low*. Two 3 s checks* without recovery.",2,190],
	"P0507":["Idle above target","Idle over 180 rpm high*. Two 3 s checks* without recovery.",2,190],
	"P0508":["Idle solenoid low","Sensed current below 175 mA with the engine running above 10 V.",1,193],
	"P0509":["Idle solenoid high","Sensed current above 980 mA with the engine running above 10 V.",1,196],
	"P0516":["Battery sensor low","Key on, battery temperature signal below 0.1 V.",1,200],
	"P0517":["Battery sensor high","Key on, battery temperature signal above 4.9 V.",1,202],
	"P0522":["Oil signal low","Sender circuit below 0.1 V for 0.5 s with supply above 10.4 V.",1,203],
	"P0562":["System voltage low","Below 11.5 V for 10 s above 380 rpm.",1,208],
	"P0622":["Generator field","No generator field response while charging is requested.",1,226],
	"P0627":["Pump relay circuit","Pump relay open or shorted with supply above 10.4 V.",1,228],
	"P0685":["ASD relay circuit","Relay control circuit open or shorted with supply above 10 V.",1,239],
	"P0688":["ASD output missing","Relay energized with no voltage back at the PCM.",1,241],
	"P1105":["TIP solenoid circuit","TIP solenoid driver mismatch above 10.4 V.",1,247],
	"P1188":["TIP sensor performance","TIP and MAP over 20 kPa* apart in boost, or TIP over 15 kPa* above the outside air without boost.",1,115],
	"P1189":["TIP signal low","Below 0.0782 V for 1.7 s with TPS below 1.2 V and supply above 10 V.",1,253],
	"P1190":["TIP signal high","Above 4.92 V for 1.7 s with TPS below 1.2 V and supply above 10 V.",1,256],
	"P2302":["Coil 1 secondary","Loss of secondary burn feedback on cylinders 1 and 4.",1,279],
	"P2305":["Coil 2 secondary","Loss of secondary burn feedback on cylinders 2 and 3.",1,279],
}
const FUEL_CODES:=["P0171","P0172"]
const INJECTORS:=["P0201","P0202","P0203","P0204"]
const MISFIRE:=["P0301","P0302","P0303","P0304"]
const READINESS:=["Components","Misfire","Fuel trim","O₂ signal","Catalyst","Warm-up"]
var records:Dictionary={}
var freeze:Dictionary={}
var ready:Dictionary={}
var history:Array[Dictionary]=[]
var trip:=1
var mil:=false
var flashing:=false
var monitoring:=false
var illuminated:=false # includes the off phase of the flashing telltale
var recent_miss_pct:=0.
var severe_miss_pct:=0.
var pending:=0
var confirmed:=0
var battery_lamp:=false
var oil_lamp:=false
var heat_lamp:=false
var misfires:=PackedInt32Array([0,0,0,0])
var opportunities:=PackedInt32Array([0,0,0,0])
var _window:=PackedInt32Array([0,0,0,0])
var _long_window:=PackedInt32Array([0,0,0,0])
var _event_count:=0
var _seen_crank:=false
var _run_s:=0.
var _flash_s:=0.
var _temperature_done:=false
var _idle_s:=0.
var _idle_error:=0.
var _idle_fails:=0
var _idle_direction:=0
var _cat_passed:=false
var _o2_passed:=false
var _fault_time:Dictionary={}
var _pass_time:Dictionary={}
var _failed:Dictionary={}
var _start_c:=93.33
var _warm:=false
var _low_v:=0.0
var _front_high:=false
var _rear_high:=false
var _front_switch:=0
var _rear_switch:=0
var _cat_time:=0.0
var _cat_fails:=0
var _cat_done:=false
var _severe:=false # short-window misfire at catalyst-damaging level
var _frame_priority:=0
var _frame:Dictionary={}
var _dt:=0.0
var _accum:=0.0


func window_revs() -> int:
	return (opportunities[0]+opportunities[1]+opportunities[2]+opportunities[3])>>1


func _reset_trip(initial_c:float) -> void:
	_start_c=initial_c
	_warm=false
	_failed.clear()
	_fault_time.clear()
	_pass_time.clear()
	_low_v=0
	_front_switch=0
	_rear_switch=0
	_cat_time=0
	_cat_fails=0
	_cat_done=false
	_event_count=0
	monitoring=false
	_seen_crank=false
	_run_s=0.
	_flash_s=0.
	flashing=false
	illuminated=false
	_temperature_done=false
	_idle_s=0.
	_idle_fails=0
	_idle_direction=0
	_cat_passed=false
	_o2_passed=false
	recent_miss_pct=0.
	severe_miss_pct=0.
	_long_window.fill(0)
	_accum=0
	misfires.fill(0)
	opportunities.fill(0)
	_window.fill(0)


func key_on(initial_c:float) -> void:
	trip+=1
	_reset_trip(initial_c)
	_lamp()


func _lamp() -> void:
	illuminated=(fmod(_flash_s,1.)<.5) if flashing else mil


func _refresh() -> void:
	pending=0
	confirmed=0
	mil=false
	for rec:Dictionary in records.values():
		if rec.confirmed:
			confirmed+=1
			if rec.good<3: mil=true
		else: pending+=1
	_lamp()


static func _load_code(code:String) -> bool:
	return code in FUEL_CODES or code.begins_with("P030")


func _qualified(code:String) -> bool:
	# Major monitors must complete. Fuel and misfire track a similar
	# rpm, MAP and warm-up window in _observe. A component needs a
	# global good trip or two clean running minutes (PL 25-20/21).
	var good:=float(_pass_time.get(code,0.))
	if code in FUEL_CODES: return good>=10.
	if code.begins_with("P030") or code in ["P0128","P0420"]: return good>=1.
	if code in ["P0131","P0132","P0137","P0138"]: return _o2_passed and good>0.
	if code in ["P0506","P0507"]: return good>=6.
	return good>0. and _run_s>=COMPONENT_S and ((_cat_passed and _o2_passed) or _failed.is_empty())


## A key flick is not a passing trip. A pending code clears on a qualified
## pass. Confirmed codes need three good trips for lamp-out, then forty
## warm-up cycles for self-erasure, or eighty for the fuel and misfire
## monitors (PL 25-5, 25-20/21).
func finish_trip() -> void:
	for code:String in records.keys():
		var rec:Dictionary=records[code]
		rec.current=false
		if _failed.has(code): continue
		if rec.good>=3 and _warm and _failed.is_empty():
			rec.warmups+=1
			if rec.warmups>=(80 if _load_code(code) else 40): records.erase(code)
		elif _qualified(code):
			if rec.confirmed: rec.good+=1
			else: records.erase(code)
	if not freeze.is_empty() and not records.has(freeze.code): _refresh_frame()
	flashing=false
	monitoring=false
	_refresh()
	illuminated=false
	battery_lamp=false
	oil_lamp=false
	heat_lamp=false


func _refresh_frame() -> void:
	freeze={}
	_frame_priority=0
	for rec:Dictionary in records.values():
		if rec.priority>_frame_priority:
			_frame_priority=rec.priority
			freeze=rec.frame


func clear(initial_c:float) -> void:
	records.clear()
	freeze={}
	_frame_priority=0
	history.clear()
	ready.clear()
	_reset_trip(initial_c)
	_refresh()


func _observe(code:String,enabled:bool,bad:bool,threshold:=0.0) -> void:
	if not enabled:
		_fault_time.erase(code)
		return
	if not bad:
		_fault_time.erase(code)
		if records.has(code):
			records[code].current=false
			var rec:Dictionary=records[code]
			# PL 25-20. Fuel and misfire pass within 375 rpm and 20% load
			# of the failure.
			if _load_code(code):
				if absf(rec.frame.rpm-_frame.rpm)>375. or absf(rec.frame.map-_frame.map)>.2*rec.frame.map: return
				if (_frame.ect>=HOT_C)!=(rec.frame.ect>=HOT_C): return
			_pass_time[code]=float(_pass_time.get(code,0.))+_dt
		return
	_pass_time.erase(code)
	var timer:=float(_fault_time.get(code,0.))+_dt
	_fault_time[code]=timer
	if timer+.0000001<threshold: return
	if _failed.has(code):
		records[code].current=true
		return
	_failed[code]=true
	var rec:Dictionary=records.get(code,{})
	if rec.is_empty():
		rec={"code":code,"trips":0,"confirmed":false,"frame":_frame.duplicate(),"good":0,"warmups":0}
		rec.frame["code"]=code
		records[code]=rec
	rec.trips+=1
	rec.confirmed=rec.confirmed or rec.trips>=DATA[code][2]
	rec.good=0
	rec.warmups=0
	rec.current=true
	# PL 25-20 priorities. Catalyst-damaging misfire ranks first at once.
	rec.priority=4 if _severe else (3 if rec.confirmed else 1)+(1 if _load_code(code) else 0)
	if rec.priority>_frame_priority:
		_frame_priority=rec.priority
		freeze=rec.frame
	history.push_front({"code":code,"trip":trip,"time":_frame.time,"confirmed":rec.confirmed})
	if history.size()>50: history.pop_back()
	_refresh()


## PL 25-20…22 and 2004 NGC pp. 3, 122. Count at the simulation
## substep, where even at redline at most one firing can cross. Sampling
## only at scan-tool rate aliases alternating misses onto healthy cylinders.
func _misfire(cyl:int,burn_mask:int,armed:bool) -> void:
	monitoring=armed
	if not armed:
		flashing=false
		return
	if cyl<0: return
	opportunities[cyl]+=1
	if (burn_mask&(1<<cyl))==0:
		misfires[cyl]+=1
		_window[cyl]+=1
		_long_window[cyl]+=1
	_event_count+=1
	if _event_count%SHORT_EVENTS==0:
		var short_misses:=_miss_total(_window)
		severe_miss_pct=100.*short_misses/SHORT_EVENTS
		if short_misses>SEVERE_MISSES:
			if not flashing: _flash_s=0.
			flashing=true
			_severe=true
			_miss_result(_window,true,false)
			_severe=false
		else: flashing=false
		_window.fill(0)
	if _event_count==LONG_EVENTS:
		ready["Misfire"]=true
		var total:=_miss_total(_long_window)
		recent_miss_pct=100.*total/LONG_EVENTS
		_miss_result(_long_window,total*100>LONG_EVENTS,total==0)
		_event_count=0
		_long_window.fill(0)


static func _miss_total(window:PackedInt32Array) -> int:
	return window[0]+window[1]+window[2]+window[3]


func _miss_result(window:PackedInt32Array,failed:bool,clean:bool) -> void:
	# Two distinct counters may fail on the same trip. _observe latches
	# only once. A pass requires a complete 1,000 clean revolutions.
	var count:=0
	var duration:=_dt
	_dt=1.
	for c in 4:
		var missing:=failed and window[c]>0
		if missing: count+=1
		if missing or clean: _observe(MISFIRE[c],true,missing)
	if count>1 or clean: _observe("P0300",true,count>1)
	_dt=duration


func _idle(enabled:bool,error:float) -> void:
	# PL NGC p.190. Error band, trend and soft-fail count are fitted.
	var direction:=1 if error>180. else (-1 if error< -150. else 0)
	if not enabled or direction!=_idle_direction or not direction:
		_idle_fails=0
		_idle_s=0.
		_idle_direction=direction
		_idle_error=absf(error)
	if not enabled: return
	if direction<=0: _observe("P0507",true,false)
	if direction>=0: _observe("P0506",true,false)
	if not direction: return
	_idle_s+=_dt
	if _idle_s+1e-7<3.: return
	if absf(error)<_idle_error-25.: _idle_fails=0
	else: _idle_fails+=1
	_idle_error=absf(error)
	_idle_s=0.
	if _idle_fails>=2: _observe("P0506" if direction<0 else "P0507",true,true)


func _catalyst(armed:bool,front:float,rear:float) -> void:
	if not armed or _cat_done:
		_cat_time=0
		_front_switch=0
		_rear_switch=0
		return
	_cat_time+=_dt
	if _front_high!=(front>3.): _front_switch+=1
	if _rear_high!=(rear>3.): _rear_switch+=1
	_front_high=front>3.
	_rear_high=rear>3.
	if _cat_time+1e-6<CAT_TEST_S or _front_switch<8: return
	var ratio:=float(_rear_switch)/_front_switch
	var span:=_cat_time
	_cat_time=0
	_front_switch=0
	_rear_switch=0
	_cat_passed=ratio<CAT_PASS
	if ratio>=CAT_FAIL: _cat_fails+=1
	if not _cat_passed and _cat_fails<CAT_TESTS: return
	_cat_done=true
	ready["Catalyst"]=true
	var sample:=_dt
	_dt=span
	_observe("P0420",true,not _cat_passed)
	_dt=sample


## 50 Hz acquisition, independent of display frame rate. Crossing an
## enable boundary can delay an observed condition by one sample.
func sample(dt:float,rpm:float,mph:float,running:bool,pcm:PCM,air:Air,l:Liquid,burn:Combustion) -> void:
	if not pcm.key: return
	_misfire(burn.firing_cyl,burn.burn_mask,running and rpm>380. and not pcm.fuel_cut and pcm.run_s>1. and pcm.crank_sync)
	_accum+=dt
	if _accum+.0000001<.02: return
	_dt=.02
	_accum-=_dt
	if flashing: _flash_s+=_dt
	_lamp()
	var v:=pcm.battery_v
	var live:=running and rpm>380.
	_run_s=pcm.run_s
	if _start_c<HOT_C and pcm.ect_c>=HOT_C and pcm.ect_c-_start_c>=WARM_UP_C and live:
		_warm=true
	_frame={"trip":trip,"time":pcm.seconds,"rpm":rpm,"mph":mph,"map":pcm.map_kpa,"tip":pcm.tip_kpa,
		"ect":pcm.ect_c,"iat":pcm.iat_c,"pedal":pcm.tps,"stft":pcm.stft,"ltft":pcm.ltft,
		"volt":v,"pulse":pcm.pulse_ms,"mode":pcm.mode,"front":pcm.o2_front_v,"rear":pcm.o2_rear_v,
		"map_v":pcm.map_v,"tip_v":pcm.tip_v,"ect_v":pcm.ect_v,"iat_v":pcm.iat_v,"tps_v":pcm.throttle_v,
		"oil_v":pcm.oil_v,"knock_v":pcm.knock_v}
	var low_tp:=v>10 and pcm.throttle_v<1.2
	_observe("P0107",low_tp,pcm.map_v<.782,1.7)
	_observe("P0108",low_tp,pcm.map_v>4.92,1.7)
	_observe("P1189",low_tp,pcm.tip_v<.0782,1.7)
	_observe("P1190",low_tp,pcm.tip_v>4.92,1.7)
	_observe("P0112",true,pcm.iat_v<.1)
	_observe("P0113",true,pcm.iat_v>4.9)
	_observe("P0117",true,pcm.ect_v<.1)
	_observe("P0118",true,pcm.ect_v>4.9)
	_observe("P0122",v>10,pcm.throttle_v<.0978)
	_observe("P0123",v>10,pcm.throttle_v>4.4721)
	var knock_min:=.12+.42*smoothstep(800.,4800.,rpm)
	_observe("P0325",live,pcm.knock_v<knock_min or (rpm<1300 and pcm.tps<.05 and pcm.knock_v>4.90))
	if pcm.starter_active and pcm.cam_sync:
		_seen_crank=pcm.crank_sync
		if pcm.cam_events>=8.: _observe("P0335",true,true)
	elif _seen_crank and live and pcm.crank_sync:
		_observe("P0335",true,false)
		_seen_crank=false
	_observe("P0340",rpm>0 and v>10 and pcm.crank_sync,pcm.crank_revs>=2.5 or pcm.sync_s>=5.)
	_observe("P0033",v>10,not pcm.bypass_feedback)
	_observe("P0243",v>10,not pcm.gate_feedback)
	_observe("P0443",v>10,not pcm.purge_feedback)
	_observe("P0480",v>10,not pcm.fan_low_feedback)
	_observe("P0481",v>10,not pcm.fan_high_feedback)
	_observe("P0622",live and pcm.asd_output,not pcm.field_feedback,.5)
	_observe("P0685",v>10,not pcm.asd_circuit)
	_observe("P0688",v>10 and pcm.asd and pcm.asd_circuit,not pcm.asd_output)
	var heating:=v>10.6 and pcm.asd and pcm.asd_output and live
	_observe("P0031",heating,not pcm.front_heater)
	_observe("P0037",heating,not pcm.rear_heater)
	_observe("P0508",live and v>10 and pcm.asd_output,pcm.idle_a<.175)
	_observe("P0509",live and v>10,pcm.idle_a>.98)
	_observe("P0072",true,pcm.air_v<.04)
	_observe("P0073",true,pcm.air_v>4.9)
	_observe("P0516",true,pcm.cell_v<.1)
	_observe("P0517",true,pcm.cell_v>4.9)
	_observe("P0562",live,v<11.5,10.)
	_observe("P0627",v>10.4,not pcm.pump_feedback)
	_observe("P0522",v>10.4,pcm.oil_v<.1,.5)
	_observe("P1105",v>10.4,not pcm.tip_coil)
	var plausible:=live and pcm.tip_v>.0782 and pcm.tip_v<4.92 and pcm.map_v>.782 and pcm.map_v<4.92
	_observe("P1188",plausible,pcm.map_kpa-pcm.tip_kpa>20. or (pcm.map_kpa<air.baro*.5 and pcm.tip_kpa-air.baro>15.),3.)
	_observe("P0234",live and pcm.tip_v<4.92 and pcm.tip_v>.0782,(pcm.tip_kpa-air.baro)/F.KPA_PSI>18.)
	var firing:=live and not pcm.fuel_cut
	for i in 4:
		_observe(INJECTORS[i],firing and v>10 and rpm<3000 and pcm.asd and pcm.asd_output and pcm.pulse_ms>0,(pcm.injector_feedback&(1<<i))==0)
	_observe("P2302",firing,(pcm.coil_feedback&1)==0)
	_observe("P2305",firing,(pcm.coil_feedback&2)==0)
	var idle:=live and pcm.tps<.02 and mph<1. and pcm.run_s>2. and pcm.sensors_valid
	_idle(idle,rpm-pcm.idle_target)
	if pcm.seconds>1.7 and v>10 and live: ready["Components"]=true
	_observe("P0131",live,pcm.o2_front_v<2.402,9.)
	_observe("P0137",live,pcm.o2_rear_v<2.402,9.)
	var hot:=live and pcm.run_s>=119. and pcm.sensor_c>350. and v>10.99
	_observe("P0132",hot,pcm.o2_front_v>3.9902)
	_observe("P0138",hot,pcm.o2_rear_v>3.9902)
	if hot:
		ready["O₂ signal"]=true
		_o2_passed=pcm.o2_front_v>=2.402 and pcm.o2_front_v<=3.9902 and pcm.o2_rear_v>=2.402 and pcm.o2_rear_v<=3.9902
	var fuel:=live and pcm.closed_loop and l.ambient_c> -7. and l.altitude_m<2590.8
	var trim:=(1.+pcm.stft)*(1.+pcm.ltft)
	_observe("P0171",fuel and l.tank_l>.15*Liquid.FUEL_L,trim>1.23,10.)
	_observe("P0172",fuel,trim*pcm.purge_multiplier<.81,30.)
	if fuel and pcm.run_s>=30.: ready["Fuel trim"]=true
	var cold:=live and _start_c<55. and pcm.reference_c>82. and pcm.ect_v>=.1 and pcm.ect_v<=4.9
	if cold and not _temperature_done:
		_temperature_done=true
		ready["Warm-up"]=true
		_observe("P0128",true,absf(pcm.reference_c-pcm.ect_c)>10.)
		if records.has("P0128") and not records.P0128.current: _pass_time["P0128"]=1.
	# PL 25-11. Do not blame the converter when the exhaust stream
	# or its measurement has already failed a prerequisite.
	var cat_permit:=_failed.is_empty() or (_failed.size()==1 and _failed.has("P0420"))
	_catalyst(cat_permit and l.tank_l>.15*Liquid.FUEL_L and pcm.closed_loop and pcm.run_s>90. and pcm.ect_c>70. and mph>20. and mph<55.
		and rpm>1216. and rpm<1952. and pcm.o2_rear_v>=2.402 and pcm.o2_rear_v<=3.9902,pcm.o2_front_v,pcm.o2_rear_v)
	_low_v=_low_v+_dt if live and v<11.5 else 0.
	if _low_v>=10.: battery_lamp=true
	elif v>=12.04 or not live: battery_lamp=false
	oil_lamp=live and pcm.oil_v<1.
	heat_lamp=live and (pcm.ect_c>115. or l.metal_c>142.)
