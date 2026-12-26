#requires -Version 7.2
param([switch]$Offline)
. "$PSScriptRoot/common.ps1"
& "$PSScriptRoot/setup.ps1" -Offline:$Offline
& "$PSScriptRoot/test.ps1" -Offline

# Isolate every export so no stale files can turn a failed export into a ZIP.
$stage = Join-Path $ToolsDir ("build-" + [guid]::NewGuid().ToString('N'))
$dist = Join-Path $Root 'dist'
New-Item -ItemType Directory -Force -Path $stage,$dist | Out-Null
$exe = Join-Path $stage 'Sunscar.exe'
$pck = Join-Path $stage 'Sunscar.pck'
Invoke-GodotCheck 'export-release' @('--headless','--path',$Root,'--export-release',$Preset,$exe)
foreach ($file in @($exe,$pck)) {
    if ((Get-Item -LiteralPath $file).Length -le 0) { throw "Missing or empty $file" }
}
if ($IsWindows) {
    $trace = Join-Path $stage 'runtime.log'
    Invoke-GodotCheck 'windows-boot' @('--headless','--log-file',$trace,'--fixed-fps','60',
        '--quit-after','120','--','--smoke') -Binary $exe -Directory $stage
    if (!(Select-String -LiteralPath $trace -Pattern 'SUNSCAR_BOOT_OK' -Quiet)) {
        throw 'Exported runtime did not reach the main scene'
    }
} else { Write-Warning 'Windows runtime UNVERIFIED on Linux' }

$archive = Join-Path $stage 'Sunscar-Windows-x64.zip'
Compress-Archive -LiteralPath $exe,$pck -DestinationPath $archive
$verify = Join-Path $stage 'unpacked'
Expand-Archive -LiteralPath $archive -DestinationPath $verify
foreach ($file in @($exe,$pck)) {
    $copy = Join-Path $verify (Split-Path $file -Leaf)
    if ((Get-FileHash $file).Hash -ne (Get-FileHash $copy).Hash) { throw "ZIP mismatch for $file" }
}
Copy-Item -LiteralPath $archive -Destination $dist -Force
Write-Host "Built $dist/Sunscar-Windows-x64.zip"
