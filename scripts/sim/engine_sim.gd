## Simulation core: owns one EngineState, advances rpm / crank / turbo and fills every state field
## from EngineSpecs. The per-frame logic lives in tick(dt) so tests can run it without a scene.
class_name EngineSim
extends Node

const EngineSpecs := preload("res://scripts/engine_specs.gd")
const EngineState := preload("res://scripts/engine_state.gd")
const Kinematics := preload("res://scripts/sim/kinematics.gd")
const Turbo := preload("res://scripts/sim/turbo_model.gd")

## Full-throttle torque curve (SPEC "Output"): rpm -> lb-ft at the crank.
const TORQUE_TABLE := {
	1000.0: 110.0, 1500.0: 140.0, 2000.0: 215.0, 2200.0: 250.0, 3000.0: 250.0,
	4400.0: 250.0, 5000.0: 240.0, 5300.0: 228.0, 6000.0: 190.0, 6240.0: 175.0,
}

const RPM_RISE_TAU := 0.26        # ~0.6 s at full throttle (3 tau, SPEC)
const RPM_FALL_TAU := 0.4         # ~1.2 s falling
const LIMITER_BOUNCE := 6100.0    # rev limiter bounce target (SPEC)
const AMBIENT_C := 25.0
## Free-revving engine on the stand (no vehicle load): full throttle aims a little past the limiter
## so the rev limiter is what stops it, as on the real engine in neutral.
const OVERREV_TARGET := 200.0

var state: EngineState = EngineState.new()
var turbo := Turbo.new()

var throttle := 0.0               ## 0..1 pedal, copied into state each tick
var slowmo := 1.0                 ## 1, 0.25, 0.1, 0.02 - scales crank advance only
var paused := false
var running := true
var loaded := false
var trip_miles := 0.0
# Approximate inertia and resistance reflected to the crank in first gear.
const LOAD_INERTIA := 1.65
const FIRST_GEAR_FINAL := 13.05
const ROLLING_RADIUS_M := 0.315

func road_speed_mph() -> float:
	if not loaded:
		return 0.0
	return maxf(state.rpm - EngineSpecs.IDLE_RPM, 0.0) * TAU * ROLLING_RADIUS_M * 2.23694 / (60 * FIRST_GEAR_FINAL)


var _cut := false                 ## rev-limiter fuel cut (oscillates around REDLINE)
var _crank := 0.0                 ## unwrapped crank angle; state.crank_deg is the wrapped view


func _process(delta: float) -> void:
	if running and not paused:
		tick(delta)
		trip_miles += road_speed_mph() * delta / 3600.0


## +/- crank buttons: rotate the cycle while paused (or not).
func step_crank(deg: float) -> void:
	_crank += deg
	state.crank_cycles = floori(_crank / 720.0)
	state.crank_deg = fposmod(_crank, 720.0)
	_fill_cycle()
	state.throttle = throttle
	state.throttle_plate_deg = throttle * 90.0


## One simulation step; dt in seconds, NOT scaled by slow-motion (spool math is real time).
func tick(dt: float) -> void:
	var s := state
	if not running:
		s.running = false
		s.rpm = 0.0
		s.throttle = throttle
		s.throttle_plate_deg = throttle * 90.0
		turbo.step(dt, 0.0, 0.0)
		_fill_turbo()
		return

	# --- rpm: first-order response toward the free-rev target, with a hysteresis rev limiter
	var rpm_target := EngineSpecs.IDLE_RPM + throttle * (EngineSpecs.REDLINE_RPM + OVERREV_TARGET - EngineSpecs.IDLE_RPM)
	if s.rpm >= EngineSpecs.REDLINE_RPM:
		_cut = true
	elif s.rpm <= LIMITER_BOUNCE:
		_cut = false
	if _cut:
		rpm_target = LIMITER_BOUNCE - 60.0
	var tau := RPM_RISE_TAU if rpm_target > s.rpm else RPM_FALL_TAU
	var alpha := clampf(dt / tau, 0.0, 1.0)
	if loaded:
		var omega := s.rpm * TAU / 60.0
		var map_ratio := clampf((turbo.boost_psi + 14.7) / (EngineSpecs.BOOST_TARGET_PSI_2004 + 14.7), 0.18, 1.0)
		var drive := 0.0 if _cut else _torque_at(s.rpm) * 1.35582 * throttle * map_ratio
		var resistance := 12.0 + 0.00036 * omega * omega + (1.0 - throttle) * 42.0
		s.rpm = maxf(EngineSpecs.IDLE_RPM, s.rpm + (drive - resistance) / LOAD_INERTIA * dt * 60.0 / TAU)
	else:
		s.rpm += (rpm_target - s.rpm) * alpha
	s.rpm = clampf(s.rpm, 0.0, EngineSpecs.REDLINE_RPM + 40.0)

	# --- crank advance (slow-motion scales the crank only)
	_crank += s.rpm / 60.0 * 360.0 * dt * slowmo
	s.crank_cycles = floori(_crank / 720.0)
	s.crank_deg = fposmod(_crank, 720.0)
	s.throttle = throttle
	s.throttle_plate_deg = throttle * 90.0

	# --- turbo (real time) and output
	turbo.step(dt, s.rpm, throttle)
	_fill_cycle()
	_fill_turbo()
	_fill_output(dt)


