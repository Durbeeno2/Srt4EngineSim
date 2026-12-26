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
| [Parts](../scripts/parts/) | Individual castings, fasteners, rotating parts, accessories and induction. |
| [Interface](../scripts/ui/) | Camera, gauges, phone and computer layouts, Engine Lab, startup and wallpaper controls. |
| [Windows host](../tools/windows/Wallpaper.cs) | Desktop integration, tray menu and renderer lifetime. |

## What the pictures mean

The live crank and linked mechanisms share one time base. An exploded offset separates parts for inspection and does not describe a service sequence. The stroke colors illustrate the phase of each cylinder. They do not compute temperature fields or flame propagation. Engine Lab calculates average flow, pressure and temperature for whole sections of the engine.

The nominal dimensions draw on published engine specifications and the 2005 PL/SRT-4 service information, including Group 9. Some source comments retain local reference numbers as provenance. Those labels have no runtime dependency. The photographs and manuals are excluded.

Port transitions, hidden passage shapes, clearances and small casting details include estimates. A passing interference test checks the software geometry only. No metrology or dynamometer validation is implied.

## Airbox and accessories

![Airbox, solenoids, TIP, vacuum harness, turbo fittings, alternator and compressor](images/air-and-accessories.jpg)

From firewall to radiator, the pack follows the [installed photo in step 3](https://m.media-amazon.com/images/I/81rKRnEXNlS.pdf#page=1). The outer labels differ from service figure 33.

| Valve | Connections |
| --- | --- |
| 2 · Wastegate | Upper compressor port, actuator and filtered vent |
| 3 · Surge | Throttle vacuum tee, bypass diaphragm and lower compressor port |
| 1 · TIP | Cold pipe, fender-mounted pressure sensor and filtered vent |

The [factory harness drawing](https://blog.modernperformance.com/factory-vacuum-line-diagram-for-2003-2005-dodge-srt-4) identifies the hose ends. Bends, clips, connector positions and casting profiles are photo-based estimates. The harness lifts as one piece. Engine Lab reads the TIP sensor. The A/C clutch is shown engaged.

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

The 2005 PL turbo manual, Group 9, figures 50, 60 and 61 show the block split, the perimeter seal and the main and outer fastener locations. The bedplate carries five saddles between two continuous rails. The model shows the exposed fastener ends. The balance carrier meets the middle pairs of mounting pads.

The block and pump share the four bolt centers and the contour of the formed seal. The offset inlet opens into a recessed impeller chamber. The machined face stays on the block when the pump moves away. Rib profiles, boss dimensions, the pocket depth and the shape of the internal passage are estimates. Use the endpoints of the slider for inspection. At intermediate positions the accessory brackets, hoses and balance drive can pass through neighboring parts. The slider does not simulate a service sequence.

## Oil and water pumps

| Oil pump with the cover removed | Water pump viewed from the block |
| --- | --- |
| ![Eight-lobe rotor inside the offset nine-pocket ring](images/pump-rotors.png) | ![Six folded vanes inside the curved perimeter seal](images/pump-impeller.png) |

Open **Controls → Inspect → Rotor seat** and pause the engine. Step the crank one degree at a time and watch the spaces between the rotors grow on one side and shrink on the other. **Oil rotors** hides the housing. The crank drives the inner rotor through two flats. The outer ring turns in the same direction at eight ninths of crank speed.

Choose **Oil pump** and drag **Exploded view** to separate the iron cover, rotors, front seal and discharge O-ring. **Relief valve** shows the plunger, spring, plug and retaining clip. The spring illustrates the assembly. Engine Lab estimates oil gallery pressure separately.

The **Water pump** view starts on the impeller side. Rotate the pump to see the timing sprocket. **Pump shaft** shows the drive, bearing cartridge, face seal and impeller on a common axis. **Pump seal** shows how the formed seal follows the recess in the casting. The isolated assembly spreads farther apart than it can in the full engine.

The oil pump layout follows the 2005 PL service manual, Group 9, figures 107–112, and photographs of the stock 4390 pump. The water pump follows Group 7, figures 24–25, and the EDV parts catalog. The rotor profiles, eccentricity, vane angles and hidden passages are reconstructions. The model checks clearance between the meshes. The rotor and vane shapes do not feed the flow estimate. The heater hose and clamp can overlap the inlet briefly as the rigid pieces separate.

## Oil service parts

Use **Filter stack** to separate the adapter, cooler, seals and spin-on filter. **Oil cooler** and **Oil filter** let you examine both mating faces. **Dipstick**, **Guide tube** and **MIN / MAX** follow the handle, tube and marked end of the blade. The cap indicators and dipstick markings illustrate the parts without measuring fluid level. **PCV valve** shows the later quarter-turn design.

## Manifold gaskets and sensors

| Intake side | Exhaust side |
| --- | --- |
| ![Five-hole gasket between the intake and head](images/intake-pull.png) | ![Ten-hole gasket between the exhaust manifold and head](images/exhaust-pull.png) |

Each gasket follows the port and fastener pattern of its casting. Move **Exploded view** to separate the gasket halfway between the head and the manifold. In **Inspect**, the head is hidden so you can rotate the assembly and see the port edges clearly. In the full engine view you can see all three parts together.

The two center intake runners have two narrow ribs apiece. On each outer runner one rib widens into a drilled support. The rail screws withdraw before the rail lifts. The model uses an estimated 1.25 mm for the intake gasket and 1.0 mm for the exhaust gasket. Rib profiles, rail strap bends, hole angles and seal thicknesses were fitted to reference images.

**Crank sensor** and **Cam sensor** show the rotating targets and their stationary pickups. Engine Lab uses both signals to synchronize fuel and spark. **Starter only** shows the motor and drive at rest. Choose **Starter fit** to see it against the transmission case.

## Checking the manifold and turbo

![Valve cover and the scalloped shield above the injectors](images/airpath.png)

The intake flange and cylinder head use one five-hole pattern. On the exhaust side, the four pads share ten bolt centers with the head. Both builders sample the same port contours. The head retains its separate forked passages. The [geometry checks](../tests/test_ui.gd) probe each joint for open passages, fastener clearance and surrounding metal.

The compressor shape follows the inlet and side views of the 49377-00240 assembly. The pressed actuator has a central impression and an angled, offset nipple. The cold-side circlip is independent of the turbine clamp and register. The two wheels, center housing and lines travel together. An exploded view illustrates how these pieces relate and omits the service steps for disconnecting the linkage and plumbing.

The cover lettering, ID plate, hose bends and hidden scroll sections are approximations. Bolt centers were estimated from images using the bore spacing for scale. The checks measure the digital model and do not establish machining tolerances.

## Improving a part

Identify the model year and factory part number where possible. Record units and the datum used for each dimension. Check assembled and exploded positions. For moving components, sweep the relevant crank angles. Compare the same view before and after the change and add a regression check under [tests](../tests/).
