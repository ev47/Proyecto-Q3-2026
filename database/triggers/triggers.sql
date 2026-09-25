CREATE OR REPLACE FUNCTION fn_calcular_monto_ejecutado (
    p_id_subcategoria IN subcategoria.id_subcategoria%TYPE,
    p_anio            IN transaccion.anio%TYPE,
    p_mes             IN transaccion.mes%TYPE,
    p_id_presupuesto  IN presupuesto.id_presupuesto%TYPE DEFAULT NULL
)
RETURN NUMBER
AS
    v_existe NUMBER;
    v_inicio NUMBER;
    v_fin    NUMBER;
    v_total  NUMBER;
BEGIN
    IF p_anio IS NULL
       OR p_anio <> TRUNC(p_anio)
       OR p_anio NOT BETWEEN 1 AND 9999
    THEN
        RAISE_APPLICATION_ERROR(
            -20901,
            'El anio debe ser un entero entre 1 y 9999.'
        );
    END IF;

    IF p_mes IS NULL
       OR p_mes <> TRUNC(p_mes)
       OR p_mes NOT BETWEEN 1 AND 12
    THEN
        RAISE_APPLICATION_ERROR(
            -20902,
            'El mes debe ser un entero entre 1 y 12.'
        );
    END IF;

    SELECT COUNT(*)
    INTO v_existe
    FROM subcategoria
    WHERE id_subcategoria = p_id_subcategoria;

    IF v_existe = 0 THEN
        RAISE_APPLICATION_ERROR(
            -20903,
            'No existe la subcategoria indicada.'
        );
    END IF;

    IF p_id_presupuesto IS NOT NULL THEN
        BEGIN
            SELECT p.anio_inicio * 12 + p.mes_inicio,
                   p.anio_fin * 12 + p.mes_fin
            INTO v_inicio,
                 v_fin
            FROM presupuesto p
            WHERE p.id_presupuesto = p_id_presupuesto;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(
                    -20904,
                    'No existe el presupuesto indicado.'
                );
        END;

        IF (p_anio * 12 + p_mes) NOT BETWEEN v_inicio AND v_fin THEN
            RAISE_APPLICATION_ERROR(
                -20905,
                'El anio y mes estan fuera de la vigencia del presupuesto.'
            );
        END IF;
    END IF;

    SELECT NVL(SUM(t.monto), 0)
    INTO v_total
    FROM transaccion t
    WHERE t.id_subcategoria = p_id_subcategoria
      AND t.anio = p_anio
      AND t.mes = p_mes
      AND (
          p_id_presupuesto IS NULL
          OR t.id_presupuesto = p_id_presupuesto
      );

    RETURN v_total;
END;

CREATE OR REPLACE FUNCTION fn_calcular_porcentaje_ejecutado (
    p_id_subcategoria IN subcategoria.id_subcategoria%TYPE,
    p_id_presupuesto  IN presupuesto.id_presupuesto%TYPE,
    p_anio            IN transaccion.anio%TYPE,
    p_mes             IN transaccion.mes%TYPE
)
RETURN NUMBER
AS
    v_presupuestado NUMBER;
    v_ejecutado     NUMBER;
BEGIN
    IF p_id_presupuesto IS NULL THEN
        RAISE_APPLICATION_ERROR(
            -20906,
            'Debe indicar el presupuesto.'
        );
    END IF;

    v_ejecutado := fn_calcular_monto_ejecutado(
        p_id_subcategoria,
        p_anio,
        p_mes,
        p_id_presupuesto
    );

    BEGIN
        SELECT d.monto_mensual
        INTO v_presupuestado
        FROM presupuesto_detalle d
        WHERE d.id_presupuesto = p_id_presupuesto
          AND d.id_subcategoria = p_id_subcategoria;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20907,
                'La subcategoria no tiene un detalle en este presupuesto.'
            );
        WHEN TOO_MANY_ROWS THEN
            RAISE_APPLICATION_ERROR(
                -20908,
                'Existe mas de un detalle para esta subcategoria y presupuesto.'
            );
    END;

    IF v_presupuestado IS NULL OR v_presupuestado < 0 THEN
        RAISE_APPLICATION_ERROR(
            -20909,
            'El monto mensual presupuestado no puede ser nulo ni negativo.'
        );
    END IF;

    IF v_presupuestado = 0 THEN
        RETURN NULL;
    END IF;

    RETURN ROUND(
        (v_ejecutado / v_presupuestado) * 100,
        2
    );
