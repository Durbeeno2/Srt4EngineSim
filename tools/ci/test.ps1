param([string]$Godot=$env:GODOT)
$ErrorActionPreference='Stop'
function Invoke-GodotCheck([string[]]$Options) {
    $lines = & $Godot --headless --path . @Options 2>&1
    $lines | Write-Output
    if ($LASTEXITCODE -or ($lines -match '^(SCRIPT ERROR|ERROR:|FAIL )')) {throw "Godot check failed $Options"}
}
Invoke-GodotCheck @('--single-threaded-scene','--import')
foreach ($name in 'sim','powertrain','ui','desktop','touch','navigation','lab_ui','ignition','update','service','t850','axles','cartridge','clearance','exploded','fasteners','rotating_labels','long_block','manifolds','pan','charge_release','circuits','waves','harness','parts','catalog','actuators','scans') {
    Invoke-GodotCheck @('--fixed-fps','60','--script',"res://tests/test_$name.gd")
}
