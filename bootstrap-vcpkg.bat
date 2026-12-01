@echo off
where.exe pwsh.exe >nul 2>&1
if errorlevel 1 goto :use_windows_powershell

pwsh.exe -NoProfile -ExecutionPolicy Bypass "& {& \"%~dp0scripts\bootstrap.ps1\" %*}"
exit /b %errorlevel%

:use_windows_powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass "& {& \"%~dp0scripts\bootstrap.ps1\" %*}"
exit /b %errorlevel%
