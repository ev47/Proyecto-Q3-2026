CREATE OR ALTER PROCEDURE insertar_proveedor (
    p_codigo VARCHAR(50),
    p_nombre VARCHAR(100),
    p_direccion VARCHAR(200)
)
AS
BEGIN
  INSERT INTO proveedores (codigo, nombre, direccion)
  VALUES (:p_codigo, :p_nombre, :p_direccion);
END;


SELECT * FROM usuarios;

SELECT * FROM vista_usuarios;

SELECT * FROM vista_roles_por_usuario;

SELECT * FROM usuarioRol;

SELECT *FROM ROLES r ;

SELECT * FROM proveedores;

SELECT * FROM PRODUCTOS p  

SELECT * FROM CATEGORIAS;










