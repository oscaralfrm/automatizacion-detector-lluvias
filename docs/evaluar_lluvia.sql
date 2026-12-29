WITH parametros AS (
    SELECT 'Córdoba'::text AS ciudad, 15.0::numeric AS umbral_mm
),
pronostico AS (
    SELECT p.ciudad, p.umbral_mm,
           COALESCE(SUM(l.precipitacion), 0) AS total_mm
    FROM parametros p
    LEFT JOIN lecturas l
           ON l.ciudad = p.ciudad
          AND l.hora >  now()
          AND l.hora <= now() + interval '6 hours'
    GROUP BY p.ciudad, p.umbral_mm
)
SELECT ciudad,
       total_mm::float8  AS total_mm,
       umbral_mm::float8 AS umbral_mm,
       total_mm >= umbral_mm
       AND NOT EXISTS (
           SELECT 1 FROM alertas a
           WHERE a.ciudad = pronostico.ciudad
             AND a.enviada_en > now() - interval '6 hours'
       ) AS avisar
FROM pronostico;
