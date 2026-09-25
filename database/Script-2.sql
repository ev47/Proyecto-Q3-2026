
CREATE OR ALTER VIEW vista_ventas_por_fecha AS
SELECT 
    f.id AS factura_id,
    f.fecha,
    c.nombre AS cliente,
    f.subtotal,
    f.descuento,
    f.impuesto,
    f.total
FROM facturas f
JOIN clientes c ON f.cliente_id = c.id
ORDER BY f.fecha DESC;

CREATE OR ALTER VIEW vista_ventas_por_cliente AS
SELECT 
    c.id AS cliente_id,
    c.nombre AS cliente,
    COUNT(f.id) AS total_facturas,
    SUM(f.total) AS total_comprado
FROM clientes c
LEFT JOIN facturas f ON f.cliente_id = c.id
GROUP BY c.id, c.nombre
ORDER BY total_comprado DESC;


CREATE OR ALTER VIEW vista_productos_mas_vendidos AS
SELECT 
    p.id AS producto_id,
    p.nombre AS producto,
    SUM(df.cantidad) AS total_vendido,
    SUM(df.subtotal) AS total_ingresos
FROM detalleFactura df
JOIN productos p ON df.producto_id = p.id
GROUP BY p.id, p.nombre
ORDER BY total_vendido DESC;

CREATE OR ALTER VIEW vista_ventas_por_dia AS
SELECT 
    CAST(f.fecha AS DATE) AS dia,
    COUNT(f.id) AS cantidad_facturas,
    SUM(f.total) AS total_ventas
FROM facturas f
GROUP BY CAST(f.fecha AS DATE)
ORDER BY dia DESC;

CREATE OR ALTER VIEW vista_inventario_bajo AS
SELECT 
    p.id,
    p.nombre,
    e.cantidad
FROM productos p
JOIN existenciaProducto e ON p.id = e.producto_id
WHERE e.cantidad < 20;
