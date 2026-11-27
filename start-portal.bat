@echo off
setlocal EnableExtensions
title CyberShield AI - Command Center
cd /d "%~dp0"

echo ========================================================
echo        STARTING CYBERSHIELD AI PORTAL
echo ========================================================
echo.

rem ---- 1. Check Node.js and npm -------------------------------------------
where node >nul 2>nul
if errorlevel 1 goto :no_node
where npm >nul 2>nul
if errorlevel 1 goto :no_npm
goto :node_ok

:no_node
echo [ERROR] Node.js is NOT installed on this computer.
echo         Install Node.js v18 or newer from https://nodejs.org/
echo         then close this window and run start-portal.bat again.
echo.
pause
exit /b 1

:no_npm
echo [ERROR] npm was not found in PATH. Reinstall Node.js from https://nodejs.org/
echo.
pause
exit /b 1

:node_ok
for /f "delims=" %%v in ('node -v') do echo [OK] Node.js %%v detected
echo.

rem ---- 2. Backend environment file ----------------------------------------
if exist "backend\.env.local" goto :env_ok
if exist "backend\.env" goto :env_ok
if not exist "backend\.env.example" goto :env_ok
echo [INFO] Creating backend\.env.local from template...
copy "backend\.env.example" "backend\.env.local" >nul
:env_ok

rem ---- 3. Remove stale build cache from a different Next.js version -------
rem (a backend\.next\dev folder comes from Next.js 15/16; this project uses 14)
if exist "backend\.next\dev" (
    echo [INFO] Removing stale backend\.next cache...
    rmdir /s /q "backend\.next"
)

rem ---- 4. Install dependencies if missing ---------------------------------
if exist "backend\node_modules\next\package.json" goto :backend_deps_ok
echo [SETUP] Installing backend dependencies - this can take a few minutes...
pushd "backend"
call npm install
if errorlevel 1 goto :install_failed
popd
echo [OK] Backend dependencies installed.
echo.
:backend_deps_ok

if exist "frontend\node_modules\vite\package.json" goto :frontend_deps_ok
echo [SETUP] Installing frontend dependencies - this can take a few minutes...
pushd "frontend"
call npm install
if errorlevel 1 goto :install_failed
popd
echo [OK] Frontend dependencies installed.
echo.
:frontend_deps_ok
goto :ports

:install_failed
popd
echo.
echo [ERROR] npm install failed. Check your internet connection and the
echo         error message above, then run start-portal.bat again.
echo.
pause
exit /b 1

rem ---- 5. Warn if ports are already taken ---------------------------------
:ports
netstat -ano | findstr /R /C:":3000 .*LISTENING" >nul 2>nul
if not errorlevel 1 echo [WARN] Port 3000 is already in use - close the old backend window first.
netstat -ano | findstr /R /C:":5173 .*LISTENING" >nul 2>nul
if not errorlevel 1 echo [WARN] Port 5173 is already in use - close the old frontend window first.

rem ---- 6. Launch both servers ---------------------------------------------
echo 1. Launching Backend API Server on port 3000...
start "CyberShield Backend (Port 3000)" /d "%~dp0backend" cmd /k npm run dev

echo 2. Launching Frontend UI on port 5173...
start "CyberShield Frontend (Port 5173)" /d "%~dp0frontend" cmd /k npm run dev

echo.
echo 3. Waiting for servers to initialize...
timeout /t 8 /nobreak >nul

echo 4. Opening CyberShield AI in your browser...
start "" "http://localhost:5173"

echo.
echo ========================================================
echo  CyberShield AI is now running!
echo  - Frontend: http://localhost:5173
echo  - Backend:  http://localhost:3000/api/health
echo.
echo  Keep the two opened terminal windows active.
echo  To stop the portal, close those two windows.
echo ========================================================
echo.
pause
endlocal