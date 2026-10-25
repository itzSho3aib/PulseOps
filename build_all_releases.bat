@echo off
title PulseOps - Build & Update All Releases (EXE, Web, APK)
chcp 65001 >nul
cls

set ROOT=%~dp0

echo ========================================================
echo       PulseOps - Build & Update All Releases
echo       (1) Flutter Web (/app/)
echo       (2) Android Native APK (PulseOps.apk)
echo       (3) Windows Desktop App (PulseOps.exe)
echo ========================================================
echo.

cd /d %ROOT%

echo [1/3] Building Flutter Web Release (/app/)...
call flutter build web --base-href "/app/" --release
if errorlevel 1 (
    echo [ERROR] Flutter Web build failed!
    pause
    exit /b 1
)

echo.
echo [2/3] Building Android Native Release APK...
call flutter build apk --release
if errorlevel 1 (
    echo [ERROR] Android APK build failed!
    pause
    exit /b 1
)

echo.
echo [3/3] Building Windows Desktop Release App...
taskkill /f /im pulseops_flutter.exe 2>nul
taskkill /f /im PulseOps.exe 2>nul
call flutter build windows --release
if errorlevel 1 (
    echo [ERROR] Windows Desktop build failed!
    pause
    exit /b 1
)

echo.
echo [INFO] Syncing all release artifacts (EXE, Web, APK)...
powershell -ExecutionPolicy Bypass -File "%ROOT%update_all_builds.ps1"

echo.
echo ========================================================
echo [OK] All versions (EXE, Web, APK) are built and updated!
echo ========================================================
pause
