@echo off
setlocal
set "host_arch=%~1"
set "CL="
set "_CL_="
set "LINK="
set "_LINK_="

if not defined VSINSTALLDIR (
    echo VSINSTALLDIR is not set. 1>&2
    exit /b 1
)
call "%VSINSTALLDIR%\Common7\Tools\VsDevCmd.bat" -arch=%host_arch% -host_arch=%host_arch% -no_logo
if errorlevel 1 exit /b 1
if /i not "%VSCMD_ARG_TGT_ARCH%"=="%host_arch%" (
    echo Failed to configure the host MSVC environment. 1>&2
    exit /b 1
)

rem All generators must use the host architecture, including direct calls to cl.
set "Platform=%host_arch%"
set "native_bin=%VCToolsInstallDir%bin\Host%host_arch%\%host_arch%"
set "PATH=%native_bin%;%PATH%"
"%native_bin%\nmake.exe" %2 %3 %4 %5 %6 %7 %8
exit /b %errorlevel%
