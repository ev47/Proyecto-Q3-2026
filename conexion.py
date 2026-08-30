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

def probar_conexion() -> dict[str, bool | str]:
    """
    Comprueba que Oracle responda correctamente sin ejecutar
    consultas SQL directas.
    """

    conexion = None

    try:
        conexion = obtener_conexion()
        conexion.ping()

        return {
            "correcto": True,
            "mensaje": "Conexión realizada correctamente.",
        }

    except (oracledb.Error, ValueError) as error:
        return {
            "correcto": False,
            "mensaje": str(error),
        }

    finally:
        if conexion is not None:
            conexion.close()



if __name__ == "__main__":
    resultado = probar_conexion()

    if resultado["correcto"]:
        print("Conexión exitosa con Oracle")
        print(resultado["mensaje"])
    else:
        print("No se pudo conectar con Oracle")
        print(resultado["mensaje"])