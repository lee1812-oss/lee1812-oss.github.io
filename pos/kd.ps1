# 키오스크 점검(읽기만) v001 · 2026-12-14 조조 — 바로가기·시작프로그램·예약작업·크롬 프로필 목록을 메모장에 띄움
$ErrorActionPreference = 'SilentlyContinue'
$o = New-Object System.Collections.Generic.List[string]
function A($s) { $o.Add([string]$s) }
$sh = New-Object -ComObject WScript.Shell
function L($dir, $title) {
  A "== $title ($dir)"
  Get-ChildItem $dir -Force | ForEach-Object {
    if ($_.Extension -eq '.lnk') { $l = $sh.CreateShortcut($_.FullName); A ("  " + $_.Name + " => " + $l.TargetPath + " " + $l.Arguments) }
    elseif ($_.Extension -eq '.url') { A ("  " + $_.Name + " => " + ((Get-Content $_.FullName | Where-Object { $_ -like 'URL=*' }) -join ' ')) }
    else { A ("  " + $_.Name) }
  }
}
A ("PC " + $env:COMPUTERNAME + " user " + $env:USERNAME + " " + (Get-Date -Format 'yyyy-MM-dd HH:mm'))
L ([Environment]::GetFolderPath('Desktop')) '바탕화면'
L ([Environment]::GetFolderPath('CommonDesktopDirectory')) '공용 바탕화면'
L ([Environment]::GetFolderPath('Startup')) '시작프로그램'
L ([Environment]::GetFolderPath('CommonStartup')) '공용 시작프로그램'
L "$env:APPDATA\Microsoft\Internet Explorer\Quick Launch\User Pinned\TaskBar" '작업표시줄 고정'
A '== 예약 작업(Microsoft 제외)'
Get-ScheduledTask | Where-Object { $_.TaskPath -notlike '\Microsoft*' } | ForEach-Object {
  $a = ($_.Actions | ForEach-Object { $_.Execute + ' ' + $_.Arguments }) -join ' ; '
  A ("  " + $_.TaskName + " [" + $_.State + "] " + $a)
}
A '== 레지스트리 Run'
foreach ($k in 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Run') {
  $p = Get-ItemProperty $k; if ($p) { $p.PSObject.Properties | Where-Object { $_.Name -notlike 'PS*' } | ForEach-Object { A ("  " + $_.Name + " => " + $_.Value) } }
}
A '== 크롬 프로필'
$ls = "$env:LOCALAPPDATA\Google\Chrome\User Data\Local State"
try { $j = Get-Content $ls -Raw -Encoding UTF8 | ConvertFrom-Json; $j.profile.info_cache.PSObject.Properties | ForEach-Object { A ("  " + $_.Name + " = " + $_.Value.name + " / " + $_.Value.user_name) }; A ("  last_used=" + $j.profile.last_used + " picker=" + $j.profile.picker_shown) } catch { A '  Local State 못 읽음' }
A '== 크롬 웹앱(설치된 앱)'
Get-ChildItem "$env:LOCALAPPDATA\Google\Chrome\User Data" -Directory | Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile*' } | ForEach-Object {
  $pd = $_.Name; Get-ChildItem "$($_.FullName)\Web Applications\Manifest Resources" -Directory | ForEach-Object { A ("  " + $pd + " app " + $_.Name) }
}
A '== 지금 실행 중인 크롬'
Get-CimInstance Win32_Process -Filter "Name='chrome.exe'" | Where-Object { $_.CommandLine -notlike '*--type=*' } | ForEach-Object { A ("  " + $_.CommandLine) }
A '== C:\drawbread, C:\drawbread_print'
foreach ($d in 'C:\drawbread', 'C:\drawbread_print', 'C:\fzcam') { if (Test-Path $d) { A ("  [" + $d + "] " + ((Get-ChildItem $d -Name) -join ', ')) } else { A ("  [" + $d + "] 없음") } }
A '== 최근 크롬 종료/오류(응용 프로그램 로그 3시간)'
Get-WinEvent -FilterHashtable @{LogName='Application'; StartTime=(Get-Date).AddHours(-3)} -MaxEvents 300 | Where-Object { $_.Message -like '*chrome*' } | Select-Object -First 8 | ForEach-Object { A ("  " + $_.TimeCreated.ToString('HH:mm:ss') + " " + $_.Id + " " + ($_.Message -split "`n")[0]) }
A '== 시스템 로그 USB/전원(3시간)'
Get-WinEvent -FilterHashtable @{LogName='System'; StartTime=(Get-Date).AddHours(-3)} -MaxEvents 200 | Where-Object { $_.Id -in 1074,6008,41,42,1,107 } | Select-Object -First 8 | ForEach-Object { A ("  " + $_.TimeCreated.ToString('HH:mm:ss') + " " + $_.Id + " " + ($_.Message -split "`n")[0]) }
$f = 'C:\drawbread\kiosk_diag.txt'; New-Item -ItemType Directory -Force 'C:\drawbread' | Out-Null
$o | Set-Content -Path $f -Encoding UTF8
Start-Process notepad $f
