param([string]$Godot='godot')
$ErrorActionPreference='Stop'
Push-Location "$PSScriptRoot\..\.."
try {
    New-Item -ItemType Directory -Force 'export/SRT4-Windows/Licenses' | Out-Null
    if (!(Test-Path 'export/.gdignore')) {New-Item -ItemType File 'export/.gdignore' | Out-Null}
    & $Godot --headless --path . --single-threaded-scene --import
    if ($LASTEXITCODE) {throw 'Import failed'}
    & $Godot --headless --path . --script res://tools/windows/info.gd
    if ($LASTEXITCODE) {throw 'Credits generation failed'}
    & $Godot --headless --path . --export-release Windows 'export/SRT4-Windows/SRT4 Simulator.exe'
    if ($LASTEXITCODE) {throw 'Windows export failed'}
    Copy-Item tools/windows/README.txt export/SRT4-Windows/
    Copy-Item LICENSE export/SRT4-Windows/Licenses/
    Copy-Item -Path assets/fonts/*OFL.txt,env/CREDITS.txt -Destination export/SRT4-Windows/Licenses -Force
    python -c "import struct,pathlib;data=pathlib.Path('export/win-icon.png').read_bytes();pathlib.Path('export/win.ico').write_bytes(struct.pack('<HHHBBBBHHII',0,1,1,0,0,0,0,1,32,len(data),22)+data)"
    if($LASTEXITCODE){throw 'Python 3 required'}
    & $env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /win32manifest:tools\windows\wallpaper.manifest /target:winexe /optimize+ /platform:x64 /win32icon:export/win.ico '/out:export/SRT4-Windows/SRT4 Wallpaper.exe' tools\windows\Wallpaper.cs
    if($LASTEXITCODE){throw 'Launcher build failed'}
    New-Item -ItemType Directory -Force export/SRT4-Windows/Support | Out-Null
    & $env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe /nologo /target:winexe /optimize+ /platform:x64 /reference:System.IO.Compression.dll /reference:System.IO.Compression.FileSystem.dll /reference:System.Windows.Forms.dll '/out:export/SRT4-Windows/Support/Updater.exe' tools\windows\Updater.cs
    if ($LASTEXITCODE) {throw 'Updater build failed'}
} finally {Pop-Location}
