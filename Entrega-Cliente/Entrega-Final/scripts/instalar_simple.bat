@echo off
chcp 65001 >nul

echo.
echo INSTALADOR CASETRACK - VERSION SIMPLIFICADA
echo ===========================================
echo.

echo [1/4] Verificando Docker...
docker --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Instala Docker Desktop primero
    pause
    exit /b 1
)

echo [2/4] Creando docker-compose.yml...
(
echo version: "3.8"
echo services:
echo   postgres:
echo     image: postgres:15
echo     environment:
echo       POSTGRES_PASSWORD: casetrack_password_2024
echo     ports:
echo       - "5432:5432"
echo     volumes:
echo       - ./supabase_completo.sql:/docker-entrypoint-initdb.d/init.sql
echo ) > docker-compose.yml

echo [3/4] Iniciando PostgreSQL...
docker-compose down >nul 2>&1
docker-compose up -d

echo [4/4] Esperando inicializaci?n...
timeout /t 20 /nobreak >nul

echo.
echo ? Base de datos lista en localhost:5432
echo ?? Usuario: postgres
echo ?? Password: casetrack_password_2024
echo.
echo Ejecuta tu app Flutter con: flutter run
echo.
pause
