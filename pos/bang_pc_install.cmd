@echo off
title Drawbread broadcast PC install v005
where powershell >nul 2>&1 || (echo PowerShell not found. & pause & exit /b)
powershell -NoProfile -ExecutionPolicy Bypass -Command "[Net.ServicePointManager]::SecurityProtocol=3072; iex ((New-Object Net.WebClient).DownloadString('https://lee1812-oss.github.io/pos/bang_pc/i.ps1?'+(Get-Date).Ticks))"
exit /b
