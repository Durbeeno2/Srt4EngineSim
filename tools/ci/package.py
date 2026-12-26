"""Pack the Linux and Mac exports with their guides and licenses.

Run from the project root after both exports and tools/windows/info.gd.
Unix permissions survive when this runs on Windows.
"""
import io
import pathlib
import sys
import tarfile
import zipfile

LINUX = "SRT4-Linux-x64.tar.gz"
MAC = "SRT4-macOS-universal.zip"
root = pathlib.Path(__file__).resolve().parents[2]
out = pathlib.Path(sys.argv[1]).resolve()
out.mkdir(parents=True, exist_ok=True)


def licenses():
    yield "LICENSE", root / "LICENSE"
    for f in sorted((root / "assets/fonts").glob("*OFL.txt")):
        yield f.name, f
    yield "CREDITS.txt", root / "env/CREDITS.txt"
    # Written by info.gd for the Windows package.
    for f in sorted((root / "export/SRT4-Windows/Licenses").glob("Godot*.txt")):
        yield f.name, f


def text(path):
    return path.read_bytes().replace(b"\r\n", b"\n")


def linux():
    with tarfile.open(out / LINUX, "w:gz", compresslevel=9) as tar:
        def add(name, data, mode=0o644):
            item = tarfile.TarInfo("SRT4-Linux/" + name)
            item.size = len(data)
            item.mode = mode
            item.mtime = int((root / "project.godot").stat().st_mtime)
            tar.addfile(item, io.BytesIO(data))
        add("SRT4-Simulator.x86_64", (root / "export/SRT4-Linux/SRT4-Simulator.x86_64").read_bytes(), 0o755)
        add("README.txt", text(root / "tools/linux/README.txt"))
        add("icon.png", (root / "export/win-icon.png").read_bytes())
        for name, path in licenses():
            add("Licenses/" + name, text(path))


def mac():
    source = root / "export" / MAC
    with zipfile.ZipFile(source) as app, zipfile.ZipFile(out / MAC, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        runs = 0
        for item in app.infolist():
            mode = item.external_attr >> 16
            runs += bool(mode & 0o111) and "/Contents/MacOS/" in item.filename
            z.writestr(item, app.read(item), zipfile.ZIP_DEFLATED, 9)
        if runs != 1:
            raise SystemExit("The Mac app lost its executable permission")

        def add(name, data):
            item = zipfile.ZipInfo(name, next(iter(app.infolist())).date_time)
            item.create_system = 3
            item.external_attr = 0o100644 << 16
            z.writestr(item, data, zipfile.ZIP_DEFLATED, 9)
        add("README.txt", text(root / "tools/macos/README.txt"))
        for name, path in licenses():
            add("Licenses/" + name, text(path))


linux()
mac()
for name in (LINUX, MAC):
    print(name, (out / name).stat().st_size)
