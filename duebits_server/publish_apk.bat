@echo off
title DUEBITS - Publish Phone (APK) Update
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0publish_apk.ps1"
if %ERRORLEVEL% neq 0 (
    echo.
    echo Publishing failed with error code %ERRORLEVEL%.
    pause
    exit /b %ERRORLEVEL%
)
pause
