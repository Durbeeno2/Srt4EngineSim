# Inside the model

[Back to the simulator](../README.md)

The model uses a 2,429 cc inline four with an 87.5 mm bore, 101 mm stroke, 151 mm connecting rod and an 8.1 to 1 compression ratio. The performance display follows the 2004 calibration. Year-specific hardware and running changes are not selectable.

## Follow the simulation

| Location | What to inspect |
| --- | --- |
| [Engine specifications](../scripts/engine_specs.gd) | Dimensions, timing values and published design targets. Check the comments for sources and assumptions. |
| [Kinematics](../scripts/sim/kinematics.gd) | Crank angle, piston position, connecting rod angle and valve motion. |
| [Engine simulation](../scripts/sim/engine_sim.gd) | Throttle, crank speed, cycle progression and the interpolated torque table. |
| [Turbo model](../scripts/sim/turbo_model.gd) | Spool and manifold response over time. |
| [Engine model](../scripts/engine_model.gd) | Assembly placement, group visibility and exploded offsets. |
| [Parts](../scripts/parts/) | Individual castings, fasteners, rotating parts, accessories and induction. |
| [Interface](../scripts/ui/) | Camera, gauges, inspection modes, startup and wallpaper controls. |
| [Windows host](../tools/windows/Wallpaper.cs) | Desktop integration, tray menu and renderer lifetime. |

## What the pictures mean

The live crank and linked mechanisms share one time base. An exploded offset separates parts for inspection and does not describe a service sequence. The stroke colors illustrate the phase of each cylinder. They do not compute fluid flow, temperature fields or flame propagation.

The nominal dimensions draw on published engine specifications and the 2005 PL/SRT-4 service information, including Group 9. Some source comments retain local reference numbers as provenance. Those labels have no runtime dependency. The photographs and manuals are excluded.

Port transitions, hidden passage shapes, clearances and small casting details include estimates. A passing interference test checks the software geometry only. No metrology or dynamometer validation is implied.

## Manifold gaskets and sensors

| Intake side | Exhaust side |
| --- | --- |
| ![Five-hole gasket between the intake and head](images/intake-pull.png) | ![Ten-hole gasket between the exhaust manifold and head](images/exhaust-pull.png) |

Each gasket follows the port and fastener pattern of its casting. Move **Exploded view** to separate the gasket halfway between the head and the manifold. In **Inspect**, the head is hidden so you can rotate the assembly and see the port edges clearly. In the full engine view you can see all three parts together.

The two center intake runners have two narrow ribs apiece. On each outer runner one rib widens into a drilled support. The rail screws withdraw before the rail lifts. The model uses an estimated 1.25 mm for the intake gasket and 1.0 mm for the exhaust gasket. Rib profiles, rail strap bends, hole angles and seal thicknesses were fitted to reference images.

**Crank sensor** and **Cam sensor** show the rotating targets and their stationary pickups. The visual model does not simulate the electrical signals. **Starter only** shows the motor and drive at rest. The transmission case that supports it is outside this engine model.

## Checking the manifold and turbo

![Valve cover and the scalloped shield above the injectors](images/airpath.png)

The intake flange and cylinder head use one five-hole pattern. On the exhaust side, the four pads share ten bolt centers with the head. Both builders sample the same port contours. The head retains its separate forked passages. The [geometry checks](../tests/test_ui.gd) probe each joint for open passages, fastener clearance and surrounding metal.

The compressor shape follows the inlet and side views of the 49377-00240 assembly. The pressed actuator has a central impression and an angled, offset nipple. The cold-side circlip is independent of the turbine clamp and register. The two wheels, center housing and lines travel together. An exploded view illustrates how these pieces relate and omits the service steps for disconnecting the linkage and plumbing.

The cover lettering, ID plate, hose bends and hidden scroll sections are approximations. Bolt centers were estimated from images using the bore spacing for scale. The checks measure the digital model and do not establish machining tolerances.

## Improving a part

Identify the model year and factory part number where possible. Record units and the datum used for each dimension. Check assembled and exploded positions. For moving components, sweep the relevant crank angles. Compare the same view before and after the change and add a regression check under [tests](../tests/).
