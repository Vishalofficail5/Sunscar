#requires -Version 7.2
param([switch]$Smoke)
. "$PSScriptRoot/common.ps1"
& "$PSScriptRoot/setup.ps1" -EditorOnly -Offline
if ($Smoke) {
    Invoke-GodotCheck 'run' @('--headless','--path',$Root,'--fixed-fps','60','--quit-after','120','--','--smoke') -Marker 'SUNSCAR_BOOT_OK'
} else {
    $userDir = Join-Path $ToolsDir 'profile'
    New-Item -ItemType Directory -Force -Path $userDir | Out-Null
    $info = [Diagnostics.ProcessStartInfo]::new($Editor)
    $info.UseShellExecute = $false
    $info.WorkingDirectory = $Root
    if ($IsWindows) { $info.Environment['APPDATA'] = $userDir }
    else { $info.Environment['XDG_DATA_HOME'] = $userDir }
    $info.ArgumentList.Add('--path')
    $info.ArgumentList.Add($Root)
    $game = [Diagnostics.Process]::Start($info)
    $game.WaitForExit()
    if ($game.ExitCode) { throw "Launch failed ($($game.ExitCode))" }
}
