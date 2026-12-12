## Headless unit tests for the simulation core (scripts/sim/).
## Run: godot --headless --path . --script res://tests/test_sim.gd
## Prints "PASS name" / "FAIL name: detail", exits 1 if anything failed.
extends SceneTree

# Preloaded explicitly: this script can run before the project's global class
# cache has been generated (fresh clone, --script mode).
const Kinematics := preload("res://scripts/sim/kinematics.gd")
const EngineSim := preload("res://scripts/sim/engine_sim.gd")
const EngineSpecs := preload("res://scripts/engine_specs.gd")
const EngineState := preload("res://scripts/engine_state.gd")

var _failed := 0
var _fixtures: Array[EngineSim] = []


func _fixture() -> EngineSim:
	var sim := EngineSim.new()
	_fixtures.append(sim)
	return sim


func _initialize() -> void:
	_test_piston()
	_test_phase()
	_test_rod_angle()
	_test_firing_order()
	_test_valve_lifts()
	_test_combustion_spark()
	_test_full_throttle_spool()
	_test_throttle_close_blowoff()
	_test_torque_power()
	_test_dt_stability()
	_test_step_crank()
	for sim in _fixtures: sim.free()
	_fixtures.clear()
	print("----")
	if _failed == 0:
		print("ALL TESTS PASSED")
	else:
		print(_failed, " TEST(S) FAILED")
	quit(1 if _failed > 0 else 0)


# ------------------------------------------------------------------ helpers
func _ok(name: String, cond: bool, detail := "") -> void:
	if cond:
		print("PASS ", name)
	else:
		_failed += 1
		print("FAIL ", name, ": ", detail)


func _near(name: String, got: float, want: float, tol: float) -> void:
	_ok(name, absf(got - want) <= tol, "got %.6f want %.3f +- %.3f" % [got, want, tol])


## Run sim.tick for `seconds` at fixed dt, tracking extremes.
func _run(sim: EngineSim, seconds: float, dt: float) -> Dictionary:
	var t := 0.0
	var out := {"max_rpm": 0.0, "max_boost": -99.0, "min_boost": 99.0, "max_wg": 0.0, "nan": false}
	while t < seconds - 1e-9:
		sim.tick(dt)
		t += dt
		var s: EngineState = sim.state
		if is_nan(s.rpm) or is_nan(s.boost_psi) or is_nan(sim.turbo.turbo_rpm):
			out["nan"] = true
		out["max_rpm"] = maxf(out["max_rpm"], s.rpm)
		out["max_boost"] = maxf(out["max_boost"], s.boost_psi)
		out["min_boost"] = minf(out["min_boost"], s.boost_psi)
		out["max_wg"] = maxf(out["max_wg"], s.wastegate_open)
	return out


# ------------------------------------------------------------------ kinematics
func _test_piston() -> void:
	_near("piston_tdc", Kinematics.piston_mm(0.0), 0.0, 0.001)
	_near("piston_bdc", Kinematics.piston_mm(180.0), EngineSpecs.STROKE, 0.01)
	var mid := Kinematics.piston_mm(90.0)
	_ok("piston_90_in_range", mid > 50.5 and mid < 60.0, "piston_mm(90) = %.4f" % mid)
	# wrap-around: 720 == 0; 900 == 180 (BDC); -90 == 630 == piston(630)
	_near("piston_wrap_720", Kinematics.piston_mm(720.0), 0.0, 0.001)
	_near("piston_wrap_900", Kinematics.piston_mm(900.0), EngineSpecs.STROKE, 0.001)
	_near("piston_wrap_negative", Kinematics.piston_mm(-90.0), Kinematics.piston_mm(630.0), 0.001)


