@echo off
setlocal
title Astra TW v2
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -File "%~dp0Astra.ps1" %*
if errorlevel 1 (
  pause
  exit /b 1
)
endlocal