func _fill_cycle() -> void:
	var s := state
	s.running = running
	s.fuel_cut = _cut
	for c in 4:
		var a := Kinematics.local_angle(s.crank_deg, c)
		s.piston_mm[c] = Kinematics.piston_mm(a)
		s.rod_angle_deg[c] = Kinematics.rod_angle_deg(a)
		s.stroke_phase[c] = Kinematics.phase_name(a)
		s.intake_lift_mm[c] = Kinematics.intake_lift_mm(a)
		s.exhaust_lift_mm[c] = Kinematics.exhaust_lift_mm(a)
		s.combustion[c] = Kinematics.combustion(a)
		s.spark[c] = Kinematics.spark(a, s.ignition_advance_deg)
	s.intake_cam_deg = fposmod(s.crank_deg * 0.5, 360.0)
	s.exhaust_cam_deg = s.intake_cam_deg


func _fill_turbo() -> void:
	var s := state
	s.turbo_rpm = turbo.turbo_rpm
	s.boost_psi = turbo.boost_psi
	s.wastegate_open = turbo.wastegate_open
	s.bypass_open = turbo.bypass_open
	s.intake_air_temp_c = turbo.intake_air_temp_c
	s.intercooler_out_temp_c = turbo.intercooler_out_temp_c
	s.exhaust_gas_temp_c = turbo.exhaust_gas_temp_c
	# rough mass airflow: VE-limited boost + vacuum flow, smoothed (SPEC keeps it simple)
	var map := s.boost_psi
	var maf_target := 1.2 + maxf(map, 0.0) * 0.35 + throttle * 8.0
	s.mass_airflow_gs = lerpf(s.mass_airflow_gs, maf_target, 0.1)


func _fill_output(dt: float) -> void:
	var s := state
	# torque: the table is the full-throttle/full-boost value; load scales it by throttle and
	# manifold pressure, so full boost (15 psi gauge) gives exactly the table figure
	var t_full := _torque_at(s.rpm)
	var boost_n := clampf(s.boost_psi / EngineSpecs.BOOST_TARGET_PSI_2004, 0.0, 1.0)
	var map_load := clampf((s.boost_psi + 14.7) / (EngineSpecs.BOOST_TARGET_PSI_2004 + 14.7), 0.0, 1.0)
	var load := clampf(throttle * map_load, 0.0, 1.0)
	var t_raw := t_full * load
	if _cut:
		t_raw = 0.0
	# rpm and boost are already smoothed, so torque follows them directly (no extra lag)
	s.torque_lbft = t_raw
	s.power_hp = s.torque_lbft * s.rpm / 5252.0

	# AFR: 14.7 cruise, rich under boost (11.0-11.5 at 15 psi)
	var afr_target := lerpf(14.7, 11.25, boost_n)
	s.afr = lerpf(s.afr, afr_target, 0.15)

	# ignition advance: ~10 at idle, ~30 at light-load cruise, ~12 at full boost
	var advance: float
	if boost_n > 0.5:
		advance = lerpf(24.0, 12.0, clampf((boost_n - 0.5) / 0.5, 0.0, 1.0))
	else:
		advance = lerpf(10.0, 30.0, clampf((s.rpm - EngineSpecs.IDLE_RPM) / 2500.0, 0.0, 1.0) * (1.0 - throttle))
	if _cut:
		advance = 8.0
	s.ignition_advance_deg = lerpf(s.ignition_advance_deg, advance, 0.2)


static func _torque_at(rpm: float) -> float:
	var keys := TORQUE_TABLE.keys()
	keys.sort()
	var prev := float(keys[0])
	var prev_t: float = TORQUE_TABLE[prev]
	for k in keys:
		var kf := float(k)
		if rpm <= kf:
			if kf == prev:
				return prev_t
			return lerpf(prev_t, TORQUE_TABLE[kf], (rpm - prev) / (kf - prev))
		prev = kf
		prev_t = TORQUE_TABLE[kf]
	return prev_t   # above the table: hold the last point
