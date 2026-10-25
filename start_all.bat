@echo off
title PulseOps Full Stack Launcher (Flutter + Backend + Database)
chcp 65001 >nul
cls

setlocal enabledelayedexpansion
set ROOT=%~dp0
set BACKEND_DIR=%ROOT%backend
set RUNTIME_DIR=%ROOT%.runtime
set FLUTTER_DIR=%ROOT%

echo ========================================================
echo       PulseOps 2026 - Master Ecosystem Launcher
echo ========================================================
echo.

echo [1/3] Checking PostgreSQL Database on port 5433...
"%RUNTIME_DIR%\pgsql\bin\pg_isready.exe" -p 5433 >nul 2>&1
if errorlevel 1 (
    echo [INFO] Starting PostgreSQL engine...
    "%RUNTIME_DIR%\pgsql\bin\pg_ctl.exe" -D "%RUNTIME_DIR%\pgdata" -o "-p 5433" -l "%RUNTIME_DIR%\pg.log" start
    timeout /t 2 >nul
    echo [OK] PostgreSQL started on port 5433.
) else (
    echo [OK] PostgreSQL is already running on port 5433.
)

echo.
echo [2/3] Checking FastAPI Backend on port 8001...
netstat -aon | findstr :8001 | findstr LISTENING >nul 2>&1
if errorlevel 1 (
    echo [INFO] Launching PulseOps FastAPI backend server...
    start "PulseOps Backend Server" cmd /k "cd /d %BACKEND_DIR% && python -m uvicorn app.main:app --host 127.0.0.1 --port 8001 --reload"
    timeout /t 3 >nul
    echo [OK] Backend server launched at http://127.0.0.1:8001
) else (
    echo [OK] Backend is already running on http://127.0.0.1:8001
)

echo.
echo [3/3] Launching PulseOps Flutter App (Windows Desktop)...
cd /d %FLUTTER_DIR%
flutter run -d windows

endlocal