END;

CREATE OR REPLACE FUNCTION fn_obtener_balance_subcategoria (
    p_id_presupuesto  IN presupuesto.id_presupuesto%TYPE,
    p_id_subcategoria IN subcategoria.id_subcategoria%TYPE,
    p_anio            IN transaccion.anio%TYPE,
    p_mes             IN transaccion.mes%TYPE
)
RETURN NUMBER
AS
    v_presupuestado NUMBER;
    v_ejecutado     NUMBER;
BEGIN
    IF p_id_presupuesto IS NULL THEN
        RAISE_APPLICATION_ERROR(
            -20906,
            'Debe indicar el presupuesto.'
        );
    END IF;

    v_ejecutado := fn_calcular_monto_ejecutado(
        p_id_subcategoria,
        p_anio,
        p_mes,
        p_id_presupuesto
    );

    BEGIN
        SELECT d.monto_mensual
        INTO v_presupuestado
        FROM presupuesto_detalle d
        WHERE d.id_presupuesto = p_id_presupuesto
          AND d.id_subcategoria = p_id_subcategoria;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20907,
                'La subcategoria no tiene un detalle en este presupuesto.'
            );
        WHEN TOO_MANY_ROWS THEN
            RAISE_APPLICATION_ERROR(
                -20908,
                'Existe mas de un detalle para esta subcategoria y presupuesto.'
            );
    END;

    IF v_presupuestado IS NULL OR v_presupuestado < 0 THEN
        RAISE_APPLICATION_ERROR(
            -20909,
            'El monto mensual presupuestado no puede ser nulo ni negativo.'
        );
    END IF;

    RETURN v_presupuestado - v_ejecutado;
END;

CREATE OR REPLACE FUNCTION fn_obtener_total_categoria_mes (
    p_id_categoria   IN categoria.id_categoria%TYPE,
    p_id_presupuesto IN presupuesto.id_presupuesto%TYPE,
    p_anio           IN transaccion.anio%TYPE,
    p_mes            IN transaccion.mes%TYPE
)
RETURN NUMBER
AS
    v_existe NUMBER;
    v_inicio NUMBER;
    v_fin    NUMBER;
    v_total  NUMBER;
BEGIN
    IF p_anio IS NULL
       OR p_anio <> TRUNC(p_anio)
       OR p_anio NOT BETWEEN 1 AND 9999
    THEN
        RAISE_APPLICATION_ERROR(
            -20901,
            'El anio debe ser un entero entre 1 y 9999.'
        );
    END IF;

    IF p_mes IS NULL
       OR p_mes <> TRUNC(p_mes)
       OR p_mes NOT BETWEEN 1 AND 12
    THEN
        RAISE_APPLICATION_ERROR(
            -20902,
            'El mes debe ser un entero entre 1 y 12.'
        );
    END IF;

    SELECT COUNT(*)
    INTO v_existe
    FROM categoria
    WHERE id_categoria = p_id_categoria;

    IF v_existe = 0 THEN
        RAISE_APPLICATION_ERROR(
            -20910,
            'No existe la categoria indicada.'
        );
    END IF;

    BEGIN
        SELECT p.anio_inicio * 12 + p.mes_inicio,
               p.anio_fin * 12 + p.mes_fin
        INTO v_inicio, v_fin
        FROM presupuesto p
        WHERE p.id_presupuesto = p_id_presupuesto;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20904,
                'No existe el presupuesto indicado.'
            );
    END;

    IF (p_anio * 12 + p_mes) NOT BETWEEN v_inicio AND v_fin THEN
        RAISE_APPLICATION_ERROR(
            -20905,
            'El anio y mes estan fuera de la vigencia del presupuesto.'
        );
    END IF;

    SELECT NVL(SUM(d.monto_mensual), 0)
    INTO v_total
    FROM presupuesto_detalle d
    INNER JOIN subcategoria s
            ON s.id_subcategoria = d.id_subcategoria
    WHERE d.id_presupuesto = p_id_presupuesto
      AND s.id_categoria = p_id_categoria;

    RETURN v_total;
END;

CREATE OR REPLACE FUNCTION fn_obtener_total_ejecutado_categoria_mes (
    p_id_categoria   IN categoria.id_categoria%TYPE,
    p_anio           IN transaccion.anio%TYPE,
    p_mes            IN transaccion.mes%TYPE,
    p_id_presupuesto IN presupuesto.id_presupuesto%TYPE DEFAULT NULL
)
RETURN NUMBER
AS
    v_existe NUMBER;
    v_inicio NUMBER;
    v_fin    NUMBER;
    v_total  NUMBER;
