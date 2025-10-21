@echo off
chcp 65001 >nul
echo.
echo INSTALACION DIRECTA POSTGRESQL
echo.

docker run -d ^
  --name casetrack_db ^
  -e POSTGRES_PASSWORD=password123 ^
  -p 5432:5432 ^
  -v %cd%\supabase_completo.sql:/docker-entrypoint-initdb.d/init.sql ^
  postgres:15

echo.
echo ? PostgreSQL ejecutandose en localhost:5432
echo Usuario: postgres
echo Password: password123
echo.
pause
