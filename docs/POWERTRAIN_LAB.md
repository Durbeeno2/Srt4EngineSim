# SRT-4 Engine Lab

The lab shares a running engine, turbo, cooling system and T850 with the 3D view. Start the engine and choose **Engine Lab** beside Specs, or press **L**. Use the tabs or keys 1–7: **Live data**, **Flow**, **Scope**, **Faults**, **Codes**, **Test rig** and **Wiring**. On a phone the tabs sit beside the page. **Back to engine**, Escape and Android Back return to the model. Faults, learned trims and recorded readings last for the current session. Closing the lab returns the simulation and heat clocks to normal. Check **Release rig** before driving.

![A split charge hose against the saved baseline in a power sweep](images/lab-sweep.png)

## Experiments

| Question | What to do | What to compare |
|---|---|---|
| Is a pressure reading real? | Choose **Cruise**, then **Live data → Sensors**. Apply a MAP circuit fault under **Faults**. | Read physical manifold pressure alongside the voltage and the controller's substitute. **Scope → Air** overlays the two pressures. A charge leak instead changes the actual flow. |
| Which cylinder lost fuel? | At a warm idle, apply an injector circuit failure to cylinder 1. | The crank signal continues. Fuel and combustion masks lose bit 0. Look for P0201 under **Codes → Records**. Use **Signals** on the captured frame. The misfire monitor has its own enabling conditions and observation window. |
| Why is the idle high? | Compare a stuck idle passage with a vacuum leak. Use **Scope → Idle** and **PCV**. | Compare requested area, actual area and crankcase flow. A healthy actuator can reach its limit while air still enters through another path. |
| Does the thermostat close? | Select **Test rig → Conditions → Cold start**, choose Cruise, then **Flow → Coolant**. Repeat with a stuck-open valve. | Compare the radiator branch with bypass, return and jacket temperatures. **Scope → Heat** compares expected warm-up with actual temperature. Keep heat at 1× when timing the diagnostic. |
| How much output does a fault cost? | With a stopped car in neutral, use **Test rig → Power sweep → Run sweep**, then **Save baseline**. Repeat with a restriction at the same starting temperature, altitude and ambient setting. | The measured speed points carry torque, power and boost. A fault change during the sweep interrupts the test. The sweep can stop early for a stall or overtemperature. |
| Is it the part or the wire? | Apply **Mystery case** or start **Wiring → Practice**. Read the supply, signal and ground of the part with the meter, then use the voltage drop table. | Both leads on the same wire show what that wire costs. A sound sensor behind a bad ground sends a wrong signal and no code may set. |
| Does the PCM reach the part? | **Live data → Actuators**. Drive a relay, solenoid, injector or the idle motor. | The panel shows the current and what the PCM's own feedback says. Put the meter on the same wire while it runs. |
| Can you find the fault without a hint? | Start **Mystery case**. Use signals, flows, code conditions and the scope before choosing a cause. | A correct answer reveals the fault. Repair it, then run the same conditions again. Clearing codes alone leaves the fault in place. |

**Faults** includes 64 reversible scenarios. A physical defect can cause no diagnostic code, more than one, or a code for a consequence elsewhere. The 56 entries in **Codes → Reference** cover the implemented monitors. **Inspect in 3D** opens the relevant assembly. Gas and liquid paths in the model are routing illustrations. The four **Flow** diagrams report the calculated branch rates. **Pressure waves** beside them shows one engine cycle in the pipes.

## Wiring

![Meter leads on the throttle position sensor](images/wiring.png)

The page holds the 2004 engine wiring of the 2.4 turbo with manual transaxle: 176 wires with circuit number, gauge and color, 39 connectors, 20 splices, 6 ground points, the relays and the fuses that feed the engine. They follow the factory wiring diagrams, group 8W. Pick a connector on the left, then a cavity in its face.

