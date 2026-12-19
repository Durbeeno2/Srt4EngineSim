<div align="center">

# SRT-4 Engine Simulator

**2003-2005 Dodge Neon SRT-4** &nbsp; / &nbsp; 2.4 L DOHC turbo &nbsp; / &nbsp; 16 valves

[**Download latest**](https://github.com/Durbeeno2/Srt4EngineSim/releases/latest) &nbsp; &middot; &nbsp; [Build from source](docs/BUILD.md) &nbsp; &middot; &nbsp; [Model notes](docs/MODEL.md) &nbsp; &middot; &nbsp; [GPL v3](LICENSE)

![Running engine with turbo, dashboard, individual cylinder states and throttle controls](docs/images/dashboard.png)

</div>

Rotate a running SRT-4 engine, peel away the castings and step the crank through a complete four-stroke cycle. Watch the valves move relative to the pistons, then follow the exhaust to the turbo and the charge pipes back to the intake. The desktop wallpaper runs the same model without the instruments or sound.

## Start here

| Package | How to run |
| --- | --- |
| **Windows x64** | Extract `SRT4-Windows-x64.zip` and open **SRT4 Simulator.exe**. Keep the folder intact. |
| **Windows wallpaper** | Open **SRT4 Wallpaper.exe** beside the simulator. Use the tray icon to change views or exit. |
| **Android ARM64** | Install `SRT4-Android-arm64.apk` and turn the device sideways. An older debug build with a different signature cannot be updated in place. |
| **Source** | Open `project.godot` in Godot 4.7.2 Standard. Press **F5** to run. |

[Latest stable release](https://github.com/Durbeeno2/Srt4EngineSim/releases/latest) &middot; [Build history](https://github.com/Durbeeno2/Srt4EngineSim/actions/workflows/build.yml)

## Updating from v0.2 onward

Select **Check for updates** on the ignition screen. The simulator asks before downloading, verifies the package against GitHub's SHA-256 digest and uses the official stable release for your platform. Wallpaper mode stays offline.

- **Windows** — Close the wallpaper first. Keep the entire extracted folder in a writable location. The helper stages the update, replaces the program files and restarts the simulator.
- **Android** — Approve the Android installation prompt. If prompted, allow installation from this app. Android checks the signing identity.
- **Coming from v0.1** — Download the latest release manually once. Extract the Windows ZIP into a fresh folder or install the signed APK over the previous release.

## New in v0.75

Open **Inspect → Gears & LSD → Shift plate** and tap a bolt. Drag **Exploded view** to lift the seven bolts, then move it back to see where each one seats. Tap a supported fastener for its dimensions, part number and torque where verified. See the [T850 hardware](docs/T850.md) and [engine fastener references](docs/ENGINE_FASTENERS.md) for sources and limits.

Turn on **Tools → Tap for part names** to identify a spinning gear or pulley. The label stays steady while the shaft turns. The new **Run**, **Parts**, **Inspect** and **Tools** tabs also put the T850 teardown, revised castings and cooling system within reach.

Android loads precomputed geometry for 31 assemblies. Use **Check for updates** on the ignition screen to upgrade from v0.70 in place.

[Release notes](docs/releases/v0.75.md) · [Download v0.75](https://github.com/Durbeeno2/Srt4EngineSim/releases/tag/v0.75)

## Previous update v0.70

- Tap a part in the **interactive service guide** to learn what it does. Follow the color-coded arrows to trace oil, coolant, vacuum and boost paths.
- Inspect the PCM, fuse box, battery and sensors. Follow the injector wiring and the separate leads for the upstream and downstream oxygen sensors.
- Explore both front axles, CV joints and the intermediate shaft. The carrier bearing stays assembled in exploded view.
- Check out the revised airbox and battery layout above the T850, with more clearance around connectors during disassembly.

## Previous update v0.60

- Operate the clutch and select all five gears, neutral or reverse. Inspect the gearsets, shift forks, synchronizers and Quaife differential.
- Explore the starter, flywheel cover, engine and transmission mounts, fork inspection window and revised axle housing.
- Trace the radiator hoses, heater circuit, fuel feed, power steering and A/C lines. Open **Parts → Vehicle → Radiator** to show the radiator and twin fans.
- Separate assemblies in 93 inspection views. Tap a part to zoom in.
- The **Check for updates** button now sits farther from the bottom and right edges.

Use **Check for updates** on the ignition screen to upgrade in place from v0.52 or v0.53.

The new plumbing and stationary radiator fans show the physical layout. Hose bends and casting contours are estimates.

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

Under **Controls → Inspect**, choose **Intake manifold** or **Exh. manifold** and drag **Exploded view**. The gasket separates from both machined faces. Rotate the intake to see the mounting ears and the ribs on each runner. With the throttle body selected, hold the throttle open and watch the cable cam turn with the blade.

| Intake casting and rail mounts | Stock throttle body and cable cam |
| --- | --- |
| ![Four ribbed runners and the two drilled fuel rail mounts](docs/images/intake.png) | ![Throttle bore, blade, return spring and cable cam](docs/images/throttle.png) |

[View both manifold gaskets and sensor details](docs/MODEL.md#manifold-gaskets-and-sensors) · [Release notes](docs/releases/v0.4.md)

## Inside the TD04LR

Move **Exploded view** to the end of its travel and orbit to the transmission side. The compressor cover slides away from the wheel. The split ring sits between the cover and the cartridge, with the oil and coolant lines still attached to the center housing.

| Assembled compressor and wastegate actuator | Cover, snap ring and center assembly |
| --- | --- |
| ![Cold side with brass fittings and the actuator beside the inlet](docs/images/compressor.png) | ![Separated compressor cover, circlip, wheel and connected lines](docs/images/cartridge.png) |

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

| Action | Mouse | Touch |
| --- | --- | --- |
| Orbit | Left drag | One finger |
| Pan | Right drag | Two fingers or enable one-finger pan |
| Zoom | Wheel | Pinch |
| Reset camera | Double-click | Double-tap |

Use **Hold to rev** or set the throttle slider. **Road load** lets you compare boost behavior under load with free revving. The rendering controls adjust shadows and resolution on slower devices.

## Live wallpaper for Windows

![Engine in the silent desktop view, with the gauges removed](docs/images/wallpaper.png)

Middle-drag over the primary desktop to rotate. Hold **Shift** there to rev. Right-click the tray icon for auto-rotation, slow motion, pause, zoom, six views and **Exit wallpaper**. No installer or startup entry is required.

Wallpaper mode is experimental. The preview and a temporary Windows desktop host passed testing. Explorer rejected embedding in the build environment. If that happens, select the offered preview or launch `"SRT4 Wallpaper.exe" --preview` for a regular window.

## How it works

Godot drives the 3D model, sound and instruments from one shared engine state. The geometry combines procedural parts with precomputed meshes for complex castings. [Model notes](docs/MODEL.md) describe the inputs, approximations and source layout.

**Accuracy matters.** This is an independent educational reconstruction. Several dimensions are estimated from photographs. The torque curve, combustion effects and boost response are illustrative. Use measured data for engineering decisions.

## Contributing

For a geometry correction, include the model year, component, viewing angle and a measurement or a link to a reference you have permission to share. For a rendering bug, include the device, operating system, view mode and steps to reproduce. [Open an issue](https://github.com/Durbeeno2/Srt4EngineSim/issues/new) or submit a pull request with the relevant checks from the [build guide](docs/BUILD.md).

## License and attribution

Original project code and model assets are available under the [GNU General Public License v3.0](LICENSE). Godot is [MIT licensed](https://godotengine.org/license/). The [Chakra Petch](assets/fonts/ChakraPetch-OFL.txt) and [Michroma](assets/fonts/Michroma-OFL.txt) fonts retain their SIL Open Font Licenses. [Studio Small 09](https://polyhaven.com/a/studio_small_09) by Sergej Majboroda is a CC0 lighting environment from Poly Haven.

The mobile FSR shaders adapt [AMD FidelityFX Super Resolution 1](https://github.com/GPUOpen-Effects/FidelityFX-FSR) under the [MIT license](scripts/graphics/fsr_license.gdshaderinc).

Independent project. Dodge, Neon, SRT and related marks belong to their respective owners. Factory manuals, reference photographs and signing material are excluded.

Thanks to Adam Robledo for providing the 3D scans used as modeling references.
