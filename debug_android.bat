@echo off
color 0B
cls
echo ===================================================
echo     DEPURACION FLUTTER (SOLO ANDROID)
echo ===================================================
echo.
echo [INFO] Este script corre la app en tu CELULAR o EMULADOR.
echo [INFO] NO PROBAR EN CHROME (Los plugins nativos fallan en web).
echo.
echo [PASO 1] Buscando dispositivos conectados...
echo ---------------------------------------------------
call flutter devices
echo.
echo [PASO 2] Iniciando en Android...
echo ---------------------------------------------------
cd mobile_app
call flutter run
pause
