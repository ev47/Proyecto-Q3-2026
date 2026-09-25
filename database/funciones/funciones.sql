
CREATE OR REPLACE TRIGGER trg_usuario_aud_upd
BEFORE UPDATE ON usuario
FOR EACH ROW
BEGIN
    :NEW.modificado_por := USER;
    :NEW.modificado_en := SYSTIMESTAMP;
END;



CREATE OR REPLACE TRIGGER trg_categoria_aud_upd
BEFORE UPDATE ON categoria
FOR EACH ROW
BEGIN
    :NEW.modificado_por := USER;
    :NEW.modificado_en := SYSTIMESTAMP;
END;



CREATE OR REPLACE TRIGGER trg_subcategoria_aud_upd
BEFORE UPDATE ON subcategoria
FOR EACH ROW
BEGIN
    :NEW.modificado_por := USER;
    :NEW.modificado_en := SYSTIMESTAMP;
END;



CREATE OR REPLACE TRIGGER trg_presupuesto_aud_upd
BEFORE UPDATE ON presupuesto
FOR EACH ROW
BEGIN
    :NEW.modificado_por := USER;
    :NEW.modificado_en := SYSTIMESTAMP;
END;



CREATE OR REPLACE TRIGGER trg_detalle_aud_upd
BEFORE UPDATE ON presupuesto_detalle
FOR EACH ROW
BEGIN
    :NEW.modificado_por := USER;
    :NEW.modificado_en := SYSTIMESTAMP;
END;


CREATE OR REPLACE TRIGGER trg_obligacion_aud_upd
BEFORE UPDATE ON obligacion_fija
FOR EACH ROW
BEGIN
    :NEW.modificado_por := USER;
    :NEW.modificado_en := SYSTIMESTAMP;
END;



CREATE OR REPLACE TRIGGER trg_transaccion_aud_upd
BEFORE UPDATE ON transaccion
FOR EACH ROW
BEGIN
    :NEW.modificado_por := USER;
    :NEW.modificado_en := SYSTIMESTAMP;
END;



CREATE OR REPLACE TRIGGER trg_categoria_subcat_def
AFTER INSERT ON categoria
FOR EACH ROW
BEGIN
    INSERT INTO subcategoria (
        id_categoria,
        nombre,
        descripcion,
        indicador_activa,
        indicador_por_defecto,
        creado_por,
        creado_en
    )
    VALUES (
        :NEW.id_categoria,
        'General',
        'Subcategoria general de ' || :NEW.nombre,
        'S',
        'S',
        :NEW.creado_por,
        SYSTIMESTAMP
    );
END;
        