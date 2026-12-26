# Windows hosted runner only. Pin both official archives by SHA-256.
$ErrorActionPreference = 'Stop'
$version = '4.7.2'
$dest = Join-Path $env:RUNNER_TEMP 'godot'
$templates = "$env:APPDATA/Godot/export_templates/$version.stable"
New-Item -ItemType Directory -Force $dest,$templates | Out-Null
function Get-GodotArchive($suffix, $hash) {
    $name = "Godot_v$version-stable_$suffix"
    $file = "$dest/$name"
    curl.exe -fLsS --retry 3 -o $file "https://github.com/godotengine/godot-builds/releases/download/$version-stable/$name"
    if ($LASTEXITCODE -or (Get-FileHash $file).Hash -ne $hash) {throw "Download verification failed for $name"}
    return $file
}
$editor = Get-GodotArchive 'win64.exe.zip' '731980f9608d61333e5baf54a2ef17210acc7a538446c0cb9969f002aca1e953'
Expand-Archive $editor -DestinationPath $dest
$archive = Get-GodotArchive 'export_templates.tpz' 'f298490b8d44d934be425a5a65a51bf15f422428b229a06a6e11d9ffea248011'
$zip = [IO.Compression.ZipFile]::OpenRead($archive)
try {
    foreach ($item in 'windows_release_x86_64.exe','android_debug.apk','android_release.apk','linux_release.x86_64','macos.zip') {
        [IO.Compression.ZipFileExtensions]::ExtractToFile($zip.GetEntry("templates/$item"), "$templates/$item", $true)
    }
} finally { $zip.Dispose() }
$android = $env:ANDROID_HOME.Replace('\','/')
$java = $env:JAVA_HOME_17_X64.Replace('\','/')
$debug = "$dest/debug.keystore".Replace('\','/')
& "$java/bin/keytool.exe" -genkeypair -alias androiddebugkey -keyalg RSA -keysize 2048 -keystore $debug -storepass android -keypass android -dname 'CN=Android Debug' -validity 365
if ($LASTEXITCODE) {throw 'Debug identity creation failed'}
@"
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/android_sdk_path = "$android"
export/android/java_sdk_path = "$java"
export/android/debug_keystore = "$debug"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
"@ | Set-Content "$env:APPDATA/Godot/editor_settings-4.7.tres" -Encoding utf8NoBOM
"GODOT=$dest/Godot_v$version-stable_win64_console.exe" >> $env:GITHUB_ENV
"JAVA_HOME=$java" >> $env:GITHUB_ENV
