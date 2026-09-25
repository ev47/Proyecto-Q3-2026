SELECT id_usuario,
       nombres,
       apellidos,
       correo,
       salario_mensual_base,
       estado,
       modificado_por,
       modificado_en
FROM usuario
WHERE id_usuario = 21;


SELECT p.*
FROM presupuesto p
WHERE p.id_usuario = 21
  AND p.nombre = 'Prueba integral Edgar diciembre 2025';


SELECT d.id_detalle,
       d.id_presupuesto,
       d.id_subcategoria,
       s.nombre AS subcategoria,
       c.nombre AS categoria,
       c.tipo,
       d.monto_mensual,
       d.observaciones
FROM presupuesto_detalle d
INNER JOIN presupuesto p
        ON p.id_presupuesto = d.id_presupuesto
INNER JOIN subcategoria s
        ON s.id_subcategoria = d.id_subcategoria
INNER JOIN categoria c
        ON c.id_categoria = s.id_categoria
WHERE p.id_usuario = 21
  AND p.nombre = 'Prueba integral Edgar diciembre 2025';


SELECT t.*
FROM transaccion t
INNER JOIN presupuesto p
        ON p.id_presupuesto = t.id_presupuesto
       AND p.id_usuario = t.id_usuario
WHERE p.id_usuario = 21
  AND p.nombre = 'Prueba integral Edgar diciembre 2025'
ORDER BY t.id_transaccion;


SELECT o.id_obligacion,
       o.nombre,
       o.dia_mes,
       o.monto_fijo_mensual,
       NVL(SUM(t.monto), 0) AS monto_pagado,
       GREATEST(
           o.monto_fijo_mensual - NVL(SUM(t.monto), 0),
           0
       ) AS monto_pendiente
FROM obligacion_fija o
INNER JOIN presupuesto p
        ON p.id_usuario = o.id_usuario
LEFT JOIN transaccion t
       ON t.id_presupuesto = p.id_presupuesto
      AND t.id_usuario = o.id_usuario
      AND t.id_obligacion = o.id_obligacion
      AND t.tipo_transaccion = 'GASTO'
      AND t.anio = 2025
      AND t.mes = 12
      AND t.fecha < DATE '2025-12-11'
WHERE p.id_usuario = 21
  AND p.nombre = 'Prueba integral Edgar diciembre 2025'
  AND o.nombre = 'Prueba obligacion diciembre 2025'
GROUP BY o.id_obligacion,
         o.nombre,
         o.dia_mes,
         o.monto_fijo_mensual;


SELECT p.id_presupuesto,
       p.estado,
       COUNT(t.id_transaccion) AS cantidad_transacciones,
       NVL(SUM(
           CASE WHEN t.tipo_transaccion = 'INGRESO'
                THEN t.monto ELSE 0 END
       ), 0) AS total_ingresos,
       NVL(SUM(
           CASE WHEN t.tipo_transaccion = 'GASTO'
                THEN t.monto ELSE 0 END
       ), 0) AS total_gastos,
       NVL(SUM(
           CASE WHEN t.tipo_transaccion = 'AHORRO'
                THEN t.monto ELSE 0 END
       ), 0) AS total_ahorros,
       NVL(SUM(
           CASE
               WHEN t.tipo_transaccion = 'INGRESO' THEN t.monto
               WHEN t.tipo_transaccion = 'GASTO' THEN -t.monto
               ELSE 0
           END
       ), 0) AS balance_final
FROM presupuesto p
LEFT JOIN transaccion t
       ON t.id_presupuesto = p.id_presupuesto
      AND t.id_usuario = p.id_usuario
      AND t.anio = 2025
      AND t.mes = 12
WHERE p.id_usuario = 21
  AND p.nombre = 'Prueba integral Edgar diciembre 2025'
GROUP BY p.id_presupuesto,
         p.estado;