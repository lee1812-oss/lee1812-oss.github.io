# kiosk diag2 v001 read-only (2026-12-14)
$ErrorActionPreference = 'SilentlyContinue'
$o = New-Object System.Collections.Generic.List[string]
function A($s) { $o.Add([string]$s) }
$st = [Environment]::GetFolderPath('Startup')
Get-ChildItem $st -Filter *.vbs | ForEach-Object { A ('== ' + $_.Name); Get-Content $_.FullName | ForEach-Object { A ('  ' + $_) } }
A '== kiosk_screen.ps1 chrome lines'
Select-String -Path "$env:LOCALAPPDATA\KioskScreen\kiosk_screen.ps1" -Pattern 'chrome|profile|http' | ForEach-Object { A ('  ' + $_.LineNumber + ': ' + $_.Line.Trim()) }
foreach ($f in 'field_app_start.log','tv_mirror.log','portrait_keep.log','restart_0530.log','screen_push.log','bang_restart.log') {
  $p = "C:\drawbread_print\$f"; if (Test-Path $p) { A ('== tail ' + $f); Get-Content $p -Tail 12 | ForEach-Object { A ('  ' + $_) } }
}
A '== drawbread_print ps1 with chrome'
Get-ChildItem C:\drawbread_print -Filter *.ps1 | ForEach-Object { $n=$_.Name; Select-String -Path $_.FullName -Pattern 'profile-directory|user-data-dir|--app=' | Select-Object -First 3 | ForEach-Object { A ('  ' + $n + ':' + $_.LineNumber + ' ' + $_.Line.Trim()) } }
A '== C:\fzcam Local State'
try { $j = Get-Content 'C:\fzcam\Local State' -Raw | ConvertFrom-Json; $j.profile.info_cache.PSObject.Properties | ForEach-Object { A ('  ' + $_.Name + ' = ' + $_.Value.name + ' / ' + $_.Value.user_name) } } catch { A '  none' }
A ('  fzcam LocalStorage files: ' + ((Get-ChildItem 'C:\fzcam\Default\Local Storage\leveldb' -Name) -join ', '))
A ('  fzcam folder time: ' + (Get-Item 'C:\fzcam').LastWriteTime)
$f = 'C:\drawbread\kiosk_diag2.txt'; $o | Set-Content -Path $f -Encoding UTF8; Start-Process notepad $f
