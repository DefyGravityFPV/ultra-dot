@echo off
setlocal
set "ULTRADOT_LAUNCH_DIRECTORY=%CD%"
pushd "%SystemRoot%" >nul || exit /b 1
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy.ps1" -Eject %*
set "ULTRADOT_EXIT_CODE=%errorlevel%"
popd >nul 2>&1
exit /b %ULTRADOT_EXIT_CODE%