func _test_phase() -> void:
	_ok("phase_power", Kinematics.phase_name(90.0) == "power", Kinematics.phase_name(90.0))
	_ok("phase_exhaust", Kinematics.phase_name(270.0) == "exhaust", Kinematics.phase_name(270.0))
	_ok("phase_intake", Kinematics.phase_name(450.0) == "intake", Kinematics.phase_name(450.0))
	_ok("phase_compression", Kinematics.phase_name(630.0) == "compression", Kinematics.phase_name(630.0))
	_ok("phase_wrap", Kinematics.phase_name(730.0) == "power", Kinematics.phase_name(730.0))


func _test_rod_angle() -> void:
	var offset := rad_to_deg(asin(1.0/151.0))
	_near("rod_index", Kinematics.rod_angle_deg(0.0), offset, 0.001)
	_near("rod_half_turn", Kinematics.rod_angle_deg(180.0), offset, 0.001)
	var expected := rad_to_deg(asin((EngineSpecs.CRANK_THROW+1.0) / EngineSpecs.ROD_LENGTH))
	_near("rod_max", Kinematics.rod_angle_deg(90.0), expected, 0.001)
	_near("rod_min", Kinematics.rod_angle_deg(270.0), rad_to_deg(asin(-49.5/151.0)), 0.001)
	_near("offset_top_stop",Kinematics.piston_mm(rad_to_deg(asin(-1.0/201.5))),0,0.00001)
	_near("offset_bottom_stop",Kinematics.piston_mm(180-rad_to_deg(asin(1.0/100.5))),
		sqrt(201.5**2-1)-sqrt(100.5**2-1),0.00001)


func _test_firing_order() -> void:
	# step the crank 0..720 in 1 deg; a cylinder's power stroke starts when its local angle wraps to 0
	var sim := _fixture()
	sim.running = false
	var prev := PackedFloat32Array([0, 0, 0, 0])
	var order: Array[int] = []
	for deg in range(0, 720):
		sim.step_crank(1.0)
		for c in 4:
			var a := Kinematics.local_angle(sim.state.crank_deg, c)
			if a < prev[c]:   # wrapped past 720 -> this cylinder just entered its power stroke
				order.append(c + 1)
			prev[c] = a
	var want := [1, 3, 4, 2]
	var got := []
	for cyl in order:
		if got.is_empty() or got[got.size() - 1] != cyl:
			got.append(cyl)
	# rotate the list so it starts at cylinder 1 (start point is arbitrary)
	var start := got.find(1)
	if start >= 0:
		var rot: Array[int] = []
		for i in got.size():
			rot.append(got[(start + i) % got.size()])
		got = rot
	_ok("firing_order_1342", got == want, "got %s want %s" % [got, want])
	# local_angle itself: cyl index c fires at crank FIRE_OFFSET[c]... cyl 1 (idx 0) at 0
	_near("local_angle_cyl2", Kinematics.local_angle(540.0, 1), 0.0, 0.001)
	_near("local_angle_cyl3", Kinematics.local_angle(180.0, 2), 0.0, 0.001)
	_near("local_angle_cyl4", Kinematics.local_angle(360.0, 3), 0.0, 0.001)
	_near("local_angle_wrap", Kinematics.local_angle(1259.0, 1), 719.0, 0.001)


func _test_valve_lifts() -> void:
	_near("intake_peak", Kinematics.intake_lift_mm(475.25), 8.25, 1e-5)
	_near("exhaust_peak", Kinematics.exhaust_lift_mm(250.45), 6.60, 1e-5)
	_near("intake_peak_wrap", Kinematics.intake_lift_mm(1195.25), 8.25, 1e-5)
	_near("ivo_check", Kinematics.intake_lift_mm(366.2), 0.5, 1e-5)
	_near("ivc_check", Kinematics.intake_lift_mm(584.3), 0.5, 1e-5)
	_near("evo_check", Kinematics.exhaust_lift_mm(140.1), 0.5, 1e-5)
	_near("evc_check", Kinematics.exhaust_lift_mm(360.8), 0.5, 1e-5)
	_ok("closed_between_check_events", Kinematics.intake_lift_mm(363.0) < 0.5 and Kinematics.exhaust_lift_mm(363.0) < 0.5, "0.5 mm threshold")
	_ok("opening_and_closing_ramps", Kinematics.intake_lift_mm(360.0) > 0 and Kinematics.exhaust_lift_mm(360.0) > 0, "low lift overlap")
	for a in [200.0, 345.0, 605.0]:
		_near("intake_seated_%d" % a, Kinematics.intake_lift_mm(a), 0.0, 1e-6)
	for a in [115.0, 385.0, 450.0]:
		_near("exhaust_seated_%d" % a, Kinematics.exhaust_lift_mm(a), 0.0, 1e-6)


