@echo off
chcp 65001 >nul
setlocal enabledelayedexpansion

echo.
echo ===============================================
echo    INSTALADOR CASETRACK - CONFIGURACION COMPLETA
echo ===============================================
echo.

:: Verificar si Docker est? instalado y ejecut?ndose
echo [1/6] Verificando Docker...
docker --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Docker no est? instalado o no est? en el PATH.
    echo Por favor, instala Docker Desktop desde:
    echo https://www.docker.com/products/docker-desktop/
    pause
    exit /b 1
)

:: Verificar si Docker est? ejecut?ndose
docker info >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Docker no est? ejecut?ndose.
    echo Por favor, inicia Docker Desktop y vuelve a intentarlo.
    pause
    exit /b 1
)

echo ? Docker est? instalado y ejecut?ndose

:: Crear archivo docker-compose.yml
echo [2/6] Creando configuraci?n de Docker Compose...

(
echo version: '3.8'
echo.
echo services:
echo   supabase:
echo     image: supabase/supabase
echo     restart: unless-stopped
echo     environment:
echo       POSTGRES_PASSWORD: casetrack_password_2024
echo       JWT_SECRET: mi_jwt_secreto_super_seguro
echo     ports:
echo       - "5432:5432"
echo       - "3000:3000"
echo     volumes:
echo       - supabase_data:/var/lib/postgresql/data
echo       - ./supabase_completo.sql:/docker-entrypoint-initdb.d/01-init.sql
echo.
echo volumes:
echo   supabase_data:
) > docker-compose.yml

echo ? Archivo docker-compose.yml creado

:: Crear archivo .env para la aplicaci?n
echo [3/6] Configurando variables de entorno...

(
echo DB_HOST=localhost
echo DB_PORT=5432
echo DB_NAME=postgres
echo DB_USER=postgres
echo DB_PASSWORD=casetrack_password_2024
echo SUPABASE_URL=http://localhost:3000
echo SUPABASE_ANON_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6ImFub24ifQ.625-WdcZ79JHse2M6ybVk1mF4sW3XYQSKMzipUAs1yY
echo SUPABASE_SERVICE_KEY=eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZS1kZW1vIiwicm9sZSI6InNlcnZpY2Vfcm9sZSJ9.M2d2bz4X5nXYGUSwzZWL2A8dJtxHv4pMfHWCwE6zEoI
) > .env

echo ? Variables de entorno configuradas

:: Iniciar contenedores de Supabase
echo [4/6] Iniciando servicios de Supabase...
echo Esto puede tomar unos minutos...

docker-compose down >nul 2>&1
docker-compose up -d

:: Esperar a que los servicios est?n listos
echo [5/6] Esperando que los servicios est?n listos...
timeout /t 30 /nobreak >nul

:: Verificar estado
echo [6/6] Verificando estado de los servicios...

docker ps --filter "name=supabase" --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" | findstr supabase >nul
if %errorlevel% equ 0 (
    echo.
    echo ===============================================
    echo    ? INSTALACION COMPLETADA EXITOSAMENTE
    echo ===============================================
    echo.
    echo Servicios activos:
    echo ? Supabase Studio: http://localhost:3000
    echo ? PostgreSQL: localhost:5432
    echo.
    echo Credenciales de base de datos:
    echo - Usuario: postgres
    echo - Password: casetrack_password_2024
    echo - Base de datos: postgres
    echo.
    echo Para detener los servicios ejecuta: docker-compose down
    echo Para ver los logs ejecuta: docker-compose logs -f
    echo.
) else (
    echo.
    echo ? Error: Los servicios no se iniciaron correctamente
    echo.
    echo Para diagnosticar el problema ejecuta:
    echo docker-compose logs
    echo.
)

pause