| Page | What it does |
|---|---|
| **Meter** | DC and AC volts, ohms, continuity, amps with a clamp, frequency and duty cycle. Place the red and black lead on any cavity, splice, stud or ground. The meter has a 10 MΩ input. Ohms on a live circuit reads **LIVE** instead of a number. |
| **Scope** | Four channels on any cavity, or a current clamp. The traces switch at the real crank angles. |
| **Voltage drop** | Follows one circuit from source to ground and lists the loss across every wire, plug, splice, relay contact and ground. |
| **Repair** | Look at a wire, wiggle it, solder, crimp or tape a splice, fit a new wire in another gauge, a new terminal, relay or fuse, or clean a ground. **Make faults** opens, shorts or corrodes the wire you picked. |
| **Guided tests** | 55 tests in 18 circuits. Each names the key position, what to unplug, where the leads go and the range a sound circuit gives. The source is printed with it: the service manual, the NGC diagnostic book or **Workshop** for a usual limit that neither prints. |
| **Practice** | Hides one wiring fault. A case number always hides the same fault, so a class can compare results. |

**Unplug** disconnects a connector and **Pull relay** takes a relay out of its socket. The **PCM** group holds the breakout box. **Box in line** keeps the engine running with every cavity open to the leads. **Box, PCM out** takes the place of the controller, so you can measure the wires from there to each part.

The same meter works on the engine. Turn on **Tools → Meter & faults** and tap a wire, connector, relay, fuse or small hose. The card measures it and can cut, short, corrode, pull off or pinch it on the spot. It works during a **Mystery case** and never names a hidden fault.

Every terminal voltage comes from one solution of the whole network, so a corroded ground affects everything that shares it. Wire lengths are estimates because the manual prints none. Resistances inside the PCM are estimates too. They were chosen so that an unplugged part gives the readings the diagnostic book expects. Coil energy, spike height, injection and cam phase and the rates of a few solenoids are estimated on the scope.

### Vacuum and pressure hoses

15 small hoses can come off or be pinched. Connections follow the factory vacuum diagram (11-15, Fig. 27) and the solenoid test of the diagnostic book: the top port feeds the middle one at rest, the bottom port feeds it while the coil is on. Symptoms follow the chart on PL 11-3. A wastegate hose that comes off lets the boost climb, a surge valve hose leaves only 4 to 9 psi.

### Scan list and actuators

**Live data → Scan list** shows what the PCM reports, in the steps that it sends, right or wrong. **Actuators** has 12 tests. Boost and purge solenoids need the key on and the engine stopped, as in the factory tests. An injector test with the engine stopped drops the rail pressure and leaves fuel in the cylinder.

## Reading the instruments

- MAP and throttle-inlet pressure (TIP) are absolute kPa. Boost, crankcase, gallery and fuel-rail pressures are relative to ambient. The boost gauge switches from inHg of vacuum to psi of boost. A 9.3 psi depression is about 18.9 inHg.
- A positive PCV value flows from the cover to the intake. Positive make-up flow enters the cover. Reversal is possible under load. Oil cooler power is positive when heat passes from oil to coolant.
- Each cylinder mask uses bits 0–3 for cylinders 1–4, in cylinder number order. A value of 15 includes all four and 14 excludes cylinder 1. The scope shows availability across the firing cycle, not a high-speed ignition waveform.
- **Scope** holds the last 60 simulated seconds at 20 samples per second across 86 named columns. Choose one of 14 groups. Drag across a plot to hold and read the corresponding time on each channel. A hold suspends recording while the simulation continues. A gap in sampling stays visible. **New trace** clears the ring.
- **Save CSV** captures the ring at the moment of the tap. On Windows, Mac and Linux it goes to Downloads. On Android select a destination in the system file picker. The first row gives channel names and units. An undefined air/fuel ratio during fuel cut has an empty field. A broader chart range or a different group has no effect on the saved columns.
- **Pause** stops integration. The 3D slow-motion control affects visible motion. The lab's 5× advances the whole simulation. The separate 10× and 30× heat settings accelerate the thermal masses only. These settings deliberately break normal timing between stored heat, fuel use and diagnostic delays.
- **Idle** releases the stand. **Cruise** holds 1,600 rpm with 35 mph equivalent airflow. **Pull** holds 3,500 rpm at wide-open throttle with 50 mph airflow. The imposed road signal affects cooling and monitors. The wheels stay at rest on the stand. A manual speed hold or sweep requires neutral and a stationary car.
- **Key off** finishes a trip. **Crank** exercises synchronization, supply and combustion checks. **Repair all** removes injected faults. **Clear codes** resets diagnostic records and readiness separately. A failed component can immediately fail another test. The simulator has no connection to a vehicle ECU.

