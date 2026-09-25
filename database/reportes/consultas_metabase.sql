-- =============================================================================
-- SISTEMA DE GESTIÓN FINANCIERA Y PRESUPUESTO PERSONAL
-- MÓDULO DE REPORTERÍA ANALÍTICA (METABASE - SECCIÓN 7.3)
-- =============================================================================

-- REPORTE 1: Resumen mensual de ingresos, gastos y ahorros
SELECT 
    anio,
    mes,
    SUM(CASE WHEN tipo_transaccion = 'INGRESO' THEN monto ELSE 0 END) AS total_ingresos,
    SUM(CASE WHEN tipo_transaccion = 'GASTO' THEN monto ELSE 0 END) AS total_gastos,
    SUM(CASE WHEN tipo_transaccion = 'AHORRO' THEN monto ELSE 0 END) AS total_ahorros,
    (SUM(CASE WHEN tipo_transaccion = 'INGRESO' THEN monto ELSE 0 END) - 
     SUM(CASE WHEN tipo_transaccion = 'GASTO' THEN monto ELSE 0 END)) AS balance_neto
FROM transaccion
GROUP BY anio, mes
ORDER BY anio DESC, mes DESC;

-- REPORTE 2: Distribución de gastos por categoría
SELECT 
    c.nombre AS categoria,
    NVL(c.color, '#6366F1') AS color,
    SUM(t.monto) AS total_gastado,
    ROUND((SUM(t.monto) / SUM(SUM(t.monto)) OVER ()) * 100, 2) AS porcentaje
FROM transaccion t
INNER JOIN subcategoria s 
        ON s.id_subcategoria = t.id_subcategoria
INNER JOIN categoria c 
        ON c.id_categoria = s.id_categoria
WHERE t.tipo_transaccion = 'GASTO'
  AND t.anio = 2026
  AND t.mes = 12
GROUP BY c.nombre, c.color
ORDER BY total_gastado DESC;

-- REPORTE 3: Presupuestado frente a ejecutado por categoría y subcategoría
SELECT 
    c.nombre AS categoria,
    s.nombre AS subcategoria,
    pd.monto_mensual AS presupuestado,
    NVL(SUM(t.monto), 0) AS ejecutado,
    (pd.monto_mensual - NVL(SUM(t.monto), 0)) AS balance_restante,
    CASE 
        WHEN pd.monto_mensual > 0 
        THEN ROUND((NVL(SUM(t.monto), 0) / pd.monto_mensual) * 100, 2)
        ELSE 0 
    END AS porcentaje_ejecucion
FROM presupuesto_detalle pd
INNER JOIN subcategoria s 
        ON s.id_subcategoria = pd.id_subcategoria
INNER JOIN categoria c 
        ON c.id_categoria = s.id_categoria
LEFT JOIN transaccion t 
       ON t.id_subcategoria = s.id_subcategoria
      AND t.id_presupuesto = pd.id_presupuesto
      AND t.anio = 2026
      AND t.mes = 12
      AND t.tipo_transaccion = 'GASTO'
WHERE pd.id_presupuesto = 1
GROUP BY c.nombre, s.nombre, pd.monto_mensual
ORDER BY c.nombre, s.nombre;

-- REPORTE 4: Tendencia de gastos por categoría en el tiempo
SELECT 
    t.anio || '-' || LPAD(t.mes, 2, '0') AS periodo,
    c.nombre AS categoria,
    SUM(t.monto) AS total_gastado
FROM transaccion t
INNER JOIN subcategoria s 
        ON s.id_subcategoria = t.id_subcategoria
INNER JOIN categoria c 
        ON c.id_categoria = s.id_categoria
WHERE t.tipo_transaccion = 'GASTO'
GROUP BY t.anio, t.mes, c.nombre
ORDER BY t.anio ASC, t.mes ASC, total_gastado DESC;

-- REPORTE 5: Estado de obligaciones fijas y cumplimiento de pagos
SELECT 
    o.nombre AS obligacion,
    c.nombre AS categoria,
    s.nombre AS subcategoria,
    o.monto_fijo_mensual AS cuota_fija,
    o.dia_mes AS dia_pago,
    NVL(SUM(t.monto), 0) AS monto_pagado,
    GREATEST(o.monto_fijo_mensual - NVL(SUM(t.monto), 0), 0) AS monto_pendiente,
    CASE 
        WHEN NVL(SUM(t.monto), 0) >= o.monto_fijo_mensual THEN 'PAGADO'
        WHEN o.dia_mes < EXTRACT(DAY FROM SYSDATE) THEN 'VENCIDO'
        ELSE 'PENDIENTE'
    END AS estado_cumplimiento
FROM obligacion_fija o
INNER JOIN subcategoria s 
        ON s.id_subcategoria = o.id_subcategoria
INNER JOIN categoria c 
        ON c.id_categoria = s.id_categoria
LEFT JOIN transaccion t 
       ON t.id_obligacion = o.id_obligacion
      AND t.anio = 2026
      AND t.mes = 12
      AND t.tipo_transaccion = 'GASTO'
WHERE o.indicador_vigente = 'S'
GROUP BY o.id_obligacion, o.nombre, c.nombre, s.nombre, o.monto_fijo_mensual, o.dia_mes
ORDER BY o.dia_mes ASC;

-- REPORTE 6: Progreso de metas de ahorro
SELECT 
    s.nombre AS meta_ahorro,
    c.nombre AS categoria,
    NVL(pd.monto_mensual, 0) AS meta_planificada,
    NVL(SUM(t.monto), 0) AS monto_ahorrado,
    GREATEST(NVL(pd.monto_mensual, 0) - NVL(SUM(t.monto), 0), 0) AS monto_faltante,
    CASE 
        WHEN NVL(pd.monto_mensual, 0) > 0 
        THEN ROUND((NVL(SUM(t.monto), 0) / pd.monto_mensual) * 100, 2)
        ELSE 0 
    END AS porcentaje_cumplimiento,
    CASE 
        WHEN NVL(SUM(t.monto), 0) >= NVL(pd.monto_mensual, 0) AND NVL(pd.monto_mensual, 0) > 0 THEN 'META CUMPLIDA'
        WHEN NVL(SUM(t.monto), 0) > 0 THEN 'EN PROGRESO'
        ELSE 'SIN APORTES'
    END AS estado_meta
FROM subcategoria s
INNER JOIN categoria c 
        ON c.id_categoria = s.id_categoria
LEFT JOIN presupuesto_detalle pd 
       ON pd.id_subcategoria = s.id_subcategoria
      AND pd.id_presupuesto = 1
LEFT JOIN transaccion t 
       ON t.id_subcategoria = s.id_subcategoria
      AND t.id_presupuesto = 1
      AND t.anio = 2026
      AND t.mes = 12
      AND t.tipo_transaccion = 'AHORRO'
WHERE c.tipo = 'AHORRO'
GROUP BY s.id_subcategoria, s.nombre, c.nombre, pd.monto_mensual
ORDER BY meta_planificada DESC;