BEGIN
    IF p_anio IS NULL
       OR p_anio <> TRUNC(p_anio)
       OR p_anio NOT BETWEEN 1 AND 9999
    THEN
        RAISE_APPLICATION_ERROR(
            -20901,
            'El anio debe ser un entero entre 1 y 9999.'
        );
    END IF;

    IF p_mes IS NULL
       OR p_mes <> TRUNC(p_mes)
       OR p_mes NOT BETWEEN 1 AND 12
    THEN
        RAISE_APPLICATION_ERROR(
            -20902,
            'El mes debe ser un entero entre 1 y 12.'
        );
    END IF;

    SELECT COUNT(*)
    INTO v_existe
    FROM categoria
    WHERE id_categoria = p_id_categoria;

    IF v_existe = 0 THEN
        RAISE_APPLICATION_ERROR(
            -20910,
            'No existe la categoria indicada.'
        );
    END IF;

    IF p_id_presupuesto IS NOT NULL THEN
        BEGIN
            SELECT p.anio_inicio * 12 + p.mes_inicio,
                   p.anio_fin * 12 + p.mes_fin
            INTO v_inicio, v_fin
            FROM presupuesto p
            WHERE p.id_presupuesto = p_id_presupuesto;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(
                    -20904,
                    'No existe el presupuesto indicado.'
                );
        END;

        IF (p_anio * 12 + p_mes) NOT BETWEEN v_inicio AND v_fin THEN
            RAISE_APPLICATION_ERROR(
                -20905,
                'El anio y mes estan fuera de la vigencia del presupuesto.'
            );
        END IF;
    END IF;

    SELECT NVL(SUM(t.monto), 0)
    INTO v_total
    FROM transaccion t
    INNER JOIN subcategoria s
            ON s.id_subcategoria = t.id_subcategoria
    WHERE s.id_categoria = p_id_categoria
      AND t.anio = p_anio
      AND t.mes = p_mes
      AND (
          p_id_presupuesto IS NULL
          OR t.id_presupuesto = p_id_presupuesto
      );

    RETURN v_total;
END;

CREATE OR REPLACE FUNCTION fn_dias_hasta_vencimiento (
    p_id_obligacion    IN obligacion_fija.id_obligacion%TYPE,
    p_fecha_referencia IN DATE DEFAULT SYSDATE
)
RETURN NUMBER
AS
    v_dia         obligacion_fija.dia_mes%TYPE;
    v_vigente     obligacion_fija.indicador_vigente%TYPE;
    v_inicio      DATE;
    v_fin         DATE;
    v_referencia  DATE;
    v_mes         DATE;
    v_vencimiento DATE;
BEGIN
    IF p_fecha_referencia IS NULL THEN
        RAISE_APPLICATION_ERROR(
            -20911,
            'La fecha de referencia es obligatoria.'
        );
    END IF;

    BEGIN
        SELECT o.dia_mes,
               o.indicador_vigente,
               TRUNC(o.fecha_inicio),
               TRUNC(o.fecha_finalizacion)
        INTO v_dia,
             v_vigente,
             v_inicio,
             v_fin
        FROM obligacion_fija o
        WHERE o.id_obligacion = p_id_obligacion;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20912,
                'No existe la obligacion indicada.'
            );
    END IF;

    IF v_dia IS NULL
       OR v_dia <> TRUNC(v_dia)
       OR v_dia NOT BETWEEN 1 AND 31
       OR v_inicio IS NULL
       OR v_fin < v_inicio
    THEN
        RAISE_APPLICATION_ERROR(
            -20913,
            'La obligacion tiene un dia o una vigencia incorrectos.'
        );
    END IF;

    v_referencia := TRUNC(p_fecha_referencia);

    IF v_vigente IS NULL OR v_vigente <> 'S' THEN
        RETURN NULL;
    END IF;

    IF v_fin IS NOT NULL AND v_referencia > v_fin THEN
        RETURN NULL;
    END IF;

    v_mes := TRUNC(GREATEST(v_referencia, v_inicio), 'MM');

    v_vencimiento := LEAST(
        v_mes + v_dia - 1,
        LAST_DAY(v_mes)
    );

    IF v_vencimiento < v_inicio THEN
        v_mes := ADD_MONTHS(v_mes, 1);

        v_vencimiento := LEAST(
            v_mes + v_dia - 1,
            LAST_DAY(v_mes)
        );
    END IF;

    IF v_fin IS NOT NULL AND v_vencimiento > v_fin THEN
        RETURN NULL;
    END IF;

    RETURN v_vencimiento - v_referencia;
