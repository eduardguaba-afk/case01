@echo off
chcp 65001 >nul

echo.
echo VERIFICADOR CASETRACK
echo =====================
echo.

echo Contenedores activos:
docker ps

echo.
echo Logs de PostgreSQL:
docker-compose logs --tail=10 postgres

echo.
echo Probando conexion a la base de datos...
for /f %%i in ('docker-compose ps -q postgres') do set CONTAINER_ID=%%i
if defined CONTAINER_ID (
    docker exec %CONTAINER_ID% pg_isready -U postgres
) else (
    echo No se pudo encontrar el contenedor de postgres.
)


echo.
echo Bases de datos disponibles:
if defined CONTAINER_ID (
    docker exec %CONTAINER_ID% psql -U postgres -c "\l"
) else (
    echo No se pudo encontrar el contenedor de postgres.
)

echo.
pause