@echo off
echo ===================================================
echo     REINICIANDO APP MOVIL (MODO SERVIDOR)
echo ===================================================
echo.
echo [INFO] Usando modo 'web-server' para saltar el error de depuracion.
echo [INFO] Esto solo sirve la app. Si quieres recargar, pulsa 'R' en la terminal.

REM Agregar Flutter al PATH
set PATH=%PATH%;C:\flutter\bin

REM Matar proceso en puerto 5000
for /f "tokens=5" %%a in ('netstat -aon ^| find ":5000" ^| find "LISTENING"') do taskkill /f /pid %%a >nul 2>&1

cd mobile_app

echo.
echo [INFO] Instalando dependencias...
call flutter pub get >nul 2>&1

echo.
echo [INFO] Abriendo Chrome en 5 segundos...
REM Launch Chrome slightly delayed so it opens when server is likely ready or hitting retry
start "" "chrome" "http://127.0.0.1:5000"

echo.
echo [INFO] Iniciando Servidor...
call flutter run -d web-server --web-port=5000 --web-hostname=127.0.0.1

pause
