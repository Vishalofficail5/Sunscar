#requires -Version 7.2
param([switch]$EditorOnly, [switch]$Offline)
. "$PSScriptRoot/common.ps1"
if ((!$IsWindows -and !$IsLinux) -or [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString() -ne 'X64') {
    throw 'Setup targets Windows or Linux x86-64.'
}
$base = "https://github.com/godotengine/godot-builds/releases/download/$Tag"
$ProgressPreference = 'SilentlyContinue'

function Get-ReleaseFile([string]$Name) {
    $out = Join-Path $ToolsDir $Name
    if (!(Test-Path -LiteralPath $out)) {
        if ($Offline) { throw "Offline setup needs $out" }
        Write-Host "Fetching $Name"
        Invoke-WebRequest -Uri "$base/$Name" -OutFile "$out.partial" -TimeoutSec 1200
        Move-Item -LiteralPath "$out.partial" -Destination $out
    }
    return $out
}

function Expand-GodotFiles([string]$Archive, [string[]]$Entries, [string]$Destination) {
    $sums = Get-ReleaseFile 'SHA512-SUMS.txt'
    $pattern = '^([0-9a-fA-F]{128})\s+\*?(?:\./)?' + [regex]::Escape($Archive) + '$'
    $match = Select-String -LiteralPath $sums -Pattern $pattern | Select-Object -First 1
    if (!$match) { throw "Missing checksum for $Archive" }
    $file = Get-ReleaseFile $Archive
    if ((Get-FileHash -LiteralPath $file -Algorithm SHA512).Hash -ne $match.Matches[0].Groups[1].Value) {
        throw "SHA-512 mismatch for $Archive"
    }
    $zip = [IO.Compression.ZipFile]::OpenRead($file)
    try {
        New-Item -ItemType Directory -Force -Path $Destination | Out-Null
        foreach ($item in $Entries) {
            $entry = $zip.GetEntry($item)
            if (!$entry) { throw "$item is missing from $Archive" }
            $target = Join-Path $Destination $entry.Name
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $target, $true)
        }
    } finally { $zip.Dispose() }
}

if (!(Test-Path $Editor) -or ($IsWindows -and !(Test-Path "$ToolsDir/$($Stem)_win64.exe"))) {
    if ($IsWindows) {
        Expand-GodotFiles "$($Stem)_win64.exe.zip" @($EditorName, "$($Stem)_win64.exe") $ToolsDir
    } else {
        Expand-GodotFiles "$EditorName.zip" @($EditorName) $ToolsDir
        & chmod +x $Editor
        if ($LASTEXITCODE) { throw 'Could not mark Godot executable' }
    }
}
if (!(Test-Path "$ToolsDir/_sc_")) { New-Item -ItemType File -Path "$ToolsDir/_sc_" | Out-Null }
Invoke-GodotCheck 'editor-version' @('--headless','--version') -Marker "$Version.stable.official."
if ($EditorOnly) { return }
$files = @('windows_release_x86_64.exe', 'windows_debug_x86_64.exe')
if (@($files | Where-Object { !(Test-Path "$Templates/$_") }).Count) {
    Expand-GodotFiles "$($Stem)_export_templates.tpz" @($files | ForEach-Object { "templates/$_" }) $Templates
}
Write-Host "Windows templates ready in $Templates"
