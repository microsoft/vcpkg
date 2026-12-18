@echo off
where.exe pwsh.exe >nul 2>&1
if errorlevel 1 goto :pwsh_not_found

pwsh.exe -NoProfile -ExecutionPolicy Bypass "& {& \"%~dp0scripts\bootstrap.ps1\" %*}"
exit /b %errorlevel%

:pwsh_not_found
echo PowerShell 7 or later is required to bootstrap vcpkg. Install it and ensure pwsh.exe is on PATH. 1>&2
exit /b 1
