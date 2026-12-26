#requires -Version 7.2
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$ToolsDir = Join-Path $Root '.tools'
$Version = '4.5.1'
$Tag = "$Version-stable"
$Stem = "Godot_v$Tag"
$Preset = 'Windows Desktop'
$Templates = Join-Path $ToolsDir "editor_data/export_templates/$Version.stable"
$EditorName = if ($IsWindows) { "$($Stem)_win64_console.exe" } else { "$($Stem)_linux.x86_64" }
$Editor = Join-Path $ToolsDir $EditorName
$Logs = Join-Path $ToolsDir 'logs'
New-Item -ItemType Directory -Force -Path $Logs | Out-Null

function Invoke-GodotCheck {
    param([string]$Step, [string[]]$Options, [string]$Binary=$Editor,
          [string]$Directory=$Root, [string]$Marker='', [int]$Seconds=180)
    $info = [Diagnostics.ProcessStartInfo]::new($Binary)
    # Isolate user data, including logs, from the real player's profile.
    $profileDir = Join-Path $ToolsDir 'profile'
    New-Item -ItemType Directory -Force -Path $profileDir | Out-Null
    if ($IsWindows) { $info.Environment['APPDATA'] = $profileDir }
    else { $info.Environment['XDG_DATA_HOME'] = $profileDir }
    $info.UseShellExecute = $false
    $info.WorkingDirectory = $Directory
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    foreach ($arg in $Options) { $info.ArgumentList.Add($arg) }
    $process = [Diagnostics.Process]::Start($info)
    try {
        $stdout = $process.StandardOutput.ReadToEndAsync()
        $stderr = $process.StandardError.ReadToEndAsync()
        if (!$process.WaitForExit($Seconds * 1000)) {
            $process.Kill($true)
            throw "$Step timed out after $Seconds seconds"
        }
        $log = $stdout.Result + [Environment]::NewLine + $stderr.Result
        $path = Join-Path $Logs "$Step.log"
        [IO.File]::WriteAllText($path, $log)
        $lines = $log -split '\r?\n'
        $problems = $lines -match '(ERROR:|SCRIPT ERROR|Parse Error|Failed loading resource|^WARNING:)'
        # This restricted Windows host cannot expose the OS trust store. No game networking.
        $hostOnly = '^ERROR: Failed to read the root certificate store\.$'
        if ($problems -match $hostOnly) { Write-Warning "$Step - Windows root store unavailable (offline project)" }
        $failures = @($problems -notmatch $hostOnly)
        if ($process.ExitCode -ne 0 -or $failures.Count -or ($Marker -and !$log.Contains($Marker))) {
            Write-Host (($lines | Select-Object -Last 24) -join [Environment]::NewLine)
            throw "$Step failed (exit $($process.ExitCode)). Check $path"
        }
        Write-Host "PASS $Step"
    } finally { $process.Dispose() }
}
