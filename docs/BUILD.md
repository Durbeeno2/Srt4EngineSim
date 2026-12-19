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

The signed release builds [precomputed geometry](../tools/ANDROID-GEOMETRY.md) in a clean copy after exporting Windows. The build compares each mesh with the procedural model. For a local Android build, run `godot --headless --script res://tools/bake_android.gd` once after import in a fresh build folder to include those resources. Without them the simulator generates the geometry at launch.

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
python tools/cast_compressor.py
godot --headless --path . --script res://tools/pack_cast.gd -- compressor
```

To refresh assembled shading after a geometry change, run the following in PowerShell. The final step needs a graphical renderer for texture readback.

```powershell
godot --headless --path . --script res://tools/bake_visibility.gd
./tools/bake_visibility.ps1
godot --path . --script res://tools/bake_visibility.gd -- pack
```

Release notes can include a version-specific introduction from `docs/releases/vX.Y.md`. The export and docs directories are excluded from the Godot resource scan.

## Maintainer release process

Every push or pull request runs four test suites and builds Windows x64 and an Android ARM64 debug preview. Preview artifacts expire after seven days. Preview APKs use temporary signing keys. Do not distribute them as upgrades.

To ship a stable version, update the version in project.godot, export_presets.cfg and tools/windows/README.txt. Increase the Android version code. Commit the reviewed version to main and wait for green checks. Use numeric versions such as 0.2 or 0.2.1.

Run PowerShell 7.4+ from the public checkout with a working Godot export environment, a GPU, ANDROID_HOME, JAVA_HOME, Python, Git, and GitHub CLI authenticated for release and workflow access. The maintainer script uses a private directory outside the checkout containing srt4.p12 and a Windows user-encrypted SecureString signing.clixml. It verifies the public signing fingerprint from v0.1. Keep both private files local. Forks must use their own package identity, signing key and repository URLs.

```powershell
./tools/ci/release.ps1 -Godot $env:GODOT -SigningDirectory $privateDirectory
./tools/ci/release.ps1 -Godot $env:GODOT -SigningDirectory $privateDirectory -Publish
```

The first command rehearses locally. Dry runs overlay local edits for testing while the source ZIP always represents HEAD. The second requires a clean, pushed version. It builds in isolation, tests, verifies the APK signature, captures six images, generates checksums and change notes, creates a version tag and uploads a draft. Only the signed APK goes to GitHub, never the private key.

The publish workflow checks the tag against main, validates the file list and hashes, runs ClamAV and compares a second download before marking the draft latest. Check the Actions log for success. If scanning fails the draft stays unpublished. Investigate before retrying the workflow with the same tag on the same commit. A scan records what that scanner detected at that time and cannot guarantee safety.
