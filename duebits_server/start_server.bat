@echo off
title DUEBITS Auth Server + Ngrok
echo.
echo ========================================
echo   DUEBITS Auth Server - Starting...
echo ========================================
echo.

:: Kill any existing instances & free port 8642
taskkill /f /im duebits_server.exe >nul 2>&1
taskkill /f /im ngrok.exe >nul 2>&1
powershell -NoProfile -Command "Get-NetTCPConnection -LocalPort 8642 -ErrorAction SilentlyContinue | Select-Object -ExpandProperty OwningProcess | ForEach-Object { Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue }" >nul 2>&1
timeout /t 1 /nobreak >nul

:: Copy latest APK if available
if exist "%~dp0..\duebits_phone\build\app\outputs\flutter-apk\app-release.apk" (
    copy /Y "%~dp0..\duebits_phone\build\app\outputs\flutter-apk\app-release.apk" "%~dp0bin\duebits_phone.apk" >nul
    echo   APK copied to server folder.
)

:: Start the auth server
start /B "" "%~dp0bin\duebits_server.exe"
timeout /t 2 /nobreak >nul

:: Start ngrok (set NGROK_DOMAIN env var if using a static domain)
echo Starting ngrok tunnel...
if defined NGROK_DOMAIN (
    start "" ngrok http 8642 --domain=%NGROK_DOMAIN%
) else (
    start "" ngrok http 8642
)
timeout /t 3 /nobreak >nul

echo.
echo ========================================
echo   Server:  http://localhost:8642
if defined NGROK_DOMAIN echo   Public:  https://%NGROK_DOMAIN%
echo ========================================
echo.
echo Press any key to stop the server...
pause >nul

:: Cleanup
taskkill /f /im duebits_server.exe >nul 2>&1
taskkill /f /im ngrok.exe >nul 2>&1
echo Stopped.
