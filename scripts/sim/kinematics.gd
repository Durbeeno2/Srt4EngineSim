## Pure kinematics of the four-stroke cycle, all angles in crank degrees.
## Every number comes from EngineSpecs; nothing else is hard-coded.
class_name Kinematics
extends RefCounted

const EngineSpecs := preload("res://scripts/engine_specs.gd")

## Local cycle angle of cylinder index c (0..3) at crank_deg: 0 = TDC firing its power stroke.
static func local_angle(crank_deg: float, cyl: int) -> float:
	return fposmod(crank_deg - EngineSpecs.FIRE_OFFSET_DEG[cyl], 720.0)


static func phase_name(local_deg: float) -> String:
	var a := fposmod(local_deg, 720.0)
	if a < 180.0:
		return "power"
	elif a < 360.0:
		return "exhaust"
	elif a < 540.0:
		return "intake"
	else:
		return "compression"


## Distance below the true top stop. Crank zero remains the timing index.
## The offset pin moves the dead centres slightly away from the index angles.
static func piston_mm(local_deg: float) -> float:
	var th := deg_to_rad(fposmod(local_deg, 720.0))
	var r := EngineSpecs.CRANK_THROW
	var l := EngineSpecs.ROD_LENGTH
	return EngineSpecs.TDC_PIN_Y - r * cos(th) - sqrt(l * l - pow(r * sin(th) - EngineSpecs.TURN*EngineSpecs.PIN_Z, 2.0))


## Rod swing from the bore axis, positive toward the advancing throw.
static func rod_angle_deg(local_deg: float) -> float:
	var th := deg_to_rad(fposmod(local_deg, 720.0))
	return rad_to_deg(asin((EngineSpecs.CRANK_THROW * sin(th)-EngineSpecs.TURN*EngineSpecs.PIN_Z) / EngineSpecs.ROD_LENGTH))


## Lift (mm) of one valve from the SPEC profile, centred on `centre` for `duration` crank degrees.
static func _lobe_lift(local_deg: float, centre: float, duration: float, peak: float) -> float:
	# distance from centre measured the short way round the 720 cycle
	var d := fposmod(local_deg - centre + 360.0, 720.0) - 360.0
	if absf(d) >= duration * 0.5:
		return 0.0
	var u := (d + duration * 0.5) / duration
	return peak * (0.5 - 0.5 * cos(TAU * u))


static func intake_lift_mm(local_deg: float) -> float:
	return _lobe_lift(local_deg, 360.0 + EngineSpecs.INTAKE_CENTERLINE_ATDC, EngineSpecs.INTAKE_DURATION, EngineSpecs.INTAKE_LIFT)


static func exhaust_lift_mm(local_deg: float) -> float:
	return _lobe_lift(local_deg, 360.0 - EngineSpecs.EXHAUST_CENTERLINE_BTDC, EngineSpecs.EXHAUST_DURATION, EngineSpecs.EXHAUST_LIFT)


## Flame glow 0..1: 1.0 at local 0 decaying to 0 by local 90, zero for the rest of the cycle.
static func combustion(local_deg: float) -> float:
	var a := fposmod(local_deg, 720.0)
	if a >= 90.0:
		return 0.0
	return 1.0 - a / 90.0


## Spark flash 0..1: fires SPARK_DURATION degrees of crank starting at 720 - advance_deg (BTDC TDC).
const SPARK_DURATION_DEG := 6.0

static func spark(local_deg: float, advance_deg: float) -> float:
	var a := fposmod(local_deg, 720.0)
	var d := fposmod(a - (720.0 - advance_deg), 720.0)   # degrees into the spark window
	if d >= SPARK_DURATION_DEG:
		return 0.0
	return 1.0 - d / SPARK_DURATION_DEG
