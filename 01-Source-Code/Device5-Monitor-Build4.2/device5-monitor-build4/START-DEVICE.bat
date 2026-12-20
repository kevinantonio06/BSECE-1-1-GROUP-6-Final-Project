@echo off
setlocal
cd /d "%~dp0"
where docker >nul 2>nul
if errorlevel 1 (
  echo Docker CLI not found. Install Docker Desktop and try again.
  pause
  exit /b 1
)
docker info >nul 2>nul
if not errorlevel 1 goto :ready
echo Docker Desktop is not running. Starting it...
if exist "%LOCALAPPDATA%\Programs\DockerDesktop\Docker Desktop.exe" start "" "%LOCALAPPDATA%\Programs\DockerDesktop\Docker Desktop.exe"
if exist "C:\Program Files\Docker\Docker\Docker Desktop.exe" start "" "C:\Program Files\Docker\Docker\Docker Desktop.exe"
set /a tries=0
:wait
timeout /t 3 /nobreak >nul
docker info >nul 2>nul
if not errorlevel 1 goto :ready
set /a tries+=1
if %tries% LSS 40 goto :wait
echo Docker did not become ready in time.
pause
exit /b 1
:ready
echo Starting this device...
docker compose up -d --build
if errorlevel 1 (
  echo.
  echo docker compose failed. Read the error above.
  echo If a port is already used by an old container, stop that container first on its own folder with docker compose down, then run this file again.
  pause
  exit /b 1
)
start "" http://localhost:3000
echo.
echo Device is running at http://localhost:3000
timeout /t 4 >nul
endlocal
