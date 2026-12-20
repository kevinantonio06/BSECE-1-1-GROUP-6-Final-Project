@echo off
setlocal
title CMPE Demo Launcher
set "HERE=%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%HERE%launcher.ps1" %*
if errorlevel 1 (
  echo.
  echo Launcher exited with an error. Window kept open for reading.
  pause
)
endlocal
