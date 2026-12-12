# Build and test

[Project overview](../README.md) / [Model notes](MODEL.md)

## Run in the editor

Use Godot **4.7.2 Standard** with matching export templates. Import the root project.godot and run with F5. The precomputed meshes are included. No reference photographs, factory manuals, third-party game models or signing credentials are required to run the project.

Run these commands from the project root. Substitute your Godot console executable for godot if needed.

```sh
godot --headless --path . --import
godot --headless --fixed-fps 60 --path . --script res://tests/test_sim.gd
godot --headless --fixed-fps 60 --path . --script res://tests/test_ui.gd
```

For a visual check on a machine with a GPU, run the following command. The frame is written to export/main.png.

```sh
godot --path . --fixed-fps 60 --script res://tests/shot_main.gd
```

## Windows x64

Use 64-bit Windows with .NET Framework 4.8, the Windows export template and Python 3 available as python. The launcher uses the framework C# compiler. Python packages the icon with its standard library.

```powershell
.\tools\windows\build.ps1 -Godot 'C:\Godot\Godot_v4.7.2-stable_win64_console.exe'
```

The script prepares export/SRT4-Windows with two executables, a quick guide and notices. Distribute the whole folder. The simulator embeds its project data. The wallpaper host starts the same simulator in a separate mode. Use these checks from that folder.

```powershell
& '.\SRT4 Wallpaper.exe' --preview
& '.\SRT4 Wallpaper.exe' --test-host
```

The second check uses a temporary host and cycles the six views. It writes wallpaper-check.log and captures one level above the program folder. Verify the real primary desktop separately, including icon interaction, display resizing and Exit wallpaper.

## Android ARM64

Install the Android export template, Android SDK and a compatible JDK. Set the Android SDK and Java SDK paths in Godot Editor Settings. Use your own debug keystore for development.

```sh
godot --headless --path . --export-debug Android export/SRT4-debug.apk
```

For a release, configure a private keystore through the Godot Android preset or these environment variables in your local build session.

- GODOT_ANDROID_KEYSTORE_RELEASE_PATH
- GODOT_ANDROID_KEYSTORE_RELEASE_USER
- GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD

```sh
godot --headless --path . --export-release Android export/SRT4-Android-arm64.apk
apksigner verify --verbose export/SRT4-Android-arm64.apk
```

Back up your own signing material privately. Keep it out of Git, build logs and distribution archives. An Android update needs a compatible signing identity.

## Optional mesh work

Runtime builds use the committed files under assets. The offline generators in tools use Python 3, NumPy and fast-simplification. Run from the project root. For example, to regenerate the manifold, run the following and review the resulting mesh before committing it.

```sh
python tools/cast_manifold.py
godot --headless --path . --script res://tools/pack_cast.gd -- cast
```

The visibility bake and launch art utilities are also under tools. The export and docs directories are excluded from the Godot resource scan.
