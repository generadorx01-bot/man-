@echo off
echo Creando base de datos 'mana' en PostgreSQL...
echo.
echo Te pedira tu contrasena de Postgres. Escribela y dale Enter.
echo (Si no escribes nada, intentara sin password).

"C:\Program Files\PostgreSQL\18\bin\createdb.exe" -U postgres mana

echo.
if %errorlevel% equ 0 (
    echo [EXITO] Base de datos 'mana' creada correctamente.
) else (
    echo [INFO] Si dice "already exists", esta bien.
    echo [ERROR] Si fallo por password, revisa que sea correcta.
)
pause
