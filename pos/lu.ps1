$ErrorActionPreference='Continue'
$d='C:\drawbread\lobby_tv'; $r="$d\u_result.txt"; $o=@()
$o+='update '+(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
[Net.ServicePointManager]::SecurityProtocol=3072
$wc=New-Object Net.WebClient
try { $wc.DownloadFile('https://lee1812-oss.github.io/pos/lobby_tv5.ps1?t='+[DateTime]::Now.Ticks,"$d\lobby_tv_new.ps1"); $o+='download ok '+(Get-Item "$d\lobby_tv_new.ps1").Length } catch { $o+='download FAIL '+$_.Exception.Message }
$nb=(Get-Item "$d\lobby_tv_new.ps1").Length
if ($nb -gt 10000) {
  Copy-Item "$d\lobby_tv.ps1" "$d\lobby_tv_v004_backup.ps1" -Force
  Get-WmiObject Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*lobby_tv.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force; $o+='old helper stopped' }
  Start-Sleep 1; Copy-Item "$d\lobby_tv_new.ps1" "$d\lobby_tv.ps1" -Force
  $v=Join-Path ([Environment]::GetFolderPath('Startup')) 'drawbread_lobby_tv.vbs'
  Start-Process wscript.exe -ArgumentList ('"'+$v+'"'); Start-Sleep 6
  $o+='helper running '+@(Get-WmiObject Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*lobby_tv.ps1*' }).Count
  $o+=(Get-Content "$d\lobby_tv.ps1" -TotalCount 1)
}
$o+='--- health task before'
$o+=(schtasks /query /tn DrawbreadHealth7 /v /fo LIST | Select-String 'Schedule Type|Days|Start Time|Task To Run|Next Run|Status|일정|요일|시작 시간|다음 실행')
schtasks /create /tn DrawbreadHealth7 /tr "wscript.exe C:\drawbread\health7.vbs" /sc weekly /d MON,TUE,WED,THU,FRI /st 07:00 /it /f 2>&1 | ForEach-Object { $o+=('create: '+$_) }
$o+='--- health task after'
$o+=(schtasks /query /tn DrawbreadHealth7 /v /fo LIST | Select-String 'Schedule Type|Days|Start Time|Task To Run|Next Run|Status|일정|요일|시작 시간|다음 실행')
$o+='--- other tasks'
$o+=(schtasks /query /fo csv | Select-String -Pattern 'Drawbread|drawbread|Kiosk|Health|Bang|Lobby' )
$o | Out-File $r -Encoding UTF8
notepad.exe $r
