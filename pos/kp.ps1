# kiosk profile switch v001 (2026-12-14) - Default(personal) -> Profile 1 (Draw Bread)
param([string]$Step = 'prep')
$ErrorActionPreference = 'Continue'
$D = 'C:\drawbread_print'; $B = 'C:\drawbread\backup_profile_20261214'; $out = "C:\drawbread\profile_switch_$Step.txt"
$o = New-Object System.Collections.Generic.List[string]; function A($s) { $o.Add([string]$s) }
$P1 = '--profile-directory="Profile 1"'
$HEALTH = 'dclbjkfbnibofmdhmhkkjhkigphonhgg'
$CAM = 'https://lee1812-oss.github.io/drawbread/freezer/cam.html'
$BANG = 'https://lee1812-oss.github.io/pos/bang.html'
$chrome = 'C:\Program Files\Google\Chrome\Application\chrome.exe'
$bom = New-Object Text.UTF8Encoding($true)
$dirs = @([Environment]::GetFolderPath('Desktop'), "$env:PUBLIC\Desktop", [Environment]::GetFolderPath('Startup'), "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar")
$LS = "$env:LOCALAPPDATA\Google\Chrome\User Data\Local State"
A ("step $Step  " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'))
if ($Step -eq 'prep') {
  New-Item -ItemType Directory -Force $B | Out-Null
  if (-not (Test-Path "$B\done_prep.txt")) {
    Copy-Item "$D\*.ps1", "$D\*.json", "$D\*.vbs" $B -Force
    $i = 0; foreach ($d in $dirs) { $i++; $bd = "$B\lnk$i"; New-Item -ItemType Directory -Force $bd | Out-Null; Copy-Item "$d\*.lnk" $bd -Force; A "backup $d -> $bd" }
    Copy-Item $LS "$B\Local State" -Force
    Set-Content "$B\done_prep.txt" 'ok'
  } else { A 'backup already exists (kept first backup)' }
  $f = "$D\field_app_start.ps1"; $t = [IO.File]::ReadAllText($f); $t2 = $t.Replace('--profile-directory=Default --app=', '--profile-directory="Profile 1" --app=')
  if ($t2 -ne $t) { [IO.File]::WriteAllText($f, $t2, $bom); A 'field_app_start.ps1 -> Profile 1' } else { A 'field_app_start.ps1 unchanged' }
  $f = "$D\tv_config.json"; if (Test-Path $f) { $t = [IO.File]::ReadAllText($f); $t2 = [regex]::Replace($t, '"profile"(\s*):(\s*)"Default"', '"profile"$1:$2"Profile 1"'); if ($t2 -ne $t) { [IO.File]::WriteAllText($f, $t2, (New-Object Text.UTF8Encoding($false))); A 'tv_config.json -> Profile 1' } else { A ('tv_config.json unchanged: ' + ($t -replace '\s+', ' ')) } }
  $sh = New-Object -ComObject WScript.Shell
  foreach ($d in $dirs) { Get-ChildItem $d -Filter *.lnk | ForEach-Object {
    $l = $sh.CreateShortcut($_.FullName); $a = [string]$l.Arguments
    if ($l.TargetPath -notmatch 'chrome(_proxy)?\.exe$') { return }
    $na = $a
    if ($a -match "app-id=$HEALTH") { $na = "$P1 --app=https://lee1812-oss.github.io/health/" }
    elseif ($a -match '--profile-directory=("Default"|Default)') { $na = $a -replace '--profile-directory=("Default"|Default)', $P1 }
    elseif ($a -match 'bang\.html' -and $a -notmatch 'profile-directory') { $na = "$P1 $a" }
    if ($na -ne $a) { $l.Arguments = $na; $l.Save(); A ("CHANGED " + $_.FullName); A ("   from: " + $a); A ("   to:   " + $na) }
  } }
  Invoke-WebRequest 'https://lee1812-oss.github.io/pos/wd.ps1' -UseBasicParsing -OutFile "$D\watchdog.ps1"
  $vb = 'CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File ""C:\drawbread_print\watchdog.ps1""", 0, False'
  Set-Content ([Environment]::GetFolderPath('Startup') + '\drawbread_watchdog.vbs') $vb -Encoding ASCII
  A ('watchdog installed: ' + (Get-Item "$D\watchdog.ps1").Length + ' bytes, startup vbs added')
}
if ($Step -eq 'switch') {
  $br = Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" | Where-Object { $_.CommandLine -notmatch '--type=' -and $_.CommandLine -notmatch '--user-data-dir' }
  foreach ($p in $br) { A ('close chrome pid ' + $p.ProcessId); & taskkill.exe /pid $p.ProcessId | Out-Null }
  for ($i = 0; $i -lt 20; $i++) { Start-Sleep -Seconds 1; $left = Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" | Where-Object { $_.CommandLine -notmatch '--type=' -and $_.CommandLine -notmatch '--user-data-dir' }; if (-not $left) { break } }
  if ($left) { foreach ($p in $left) { & taskkill.exe /f /t /pid $p.ProcessId | Out-Null; A ('force close ' + $p.ProcessId) } ; Start-Sleep -Seconds 3 }
  $t = [IO.File]::ReadAllText($LS); $t2 = $t.Replace('"last_used":"Default"', '"last_used":"Profile 1"')
  if ($t2 -ne $t) { [IO.File]::WriteAllText($LS, $t2, (New-Object Text.UTF8Encoding($false))); A 'Local State last_used -> Profile 1' } else { A 'Local State last_used unchanged' }
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'tv_mirror\.ps1' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; A 'tv_mirror stopped' }
  Start-Process -FilePath $chrome -ArgumentList ($P1 + ' --autoplay-policy=no-user-gesture-required --new-window ' + $BANG); Start-Sleep -Seconds 6
  Add-Type -AssemblyName System.Windows.Forms
  $pt = [System.Windows.Forms.Screen]::AllScreens | Where-Object { $_.Bounds.Height -gt $_.Bounds.Width } | Select-Object -First 1; if (-not $pt) { $pt = [System.Windows.Forms.Screen]::PrimaryScreen }
  Start-Process -FilePath $chrome -ArgumentList ($P1 + ' --app=' + $CAM + ' --window-position=' + $pt.Bounds.X + ',' + $pt.Bounds.Y + ' --window-size=900,1400'); Start-Sleep -Seconds 6
  $st = [Environment]::GetFolderPath('Startup')
  Start-Process wscript.exe ('"' + $st + '\drawbread_tv_mirror.vbs"'); A 'tv_mirror restarted'
  Start-Process powershell.exe -WindowStyle Hidden -ArgumentList ('-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "' + $D + '\field_app_start.ps1" -Delay 3'); A 'field app start'
  if (-not (Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'watchdog\.ps1' })) { Start-Process wscript.exe ('"' + $st + '\drawbread_watchdog.vbs"'); A 'watchdog started' }
}
if ($Step -eq 'undo') {
  Copy-Item "$B\*.ps1", "$B\*.json" $D -Force
  $i = 0; foreach ($d in $dirs) { $i++; Copy-Item "$B\lnk$i\*.lnk" $d -Force }
  Remove-Item ([Environment]::GetFolderPath('Startup') + '\drawbread_watchdog.vbs') -Force
  New-Item "$D\watchdog_off.txt" -ItemType File -Force | Out-Null
  A 'restored from backup (Local State: close Chrome then copy manually if needed)'
}
$o | Set-Content -Path $out -Encoding UTF8
if ($Step -ne 'switch') { Start-Process notepad $out }
