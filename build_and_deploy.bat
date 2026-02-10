@echo off
setlocal enabledelayedexpansion

echo ==========================================
echo   BUILD Y DEPLOY AUTOMATICO - MANA APP
echo ==========================================
echo.

REM CONFIGURACION (CAMBIAR SI ES NECESARIO)
set "SERVER_IP=192.168.0.2"
set "SERVER_PORT=3001"
set "APK_NAME=ManaApp.apk"

cd mobile_app

echo [0/5] Incrementando version automaticamente...
node update_version.cjs

REM Leer version del pubspec.yaml
for /f "tokens=2 delims=: " %%a in ('findstr "^version:" pubspec.yaml') do set FULL_VERSION=%%a
for /f "tokens=1 delims=+" %%a in ("%FULL_VERSION%") do set VERSION_NAME=%%a

echo Version detectada: %FULL_VERSION%
echo.

echo [1/5] Compilando APK con JDK 17...
set "JAVA_HOME=C:\Program Files\Java\jdk-17"
set "PATH=%JAVA_HOME%\bin;C:\dev\flutter\bin;%PATH%"
call flutter build apk --release

if %ERRORLEVEL% NEQ 0 (
    echo.
    echo ERROR: La compilacion fallo
    pause
    exit /b 1
)

echo.
echo [2/5] Copiando APK al servidor...
mkdir "..\backend\public\updates" 2>nul
copy /Y "build\app\outputs\flutter-apk\app-release.apk" "..\backend\public\updates\%APK_NAME%"

echo.
echo [3/5] Actualizando version.json...
cd ..\backend\public\updates

(
    echo {
    echo     "version": "%FULL_VERSION%",
    echo     "url": "http://%SERVER_IP%:%SERVER_PORT%/updates/%APK_NAME%",
    echo     "notes": "Nueva version %FULL_VERSION%\n\nMejoras y correcciones."
    echo }
) > version.json

echo.
echo [4/5] Verificando archivos...
dir %APK_NAME%
type version.json

echo.
echo [5/5] DEPLOYMENT COMPLETO!
echo ==========================================
echo   APK: http://%SERVER_IP%:%SERVER_PORT%/updates/%APK_NAME%
echo   Version: %FULL_VERSION%
echo ==========================================
echo.
pause
