CREATE OR REPLACE FUNCTION get_province_case_summary() RETURNS TABLE(provincia_out text, case_count bigint, last_registered timestamp with time zone, predominant_fault text)
    LANGUAGE plpgsql
    AS $$
BEGIN
  RETURN QUERY
  WITH 
  -- First, get the main aggregations: count and last date per province.
  main_agg AS (
    SELECT
      provincia,
      COUNT(*) as case_count,
      MAX(fecha_registro) as last_registered
    FROM
      casos_disciplinarios
    WHERE
      eliminado = false AND provincia IS NOT NULL
    GROUP BY
      provincia
  ),
  -- Second, determine the top fault, as before.
  fault_counts AS (
    SELECT
      provincia,
      tipo_falta,
      COUNT(*) AS cnt
    FROM
      casos_disciplinarios
    WHERE
      eliminado = false AND provincia IS NOT NULL AND tipo_falta IS NOT NULL
    GROUP BY
      provincia,
      tipo_falta
  ),
  ranked_faults AS (
    SELECT
      provincia,
      tipo_falta,
      ROW_NUMBER() OVER (PARTITION BY provincia ORDER BY cnt DESC, tipo_falta ASC) AS rn
    FROM
      fault_counts
  ),
  top_faults AS (
    SELECT 
      provincia, 
      tipo_falta
    FROM 
      ranked_faults
    WHERE 
      rn = 1
  )
  -- Finally, LEFT JOIN the aggregations together.
  SELECT
    ma.provincia AS provincia_out,
    ma.case_count,
    ma.last_registered,
    tf.tipo_falta AS predominant_fault
  FROM
    main_agg ma
  LEFT JOIN
    top_faults tf ON ma.provincia = tf.provincia;
END;
$$;