END;

CREATE OR REPLACE FUNCTION fn_calcular_proyeccion_gasto_mensual (
    p_id_subcategoria  IN subcategoria.id_subcategoria%TYPE,
    p_anio             IN transaccion.anio%TYPE,
    p_mes              IN transaccion.mes%TYPE,
    p_id_presupuesto   IN presupuesto.id_presupuesto%TYPE DEFAULT NULL,
    p_fecha_referencia IN DATE DEFAULT SYSDATE
)
RETURN NUMBER
AS
    v_tipo               categoria.tipo%TYPE;
    v_inicio_presupuesto NUMBER;
    v_fin_presupuesto    NUMBER;
    v_inicio_mes         DATE;
    v_fin_mes            DATE;
    v_referencia         DATE;
    v_dias_transcurridos NUMBER;
    v_dias_mes           NUMBER;
    v_total              NUMBER;
BEGIN
    IF p_anio IS NULL
       OR p_anio <> TRUNC(p_anio)
       OR p_anio NOT BETWEEN 1 AND 9999
    THEN
        RAISE_APPLICATION_ERROR(
            -20901,
            'El anio debe ser un entero entre 1 y 9999.'
        );
    END IF;

    IF p_mes IS NULL
       OR p_mes <> TRUNC(p_mes)
       OR p_mes NOT BETWEEN 1 AND 12
    THEN
        RAISE_APPLICATION_ERROR(
            -20902,
            'El mes debe ser un entero entre 1 y 12.'
        );
    END IF;

    IF p_fecha_referencia IS NULL THEN
        RAISE_APPLICATION_ERROR(
            -20911,
            'La fecha de referencia es obligatoria.'
        );
    END IF;

    BEGIN
        SELECT c.tipo
        INTO v_tipo
        FROM subcategoria s
        INNER JOIN categoria c
                ON c.id_categoria = s.id_categoria
        WHERE s.id_subcategoria = p_id_subcategoria;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20903,
                'No existe la subcategoria indicada.'
            );
    END;

    IF v_tipo IS NULL OR v_tipo <> 'GASTO' THEN
        RAISE_APPLICATION_ERROR(
            -20915,
            'La subcategoria debe pertenecer al tipo GASTO.'
        );
    END IF;

    IF p_id_presupuesto IS NOT NULL THEN
        BEGIN
            SELECT p.anio_inicio * 12 + p.mes_inicio,
                   p.anio_fin * 12 + p.mes_fin
            INTO v_inicio_presupuesto,
                 v_fin_presupuesto
            FROM presupuesto p
            WHERE p.id_presupuesto = p_id_presupuesto;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(
                    -20904,
                    'No existe el presupuesto indicado.'
                );
        END;

        IF (p_anio * 12 + p_mes)
           NOT BETWEEN v_inicio_presupuesto AND v_fin_presupuesto
        THEN
            RAISE_APPLICATION_ERROR(
                -20905,
                'El anio y mes estan fuera de la vigencia del presupuesto.'
            );
        END IF;
    END IF;

    v_referencia := TRUNC(p_fecha_referencia);

    v_inicio_mes := TO_DATE(
        LPAD(p_anio, 4, '0') || LPAD(p_mes, 2, '0') || '01',
        'YYYYMMDD'
    );

    v_fin_mes := LAST_DAY(v_inicio_mes);

    IF v_referencia < v_inicio_mes THEN
        RETURN NULL;
    END IF;

    SELECT NVL(SUM(t.monto), 0)
    INTO v_total
    FROM transaccion t
    WHERE t.id_subcategoria = p_id_subcategoria
      AND t.anio = p_anio
      AND t.mes = p_mes
      AND t.tipo_transaccion = 'GASTO'
      AND t.fecha < v_referencia + 1
      AND (
          p_id_presupuesto IS NULL
          OR t.id_presupuesto = p_id_presupuesto
      );

    v_dias_mes := v_fin_mes - v_inicio_mes + 1;

    v_dias_transcurridos :=
        LEAST(v_referencia, v_fin_mes) - v_inicio_mes + 1;

    RETURN ROUND(
        v_total / v_dias_transcurridos * v_dias_mes,
        2
    );
