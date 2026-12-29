# Inside the model

[Back to the simulator](../README.md)

The model uses a 2,429 cc inline four with an 87.5 mm bore, 101 mm stroke, 151 mm connecting rod and an 8.1 to 1 compression ratio. The performance display follows the 2004 calibration. Year-specific hardware and running changes are not selectable. The [Engine Lab guide](POWERTRAIN_LAB.md) covers the running model, its sources and its limits.

## Follow the simulation

| Location | What to inspect |
| --- | --- |
| [Engine specifications](../scripts/engine_specs.gd) | Dimensions, timing values and published design targets. Check the comments for sources and assumptions. |
| [Kinematics](../scripts/sim/kinematics.gd) | Crank angle, piston position, connecting rod angle and valve motion. |
| [Engine simulation](../scripts/sim/engine_sim.gd) | Throttle, crank speed, cycle progression and output. |
| [Turbo model](../scripts/sim/turbo_model.gd) | Air and exhaust flow, shaft speed, wastegate, bypass and crankcase ventilation. |
| [Fuel, coolant and oil](../scripts/sim/liquid_circuits.gd) | Rail pressure, thermostat, coolant branches, oil gallery pressure and heat. |
| [Engine controller](../scripts/sim/engine_controller.gd) | Sensor voltages, fuel, spark, idle, boost, purge and fan commands. |
| [Diagnostics](../scripts/sim/diagnostics.gd) | Trouble codes, freeze frames, readiness and trips. |
| [Engine model](../scripts/engine_model.gd) | Assembly placement, group visibility and exploded offsets. |
| [Pressure waves](../scripts/sim/gas_waves.gd) | Waves in the intake and exhaust pipes and the exhaust note made from them. |
| [Wiring](../scripts/circuits/) | Every wire, connector, splice and ground, the meter, the scope and the guided tests. |
| [Parts](../scripts/parts/) | Individual castings, fasteners, rotating parts, accessories and induction. |
| [Part numbers](../scripts/parts/part_catalog.gd) | Names and Mopar numbers shown in Inspect. [The full list](PART_NUMBERS.md) is written from this table. |
| [Interface](../scripts/ui/) | Camera, gauges, phone and computer layouts, Engine Lab, startup and wallpaper controls. |
| [Windows host](../tools/windows/Wallpaper.cs) | Desktop integration, tray menu and renderer lifetime. |

## What the pictures mean

The live crank and linked mechanisms share one time base. An exploded offset separates parts for inspection and does not describe a service sequence. The stroke colors illustrate the phase of each cylinder. They do not compute temperature fields or flame propagation. Engine Lab calculates average flow, pressure and temperature for whole sections of the engine.

The reference car is a US 2004 SRT-4 with the T850. Large castings follow 3D scans of stock parts. The other parts are measured in the factory service manual, in the drawings of the parts catalog and in photographs whose camera position was solved from known points on the engine. Where the manual shows a 2.0 L or an earlier car, the photographs of real SRT-4s decide. Some source comments keep local reference numbers as provenance. The scans, photographs and manuals are not included.

Port transitions, hidden passages, clearances and small casting details include estimates. A passing interference test checks the software geometry only. No metrology or dynamometer validation is implied.

## Corrected in v0.85

These places were wrong in v0.80 and earlier.

- **Direction of rotation.** The engine, gearbox and wheels turned backward. The piston pin offset was on the wrong side.
- **Position in the car.** The engine leans back about 10°. Earlier versions ignored that, so the radiator, battery, air box, solenoids, fuse box, coolant bottle, controller, heater core and steering cooler stood up to about 130 mm off.
- **Block and bottom end.** The block was about 13 mm too long, with side walls too thick. Oil jets, crank sensor, knock sensor, water pump, oil pump, dipstick tube, core plugs and balance unit moved to their factory places. The oil pan has its real rib field, slope, gussets and drain. The oil filter adapter, cooler and filter hang about 30 mm higher and follow the engine's lean.
- **Head and timing drive.** The camshafts were 15 mm too high and 6 mm too close together, and their sprockets were too small. The cover, bearing caps, front bridge, half plug, timing covers, idler and tensioner were redrawn. The lettering on the valve cover follows photographs of the casting in a typeface drawn for it. The injector cover keeps a plain typeface.
- **Intake side.** The manifold, throttle body, spacer, fuel rail, MAP sensor, injector cover and air box sat up to 70 mm off. The intake pipe is 67 mm and not 76, and it has its ribbed elbow.
- **Turbo and exhaust.** The wastegate actuator, compressor outlet, bypass valve, oil and coolant lines, outlet elbow, converter and oxygen sensors were redrawn. The elbow is held by studs and nuts. The factory heat shields are included and start hidden.
- **Charge air.** The intercooler core is about 602 mm wide. It sits on the middle of the car, 120 mm closer to the driver's side and 70 mm higher than before. The hot pipe is about 62 mm thick and runs as in the photographs.
- **T850.** The gearbox was 1.8% too small and about 5 mm too far back. The case, bell, end cover, shift cover, end plate, differential, starter, mount and clutch hydraulics were measured again. The ring gear has 139 teeth, not 132. The fill plug sits between two other screws, about 54 mm lower.
- **Mounts.** The right mount was turned a quarter and 17% too small. The left mount, its rail bracket, the battery tray and both torque struts were redrawn.
- **Vacuum lines, wiring and hoses.** Solenoids 1 and 2 have an open port where the model showed vent hoses. The ejector and purge checks belong at the turbo end of the vacuum conduit. Only connector C2 of the controller belongs to the engine harness. C1, C3 and the fan leads belong to the body harness, which was missing. The brake booster line was missing. Its steel tube crosses the gearbox under the battery tray. Heater, oil cooler, steering, A/C and radiator hoses follow new routes.
- **Wastegate solenoid.** The circuit model drove it the wrong way round.

