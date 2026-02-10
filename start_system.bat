@echo off
echo ===================================================
echo     INICIANDO SISTEMA COMPLETO MANA (V2)
echo ===================================================

REM Agregar Flutter al PATH
set PATH=%PATH%;C:\flutter\bin

echo.
echo [0/2] Limpiando puertos ocupados...
REM Kill any process on port 5000 (Flutter) to avoid "Address in Use" errors
for /f "tokens=5" %%a in ('netstat -aon ^| find ":5000" ^| find "LISTENING"') do taskkill /f /pid %%a >nul 2>&1

echo.
echo [1/2] Iniciando Panel de Admin (React/Vite)...
echo      - URL: http://localhost:5173/admin
if not exist "node_modules" call npm install
start "Mana Admin Panel" npm run dev

echo.
echo [2/2] Iniciando App Movil (Flutter Web)...
echo      - URL: http://localhost:5000
cd mobile_app
if not exist "web" call flutter create .
if not exist "pubspec.lock" call flutter pub get
start "Mana Mobile App" flutter run -d chrome --web-port=5000

echo.
echo ===================================================
echo     NO CIERRES LAS VENTANAS NEGRAS
echo ===================================================
echo.
pause
