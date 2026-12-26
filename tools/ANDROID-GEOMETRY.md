# Android geometry build

Start with a clean export copy of the project. Use the same Godot executable for import, geometry compilation and export. From the copy, run these commands before signing.

```
godot --headless --single-threaded-scene --import
godot --headless --script tools/bake_android.gd
godot --headless --export-debug Android /absolute/path/to/preview.apk
```

If the copy omits tools, pass the absolute path of the original bake script to Godot with --path pointing to the copy. For release builds keep using the existing signing and verification steps. Check the bake exit code, require match=true and reject script errors. Use a fresh copy after changing source. Generated assets/compiled files belong only to the corresponding build.

The bake runs EngineModel twice and checks the surface arrays, local transforms, visibility and explosion metadata of every ArrayMesh instance. It writes losslessly compressed Godot resources for expensive static geometry. Materials, transforms, controls and animation are still created at runtime. Android loads the compiled groups automatically. Desktop tests in the export copy can use -- --use-bake. If compiled files are absent, the original procedural builders run.

For a device comparison use the same emulator or phone, renderer, and package. After one launch per build, stop the process and time to the visible Start Engine button. A debug APK reports assembly milliseconds and compiled group count in logcat. First-run shader compilation can dominate a fresh installation.