## Still estimated

- Hidden stretches of hoses, wires and cables. Visible runs are usually good to 5 to 15 mm.
- The depth of parts that every photograph shows from the same side, such as the condenser, steering cooler and engine controller, to about 10 to 15 mm.
- Inner passages of the castings, oil drillings, water jackets and wall thickness.
- The gearbox housing, to about 2 mm on the end cover and shift cover and up to 6 mm on the bell.
- Rear exhaust behind the converter, heater core position and heater hose routes behind the engine.
- The body outline, to about 5 mm at the crossmember, towers and rails.
- Colors, surface finish and the travel of parts in exploded view.

Not modeled: suspension, brakes and brake reservoir, ABS unit, washer bottle, EVAP canister, exhaust behind the converter pipe, shift cables, battery heat guard and the pencil strut.

## Airbox and accessories

![Airbox, solenoids, TIP, vacuum harness, turbo fittings, alternator and compressor](images/air-and-accessories.jpg)

From firewall to radiator, the pack follows the [installed photo in step 3](https://m.media-amazon.com/images/I/81rKRnEXNlS.pdf#page=1). One figure in the manual swaps the two outer numbers.

| Valve | Connections |
| --- | --- |
| 2 · Wastegate | Green to the upper compressor port, black to the actuator. Third port open. |
| 3 · Surge | Blue to the hose at the lower compressor port, pink to the bypass valve, thin black to the throttle tee |
| 1 · TIP | Red to the cold pipe, tan to the pressure sensor on the fender. Third port open. |

The [factory harness drawing](https://blog.modernperformance.com/factory-vacuum-line-diagram-for-2003-2005-dodge-srt-4) and the [parts catalog](https://www.moparpartsgiant.com/parts-list/2004-dodge-neon/emission_systems/emission_control_vacuum_harness.html) identify the hose ends. The runs were solved from several cars. Stretches inside the conduit and behind the engine are estimates. The harness lifts as one piece. Engine Lab reads the TIP sensor. The A/C clutch is shown engaged.

## Graphics support

Rendering options last for one session. Changing drivers restarts the simulation and resets the camera.

- FSR 1 uses edge-adaptive upsampling and contrast-adaptive sharpening on the Mobile renderer and Godot's built-in FSR 1 on Forward+. Turning it off restores the previous 3D scale.
- Ray tracing requires a Vulkan ray tracing pipeline and buffer device addresses. The app checks the driver at runtime. Tested on a GeForce RTX 5080 Laptop GPU. Snapdragon support depends on the device driver and remains unverified. The Android emulator ran FSR with ray tracing disabled.
- Windows HDR requires Direct3D 12, a compatible monitor and HDR enabled in Windows. Check the output status after switching. Testing covered SDR fallback on Direct3D 12. HDR panel output remains unverified. Android uses SDR. Tone mapping changes how the lighting is presented in either mode.
- Mac and Linux packages use the same Mobile renderer. FSR 1, ray tracing and HDR appear only where the system and driver support them.
- The standard Godot exports do not ship DLSS. The optional Forward+ control requires a custom engine exposing NVIDIA Streamline and a positive DLSS capability check. That integration has not been tested.

## Block and bedplate

| Lower crankcase | Water pump seat |
| --- | --- |
| ![Bedplate with five lower bearing shells](images/bedplate-girdle.png) | ![Block with the water pump removed](images/block-pump-seat.png) |

The PL turbo manual, Group 9, figures 50, 60 and 61 show the block split, the perimeter seal and the main and outer fastener locations. Block and bedplate follow scans of stock castings. The bedplate carries five saddles between two continuous rails. The balance carrier meets the middle pairs of mounting pads.

The block and pump share the four bolt centers and the contour of the formed seal. The offset inlet opens into a recessed impeller chamber. The machined face stays on the block when the pump moves away. The pocket depth and the shape of the internal passage are estimates. The slider clears neighboring parts along its travel. It does not simulate a service sequence.

## Oil and water pumps

| Oil pump with the cover removed | Water pump viewed from the block |
| --- | --- |
| ![Eight-lobe rotor inside the offset nine-pocket ring](images/pump-rotors.png) | ![Six folded vanes inside the curved perimeter seal](images/pump-impeller.png) |

Open **Controls → Inspect → Rotor seat** and pause the engine. Step the crank one degree at a time and watch the spaces between the rotors grow on one side and shrink on the other. **Oil rotors** hides the housing. The crank drives the inner rotor through two flats. The outer ring turns in the same direction at eight ninths of crank speed.

Choose **Oil pump** and drag **Exploded view** to separate the iron cover, rotors, front seal and discharge O-ring. **Relief valve** shows the plunger, spring, plug and retaining clip. The spring illustrates the assembly. Engine Lab estimates oil gallery pressure separately.

The **Water pump** view starts on the impeller side. Rotate the pump to see the timing sprocket. **Pump shaft** shows the drive, bearing cartridge, face seal and impeller on a common axis. **Pump seal** shows how the formed seal follows the recess in the casting. The isolated assembly spreads farther apart than it can in the full engine.

The oil pump layout follows the PL service manual, Group 9, figures 107–112, and photographs of the stock pump. The turbo water pump follows photographs of the part and the face of the block, since figures 24–25 of Group 7 show the 2.0 L pump. The rotor profiles, eccentricity, vane angles and hidden passages are reconstructions. The rotor and vane shapes do not feed the flow estimate.

## Oil service parts

Use **Filter stack** to separate the adapter, cooler, seals and spin-on filter. **Oil cooler** and **Oil filter** let you examine both mating faces. **Dipstick**, **Guide tube** and **MIN / MAX** follow the handle, tube and marked end of the blade. The cap indicators and dipstick markings illustrate the parts without measuring fluid level. **PCV valve** shows the later quarter-turn design.

## Manifold gaskets and sensors

| Intake side | Exhaust side |
| --- | --- |
| ![Five-hole gasket between the intake and head](images/intake-pull.png) | ![Ten-hole gasket between the exhaust manifold and head](images/exhaust-pull.png) |

Each gasket follows the port and fastener pattern of its casting. Move **Exploded view** to separate the gasket halfway between the head and the manifold. In **Inspect**, the head is hidden so you can rotate the assembly and see the port edges clearly. In the full engine view you can see all three parts together.

The intake casting, its runners, flange, fuel rail feet and throttle flange follow a scan of a stock manifold to about 1 to 2 mm. The rail screws withdraw before the rail lifts. The model uses an estimated 1.25 mm for the intake gasket and 1.0 mm for the exhaust gasket. The MAP sensor sits on its inclined seat on the plenum.

**Crank sensor** and **Cam sensor** show the rotating targets and their stationary pickups. Engine Lab uses both signals to synchronize fuel and spark. **Starter only** shows the motor and drive at rest. Choose **Starter fit** to see it against the transmission case.

## Checking the manifold and turbo

![Valve cover and the scalloped shield above the injectors](images/airpath.png)

The intake flange and cylinder head use one five-hole pattern. On the exhaust side, the four pads share ten bolt centers with the head. Both builders sample the same port contours. The head retains its separate forked passages. The [geometry checks](../tests/test_ui.gd) probe each joint for open passages, fastener clearance and surrounding metal.

The compressor shape follows photographs of the 49377-00240 assembly from several sides. The pressed actuator has a central impression and an angled, offset nipple. The cold-side circlip is independent of the turbine clamp and register. The two wheels, center housing and lines travel together. An exploded view illustrates how these pieces relate and omits the service steps for disconnecting the linkage and plumbing.

The ID plate, hidden scroll sections and the inner passages of the manifold are approximations. The checks measure the digital model and do not establish machining tolerances.

## Improving a part

Identify the model year and factory part number where possible. Record units and the datum used for each dimension. Check assembled and exploded positions. For moving components, sweep the relevant crank angles. Compare the same view before and after the change and add a regression check under [tests](../tests/).
