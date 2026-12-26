# Run with PowerShell 7 from the reviewed public checkout.
# Default is a local rehearsal. Only -Publish creates a tag, draft and scan request.
param([string]$Godot=$env:GODOT, [switch]$Publish,
      [string]$SigningDirectory="$PSScriptRoot/../../../../private-signing")
$ErrorActionPreference='Stop'
#Requires -Version 7.4
$PSNativeCommandUseErrorActionPreference=$true
$repo='Durbeeno2/Srt4EngineSim'
Set-Location "$PSScriptRoot/../.."
$Godot=(Get-Command $Godot).Source
$signer=(Get-ChildItem "$env:ANDROID_HOME/build-tools/*/apksigner.bat" | Sort-Object FullName | Select-Object -Last 1).FullName
if (!$signer) {throw 'Android build tools required'}
$sha=git rev-parse HEAD
if ($Publish) {
    if ((git remote get-url origin) -ne "https://github.com/$repo.git") {throw 'Unexpected release repository'}
    if (git status --porcelain) {throw 'Use a clean public checkout'}
    if ((gh api "repos/$repo/commits/main" --jq .sha) -ne $sha) {throw 'Push and review main first'}
}
$dir=New-Item -ItemType Directory "export/rehearsal-$([guid]::NewGuid())"
$out=(New-Item -ItemType Directory "$dir/files").FullName
$src=(New-Item -ItemType Directory "$dir/source").FullName
git archive --format=zip --output="$out/SRT4-Source.zip" HEAD
Expand-Archive "$out/SRT4-Source.zip" $src
if (!$Publish) {
    # Include local automation edits only for the dry run.
    foreach ($p in (git ls-files --modified --others --exclude-standard)) {
        if ($p -match '^(scripts/|tools/ci/|tests/|\.github/|docs/|README.md$|project.godot$|export_presets.cfg$)') {
            New-Item -Force -ItemType Directory (Split-Path "$src/$p") | Out-Null
            Copy-Item -LiteralPath $p -Destination "$src/$p"
        }
    }
}
Push-Location $src
try {
    $v=(Select-String -Path project.godot -Pattern '^config/version="(\d+\.\d+(?:\.\d+)?)"$').Matches[0].Groups[1].Value
    $code=[int](Select-String -Path export_presets.cfg -Pattern '^version/code=(\d+)$').Matches[0].Groups[1].Value
    foreach ($field in 'version/name','application/short_version','application/version') {
        if (!(Select-String -Path export_presets.cfg -SimpleMatch -Pattern ($field+'="'+$v+'"'))) {throw "Version mismatch in $field"}
    }
    $tag="v$v"
    if ($Publish) {
        $prev=gh release view -R $repo --json tagName --jq .tagName
        git fetch origin "refs/tags/${prev}:refs/tags/$prev"
        $old=(git show "${prev}:export_presets.cfg" | Select-String '^version/code=(\d+)$').Matches[0].Groups[1].Value
        $prior = $prev.TrimStart('v')
        if ([version]$v -le [version]$prior -or $code -le [int]$old) {throw 'Increase both versions first'}
    }
    foreach ($system in 'windows','linux','macos') {
        if (!(Select-String -Path "tools/$system/README.txt" -SimpleMatch -Pattern " /   $v   /")) {throw "Set the $system guide version"}
    }
    ./tools/ci/test.ps1 -Godot $Godot
    ./tools/windows/build.ps1 -Godot $Godot
    Compress-Archive export/SRT4-Windows "$out/SRT4-Windows-x64.zip"
    New-Item -ItemType Directory export/social | Out-Null
    & $Godot --resolution 512x512 --script res://tools/ci/screens.gd
    foreach ($shot in 'Open','Core','Full','Top','Valve','Exploded') {
        Copy-Item "export/social/$shot.png" $out
    }
    # Bake only in the fresh archive, after the desktop package is complete.
    $bake = & $Godot --headless --script res://tools/bake_android.gd 2>&1
    $bake | Write-Output
    if ($LASTEXITCODE -or ($bake -match '^(SCRIPT ERROR|ERROR:)') -or !($bake -match 'match=true')) {
        throw 'Android geometry verification failed'
    }
    $apk="$out/SRT4-Android-arm64.apk"
    $key=(Resolve-Path "$SigningDirectory/srt4.p12").Path
    $pass=Import-Clixml "$SigningDirectory/signing.clixml"
    $cert=[System.Security.Cryptography.X509Certificates.X509Certificate2]::new($key,$pass,[System.Security.Cryptography.X509Certificates.X509KeyStorageFlags]::EphemeralKeySet)
    try {
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$key
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER=$cert.FriendlyName
        $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=[Net.NetworkCredential]::new('',$pass).Password
        & $Godot --headless --export-release Android export/release.apk
    } finally {
        Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH,Env:GODOT_ANDROID_KEYSTORE_RELEASE_USER,Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -ErrorAction SilentlyContinue
        $cert.Dispose()
        $pass.Dispose()
    }
    Copy-Item export/release.apk $apk
    $verify=& $signer verify --print-certs $apk
    if ($LASTEXITCODE -or !($verify -match '^Signer #1 certificate SHA-256 digest: 58fd7d240a092c91a15b43fb47245911e8027888ca75b8ed2106b0c27991d201$')) {throw 'Unexpected APK signer'}
    if ($Publish) {
        # The Mac and Linux packages were built and started on their own
        # systems for this commit. Take them only from a green run.
        $run=gh run list -R $repo --workflow build.yml --commit $sha --status success --limit 1 --json databaseId --jq '.[0].databaseId'
        if (!$run) {throw 'Wait for Simulator builds to pass on this commit'}
        gh run download $run -R $repo --name "previews-$sha" --dir "$dir/checked"
        foreach ($package in 'SRT4-macOS-universal.zip','SRT4-Linux-x64.tar.gz') {Copy-Item "$dir/checked/$package" $out}
    }
    Get-ChildItem $out -File | Sort-Object Name | ForEach-Object {
        (Get-FileHash $_.FullName).Hash.ToLower()+'  '+$_.Name
    } | Set-Content "$dir/sums" -Encoding ascii
    [IO.File]::WriteAllText("$out/SHA256SUMS.txt",[IO.File]::ReadAllText("$dir/sums").Replace([string][char]13,''))
} finally {Pop-Location}
"Packages at $out"
if (!$Publish) {return}
$notes=gh api "repos/$repo/releases/generate-notes" -f tag_name=$tag -f target_commitish=$sha -f previous_tag_name=$prev --jq .body
$base="https://github.com/$repo/releases/download/$tag"
$introPath="docs/releases/$tag.md"
$intro=if(Test-Path -LiteralPath $introPath){Get-Content -Raw -LiteralPath $introPath}else{''}
@"
$intro
From v0.1, install this release manually once. For other versions, select **Check for updates** on the ignition screen and confirm the download. Updates verify the GitHub package checksum. Windows restarts the simulator and Android asks for installation approval.

Windows includes the simulator and wallpaper. Extract the entire ZIP. Android requires ARM64. The Mac app runs on Apple silicon and Intel and is not notarized. The first time, approve it under **System Settings → Privacy & Security**. Linux needs x86-64 and a Vulkan driver.
See [scan results]($base/scan.txt) and [checksums]($base/SHA256SUMS.txt).

![SRT-4]($base/Top.png)
![Exploded assembly]($base/Exploded.png)

$($notes -join [Environment]::NewLine)
"@ | Set-Content "$dir/notes.md" -Encoding utf8NoBOM
gh api "repos/$repo/git/refs" -f "ref=refs/tags/$tag" -f "sha=$sha" --silent
$files=(Get-ChildItem $out -File).FullName
gh release create $tag -R $repo --draft --verify-tag --title "SRT-4 Engine Simulator $v" --notes-file "$dir/notes.md" @files
gh workflow run publish.yml -R $repo --ref main -f "tag=$tag"
'Draft submitted. Check Scan and publish in Actions for completion.'
