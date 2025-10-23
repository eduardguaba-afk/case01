ALTER TABLE public.casos_disciplinarios
ADD COLUMN nombre_investigador_asignado text,
ADD COLUMN fecha_inicio timestamp with time zone,
ADD COLUMN investigador_asignado text,
ADD COLUMN tiempo_asignado integer;
