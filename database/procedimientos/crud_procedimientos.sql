CREATE OR ALTER VIEW vista_usuarios AS
SELECT id, usuario, nombre FROM usuarios;

CREATE OR ALTER PROCEDURE insertar_usuario (
    p_usuario VARCHAR(50),
    p_clave VARCHAR(5000),
    p_nombre VARCHAR(100)
)
AS
BEGIN
  INSERT INTO usuarios (usuario, clave, nombre)
  VALUES (:p_usuario, :p_clave, :p_nombre);
END;

CREATE OR ALTER PROCEDURE eliminar_usuario (
    p_id INTEGER
)
AS
BEGIN
  DELETE FROM usuarios WHERE id = :p_id;
END;

CREATE OR ALTER PROCEDURE actualizar_usuario (
    p_id INTEGER,
    p_usuario VARCHAR(50),
    p_clave VARCHAR(5000),
    p_nombre VARCHAR(100)
)
AS
BEGIN
  UPDATE usuarios
  SET usuario = :p_usuario,
      clave = :p_clave,
      nombre = :p_nombre
  WHERE id = :p_id;
END;

CREATE OR ALTER PROCEDURE autenticar_usuario (
    p_usuario VARCHAR(50),
    p_clave VARCHAR(5000)
)
RETURNS (
    usuario_valido SMALLINT,
    nombre_usuario VARCHAR(100)
)
AS
BEGIN
  SELECT 1, nombre
  FROM usuarios
  WHERE usuario = :p_usuario AND clave = :p_clave
  INTO :usuario_valido, :nombre_usuario;

  IF (:usuario_valido IS NULL) THEN
  BEGIN
    usuario_valido = 0;
    nombre_usuario = '';
  END
END;

CREATE OR ALTER PROCEDURE insertar_rol (
    p_nombre VARCHAR(50)
)
AS
BEGIN
  INSERT INTO roles (nombre) VALUES (:p_nombre);
END;



CREATE OR ALTER PROCEDURE insertar_privilegio (
    p_nombre VARCHAR(50)
)
AS
BEGIN
  INSERT INTO privilegios (nombre) VALUES (:p_nombre);
END;

CREATE OR ALTER PROCEDURE asignar_rol_a_usuario (
    p_usuario_id INTEGER,
    p_rol_id INTEGER
)
AS
BEGIN
  INSERT INTO usuarioRol (usuario_id, rol_id)
  VALUES (:p_usuario_id, :p_rol_id);
END;

CREATE OR ALTER PROCEDURE asignar_privilegio_a_rol (
    p_rol_id INTEGER,
    p_privilegio_id INTEGER
)
AS
BEGIN
  INSERT INTO rolPrivilegio (rol_id, privilegio_id)
  VALUES (:p_rol_id, :p_privilegio_id);
END;

CREATE OR ALTER VIEW vista_privilegios_usuario AS
SELECT u.id AS usuario_id, u.usuario, u.nombre,
       r.nombre AS rol,
       p.nombre AS privilegio
FROM usuarios u
JOIN usuarioRol ur ON u.id = ur.usuario_id
JOIN roles r ON ur.rol_id = r.id
JOIN rolPrivilegio rp ON r.id = rp.rol_id
JOIN privilegios p ON rp.privilegio_id = p.id;

IF (NOT EXISTS (
    SELECT 1 FROM usuarioRol WHERE usuario_id = :p_usuario_id AND rol_id = :p_rol_id
)) THEN
BEGIN
    INSERT INTO usuarioRol (usuario_id, rol_id)
    VALUES (:p_usuario_id, :p_rol_id);
END

CREATE OR ALTER VIEW vista_roles_por_usuario AS
SELECT u.id AS usuario_id, u.usuario, r.nombre AS rol
FROM usuarios u
JOIN usuarioRol ur ON u.id = ur.usuario_id
JOIN roles r ON ur.rol_id = r.id;

-- Parte de productos y Inventarios
-- cree esta tabla para que me permita llevar el stock actualizado



CREATE TABLE existenciaProducto (
    producto_id INTEGER PRIMARY KEY REFERENCES productos(id),
    cantidad INTEGER DEFAULT 0
);

CREATE OR ALTER PROCEDURE insertar_producto (
    p_codigo VARCHAR(50),
    p_nombre VARCHAR(100),
    p_costo NUMERIC(10,2),
    p_categoria_id INTEGER,
    p_marca_id INTEGER
)
AS
DECLARE VARIABLE v_ganancia NUMERIC(5,2);
DECLARE VARIABLE v_precio NUMERIC(10,2);
DECLARE VARIABLE v_id INTEGER;
BEGIN
  -- Obtener el porcentaje de ganancia desde la categoría
  SELECT porcentaje_de_ganancia
  FROM categorias
  WHERE id = :p_categoria_id
  INTO :v_ganancia;

  -- Calcular el precio final
  v_precio = p_costo + (p_costo * v_ganancia / 100);

  -- Insertar producto
  INSERT INTO productos (codigo, nombre, costo, precio, categoria_id, marca_id)
  VALUES (:p_codigo, :p_nombre, :p_costo, :v_precio, :p_categoria_id, :p_marca_id)
  RETURNING id INTO :v_id;

  -- Insertar en existencia
  INSERT INTO existenciaProducto (producto_id, cantidad)
  VALUES (:v_id, 0);
END;