END;

CREATE OR REPLACE FUNCTION fn_obtener_promedio_gasto_subcategoria (
    p_id_usuario       IN usuario.id_usuario%TYPE,
    p_id_subcategoria  IN subcategoria.id_subcategoria%TYPE,
    p_cantidad_meses   IN NUMBER,
    p_fecha_referencia IN DATE DEFAULT SYSDATE
)
RETURN NUMBER
AS
    v_existe         NUMBER;
    v_tipo           categoria.tipo%TYPE;
    v_referencia     DATE;
    v_periodo_inicio NUMBER;
    v_periodo_fin    NUMBER;
    v_total          NUMBER;
BEGIN
    IF p_fecha_referencia IS NULL THEN
        RAISE_APPLICATION_ERROR(
            -20911,
            'La fecha de referencia es obligatoria.'
        );
    END IF;

    IF p_cantidad_meses IS NULL
       OR p_cantidad_meses <> TRUNC(p_cantidad_meses)
       OR p_cantidad_meses < 1
    THEN
        RAISE_APPLICATION_ERROR(
            -20918,
            'La cantidad de meses debe ser un entero mayor que cero.'
        );
    END IF;

    SELECT COUNT(*)
    INTO v_existe
    FROM usuario
    WHERE id_usuario = p_id_usuario;

    IF v_existe = 0 THEN
        RAISE_APPLICATION_ERROR(
            -20801,
            'No existe el usuario indicado.'
        );
    END IF;

    BEGIN
        SELECT c.tipo
        INTO v_tipo
        FROM subcategoria s
        INNER JOIN categoria c
                ON c.id_categoria = s.id_categoria
        WHERE s.id_subcategoria = p_id_subcategoria;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            RAISE_APPLICATION_ERROR(
                -20903,
                'No existe la subcategoria indicada.'
            );
    END IF;

    IF v_tipo IS NULL OR v_tipo <> 'GASTO' THEN
        RAISE_APPLICATION_ERROR(
            -20915,
            'La subcategoria debe pertenecer al tipo GASTO.'
        );
    END IF;

    v_referencia := TRUNC(p_fecha_referencia);

    v_periodo_fin :=
        EXTRACT(YEAR FROM v_referencia) * 12
        + EXTRACT(MONTH FROM v_referencia);

    v_periodo_inicio := v_periodo_fin - p_cantidad_meses;

    IF v_periodo_inicio < 13 THEN
        RAISE_APPLICATION_ERROR(
            -20918,
            'La cantidad de meses excede el rango de fechas permitido.'
        );
    END IF;

    SELECT NVL(SUM(t.monto), 0)
    INTO v_total
    FROM transaccion t
    WHERE t.id_usuario = p_id_usuario
      AND t.id_subcategoria = p_id_subcategoria
      AND t.tipo_transaccion = 'GASTO'
      AND (t.anio * 12 + t.mes) >= v_periodo_inicio
      AND (t.anio * 12 + t.mes) < v_periodo_fin
      AND t.fecha < v_referencia + 1;

    RETURN ROUND(v_total / p_cantidad_meses, 2);
END;

CREATE OR REPLACE FUNCTION fn_validar_vigencia_presupuesto (
    p_fecha          IN DATE,
    p_id_presupuesto IN presupuesto.id_presupuesto%TYPE
)
RETURN NUMBER
AS
    v_valida NUMBER;
BEGIN
    IF p_fecha IS NULL OR p_id_presupuesto IS NULL THEN
        RETURN 0;
    END IF;

    SELECT COUNT(*)
      INTO v_valida
      FROM presupuesto p
     WHERE p.id_presupuesto = p_id_presupuesto
       AND (
           EXTRACT(YEAR FROM p_fecha) * 12
           + EXTRACT(MONTH FROM p_fecha)
       ) BETWEEN (p.anio_inicio * 12 + p.mes_inicio)
             AND (p.anio_fin * 12 + p.mes_fin);

    RETURN v_valida;
END;

CREATE OR REPLACE FUNCTION fn_obtener_categoria_por_subcategoria (
    p_id_subcategoria IN subcategoria.id_subcategoria%TYPE
)
RETURN NUMBER
AS
    v_id_categoria categoria.id_categoria%TYPE;
BEGIN
    SELECT id_categoria
      INTO v_id_categoria
      FROM subcategoria
     WHERE id_subcategoria = p_id_subcategoria;

    RETURN v_id_categoria;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN NULL;
END;