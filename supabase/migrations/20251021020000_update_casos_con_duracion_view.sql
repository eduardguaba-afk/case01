CREATE OR REPLACE VIEW public.casos_con_duracion AS
SELECT
  id,
  created_at,
  numero_caso,
  nombre_funcionario,
  cargo_funcionario,
  unidad,
  provincia,
  tipo_falta,
  sancion,
  direccion_operativa,
  fecha_registro,
  fecha_cierre,
  estado,
  user_id,
  eliminado,
  fecha_eliminacion,
  usuario_eliminacion,
  title,
  numero_cedula,
  nombre_investigador_asignado,
  fecha_inicio,
  investigador_asignado,
  tiempo_asignado,
  CASE
    WHEN fecha_inicio IS NOT NULL THEN
      ROUND(
        EXTRACT(EPOCH FROM (COALESCE(fecha_cierre, NOW()) - fecha_inicio)) / 86400,
        2
      )
    ELSE
      NULL
  END AS duracion_en_dias
FROM
  public.casos_disciplinarios;