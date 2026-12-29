<div align="center">

# SRT-4 Engine Simulator

**2003-2005 Dodge Neon SRT-4** &nbsp; / &nbsp; 2.4 L DOHC turbo &nbsp; / &nbsp; 16 valves

[**Download latest**](https://github.com/Durbeeno2/Srt4EngineSim/releases/latest) &nbsp; &middot; &nbsp; [Build from source](docs/BUILD.md) &nbsp; &middot; &nbsp; [Model notes](docs/MODEL.md) &nbsp; &middot; &nbsp; [GPL v3](LICENSE)

![Third gear at full boost with the specs, dashboard and driving controls](docs/images/dashboard.png)

</div>

Rotate a running SRT-4 engine, peel away the castings and step the crank through a complete four-stroke cycle. Watch the valves move relative to the pistons, then follow the exhaust to the turbo and the charge pipes back to the intake. The desktop wallpaper runs the same model without the instruments or sound.

## Start here

| Package | How to run |
| --- | --- |
| **Windows x64** | Extract `SRT4-Windows-x64.zip` and open **SRT4 Simulator.exe**. Keep the folder intact. |
| **Windows wallpaper** | Open **SRT4 Wallpaper.exe** beside the simulator. Use the tray icon to change views or exit. |
| **macOS 11 or later** | Unzip `SRT4-macOS-universal.zip` and drag **SRT-4 Engine Simulator** to Applications. Runs on Apple silicon and Intel. See [first launch on a Mac](#first-launch-on-a-mac). |
| **Linux x86-64** | Run `tar -xzf SRT4-Linux-x64.tar.gz`, then `./SRT4-Simulator.x86_64` in the new folder. Needs a Vulkan driver. |
| **Android ARM64** | Install `SRT4-Android-arm64.apk` and turn the device sideways. An older debug build with a different signature cannot be updated in place. |
| **Source** | Open `project.godot` in Godot 4.7.2 Standard. Press **F5** to run. |

[Latest stable release](https://github.com/Durbeeno2/Srt4EngineSim/releases/latest) &middot; [Build history](https://github.com/Durbeeno2/Srt4EngineSim/actions/workflows/build.yml)

### First launch on a Mac

Apple has not notarized the app, so macOS says it cannot verify the developer. Close the message, open **System Settings → Privacy & Security**, scroll to **Security** and choose **Open Anyway**. You only need to do this once per version.

## Updating from v0.2 onward

Select **Check for updates** on the ignition screen. The simulator asks before downloading, verifies the package against GitHub's SHA-256 digest and uses the official stable release for your platform. Wallpaper mode stays offline.

- **Windows** — Close the wallpaper first. Keep the entire extracted folder in a writable location. The helper stages the update, replaces the program files and restarts the simulator.
- **Android** — Approve the Android installation prompt. If prompted, allow installation from this app. Android checks the signing identity.
- **Mac and Linux** — The button opens the download page. Replace the app or folder with the new one.
- **Coming from v0.1** — Download the latest release manually once. Extract the Windows ZIP into a fresh folder or install the signed APK over the previous release.

## New in v0.85

Open **Engine Lab → Wiring** and put the meter leads on any pin. Measure volts, ohms, amps, frequency and duty cycle on the 2004 engine harness, connect the PCM breakout box, follow a voltage drop from the battery to ground, then repair one wire at a time. The castings, brackets, lines and fasteners were measured again against the factory manual, the parts book and photos of real cars.

| Wiring | Phone layout |
| --- | --- |
| ![Meter leads on the throttle position sensor in the Wiring page](docs/images/wiring.png) | ![Phone layout with the engine across the whole screen](docs/images/touch.png) |
| **T850 output gearset** | **Body outline** |
| ![Output shaft gears, synchronizers and bearings laid out along the shaft](docs/images/t850-output.png) | ![Outline of the strut towers, rails, core support and firewall around the engine](docs/images/body-outline.png) |

- Turn on **Tools → Meter & faults** and tap a wire, connector, relay or vacuum hose on the engine. Read it, break it and mend it. This also works during a **Mystery case**.
- Work through 55 guided tests in 18 circuits, or let **Practice** hide a wiring fault. **Live data → Actuators** runs 12 scan tool tests on the fans, solenoids, injectors and idle motor.
- Choose from 64 faults and compare them with 56 trouble codes. Vacuum hoses can be pulled off or pinched one by one.
- Listen to an exhaust note made from pressure waves in the stock pipes. Watch the waves under **Flow → Pressure waves**.
- Tap any part for its name and Mopar number. The fastener guide grew from 364 to 489 places. Parts without a confirmed number say so.
- Separate the T850 input and output gearsets, the intermediate shaft bearing, the radiator and condenser stack and the twin fans.
- Turn on **Parts → Vehicle → Body outline** to see how much room each part has in the car. **Parts → Engine → Heat shields** covers the turbo as the factory did.
- On a phone the engine fills the screen. The eye button puts every control away.

[What was wrong before and is corrected now](docs/MODEL.md#corrected-in-v085) · [Engine Lab guide](docs/POWERTRAIN_LAB.md) · [Part names and numbers](docs/PART_NUMBERS.md) · [Release notes](docs/releases/v0.85.md) · [Download v0.85](https://github.com/Durbeeno2/Srt4EngineSim/releases/tag/v0.85)

## Previous update v0.80

Start the engine and open **Engine Lab** beside **Specs**. Trace air, exhaust, coolant, oil and fuel through the running engine. Apply a fault and compare the live data with the trouble codes, or choose **Mystery case** and find the cause yourself. **Scope** records 86 channels and saves a CSV. **Power sweep** compares a fault with your saved baseline.

| Engine Lab | TD04LR center section |
| --- | --- |
| ![Air and exhaust flow at 3,500 rpm and full throttle](docs/images/lab-flow.png) | ![Compressor wheel, seals, bearings and shaft separated along the center line](docs/images/turbo-core.png) |

- Open **Inspect → Boost & vacuum → Cartridge** and drag **Exploded view** to withdraw the TD04LR center section along its shaft.
- Choose **PDC open** or **PDC lid map** under **Electrical** and pick a fuse or relay to see its circuit.
- Turn on **Tools → Tap for part names** and touch anything. Turbo wheels, gears, valves and pump rotors no longer let a tap pass through to the part behind them.
- On a phone the clutch, brake and gas are pedals and the gears sit in a shift gate, so you can work two pedals at once. On a computer a larger window shows more of the engine. Press **F1** for the shortcuts.

[TD04LR and manifold supports](docs/MANIFOLD_SUPPORTS.md) · [Fuse box](docs/PDC_AUDIT.md) · [Release notes](docs/releases/v0.80.md)

## Previous update v0.75

- Open **Inspect → Gears & LSD → Shift plate** and tap a bolt. Drag **Exploded view** to lift the seven bolts and see where each one seats. See the [T850 hardware](docs/T850.md) and [engine fastener references](docs/ENGINE_FASTENERS.md) for sources and limits.
- Turn on **Tools → Tap for part names** to identify a spinning gear or pulley. The label stays steady while the shaft turns.
- Use the **Run**, **Parts**, **Inspect** and **Tools** tabs to reach the T850 teardown, revised castings and cooling system.

## Previous update v0.70

- Tap a part in the **interactive service guide** to learn what it does. Follow the color-coded arrows to trace oil, coolant, vacuum and boost paths.
- Inspect the PCM, fuse box, battery and sensors. Follow the injector wiring and the separate leads for the upstream and downstream oxygen sensors.
- Explore both front axles, CV joints and the intermediate shaft.
- Check out the revised airbox and battery layout above the T850, with more clearance around connectors during disassembly.

## Previous update v0.60

- Operate the clutch and select all five gears, neutral or reverse. Inspect the gearsets, shift forks, synchronizers and Quaife differential.
- Explore the starter, flywheel cover, engine and transmission mounts, fork inspection window and revised axle housing.
- Trace the radiator hoses, heater circuit, fuel feed, power steering and A/C lines. Open **Parts → Vehicle → Radiator** to show the radiator and twin fans.
- Separate assemblies in 93 inspection views. Tap a part to zoom in.
- The **Check for updates** button now sits farther from the bottom and right edges.

Use **Check for updates** on the ignition screen to upgrade in place from v0.52 or v0.53.

## Previous update v0.53

Open **Parts → Engine** and switch off **Airbox** while leaving **Solenoids** on to trace the vacuum lines from the numbered valves to the turbo and intake. **Inspect** adds close-ups of the airbox, solenoids, TIP sensor, vacuum lines, alternator and A/C clutch.

[See the eight inspection views](docs/MODEL.md#airbox-and-accessories)

## Graphics controls in v0.52

Open **Tools** to try FSR 1, ray-traced shadows and ambient occlusion, or switch between Filmic and AgX. Windows can restart in Direct3D 12 to check for HDR display support. [Graphics support and limitations](docs/MODEL.md#graphics-support).

![FSR and ray tracing on the RTX 5080 Laptop GPU](docs/images/graphics-rtx.png)

## Block and water pump fixes in v0.5.1

The bedplate closes the crankcase above the oil pan again. Move **Exploded view** to separate the five main-bearing webs from the crankshaft and see the machined seat behind the water pump.

| Installed bedplate | Timing end with the pump removed |
| --- | --- |
| ![Rear of the assembled engine](docs/images/bedplate-installed.png) | ![Pump mounting face and return passage](docs/images/block-pump-seat.png) |

[Block and bedplate](docs/MODEL.md#block-and-bedplate) · [v0.5.1 release notes](docs/releases/v0.5.1.md)

## Oil and water pumps

Open **Controls → Inspect** and choose **Oil pump** or **Water pump**. Drag **Exploded view** to separate the parts. Select **Rotor seat** to watch the crank drive the oil pump with its cover removed. Choose **Pump shaft** to see the impeller turn with the timing sprocket.

| Oil pump and relief valve | Water pump and shaft seal |
| --- | --- |
| ![Oil pump cover, rotors and pressure relief parts](docs/images/pump-oilspread.png) | ![Water pump impeller, seal, housing and drive](docs/images/pump-waterout.png) |

[Explore the pump mechanisms and oil service parts](docs/MODEL.md#oil-and-water-pumps) · [v0.5 release notes](docs/releases/v0.5.md)

## Manifolds and throttle body

Under **Controls → Inspect**, choose **Intake manifold** or **Exh. manifold** and drag **Exploded view**. The gasket separates from both machined faces. Rotate the intake to see the mounting ears and the two feet for the fuel rail. With the throttle body selected, hold the throttle open and watch the cable cam turn with the blade.

| Intake casting and throttle flange | Stock throttle body and cable cam |
| --- | --- |
| ![Four runners, plenum and throttle flange of the intake manifold](docs/images/intake.png) | ![Throttle bore, blade, return spring and cable cam](docs/images/throttle.png) |

[View both manifold gaskets and sensor details](docs/MODEL.md#manifold-gaskets-and-sensors) · [Release notes](docs/releases/v0.4.md)

## Inside the TD04LR

Move **Exploded view** to the end of its travel and orbit to the transmission side. The compressor cover slides away from the wheel. The split ring sits between the cover and the center housing. The oil and coolant lines come off with their banjo bolts and washers.

| Assembled compressor and wastegate actuator | Cover, wheels, center housing and lines |
| --- | --- |
| ![Cold side with brass fittings and the actuator beside the inlet](docs/images/compressor.png) | ![Compressor cover, wheel, center housing, turbine shaft and lines separated](docs/images/cartridge.png) |

[See the v0.3 geometry changes and fit checks](docs/MODEL.md#checking-the-manifold-and-turbo)

## A tour in three moves

1. **Follow one cylinder.** Enable **Strokes**, choose a cylinder and slow playback to **0.02x**. Pause and use the degree buttons to see the valves open and close around top dead center.
2. **Look through the block.** Switch between **X-ray** and **Cutaway**. Hide the covers, then isolate the balance shafts under **Inspect**.
3. **Separate the assemblies.** Drag **Exploded view** and zoom in on the rail, injectors and connectors. Double-click or double-tap to reset the camera.

| X-ray | Exploded assembly |
| --- | --- |
| ![Translucent castings expose the rotating assembly](docs/images/xray.png) | ![Separated intake, block, head and oil pan](docs/images/exploded.png) |
| **Accessory drive** | **Fuel rail and injectors** |
| ![Crank pulley, belt and accessory drive detail](docs/images/drive.png) | ![Injector bodies and electrical connectors below the rail](docs/images/injectors.png) |

## Controls

| Action | Mouse and keyboard | Touch |
| --- | --- | --- |
| Orbit | Left drag | One finger |
| Pan | Right drag | Two fingers, or one finger with **PAN** on |
| Zoom | Wheel | Pinch |
| Reset camera | Double-click or **0** | Double-tap |
| Rev | Hold **Space**, or **Up** and **Down** | Gas pedal |
| Clutch and brake | **C** and **B** | Pedals. A quick tap holds the clutch in. |
| Shift | **1–5**, **N**, **R** | Shift gate |
| Engine Lab | **L** | **LAB** button |
| Meter & faults on the engine | **M** | **Tools → Meter & faults** |
| Hide the controls, full screen | **H**, **F11** | Eye button |

Press **F1** or the **?** button on a computer for the full list. **Tools → Window** changes the text size. For a steady throttle on a phone, use the slider under **Tools**. The rendering controls adjust shadows and resolution on slower devices.

## Live wallpaper for Windows

![Engine in the silent desktop view, with the gauges removed](docs/images/wallpaper.png)

Middle-drag over the primary desktop to rotate. Hold **Shift** there to rev. Right-click the tray icon for auto-rotation, slow motion, pause, zoom, six views and **Exit wallpaper**. No installer or startup entry is required.

Wallpaper mode is experimental. The preview and a temporary Windows desktop host passed testing. Explorer rejected embedding in the build environment. If that happens, select the offered preview or launch `"SRT4 Wallpaper.exe" --preview` for a regular window.

## How it works

Godot drives the 3D model, sound and instruments from one shared engine state. The geometry combines procedural parts with precomputed meshes for complex castings. [Model notes](docs/MODEL.md) describe the inputs, approximations and source layout.

Boost comes from air and exhaust moving through the throttle, turbo and wastegate. Pressures, temperatures and oil and coolant flow are calculated as the engine runs. The sound comes from calculated pressure waves, not from recordings. Dimensions, torque ratings, sensor ranges, trouble codes, wiring and controller settings were checked against the factory service and diagnostic manuals. Part numbers come from the Mopar parts catalog. The [Engine Lab guide](docs/POWERTRAIN_LAB.md) lists each source and what remains fitted.

**Accuracy matters.** This is an independent educational reconstruction. Several dimensions are estimated from photographs, and the [model notes](docs/MODEL.md#still-estimated) say which. Turbo efficiency, heat transfer and combustion effects are estimates, and full-throttle torque is limited to the published curve. Use measured data for engineering decisions.

## Contributing

For a geometry correction, include the model year, component, viewing angle and a measurement or a link to a reference you have permission to share. For a rendering bug, include the device, operating system, view mode and steps to reproduce. [Open an issue](https://github.com/Durbeeno2/Srt4EngineSim/issues/new) or submit a pull request with the relevant checks from the [build guide](docs/BUILD.md).

## License and attribution

Original project code and model assets are available under the [GNU General Public License v3.0](LICENSE). Godot is [MIT licensed](https://godotengine.org/license/). The [Chakra Petch](assets/fonts/ChakraPetch-OFL.txt) fonts retain their SIL Open Font License. The valve cover lettering was drawn for this project. [Studio Small 09](https://polyhaven.com/a/studio_small_09) by Sergej Majboroda is a CC0 lighting environment from Poly Haven.

The mobile FSR shaders adapt [AMD FidelityFX Super Resolution 1](https://github.com/GPUOpen-Effects/FidelityFX-FSR) under the [MIT license](scripts/graphics/fsr_license.gdshaderinc).

Independent project. Dodge, Neon, SRT and related marks belong to their respective owners. Factory manuals, reference photographs and signing material are excluded.

Thanks to Adam Robledo for providing the 3D scans used as modeling references.
