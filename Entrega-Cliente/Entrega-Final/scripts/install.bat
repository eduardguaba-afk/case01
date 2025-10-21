@echo off
chcp 65001 >nul
echo.
echo =================================
echo   INSTALADOR CASETRACK - FIXED
echo =================================
echo.

echo [1/4] Verificando Docker...
docker --version >nul 2>&1
if errorlevel 1 (
    echo ERROR: Ejecuta Docker Desktop primero
    pause
    exit /b 1
)

echo [2/4] Creando configuracion PostgreSQL...
cd ..
(
echo services:
echo   postgres:
echo     image: postgres:15
echo     environment:
echo       POSTGRES_PASSWORD: password123
echo     ports:
echo       - "5432:5432"
echo     volumes:
echo       - ./supabase_completo.sql:/docker-entrypoint-initdb.d/init.sql
) > docker-compose.yml

echo [3/4] Descargando e iniciando PostgreSQL...
docker-compose up -d

echo [4/4] Esperando 15 segundos...
timeout /t 15 >nul

echo.
echo ? CASETRACK INSTALADO
echo.
echo Base de datos: localhost:5432
echo Usuario: postgres
echo Password: password123
echo.
pause
