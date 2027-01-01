@echo off
setlocal
title Astra TW v2
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -File "%~dp0Live.ps1" -Vision %*
if errorlevel 1 (
  pause
  exit /b 1
)
endlocal
