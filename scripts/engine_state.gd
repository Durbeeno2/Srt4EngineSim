## Snapshot of the simulated engine, produced every frame by EngineSim and read by the 3D model,
## the UI and the audio. Angles in degrees, lengths in millimetres, pressures in psi (gauge).
class_name EngineState
extends RefCounted

# Signed whole cycles preserve non-integer pulley ratios across 720 degrees.
var drive := preload("res://scripts/sim/t850_drive.gd").new()
var crank_cycles := 0
var crank_deg := 0.0                       ## 0..720 four-stroke cycle angle (0 = cyl 1 TDC firing)
var rpm := 784.0
var throttle := 0.0                        ## 0..1 pedal
var running := true
var fuel_cut := false
var spark_mask := 15
var fuel_mask := 15
var burn_mask := 15
var sealing := PackedFloat32Array([1, 1, 1, 1])   ## compression of each cylinder, 1 is sound
var fan_angle := 0.0
var fan_fraction := 0.0
var thermostat := 0.0 # share open
var coolant_c := 93.333
var fuel_fraction := 0.5
var oil_kpa := 0.0
var fuel_gs := 0.0
var coolant_lpm := 0.0
var oil_lpm := 0.0
var charge_kpa := 101.325
var manifold_kpa := 37.20
var baro_kpa := 101.325
var throttle_gs := 0.0
var pcv_flow := 0.0  # g/s, positive from valve cover into intake
var key_on := true
var cranking := false
var mil := false
var closed_loop := false

# per cylinder (index 0..3 = cylinders 1..4)
var piston_mm := PackedFloat32Array([0, 0, 0, 0])         ## distance below TDC, 0..STROKE
var rod_angle_deg := PackedFloat32Array([0, 0, 0, 0])     ## rod swing from bore axis
var stroke_phase := PackedStringArray(["power", "exhaust", "intake", "compression"])  ## intake|compression|power|exhaust
var intake_lift_mm := PackedFloat32Array([0, 0, 0, 0])
var exhaust_lift_mm := PackedFloat32Array([0, 0, 0, 0])
var combustion := PackedFloat32Array([0, 0, 0, 0])       ## 0..1 flame glow, peaks just after the spark
var spark := PackedFloat32Array([0, 0, 0, 0])            ## 0..1 short spark flash

var intake_cam_deg := 0.0                  ## camshaft rotation (half crank speed)
var exhaust_cam_deg := 0.0

# induction and turbo
var turbo_rpm := 0.0
var boost_psi := -10.0                     ## manifold gauge pressure, vacuum negative
var wastegate_open := 0.0                  ## 0..1
var bypass_open := 0.0                     ## 0..1 compressor bypass valve
var throttle_plate_deg := 0.0              ## 0 closed .. 90 wide open
var intake_air_temp_c := 25.0
var intercooler_out_temp_c := 25.0
var mass_airflow_gs := 0.0
var exhaust_gas_temp_c := 300.0

# output
var torque_lbft := 0.0
var power_hp := 0.0
var afr := 14.7
var ignition_advance_deg := 10.0
