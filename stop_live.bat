@echo off
title Stop PulseOps Live
chcp 65001 >nul
cls

setlocal enabledelayedexpansion
set ROOT=%~dp0
set RT=%ROOT%.runtime
set PGDATA=%RT%\pgdata
set PGBIN=%RT%\pgsql\bin

echo ========================================================
echo          Stopping PulseOps Live Services...
echo ========================================================
echo.

echo [1/3] Stopping Cloudflare Tunnel...
taskkill /f /im cloudflared.exe >nul 2>&1

echo [2/3] Stopping Backend Server...
taskkill /f /fi "WINDOWTITLE eq PulseOps Backend Server*" /im cmd.exe >nul 2>&1
for /f "tokens=5" %%a in ('netstat -aon ^| findstr :8001 ^| findstr LISTENING 2^>nul') do taskkill /f /pid %%a >nul 2>&1

echo [3/3] Stopping PostgreSQL Database...
"%PGBIN%\pg_ctl.exe" -D "%PGDATA%" stop -m fast >nul 2>&1
ping -n 3 127.0.0.1 >nul

for /f "tokens=5" %%a in ('netstat -aon ^| findstr :5433 ^| findstr LISTENING 2^>nul') do taskkill /f /pid %%a >nul 2>&1

if exist "%PGDATA%\postmaster.pid" (
    del /f /q "%PGDATA%\postmaster.pid" >nul 2>&1
)

echo.
echo ========================================================
echo [OK] All live services stopped successfully!
echo ========================================================
ping -n 2 127.0.0.1 >nul