func _test_combustion_spark() -> void:
	_near("combustion_at_0", Kinematics.combustion(0.0), 1.0, 1e-6)
	_near("combustion_at_90", Kinematics.combustion(90.0), 0.0, 1e-6)
	_ok("combustion_mid", absf(Kinematics.combustion(45.0) - 0.5) < 1e-6, "got %.4f" % Kinematics.combustion(45.0))
	_near("combustion_late", Kinematics.combustion(300.0), 0.0, 1e-6)
	_near("combustion_wrap", Kinematics.combustion(720.0), 1.0, 1e-6)
	# spark: advance 20 -> window 700..706
	_near("spark_start", Kinematics.spark(700.0, 20.0), 1.0, 1e-6)
	_near("spark_end", Kinematics.spark(706.0, 20.0), 0.0, 1e-6)
	_near("spark_none_after", Kinematics.spark(400.0, 20.0), 0.0, 1e-6)


# ------------------------------------------------------------------ engine sim
func _test_full_throttle_spool() -> void:
	var sim := _fixture()
	sim.throttle = 1.0
	var res := _run(sim, 5.0, 1.0 / 60.0)
	_ok("spool_no_nan", not res["nan"], "NaN encountered")
	_ok("spool_rpm_6000_plus", res["max_rpm"] >= 6000.0, "max rpm %.1f" % res["max_rpm"])
	_ok("spool_rpm_under_6300", res["max_rpm"] <= 6300.0, "max rpm %.1f" % res["max_rpm"])
	_ok("spool_boost_target", res["max_boost"] >= 14.5 and res["max_boost"] <= 15.5, "max boost %.3f" % res["max_boost"])
	_ok("spool_boost_capped", res["max_boost"] <= 15.5, "max boost %.3f" % res["max_boost"])
	_ok("spool_wastegate_open", res["max_wg"] > 0.2, "max wastegate %.3f" % res["max_wg"])
	# state fields filled and in range
	var s: EngineState = sim.state
	_ok("state_ranges", s.piston_mm[0] >= 0.0 and s.piston_mm[0] <= EngineSpecs.TDC_PIN_Y - sqrt((EngineSpecs.ROD_LENGTH-EngineSpecs.CRANK_THROW)**2-EngineSpecs.PIN_Z**2) + 1e-3
		and s.afr > 10.0 and s.afr < 15.0 and s.turbo_rpm <= EngineSpecs.TURBO_MAX_RPM + 1.0
		and s.intake_air_temp_c >= 20.0 and s.intake_air_temp_c <= 120.0,
		"piston %.2f afr %.2f turbo %.0f" % [s.piston_mm[0], s.afr, s.turbo_rpm])


func _test_throttle_close_blowoff() -> void:
	var sim := _fixture()
	sim.throttle = 1.0
	_run(sim, 5.0, 1.0 / 60.0)
	_ok("blowoff_precondition_boost", sim.state.boost_psi > 10.0, "boost %.2f before closing" % sim.state.boost_psi)
	sim.throttle = 0.0
	var fell_below_zero := false
	var t := 0.0
	var dt := 1.0 / 60.0
	var max_bypass := 0.0
	while t < 1.5:
		sim.tick(dt)
		t += dt
		max_bypass = maxf(max_bypass, sim.state.bypass_open)
		if sim.state.boost_psi < 0.0:
			fell_below_zero = true
			break
	_ok("bypass_opens", max_bypass > 0.5, "max bypass %.3f" % max_bypass)
	_ok("boost_falls_below_zero_1p5s", fell_below_zero, "boost after 1.5 s: %.2f psi" % sim.state.boost_psi)


