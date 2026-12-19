param([string]$Godot=$env:GODOT)
$ErrorActionPreference='Stop'
function Invoke-GodotCheck([string[]]$Options) {
    $lines = & $Godot --headless --path . @Options 2>&1
    $lines | Write-Output
    if ($LASTEXITCODE -or ($lines -match '^(SCRIPT ERROR|ERROR:|FAIL )')) {throw "Godot check failed $Options"}
}
Invoke-GodotCheck @('--single-threaded-scene','--import')
foreach ($name in 'sim','ui','ignition','update','t850','fasteners','rotating_labels') {
    Invoke-GodotCheck @('--fixed-fps','60','--script',"res://tests/test_$name.gd")
}
