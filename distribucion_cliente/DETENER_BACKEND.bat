@echo off
echo Deteniendo servicios de backend...

cd Backend/supabase
supabase stop

echo.
echo Servicios detenidos.
pause
