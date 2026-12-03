$ErrorActionPreference='Stop'
[Net.ServicePointManager]::SecurityProtocol = 3072 -bor 768 -bor 192
$f=Join-Path $env:TEMP 'bang_install.ps1'
(New-Object Net.WebClient).DownloadFile('https://lee1812-oss.github.io/pos/bang_pc/install.ps1?'+(Get-Date).Ticks,$f)
powershell -NoProfile -ExecutionPolicy Bypass -File $f
