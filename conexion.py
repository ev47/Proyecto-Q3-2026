import os
from typing import Any

import oracledb
from dotenv import load_dotenv

load_dotenv()

def obtener_conexion() -> oracledb.Connection:
    """
    Abre una conexión con Oracle utilizando las variables del archivo .env.
    La función que la utilice debe cerrar la conexión al terminar.
    """

    usuario = os.getenv("ORACLE_USER")
    contrasena = os.getenv("ORACLE_PASSWORD")
    host = os.getenv("ORACLE_HOST", "localhost")
    puerto_texto = os.getenv("ORACLE_PORT", "1521")
    servicio = os.getenv("ORACLE_SERVICE", "FREEPDB1")

    if not usuario:
        raise ValueError("Falta ORACLE_USER en el archivo .env.")

    if not contrasena:
        raise ValueError("Falta ORACLE_PASSWORD en el archivo .env.")

    try:
        puerto = int(puerto_texto)
    except ValueError as error:
        raise ValueError("ORACLE_PORT debe contener un número válido.") from error

    return oracledb.connect(
        user=usuario,
        password=contrasena,
        host=host,
        port=puerto,
        service_name=servicio,
    )


def probar_conexion() -> dict[str, Any]:
    """
    Comprueba la conexión sin utilizar tablas del proyecto.
    Consulta únicamente información interna de Oracle mediante DUAL.
    """

    conexion = None
    cursor = None

    try:
        conexion = obtener_conexion()
        cursor = conexion.cursor()

        cursor.execute(
            """
            SELECT
                SYS_CONTEXT('USERENV', 'CURRENT_USER') AS usuario,
                SYS_CONTEXT('USERENV', 'SERVICE_NAME') AS servicio,
                SYS_CONTEXT('USERENV', 'DB_NAME') AS base_datos,
                SYSDATE AS fecha_servidor
            FROM DUAL
            """
        )

        usuario, servicio, base_datos, fecha_servidor = cursor.fetchone()

        return {
            "correcto": True,
            "usuario": usuario,
            "servicio": servicio,
            "base_datos": base_datos,
            "fecha_servidor": fecha_servidor,
            "mensaje": "Conexión realizada correctamente.",
        }

    except (oracledb.Error, ValueError) as error:
        return {
            "correcto": False,
            "mensaje": str(error),
        }

    finally:
        if cursor is not None:
            cursor.close()

        if conexion is not None:
            conexion.close()


if __name__ == "__main__":
    resultado = probar_conexion()

    if resultado["correcto"]:
        print("Conexión exitosa con Oracle")
        print(f"Usuario: {resultado['usuario']}")
        print(f"Servicio: {resultado['servicio']}")
        print(f"Base de datos: {resultado['base_datos']}")
        print(f"Fecha del servidor: {resultado['fecha_servidor']}")
    else:
        print("No se pudo conectar con Oracle")
        print(resultado["mensaje"])