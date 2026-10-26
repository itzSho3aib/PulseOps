@echo off
title PulseOps Flutter App (Windows Desktop)
chcp 65001 >nul
cls

setlocal enabledelayedexpansion
set ROOT=%~dp0
set RT=%ROOT%.runtime
set PGDATA=%RT%\pgdata
set PGBIN=%RT%\pgsql\bin
set BACKEND=%ROOT%backend

echo ========================================================
echo       PulseOps Flutter Desktop Launcher
echo ========================================================
echo.

echo [1/3] Checking PostgreSQL Database on port 5433...
tasklist /fi "imagename eq postgres.exe" 2>nul | findstr /i "postgres.exe" >nul
if errorlevel 1 (
    if exist "%PGDATA%\postmaster.pid" (
        del /f /q "%PGDATA%\postmaster.pid" >nul 2>&1
    )
)
"%PGBIN%\pg_isready.exe" -p 5433 -U postgres >nul 2>&1
if errorlevel 1 (
    echo [INFO] Starting PostgreSQL engine...
    "%PGBIN%\pg_ctl.exe" -D "%PGDATA%" -o "-p 5433" -l "%RT%\pg.log" start
    timeout /t 2 >nul
    echo [OK] PostgreSQL started on port 5433.
) else (
    echo [OK] PostgreSQL is already running on port 5433.
)

echo.
echo [2/3] Checking PulseOps Backend API on port 8001...
netstat -aon | findstr :8001 | findstr LISTENING >nul 2>&1
if errorlevel 1 (
    echo [INFO] Launching FastAPI backend server...
    start "PulseOps Backend Server" /min cmd.exe /k "cd /d %BACKEND% && python -m uvicorn app.main:app --host 127.0.0.1 --port 8001 --reload"
    timeout /t 3 >nul
    echo [OK] Backend server launched at http://127.0.0.1:8001
) else (
    echo [OK] Backend is already running on http://127.0.0.1:8001
)

echo.
echo [3/3] Launching PulseOps Flutter App (Windows Desktop)...
cd /d %ROOT%
flutter run -d windows