CREATE OR ALTER VIEW vista_productos_activos AS
SELECT p.id, p.codigo, p.nombre, p.precio, p.estado,
       c.nombre AS categoria, m.nombre AS marca,
       e.cantidad AS existencia
FROM productos p
JOIN categorias c ON p.categoria_id = c.id
JOIN marcas m ON p.marca_id = m.id
JOIN existenciaProducto e ON p.id = e.producto_id
WHERE p.estado = 1;

-- registrar compras

CREATE OR ALTER PROCEDURE registrar_compra(
p_proveedor_id INTEGER,
p_TOTAL NUMERIC(10,2) 
)
RETURNS (
compra_id INTEGER
)
AS
BEGIN
	INSERT INTO compras (proveedor_id,total)
	VALUES (:p_proveedor_id, :p_total)
	RETURNING id INTO :compra_id;
END

CREATE OR ALTER PROCEDURE insertar_detalle_compra (
    p_compra_id INTEGER,
    p_producto_id INTEGER,
    p_cantidad INTEGER,
    p_subtotal NUMERIC(10,2),
    p_numero_detalle INTEGER
)
AS
BEGIN
  INSERT INTO detalleCompra (compra_id, producto_id, cantidad, subtotal, numero_detalle)
  VALUES (:p_compra_id, :p_producto_id, :p_cantidad, :p_subtotal, :p_numero_detalle);

  -- Actualizar existencia
  UPDATE existenciaProducto
  SET cantidad = cantidad + :p_cantidad
  WHERE producto_id = :p_producto_id;
END;

CREATE OR ALTER PROCEDURE registrar_factura (
    p_cliente_id INTEGER,
    p_subtotal NUMERIC(10,2),
    p_descuento NUMERIC(10,2)
)
RETURNS (
    factura_id INTEGER
)
AS
DECLARE VARIABLE impuesto NUMERIC(10,2);
DECLARE VARIABLE total NUMERIC(10,2);
BEGIN
  impuesto = p_subtotal * 0.15;
  total = (p_subtotal - p_descuento) + impuesto;

  INSERT INTO facturas (cliente_id, subtotal, impuesto, descuento, total)
  VALUES (:p_cliente_id, :p_subtotal, :impuesto, :p_descuento, :total)
  RETURNING id INTO :factura_id;
END;

CREATE OR ALTER PROCEDURE insertar_detalle_factura (
    p_factura_id INTEGER,
    p_producto_id INTEGER,
    p_cantidad INTEGER,
    p_precioVenta NUMERIC(10,2),
    p_numeroDetalle INTEGER
)
AS
DECLARE VARIABLE subtotal NUMERIC(10,2);
BEGIN
  subtotal = p_cantidad * p_precioVenta;

  INSERT INTO detalleFactura (factura_id, producto_id, cantidad, precioVenta, subtotal, numeroDetalle)
  VALUES (:p_factura_id, :p_producto_id, :p_cantidad, :p_precioVenta, :subtotal, :p_numeroDetalle);

  -- Actualizar existencia
  UPDATE existenciaProducto
  SET cantidad = cantidad - :p_cantidad
  WHERE producto_id = :p_producto_id;
END;

CREATE OR ALTER PROCEDURE registrar_ajuste (
    p_tipo_ajuste VARCHAR(20),
    p_total_producto INTEGER
)
RETURNS (
    ajuste_id INTEGER
)
AS
BEGIN
  INSERT INTO ajustesInventario (tipo_ajuste, total_producto)
  VALUES (:p_tipo_ajuste, :p_total_producto)
  RETURNING id INTO :ajuste_id;
END;

CREATE OR ALTER PROCEDURE insertar_detalle_ajuste (
    p_ajuste_id INTEGER,
    p_producto_id INTEGER,
    p_cantidad INTEGER,
    p_numero_detalle INTEGER
)
AS
DECLARE VARIABLE tipo_ajuste VARCHAR(20);
BEGIN
  -- Insertar detalle
  INSERT INTO detalleAjuste (ajuste_id, producto_id, cantidad, numero_detalle)
  VALUES (:p_ajuste_id, :p_producto_id, :p_cantidad, :p_numero_detalle);

  -- Detectar tipo
  SELECT tipo_ajuste FROM ajustesInventario
  WHERE id = :p_ajuste_id
  INTO :tipo_ajuste;

  -- Actualizar existencia
  IF (tipo_ajuste = 'entrada') THEN
    UPDATE existenciaProducto SET cantidad = cantidad + :p_cantidad
    WHERE producto_id = :p_producto_id;
  ELSE
    UPDATE existenciaProducto SET cantidad = cantidad - :p_cantidad
    WHERE producto_id = :p_producto_id;
END;

CREATE TABLE auditoriaInventario (
    id INTEGER GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,
    operacion VARCHAR(20),
    producto_id INTEGER,
    cantidad INTEGER,
    costo NUMERIC(10,2),
    precio NUMERIC(10,2),
    inventarioAntes INTEGER,
    inventarioDespues INTEGER,
    fecha TIMESTAMP DEFAULT CURRENT_TIMESTAMP(),
    usuario VARCHAR(100)
);
CREATE OR ALTER VIEW vista_existencia_productos AS
SELECT p.id, p.codigo, p.nombre, e.cantidad
FROM productos p
JOIN existenciaProducto e ON p.id = e.producto_id
WHERE p.estado = 1;

-- Area Facturacion y Ventas 