## Model and evidence

### Gas flow and shaft work

[`fluid_network.gd`](../scripts/sim/fluid_network.gd) uses lumped ideal-gas storage, pressure-driven orifices with a critical pressure ratio, and transported mass and sensible heat. The compressible-flow reference is [NASA Glenn's mass-flow equation](https://www.grc.nasa.gov/www/k-12/airplane/mflchk.html). [MathWorks' air-intake model](https://www.mathworks.com/help/sdl/ref/airintake.html) is an example of using intake storage and pressure for system dynamics. The simulator uses its own implementation.

[`turbo_model.gd`](../scripts/sim/turbo_model.gd) advances four control volumes for charge plumbing, intake manifold, crankcase and exhaust. It tracks compressor work, turbine work, shaft energy, losses, bypass, wastegate, throttle, idle passage, recirculation, purge, blow-by and leaks. Pressure comes from mass and temperature. The speed line follows Euler's relation for the 56 mm compressor wheel with a fitted head coefficient of 0.43. [Mitsubishi](https://www.mhi.com/business/products-services/mobility/turbochargers-air-compressors/turbochargers-for-vehicles/technical-information) lists 190,000 rpm and a pressure ratio of 2.9 as the TD04 limits. At 15 psi the model turns about 138,000 rpm. Efficiencies, rotor inertia, residual volumes, loss factors and effective valve areas are estimates. Geometry details in the [TD04 inspection](MANIFOLD_SUPPORTS.md) do not supply measured compressor or turbine maps.

### Pressure waves and sound

[`gas_waves.gd`](../scripts/sim/gas_waves.gd) follows pressure waves through the stock intake and exhaust over one cycle of all four cylinders. A pipe holds one wave for each direction. At a valve, the throttle, the turbine, a change of bore and the open tailpipe part of a wave passes and part of it returns. Port, runner, turbine and downpipe sizes come from the 3D model. The rest follows PL 11-1: converter, extension pipe with two resonators, tailpipe and no muffler, in 2.25 inch pipe. Lengths behind the downpipe, valve flow, gas temperatures and losses are estimates.

The engine note is the change of flow at the tailpipe. There are no recordings. A dead cylinder, fuel cut, boost and an open wastegate change it because they change the waves. Flow noise, turbo whistle, starter gear and bypass valve are added on top with estimated strength. Bore, stroke, cam and compression are stock and cannot be changed.

### Fuel, coolant and oil

| Input | Basis | Simplification |
|---|---|---|
| 47.5 L tank, 7.7 L cooling system, 4.8 L oil with filter | 2005 SRT-4 owner's manual, p. 176, and PL 0-5 for the oil | Nominal capacities. No slosh, trapped air, boiling, refrigerant or phase-change model. |
| Returnless 400 ± 34 kPa rail, nominal 577 cc/min injector at 58 psi | [PL service manual](https://documents.cdn.ifixit.com/nmWk4Zc5R3VhajF4.pdf), 14-3/4 and [Modern Performance's 2004–05 injector comparison](https://www.modernperformance.com/products/mopar-performance-stage-23-fuel-injectors-03-05-neon-srt-4) | The 577 cc/min rating uses n-heptane, 395 g/min. The model converts that to gasoline with the square root of the density ratio. In-tank regulation with line compliance and pressure-dependent delivery. Injector mismatch, injector dead time and pump capacity use fitted coefficients. The vapor inventory is separate from the liquid fuel balance. |
| Thermostat cracks open at 88 °C and is wide open at 104 °C | PL 7-23, with the 195 °F [replacement specification](https://www.modernperformance.com/products/195-degree-thermostat-95-05-neon-03-05-neon-srt-4-01-10-pt-cruiser) | Bypass conductance, pump head and thermal time constants are fitted. |
| Radiator fans on at 97 °C and off at 94 °C below 36 mph, on at 104 °C and off at 97 °C from 44 mph | PL 7-30 chart | The fans stay off at wide-open throttle below 113 °C. The step to high speed is an estimate. |
| Gallery pressure and switch | PL 9-108, 9-145 and 9-148 Fig. 103 | Check against the hot service limits of 25 kPa minimum at idle and 170–550 kPa at 3,000 rpm. The switch has different opening and closing thresholds. The viscosity curve and relief characteristics are estimated. |

[`liquid_circuits.gd`](../scripts/sim/liquid_circuits.gd) balances parallel coolant branches and oil delivery, a pressure relief and heat exchange between metal, coolant, radiator, oil and ambient. The cabin heater and coolant-to-oil heat exchanger have separate terms. The residuals check the modeled exchanges. They cannot establish the magnitude of the real heat losses.

### Controller and fault detection

- The [2004 NGC diagnostic book](https://dl.neonowners.de/srt4_electrical_service_manual.pdf) supplies component logic, connector diagrams and code-specific test conditions. See also PL 14-20 through 14-23, 14-34 and 25-7 through 25-22. [Engine controller](../scripts/sim/engine_controller.gd) keeps sensor voltages, substituted readings, speed-density estimates and actuator commands separate. It includes cranking at a fixed 9° of advance (14-21), prime, enrichment, fuel cut, spark retard, idle air control, proportional purge and 16 load/speed learning cells. Closed loop waits 38 seconds after a start at 2 °C, 15 seconds at 10 °C and 3 seconds at 75 °C (14-20). Corrections and learning are bounded. The NGC oxygen channels include the signal offset. Idle speed, manifold pressure and spark at idle come from data logs of a running SRT-4: about 784 rpm, 32 kPa (20.5 inHg of vacuum) and 8°. The spark table away from idle was read from logs of one car. Whether that is the factory calibration is not confirmed.
- [Combustion](../scripts/sim/combustion.gd) tracks fuel, spark and combustion per cylinder in firing order, with a physical event clock independent of visible slow motion. [Diagnostics](../scripts/sim/diagnostics.gd) observes these events and signals. It does not read the selected fault name. Current, pending, confirmed, freeze-frame and readiness state can disagree intentionally. Some tests require repeated comparable trips. Three qualifying good trips can extinguish the lamp. A code then clears after 40 clean warm-ups, or 80 for fuel and misfire (25-5). A misfire or fuel fault has to pass again within 375 rpm and 20% load of the speed and load that set it (25-20).
- Misfire evaluation uses 200 and 1,000 crank-revolution windows. The 1% long-window threshold follows the PL description. The 10% severe-miss threshold is a teaching assumption in place of Chrysler's unpublished damage map. The catalyst test compares switching rates over 20 seconds. Below 60% passes, 70% and above fails, and three failures are needed. A pass is not repeated in the same trip (25-4). The NGC book lists P0420 as a one-trip code on p. 153, while PL 14-22 and 25-4 describe two trips. The model follows the code page. Fuel comparison windows, the oxygen storage behind the catalyst test and fallback values are approximations. The P0128 observer uses a separate nominal warm-up estimate. The idle and temperature decision limits are documented in the code. The high oxygen-signal test uses the NGC voltage convention.
- The [brake stand](../scripts/sim/brake_dyno.gd) settles for two seconds and commands a 400 rpm/s sweep from 1,500 through 6,200 rpm. It samples every 100 rpm against actual simulated speed. Crank power is torque in lb-ft times rpm divided by 5,252. The stock curve limits the estimate. There is no wheel-dyno correction, emissions prediction or factory firmware image.

All traces come from the running model.

## Verification

Use Godot 4.7.2 from the project root. The long run checks fault outcomes, clean conditions, numerical balances, trip and warm-up behavior, stand load and the recorder. `test_circuits.gd` compares the wiring with the values that the manuals print and with every guided test. `test_waves.gd` compares cylinder pressure, air flow and back pressure at four speeds with a separate cycle calculation and checks the sound made from the waves. `test_actuators.gd` runs the scan tool tests on sound and broken circuits. The UI suite exercises the live controls, fault navigation, chart inspection and saving. `test_touch.gd` checks the phone and tablet arrangement.

```
godot --headless --path . --script res://tests/test_powertrain.gd -- --long
godot --headless --path . --script res://tests/test_circuits.gd
godot --headless --path . --script res://tests/test_waves.gd
godot --headless --path . --script res://tests/test_lab_ui.gd
```

The integration interval is at most 1/240 s for the controller and 1/480 s for the gas path. Passing conservation and regression tests demonstrates consistency of these equations. Establishing predictive accuracy would require instrumented runs, calibrated flow and efficiency maps, exact production control tables and a comparison against measured traces.
