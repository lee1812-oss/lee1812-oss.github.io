$ErrorActionPreference='Continue'; $o=@()
New-Item -ItemType Directory -Force C:\drawbread | Out-Null
[Net.ServicePointManager]::SecurityProtocol=3072
(New-Object Net.WebClient).DownloadFile('https://lee1812-oss.github.io/pos/wk_off.ps1?t='+[DateTime]::Now.Ticks,'C:\drawbread\wk_off.ps1')
$o+=('파일 '+(Get-Item C:\drawbread\wk_off.ps1).Length+' bytes')
$q=[char]34
[IO.File]::WriteAllText('C:\drawbread\wk_off.vbs',('CreateObject('+$q+'WScript.Shell'+$q+').Run '+$q+'powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File C:\drawbread\wk_off.ps1'+$q+', 0, False'+[char]13+[char]10),[Text.Encoding]::ASCII)
$a=@('/create','/tn','DrawbreadWeekendScreenOff','/tr','wscript.exe C:\drawbread\wk_off.vbs','/sc','weekly','/d','SAT,SUN','/st','00:00','/ri','10','/du','24:00','/it','/f')
& schtasks.exe $a 2>&1 | ForEach-Object { $o+=$_ }
$o+=(schtasks /query /tn DrawbreadWeekendScreenOff /fo LIST | Select-String 'Next|다음')
$o+=($env:COMPUTERNAME)
$w=New-Object -ComObject WScript.Shell; $null=$w.Popup(($o -join [char]10)+[char]10+[char]10+'15초 뒤 화면을 끕니다 (마우스를 움직이면 켜져요)',15,'주말 화면 끄기 설치',64)
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\drawbread\wk_off.ps1 -Now
