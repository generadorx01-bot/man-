@echo off
color 0A
cls
echo ===================================================
echo     INICIANDO SISTEMA MANA (MODO ROBUSTO)
echo ===================================================
echo.
echo [PASO 1] LIMPIEZA PROFUNDA (Esto puede tardar unos segundos...)
echo ---------------------------------------------------

REM 1. Matar Node (Backend/Panel)
taskkill /F /IM node.exe /T >nul 2>&1
echo - Backend/Panel detenidos.

REM 2. Matar Dart/Flutter
taskkill /F /IM dart.exe /T >nul 2>&1
taskkill /F /IM flutter.exe /T >nul 2>&1
echo - Flutter detenido.

REM 3. Asegurar muerte de puertos especificos (por si acaso)
for /f "tokens=5" %%a in ('netstat -aon ^| find ":3001" ^| find "LISTENING"') do taskkill /f /pid %%a >nul 2>&1
for /f "tokens=5" %%a in ('netstat -aon ^| find ":5173" ^| find "LISTENING"') do taskkill /f /pid %%a >nul 2>&1
for /f "tokens=5" %%a in ('netstat -aon ^| find ":5000" ^| find "LISTENING"') do taskkill /f /pid %%a >nul 2>&1

echo.
echo [ESPERANDO] Dando 3 segundos al sistema para liberar puertos...
timeout /t 3 >nul

echo.
echo ===================================================
echo     INICIANDO SERVICIOS...
echo ===================================================

echo.
echo [PASO 2] LLEVANTANDO BACKEND (Puerto 3001)
start "Mana Backend" cmd /c "cd backend && echo Iniciando Servidor... && node server.js"
echo - Esperando 4 segundos para que la Base de Datos conecte...
timeout /t 4 >nul

echo.
echo [PASO 3] LEVANTANDO PANEL ADMIN (Puerto 5173)
if not exist "node_modules" call npm install
start "Mana Admin" cmd /c "npm run dev"
timeout /t 2 >nul
start "" "http://localhost:5173/admin"

echo.
echo [PASO 4] FLUTTER APP (Puerto 5000)
echo.
echo ***************************************************
echo   ATENCION: FLUTTER PUEDE TARDAR EN COMPILAR
echo   NO CIERRES LA VENTANA NEGRA QUE SE ABRIRA
echo ***************************************************
echo.
cd mobile_app
REM Usamos -d chrome directo para que Flutter gestione la ventana
start "Mana Mobile" cmd /k "echo COMPILANDO FLUTTER - ESPERA UN MOMENTO... && flutter run -d chrome --web-port=5000 --web-hostname=127.0.0.1 || echo. && echo ERROR: Flutter fallo. Revisa el mensaje arriba. && pause"

echo.
echo ===================================================
echo     TODO LANZADO.
echo     Si Flutter falla, cierra todo y ejecuta de nuevo.
echo ===================================================
pause
