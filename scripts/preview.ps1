#requires -Version 7.2
# Offline preview for a Windows workstation with the editor but no templates.
. "$PSScriptRoot/common.ps1"
if (!$IsWindows) { throw 'Preview packaging requires Windows x64.' }
$stage = New-Item -ItemType Directory -Path (Join-Path $ToolsDir ("preview-"+[guid]::NewGuid()))
$dist = New-Item -ItemType Directory -Force -Path (Join-Path $Root 'dist')
$exe = Join-Path $stage 'Sunscar.exe'
$pack = Join-Path $stage 'Sunscar.pck'
$engine = Join-Path $ToolsDir "$($Stem)_win64.exe"
Copy-Item -LiteralPath $engine -Destination $exe
Invoke-GodotCheck 'preview-pack' @('--headless','--path',$Root,'--export-pack',$Preset,$pack)
Invoke-GodotCheck 'notices' @('--headless','--path',$Root,'--script','res://scripts/notices.gd') -Marker 'NOTICES_OK'
Copy-Item -LiteralPath "$Root/README.md","$Root/RELEASE.md","$ToolsDir/GODOT-NOTICES.txt" -Destination $stage
$zip = Join-Path $stage 'Sunscar-Preview-Windows-x64.zip'
$files = Get-ChildItem -LiteralPath $stage -File
Compress-Archive -LiteralPath $files.FullName -CompressionLevel Fastest -DestinationPath $zip
$verify = Join-Path ([IO.Path]::GetTempPath()) ("Sunscar-"+[guid]::NewGuid())
Expand-Archive -LiteralPath $zip -DestinationPath $verify
foreach ($file in $files) {
    $copy = Join-Path $verify $file.Name
    if ((Get-FileHash $file.FullName).Hash -ne (Get-FileHash $copy).Hash) { throw "ZIP mismatch for $file" }
}
$trace = Join-Path $verify 'boot.log'
Invoke-GodotCheck 'preview-run' @('--log-file',$trace,'--resolution','1280x720','--quit-after','120','--','--smoke') -Binary "$verify/Sunscar.exe" -Directory $verify
if (!(Select-String -LiteralPath $trace -Pattern 'SUNSCAR_BOOT_OK' -Quiet)) { throw 'No boot marker' }
Copy-Item -LiteralPath $zip -Destination $dist -Force
Write-Host "Verified $zip from $verify"