func _test_torque_power() -> void:
	# warm the engine up under full throttle (boost, AFR, torque filter all settle),
	# then park it exactly at the check rpm and read one tick there.
	var sim := _fixture()
	sim.throttle = 1.0
	_run(sim, 5.0, 1.0 / 60.0)
	sim.state.rpm = 3000.0
	sim.tick(0.001)
	_ok("torque_250_at_3000", absf(sim.state.torque_lbft - 250.0) <= 3.0,
		"torque %.2f lb-ft at 3000 rpm" % sim.state.torque_lbft)
	sim.state.rpm = 5300.0
	sim.tick(0.001)
	_ok("power_225_235_at_5300", sim.state.power_hp >= 225.0 and sim.state.power_hp <= 235.0,
		"power %.2f hp at 5300 rpm" % sim.state.power_hp)


func _test_dt_stability() -> void:
	for dt in [0.1, 0.001]:
		var sim := _fixture()
		sim.throttle = 0.7
		var bad := ""
		var t := 0.0
		var n := 0
		while t < 2.0:
			sim.tick(dt)
			t += dt
			n += 1
			var s: EngineState = sim.state
			var okv := not (is_nan(s.rpm) or is_nan(s.crank_deg) or is_nan(sim.state.boost_psi)
				or is_nan(s.torque_lbft) or is_nan(s.afr) or is_nan(s.ignition_advance_deg)
				or is_nan(sim.turbo.turbo_rpm) or is_nan(s.intake_air_temp_c) or is_nan(s.exhaust_gas_temp_c))
			okv = okv and s.rpm >= 0.0 and s.rpm <= 6300.0
			okv = okv and s.crank_deg >= 0.0 and s.crank_deg < 720.0
			okv = okv and s.boost_psi >= -25.0 and s.boost_psi <= 16.0
			okv = okv and s.turbo_rpm >= 0.0 and s.turbo_rpm <= EngineSpecs.TURBO_MAX_RPM + 1.0
			okv = okv and s.wastegate_open >= 0.0 and s.wastegate_open <= 1.0
			okv = okv and s.bypass_open >= 0.0 and s.bypass_open <= 1.0
			okv = okv and s.torque_lbft >= 0.0 and s.torque_lbft <= 260.0
			okv = okv and s.afr >= 10.0 and s.afr <= 15.0
			okv = okv and s.intake_air_temp_c >= 20.0 and s.intake_air_temp_c <= 120.0
			okv = okv and s.exhaust_gas_temp_c >= 200.0 and s.exhaust_gas_temp_c <= 900.0
			if not okv:
				bad = "tick %d rpm %.2f boost %.2f torque %.2f" % [n, s.rpm, s.boost_psi, s.torque_lbft]
				break
		_ok("dt_stable_%.3f" % dt, bad == "", bad)


func _test_step_crank() -> void:
	var sim := _fixture()
	sim.paused = true
	sim.step_crank(10.0)
	_near("step_crank_10", sim.state.crank_deg, 10.0, 1e-4)
	sim.step_crank(-5.0)
	_near("step_crank_back", sim.state.crank_deg, 5.0, 1e-4)
	sim.step_crank(-10.0)
	_near("step_crank_wrap", sim.state.crank_deg, 715.0, 1e-4)
	# paused: _process must not advance the crank (a manual tick() always advances)
	sim.paused = true
	var before: float = sim.state.crank_deg
	sim._process(0.05)
	_near("paused_no_advance", sim.state.crank_deg, before, 1e-6)
	sim.paused = false
	sim._process(0.05)
	_ok("unpaused_advances", sim.state.crank_deg != before, "crank stuck at %.3f" % sim.state.crank_deg)
