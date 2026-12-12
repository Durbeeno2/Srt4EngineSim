Add-Type -Path (Resolve-Path 'tools/Visibility.cs').Path
[Visibility]::Bake((Resolve-Path 'export').Path)
