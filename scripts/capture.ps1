#requires -Version 7.2
. "$PSScriptRoot/common.ps1"
$xvfb = Get-Command xvfb-run -ErrorAction SilentlyContinue
if (!$IsLinux -or !$xvfb) { throw 'BLOCKED: Linux with xvfb-run and Mesa software GL required. No capture taken.' }
New-Item -ItemType Directory -Path "$Root/qa" -Force | Out-Null
$started = [DateTime]::UtcNow
$env:LIBGL_ALWAYS_SOFTWARE='1'
Invoke-GodotCheck 'virtual-display' @('-a','-s','-screen 0 1280x720x24',$Editor,'--path',$Root,
    '--display-driver','x11','--rendering-driver','opengl3','--audio-driver','Dummy',
    '--resolution','960x540','--quit-after','180','--','--capture') -Binary $xvfb.Source -Marker 'SUNSCAR_BOOT_OK'
if ((Get-Item "$Root/qa/m13.png").LastWriteTimeUtc -lt $started) { throw 'No new image produced' }
