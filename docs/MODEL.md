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

## Improving a part

Identify the model year and factory part number where possible. Record units and the datum used for each dimension. Check assembled and exploded positions. For moving components, sweep the relevant crank angles. Compare the same view before and after the change and add a regression check under [tests](../tests/).
