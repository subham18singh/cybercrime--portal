@echo off
setlocal enabledelayedexpansion
title CyberShield AI - Command Center
echo ========================================================
echo        STARTING CYBERSHIELD AI PORTAL
echo ========================================================
echo.

:: 1. Check if Node.js is installed
where node >nul 2>nul
if %errorlevel% neq 0 (
    echo [ERROR] Node.js is NOT installed on this computer!
    echo Please install Node.js (v18+) from: https://nodejs.org/
    echo.
    pause
    exit /b 1
)

:: 2. Check if npm is installed
where npm >nul 2>nul
if %errorlevel% neq 0 (
    echo [ERROR] npm is NOT installed or not in PATH!
    echo.
    pause
    exit /b 1
)

:: 3. Setup backend environment if missing
if not exist "%~dp0backend\.env.local" (
    if exist "%~dp0backend\.env.example" (
        echo [INFO] Creating backend\.env.local from template...
        copy "%~dp0backend\.env.example" "%~dp0backend\.env.local" >nul
    )
)

:: 4. Auto-install dependencies if fresh clone (node_modules missing)
if not exist "%~dp0backend\node_modules\" (
    echo [SETUP] Fresh clone detected: Installing backend dependencies...
    echo This may take 1-2 minutes on first run. Please wait...
    cd /d "%~dp0backend"
    call npm install
    cd /d "%~dp0"
    echo [OK] Backend dependencies installed!
    echo.
)

if not exist "%~dp0frontend\node_modules\" (
    echo [SETUP] Fresh clone detected: Installing frontend dependencies...
    echo This may take 1-2 minutes on first run. Please wait...
    cd /d "%~dp0frontend"
    call npm install
    cd /d "%~dp0"
    echo [OK] Frontend dependencies installed!
    echo.
)

echo 1. Launching Backend API Server (Port 3000)...
start "CyberShield Backend (Port 3000)" cmd /k "cd /d %~dp0backend && npm run dev"

echo 2. Launching Frontend UI (Port 5173)...
start "CyberShield Frontend (Port 5173)" cmd /k "cd /d %~dp0frontend && npm run dev"

echo.
echo 3. Waiting for servers to initialize...
timeout /t 5 >nul

echo 4. Opening CyberShield AI in your browser...
start http://localhost:5173

echo.
echo ========================================================
echo  CyberShield AI is now running!
echo  - Frontend: http://localhost:5173
echo  - Backend:  http://localhost:3000
echo.
echo  Keep the two opened terminal windows active.
echo ========================================================

