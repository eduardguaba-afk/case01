@echo off
echo Iniciando servicios de backend (Base de Datos y Supabase)...
echo Esto puede tardar un momento la primera vez.

cd Backend/supabase
supabase start

echo.
echo Servicios iniciados! Ya puedes abrir la aplicacion.
pause
