(
echo -- ===============================================
echo -- CONFIGURACIÓN AUTH PARA COMPATIBILIDAD
echo -- ===============================================
echo 
echo -- Crear esquema auth
echo CREATE SCHEMA IF NOT EXISTS auth;
echo 
echo -- Crear tabla users básica
echo CREATE TABLE IF NOT EXISTS auth.users (
echo     id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
echo     email TEXT,
echo     created_at TIMESTAMPTZ DEFAULT NOW()
echo );
echo 
echo -- Insertar usuario por defecto
echo INSERT INTO auth.users (id, email) VALUES 
echo ('00000000-0000-0000-0000-000000000000', 'usuario@local.com')
echo ON CONFLICT (id) DO NOTHING;
echo 
echo -- Función auth.uid() simplificada
echo CREATE OR REPLACE FUNCTION auth.uid()
echo RETURNS UUID
echo LANGUAGE SQL
echo AS $$
echo   SELECT '00000000-0000-0000-0000-000000000000'::UUID;
echo $$;
echo 
echo -- Función auth.jwt() simplificada  
echo CREATE OR REPLACE FUNCTION auth.jwt()
echo RETURNS JSONB
echo LANGUAGE SQL
echo AS $$
echo   SELECT '{"sub":"00000000-0000-0000-0000-000000000000","role":"authenticated"}'::JSONB;
echo $$;
) > 00-setup-auth.sql