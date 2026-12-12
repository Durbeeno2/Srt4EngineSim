## Simplified but believable TD04 turbo/boost model for the SRT-4 (SPEC "Turbo and boost").
## All time constants are exponential-smoothing rates, so any dt in (0, 0.1] is stable:
## no raw Euler integration anywhere.
class_name TurboModel
extends RefCounted

const EngineSpecs := preload("res://scripts/engine_specs.gd")

const AMBIENT_C := 25.0
## Spool rate: about 0.8 s constant at 3,000 rpm full throttle (SPEC).
const SPOOL_RATE := 0.9
## Manifold fill / vacuum decay (fast, ~0.12 s).
const MANIFOLD_RATE := 8.5
	# boost response lag after the manifold fills; the gate's own feedback keeps boost flat,
	# so no separate lag stage is needed (it would only add overshoot the gate must chase)
## Bypass valve opens fast (blow-off must be audible before boost decays) and closes slowly.
const BYPASS_RATE := 25.0
const BYPASS_CLOSE_RATE := 3.0
const TEMP_RATE := 0.5                 # ~2 s thermal lag
const EGT_RATE := 0.8

const BOOST_TARGET_PSI := 15.0         # 2004-05 (see EngineSpecs.BOOST_TARGET_PSI_2004)
const RPM_SPOOL_FULL := 3000.0         # spool time constant quoted there
const RPM_BOOST_START := 2500.0        # boost builds from about here at full throttle
const RPM_FULL_BOOST := 3200.0         # ...and reaches 15 psi by about here (SPEC)
const BOOST_RPM_FULL := 60000.0        # turbo rpm at which the compressor is at full boost capability
const POTENTIAL_HEADROOM := 1.25       # a shut gate would let a TD04 overboost ~25 % past target
const IDLE_VACUUM_PSI := -9.3       # ~19 inHg manifold vacuum at idle
const OVERRUN_VACUUM_PSI := -10.8   # ~22 inHg on a closed-throttle overrun
const COMP_OUT_MAX := 110.0            # compressor outlet at 15 psi
const INTERCOOLER_OUT := 45.0
const EGT_IDLE_C := 350.0
const EGT_FULL_C := 850.0

var turbo_rpm := 0.0
var boost_psi := IDLE_VACUUM_PSI       # manifold gauge pressure
var wastegate_open := 0.0
var bypass_open := 0.0
var intake_air_temp_c := AMBIENT_C     # compressor discharge
var intercooler_out_temp_c := AMBIENT_C
var exhaust_gas_temp_c := 300.0

var _manifold_psi := IDLE_VACUUM_PSI   # fast state that the boost lag follows
var _bypass_latched := false           # blow-off latch: open until boost goes below zero


func reset() -> void:
	turbo_rpm = 0.0
	boost_psi = IDLE_VACUUM_PSI
	wastegate_open = 0.0
	bypass_open = 0.0
	intake_air_temp_c = AMBIENT_C
	intercooler_out_temp_c = AMBIENT_C
	exhaust_gas_temp_c = 300.0
	_manifold_psi = IDLE_VACUUM_PSI
	_bypass_latched = false


## dt in seconds (crank-independent spool math: slow-motion does NOT scale it),
## rpm engine speed, throttle 0..1.
func step(dt: float, rpm: float, throttle: float) -> void:
	var flow := clampf(turbo_rpm / EngineSpecs.TURBO_MAX_RPM, 0.0, 1.0)

	# boost the turbo COULD make with the gate shut: spool (turbine speed) x engine flow (rpm ramp)
	var spool := clampf(turbo_rpm / BOOST_RPM_FULL, 0.0, 1.0)
	var cap := clampf((rpm - RPM_BOOST_START) / (RPM_FULL_BOOST - RPM_BOOST_START), 0.0, 1.0)
	var potential := BOOST_TARGET_PSI * POTENTIAL_HEADROOM * spool * cap * throttle

	# wastegate: opens just far enough to bleed the excess over the target (a boost controller),
	# smoothed so the flapper visibly swings rather than snapping
	var target_wg := clampf((potential - BOOST_TARGET_PSI) / (potential * 0.5 + 0.001), 0.0, 1.0)
	wastegate_open += (target_wg - wastegate_open) * minf(dt * 6.0, 1.0)

	# exhaust energy -> turbine speed; spools with rpm at full throttle, coasts down when closed.
	# An open gate bypasses part of the flow, so the wheel slows a little (never enough to starve it).
	var e_target := throttle * clampf(rpm / RPM_SPOOL_FULL, 0.0, 1.0) * (1.0 - 0.3 * wastegate_open)
	var wheel_target := e_target * EngineSpecs.TURBO_MAX_RPM
	var rate := SPOOL_RATE if wheel_target > turbo_rpm else 0.4
	turbo_rpm = move_toward(turbo_rpm, wheel_target, rate * EngineSpecs.TURBO_MAX_RPM * dt)

	# bypass valve (blow-off): latches fully open when the throttle closes under boost and
	# stays open until the manifold actually goes below zero; closes slowly afterwards
	if throttle < 0.2 and boost_psi > 1.0:
		_bypass_latched = true
	elif boost_psi < 0.0:
		_bypass_latched = false
	var bypass_target := 0.0 if not _bypass_latched else 1.0
	var bypass_rate := BYPASS_CLOSE_RATE if bypass_target < bypass_open else BYPASS_RATE
	bypass_open = move_toward(bypass_open, bypass_target, dt * bypass_rate)

	# manifold target: the gate holds boost at the target; a first-order approach from below
	# cannot overshoot it
	var map_target := 0.0
	if throttle > 0.05:
		map_target = minf(potential, BOOST_TARGET_PSI * throttle) * (1.0 - 0.7 * bypass_open)
	else:
		map_target = lerpf(IDLE_VACUUM_PSI, OVERRUN_VACUUM_PSI, 1.0 - clampf(throttle, 0.0, 1.0)) * (1.0 - 0.5 * bypass_open)
	_manifold_psi = _manifold_psi + (map_target - _manifold_psi) * minf(dt * MANIFOLD_RATE, 1.0)
	# boost: closed throttle drives the manifold into vacuum fast; with the throttle open the
	# manifold state IS the boost (the gate's feedback then acts within the same tick, which is
	# what keeps boost flat at the target instead of overshooting while the gate lags)
	boost_psi = _manifold_psi

	# temperatures (SPEC): outlet 25 -> 110 C at 15 psi, intercooler out ~45 C, EGT 350 -> 850 C
	var boost_n := clampf(boost_psi / BOOST_TARGET_PSI, 0.0, 1.0)
	var outlet_target := AMBIENT_C + (COMP_OUT_MAX - AMBIENT_C) * boost_n
	intake_air_temp_c += (outlet_target - intake_air_temp_c) * minf(dt * TEMP_RATE, 1.0)
	var ic_target := lerpf(intake_air_temp_c, INTERCOOLER_OUT, clampf(0.9 - 0.4 * boost_n, 0.0, 1.0))
	intercooler_out_temp_c += (ic_target - intercooler_out_temp_c) * minf(dt * TEMP_RATE, 1.0)
	var load := clampf(throttle * (0.4 + 0.6 * boost_n), 0.0, 1.0)
	var egt_target := lerpf(EGT_IDLE_C, EGT_FULL_C, load)
	exhaust_gas_temp_c += (egt_target - exhaust_gas_temp_c) * minf(dt * EGT_RATE, 1.0)
