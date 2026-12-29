## Researched specifications of the 2003-2005 Dodge Neon SRT-4 engine (Chrysler 2.4L DOHC turbo, EDV/EDT).
## Every number used by the model or the simulation comes from here. Lengths in millimetres unless noted.
## Sources: factory/press specs (2,429 cc, 87.5 x 101.0 mm, 8.1:1, 96 mm bore spacing, 238.14 mm deck,
## 151 mm forged rods, 34.80/28.45 mm valves, Mitsubishi TD04LR-16GK reverse-rotation turbo with 6 cm2
## turbine housing cast into the exhaust manifold, tube-and-fin intercooler, 14 psi (2003) / 15 psi
## (2004-05), 6,240 rpm limiter), 2005 PL/SRT-4 Group 9, pp. 104-107 for the head and rotating dimensions.
class_name EngineSpecs

# --- block and rotating assembly ---
const CYLINDERS := 4
const BORE := 87.5
const STROKE := 101.0
const CRANK_THROW := STROKE / 2.0           # 50.5
const ROD_LENGTH := 151.0                   # centre to centre
const DISPLACEMENT_CC := 2429.0
const COMPRESSION := 8.1
const BORE_SPACING := 96.0
const DECK_HEIGHT := 238.14                 # crank centreline to block deck
const MAIN_JOURNAL_D := 60.0
const ROD_JOURNAL_D := 50.0
const FIRING_ORDER := [1, 3, 4, 2]
## Crank throw angle of each cylinder (1-4): inline-four flat-plane crank, 1 and 4 together.
const THROW_ANGLE_DEG := [0.0, 180.0, 180.0, 0.0]
## Where in the 720-degree cycle each cylinder fires (TDC of its power stroke), from firing order 1-3-4-2.
const FIRE_OFFSET_DEG := [0.0, 540.0, 180.0, 360.0]   # cyl1, cyl2, cyl3, cyl4
const PISTON_COMPRESSION_HEIGHT := 36.0     # pin centre to crown: DECK_HEIGHT - CRANK_THROW - ROD_LENGTH leaves 36.64, crown 0.6 mm below deck
## The belt steps in the manual turn the crank clockwise, seen from the timing
## end. In the mirrored build frame the top of the crank then moves toward -Z.
const TURN := -1.0
# 2004 VIN S, piston description. The throw swings toward the radiator after
# firing, so the loaded major thrust face is +Z.
const PIN_Z := 1.0
const TDC_PIN_Y := sqrt((ROD_LENGTH+CRANK_THROW)**2 - PIN_Z**2)
const PISTON_PIN_D := 22.0
const PIN_LENGTH := 65.63
const PISTON_SKIRT_D := 87.445
const PISTON_LENGTH := 61.43
const ROD_HOUSING_D := 53.0
const ROD_SMALL_END_D := 22.011
const MAIN_BEARING_ID := 60.04
const ROD_BEARING_ID := 50.045

# --- head and valvetrain ---
const VALVES_PER_CYL := 4
const INTAKE_VALVE_D := 34.80
const EXHAUST_VALVE_D := 28.45
const INTAKE_VALVE_ANGLE := 24.05           # degrees from bore axis, seat to stem tip on a measured head
const EXHAUST_VALVE_ANGLE := 23.3
const CHAMBER_ROOF_ANGLE := 48.0            # pent-roof included angle
## PL/SRT-4 9-106. Use the four events at checking lift. The printed intake
## duration rounds 218.1 to 218. No zero-lift trace is specified.
const CHECK_LIFT := 0.5
const INTAKE_OPEN := 360.0 + 6.2
const INTAKE_CLOSE := 540.0 + 44.3
const EXHAUST_OPEN := 180.0 - 39.9
const EXHAUST_CLOSE := 360.0 + 0.8
const INTAKE_CENTERLINE_ATDC := (INTAKE_OPEN + INTAKE_CLOSE) * 0.5 - 360.0
const EXHAUST_CENTERLINE_BTDC := 360.0 - (EXHAUST_OPEN + EXHAUST_CLOSE) * 0.5
const INTAKE_LIFT := 8.25
const EXHAUST_LIFT := 6.60
# Effective cosine width, calibrated analytically to the 0.5 mm crossings.
const INTAKE_DURATION := (INTAKE_CLOSE - INTAKE_OPEN) / (1.0 - acos(1.0 - 2.0*CHECK_LIFT/INTAKE_LIFT)/PI)
const EXHAUST_DURATION := (EXHAUST_CLOSE - EXHAUST_OPEN) / (1.0 - acos(1.0 - 2.0*CHECK_LIFT/EXHAUST_LIFT)/PI)
const CAM_BORE := 26.03
const CAM_JOURNAL := 25.985
const HLA_D := 15.907
const SPRING_INSTALLED := 38.0
const SPRING_WIRE := 3.61
const SPRING_TURNS := 7.8
const ROCKER: StringName = &"roller finger follower, hydraulic lash adjuster"
const CAM_DRIVE: StringName = &"timing belt"
const HEAD_HEIGHT := 137.60                  # registered head rail 376.45 minus deck and crushed gasket

# --- induction / turbo ---
const TURBO_MODEL: StringName = &"Mitsubishi TD04LR-16GK (reverse rotation)"
const TURBINE_HOUSING_AREA_CM2 := 6.0
# MHI 49377-00220 family, Mamba 012-3144 OE-pattern turbine, Invasion
# replacement table and Kinugawa compressor fit. Sizes rounded to 0.1 mm.
# The 9-blade wheel in refs/23/00–02 is sold as a high-flow upgrade.
const TURBINE_WHEEL_INDUCER := 47.2
const TURBINE_WHEEL_EXDUCER := 41.2
const TURBINE_BLADES := 12
const COMPRESSOR_WHEEL_INDUCER := 43.4
const COMPRESSOR_WHEEL_EXDUCER := 56.0
const COMPRESSOR_BLADES := 12               # 6 full + 6 splitter
# MHI lists 190,000 rpm and a 2.9 pressure ratio as the TD04 limits.
# mhi.com, turbochargers for vehicles, technical information.
const TURBO_MAX_RPM := 190000.0
const BOOST_TARGET_PSI_2003 := 14.0
const BOOST_TARGET_PSI_2004 := 15.0
const WASTEGATE: StringName = &"internal, vacuum actuator, valve at turbine discharge"
const BYPASS_VALVE: StringName = &"compressor bypass valve built into the compressor housing"
const INTERCOOLER: StringName = &"front-mount tube-and-fin, cast-aluminium end tanks (Valeo)"
const INTERCOOLER_CORE := Vector3(602.0, 148.0, 69.0)   # measured from photos and PL 11-11 Fig. 18, w x h x d
const THROTTLE_BODY_D := 52.0               # OEM throttle bore (stock 52 mm gasket)
const EXHAUST_MANIFOLD: StringName = &"one piece with turbine housing, high-nickel Ni-Resist"
const ENGINE_LAYOUT: StringName = &"transverse, intake at front, exhaust and turbo at rear (firewall side)"

# --- output ---
## Warm idle asked for in every log read from an SRT-4 (783 +- 10 rpm).
const IDLE_RPM := 784.0
const REDLINE_RPM := 6240.0                 # factory limiter
const PEAK_HP_2004 := 230.0
const PEAK_HP_RPM := 5300.0
const PEAK_TORQUE_LBFT := 250.0
const PEAK_TORQUE_RPM_LOW := 2200.0
const PEAK_TORQUE_RPM_HIGH := 4400.0
