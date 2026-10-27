@echo off
title PulseOps Flutter Live Launcher
chcp 65001 >nul
cls

setlocal enabledelayedexpansion
set ROOT=%~dp0
set RT=%ROOT%.runtime
set PGDATA=%RT%\pgdata
set PGBIN=%RT%\pgsql\bin
set BACKEND=%ROOT%backend

echo ========================================================
echo       PulseOps Flutter - Live Cloud Launcher
echo ========================================================
echo.

echo [1/3] Checking PostgreSQL Database on port 5433...
tasklist /fi "imagename eq postgres.exe" 2>nul | findstr /i "postgres.exe" >nul
if errorlevel 1 (
    if exist "%PGDATA%\postmaster.pid" (
        echo [INFO] Removing stale postmaster.pid...
        del /f /q "%PGDATA%\postmaster.pid" >nul 2>&1
    )
)

"%PGBIN%\pg_isready.exe" -p 5433 -U postgres >nul 2>&1
if errorlevel 1 (
    echo [INFO] Starting PostgreSQL engine...
    "%PGBIN%\pg_ctl.exe" -D "%PGDATA%" -o "-p 5433" -l "%RT%\pg.log" start
    
    set /a DB_RETRIES=0
    :wait_db
    ping -n 2 127.0.0.1 >nul
    "%PGBIN%\pg_isready.exe" -p 5433 -U postgres >nul 2>&1
    if errorlevel 1 (
        set /a DB_RETRIES+=1
        if !DB_RETRIES! lss 15 goto wait_db
    ) else (
        echo [OK] PostgreSQL is accepting connections on port 5433.
    )
) else (
    echo [OK] Database is already running on port 5433.
)

echo.
echo [2/3] Checking PulseOps Backend API on port 8001...
netstat -aon | findstr :8001 | findstr LISTENING >nul 2>&1
if errorlevel 1 (
    echo [INFO] Launching FastAPI backend server...
    start "PulseOps Backend Server" /min cmd.exe /k "cd /d %BACKEND% && python -m uvicorn app.main:app --host 127.0.0.1 --port 8001 --timeout-keep-alive 120 --limit-concurrency 200"
    
    set /a BE_RETRIES=0
    :wait_backend
    ping -n 2 127.0.0.1 >nul
    netstat -aon | findstr :8001 | findstr LISTENING >nul 2>&1
    if errorlevel 1 (
        set /a BE_RETRIES+=1
        if !BE_RETRIES! lss 10 goto wait_backend
    ) else (
        echo [OK] Backend server is listening on http://127.0.0.1:8001
    )
) else (
    echo [OK] Backend is already running on port 8001.
)

echo.
echo [3/3] Starting Cloudflare Public Tunnel for Flutter Live (HTTP/2 Stable Mode)...
echo ========================================================
echo [*] Initializing Anti-Drop Connection to Cloudflare Edge...
echo.

cd /d %ROOT%
if exist "%ROOT%cloudflared.exe" (
    python -u "%ROOT%tunnel_launcher.py"
) else (
    echo [ERROR] cloudflared.exe not found in %ROOT%!
    pause
)
