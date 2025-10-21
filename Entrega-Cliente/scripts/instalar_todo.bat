@echo off
chcp 65001 >nul
echo.
echo =================================
echo   INSTALADOR CASETRACK - CORREGIDO
echo =================================
echo.

echo [1/3] Verificando Docker...
docker --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Docker no encontrado
    pause
    exit /b 1
)

echo [2/3] Iniciando PostgreSQL...
docker-compose down >nul 2>&1
docker-compose up -d

echo [3/3] Esperando 20 segundos...
timeout /t 20 >nul

echo.
echo ? INSTALACION COMPLETADA
echo ?? PostgreSQL: localhost:5432
echo ?? Usuario: postgres
echo ?? Password: casetrack_password_2024
echo.
pause