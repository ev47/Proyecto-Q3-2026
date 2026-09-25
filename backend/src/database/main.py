from datetime import date
from decimal import Decimal, InvalidOperation

import oracledb

from conexion import obtener_conexion


class SistemaPresupuestoConsola:

    def __init__(self, conexion):
        self.conexion = conexion
        self.usuario = None

    @staticmethod
    def pausa():
        input("\nPresione Enter para continuar...")

    @staticmethod
    def titulo(texto):
        print("\n" + "=" * 60)
        print(texto)
        print("=" * 60)

    @staticmethod
    def leer_texto(mensaje, obligatorio=True):
        while True:
            valor = input(mensaje).strip()

            if valor or not obligatorio:
                return valor if valor else None

            print("El valor es obligatorio.")

    @staticmethod
    def leer_entero(mensaje, minimo=None, maximo=None, opcional=False):
        while True:
            valor = input(mensaje).strip()

            if opcional and not valor:
                return None

            try:
                numero = int(valor)

                if minimo is not None and numero < minimo:
                    print(f"El valor minimo es {minimo}.")
                    continue

                if maximo is not None and numero > maximo:
                    print(f"El valor maximo es {maximo}.")
                    continue

                return numero

            except ValueError:
                print("Ingrese un numero entero valido.")

    @staticmethod
    def leer_decimal(mensaje, minimo=None):
        while True:
            valor = input(mensaje).strip().replace(",", ".")

            try:
                numero = Decimal(valor)

                if not numero.is_finite():
                    print("Ingrese un monto valido.")
                    continue

                if minimo is not None and numero < Decimal(str(minimo)):
                    print(f"El valor minimo es {minimo}.")
                    continue

                return numero

            except InvalidOperation:
                print("Ingrese un monto valido.")

    @staticmethod
    def leer_fecha(mensaje, opcional=False):
        while True:
            valor = input(mensaje).strip()

            if opcional and not valor:
                return None

            try:
                return date.fromisoformat(valor)

            except ValueError:
                print("Use el formato AAAA-MM-DD.")

    @staticmethod
    def leer_valor_permitido(mensaje, permitidos, opcional=False):
        permitidos = tuple(valor.upper() for valor in permitidos)

        while True:
            valor = input(mensaje).strip().upper()

            if opcional and not valor:
                return None

            if valor in permitidos:
                return valor

            print("Valores permitidos: " + ", ".join(permitidos))

    @staticmethod
    def confirmar(mensaje):
        respuesta = input(f"{mensaje} (S/N): ").strip().upper()
        return respuesta == "S"

    @staticmethod
    def obtener_id(variable):
        valor = variable.getvalue()

        if valor is None:
            raise RuntimeError("Oracle no devolvio el ID esperado.")

        return int(valor)

    @staticmethod
    def mostrar_cursor(cursor_resultado):
        columnas = [columna[0] for columna in cursor_resultado.description]
        filas = cursor_resultado.fetchall()

        if not filas:
            print("\nNo se encontraron registros.")
            return

        textos = [
            ["NULL" if valor is None else str(valor) for valor in fila]
            for fila in filas
        ]

        anchos = []

        for indice, columna in enumerate(columnas):
            contenido = [len(fila[indice]) for fila in textos]
            anchos.append(min(max([len(columna)] + contenido), 30))

        encabezado = " | ".join(
            columnas[i][:anchos[i]].ljust(anchos[i])
            for i in range(len(columnas))
        )

        separador = "-+-".join("-" * ancho for ancho in anchos)

        print("\n" + encabezado)
        print(separador)

        for fila in textos:
            print(
                " | ".join(
                    fila[i][:anchos[i]].ljust(anchos[i])
                    for i in range(len(columnas))
                )
            )

    def ejecutar_consulta(self, procedimiento, antes=None, despues=None):
        antes = antes or []
        despues = despues or []

        cursor = self.conexion.cursor()
        resultado = self.conexion.cursor()

        try:
            parametros = list(antes) + [resultado] + list(despues)

            cursor.callproc(procedimiento, parametros)
            self.mostrar_cursor(resultado)

            return True

        except oracledb.Error as error:
            print(f"\nError de Oracle: {error}")
            return False

        finally:
            resultado.close()
            cursor.close()

    def ejecutar_cambio(self, procedimiento, parametros):
        cursor = self.conexion.cursor()

        try:
            cursor.callproc(procedimiento, parametros)
            self.conexion.commit()

            return True

        except oracledb.Error as error:
            self.conexion.rollback()
            print(f"\nError de Oracle: {error}")

            return False

        finally:
            cursor.close()

    def registrar_usuario(self):
        self.titulo("REGISTRO DE USUARIO")

        nombres = self.leer_texto("Nombres: ")
        apellidos = self.leer_texto("Apellidos: ")
        correo = self.leer_texto("Correo: ")
        salario = self.leer_decimal("Salario mensual base: ", 0)

        cursor = self.conexion.cursor()
        id_salida = cursor.var(oracledb.DB_TYPE_NUMBER)

        try:
            cursor.callproc(
                "SP_INSERTAR_USUARIO",
                [nombres, apellidos, correo, salario, id_salida]
            )

            id_usuario = self.obtener_id(id_salida)
            self.conexion.commit()

            self.usuario = {
                "id_usuario": id_usuario,
                "nombres": nombres,
                "apellidos": apellidos,
                "correo": correo,
                "salario": salario,
                "estado": "ACTIVO"
            }

            print(f"\nRegistro completado. Su ID es {id_usuario}.")
            return True

        except (oracledb.Error, RuntimeError) as error:
            self.conexion.rollback()
            print(f"\nNo se pudo registrar el usuario: {error}")

            return False

        finally:
            cursor.close()

    def iniciar_sesion(self):
        self.titulo("INGRESO AL SISTEMA")

        correo = self.leer_texto("Correo registrado: ")

        cursor = self.conexion.cursor()
        resultado = self.conexion.cursor()

        try:
            cursor.callproc(
                "SP_INGRESAR_USUARIO_CORREO",
                [correo, resultado]
            )

            fila = resultado.fetchone()

            if fila is None:
                print("\nOracle no devolvio los datos del usuario.")
                return False

            self.usuario = {
                "id_usuario": fila[0],
                "nombres": fila[1],
                "apellidos": fila[2],
                "correo": fila[3],
                "salario": fila[4],
                "estado": fila[5]
            }

            print(f"\nBienvenido, {fila[1]} {fila[2]}.")
            return True

        except oracledb.Error as error:
            print(f"\nNo se pudo iniciar sesion: {error}")
            return False

        finally:
            resultado.close()
            cursor.close()

    def menu_inicio(self):
        while True:
            self.titulo("SISTEMA DE PRESUPUESTO PERSONAL")

            print("1. Registrar usuario")
            print("2. Ingresar con correo")
            print("0. Salir")

            opcion = input("Seleccione una opcion: ").strip()

            if opcion == "1":
                if self.registrar_usuario():
                    self.menu_principal()

            elif opcion == "2":
                if self.iniciar_sesion():
                    self.menu_principal()

            elif opcion == "0":
                print("\nPrograma finalizado.")
                return

            else:
                print("\nOpcion invalida.")
                self.pausa()

    def menu_principal(self):
        while self.usuario is not None:
            self.titulo("MENU PRINCIPAL")

            print(
                f"Usuario: {self.usuario['nombres']} "
                f"{self.usuario['apellidos']}"
            )

            print("1. Mi perfil")
            print("2. Categorias y subcategorias")
            print("3. Presupuestos y detalles")
            print("4. Obligaciones fijas")
            print("5. Transacciones")
            print("0. Cerrar sesion")

            opcion = input("Seleccione una opcion: ").strip()

            if opcion == "1":
                self.menu_perfil()

            elif opcion == "2":
                self.menu_categorias()

            elif opcion == "3":
                self.menu_presupuestos()

            elif opcion == "4":
                self.menu_obligaciones()

            elif opcion == "5":
                self.menu_transacciones()

            elif opcion == "0":
                self.usuario = None
                print("\nSesion cerrada.")

            else:
                print("\nOpcion invalida.")
                self.pausa()

    def menu_perfil(self):
        while self.usuario is not None:
            self.titulo("MI PERFIL")

            print("1. Consultar perfil")
            print("2. Actualizar perfil")
            print("3. Desactivar usuario")
            print("0. Regresar")

            opcion = input("Seleccione una opcion: ").strip()

            if opcion == "1":
                self.ejecutar_consulta(
                    "SP_CONSULTAR_USUARIO",
                    [self.usuario["id_usuario"]]
                )
                self.pausa()

            elif opcion == "2":
                nombres = self.leer_texto("Nuevos nombres: ")
                apellidos = self.leer_texto("Nuevos apellidos: ")
                correo = self.leer_texto("Nuevo correo: ")
                salario = self.leer_decimal("Nuevo salario mensual: ", 0)

                actualizado = self.ejecutar_cambio(
                    "SP_ACTUALIZAR_USUARIO",
                    [
                        self.usuario["id_usuario"],
                        nombres,
                        apellidos,
                        correo,
                        salario
                    ]
                )

                if actualizado:
                    self.usuario.update({
                        "nombres": nombres,
                        "apellidos": apellidos,
                        "correo": correo,
                        "salario": salario
                    })

                    print("\nPerfil actualizado correctamente.")

                self.pausa()

            elif opcion == "3":
                if self.confirmar("¿Desea desactivar su usuario?"):
                    desactivado = self.ejecutar_cambio(
                        "SP_ELIMINAR_USUARIO",
                        [self.usuario["id_usuario"]]
                    )

                    if desactivado:
                        print("\nUsuario desactivado.")
                        self.usuario = None
                        return

                self.pausa()

            elif opcion == "0":
                return

            else:
                print("\nOpcion invalida.")
                self.pausa()

    def menu_categorias(self):
        while True:
            self.titulo("CATEGORIAS Y SUBCATEGORIAS")

            print("1. Listar categorias")
            print("2. Consultar categoria")
            print("3. Insertar categoria")
            print("4. Actualizar categoria")
            print("5. Eliminar categoria")
            print("6. Administrar subcategorias")
            print("0. Regresar")

            opcion = input("Seleccione una opcion: ").strip()

            if opcion == "1":
                tipo = self.leer_valor_permitido(
                    "Tipo [INGRESO/GASTO/AHORRO] o Enter para todas: ",
                    ("INGRESO", "GASTO", "AHORRO"),
                    True
                )

                self.ejecutar_consulta(
                    "SP_LISTAR_CATEGORIAS",
                    despues=[tipo]
                )
                self.pausa()

            elif opcion == "2":
                id_categoria = self.leer_entero("ID de categoria: ", 1)

                self.ejecutar_consulta(
                    "SP_CONSULTAR_CATEGORIA",
                    [id_categoria]
                )
                self.pausa()

            elif opcion == "3":
                self.insertar_categoria()

            elif opcion == "4":
                id_categoria = self.leer_entero("ID de categoria: ", 1)
                nombre = self.leer_texto("Nuevo nombre: ")
                descripcion = self.leer_texto("Nueva descripcion: ")

                actualizado = self.ejecutar_cambio(
                    "SP_ACTUALIZAR_CATEGORIA",
                    [id_categoria, nombre, descripcion]
                )

                if actualizado:
                    print("\nCategoria actualizada.")

                self.pausa()

            elif opcion == "5":
                id_categoria = self.leer_entero("ID de categoria: ", 1)

                if self.confirmar("¿Eliminar la categoria?"):
                    eliminado = self.ejecutar_cambio(
                        "SP_ELIMINAR_CATEGORIA",
                        [id_categoria]
                    )

                    if eliminado:
                        print("\nCategoria eliminada.")

                self.pausa()

            elif opcion == "6":
                self.menu_subcategorias()

            elif opcion == "0":
                return

            else:
                print("\nOpcion invalida.")
                self.pausa()

    def insertar_categoria(self):
        nombre = self.leer_texto("Nombre: ")
        descripcion = self.leer_texto("Descripcion: ")

        tipo = self.leer_valor_permitido(
            "Tipo [INGRESO/GASTO/AHORRO]: ",
            ("INGRESO", "GASTO", "AHORRO")
        )

        icono = self.leer_texto("Nombre de icono (opcional): ", False)
        color = self.leer_texto("Color (opcional): ", False)
        orden = self.leer_entero("Orden de presentacion: ", 0)

        cursor = self.conexion.cursor()
        id_salida = cursor.var(oracledb.DB_TYPE_NUMBER)

        try:
            cursor.callproc(
                "SP_INSERTAR_CATEGORIA",
                [nombre, descripcion, tipo, icono, color, orden, id_salida]
            )

            id_registrado = self.obtener_id(id_salida)
            self.conexion.commit()

            print(f"\nCategoria registrada. ID: {id_registrado}")

        except (oracledb.Error, RuntimeError) as error:
            self.conexion.rollback()
            print(f"\nNo se pudo guardar: {error}")

        finally:
            cursor.close()

        self.pausa()

    def menu_subcategorias(self):
        while True:
            self.titulo("SUBCATEGORIAS")

            print("1. Listar por categoria")
            print("2. Consultar subcategoria")
            print("3. Insertar subcategoria")
            print("4. Actualizar subcategoria")
            print("5. Eliminar subcategoria")
            print("0. Regresar")

            opcion = input("Seleccione una opcion: ").strip()

            if opcion == "1":
                id_categoria = self.leer_entero("ID de categoria: ", 1)

                self.ejecutar_consulta(
                    "SP_LISTAR_SUBCATEGORIAS_POR_CATEGORIA",
                    [id_categoria]
                )
                self.pausa()

            elif opcion == "2":
                id_subcategoria = self.leer_entero(
                    "ID de subcategoria: ", 1
                )

                self.ejecutar_consulta(
                    "SP_CONSULTAR_SUBCATEGORIA",
                    [id_subcategoria]
                )
                self.pausa()

            elif opcion == "3":
                self.insertar_subcategoria()

            elif opcion == "4":
                id_subcategoria = self.leer_entero(
                    "ID de subcategoria: ", 1
                )
                nombre = self.leer_texto("Nuevo nombre: ")
                descripcion = self.leer_texto("Nueva descripcion: ")
                activa = self.leer_valor_permitido(
                    "Activa [S/N]: ", ("S", "N")
                )

                actualizado = self.ejecutar_cambio(
                    "SP_ACTUALIZAR_SUBCATEGORIA",
                    [id_subcategoria, nombre, descripcion, activa]
                )

                if actualizado:
                    print("\nSubcategoria actualizada.")

                self.pausa()

            elif opcion == "5":
                id_subcategoria = self.leer_entero(
                    "ID de subcategoria: ", 1
                )

                if self.confirmar("¿Eliminar la subcategoria?"):
                    eliminado = self.ejecutar_cambio(
                        "SP_ELIMINAR_SUBCATEGORIA",
                        [id_subcategoria]
                    )

                    if eliminado:
                        print("\nSubcategoria eliminada.")

                self.pausa()

            elif opcion == "0":
                return

            else:
                print("\nOpcion invalida.")
                self.pausa()

    def insertar_subcategoria(self):
        id_categoria = self.leer_entero("ID de categoria: ", 1)
        nombre = self.leer_texto("Nombre: ")
        descripcion = self.leer_texto("Descripcion: ")

        cursor = self.conexion.cursor()
        id_salida = cursor.var(oracledb.DB_TYPE_NUMBER)

        try:
            cursor.callproc(
                "SP_INSERTAR_SUBCATEGORIA",
                [id_categoria, nombre, descripcion, id_salida]
            )

            id_registrado = self.obtener_id(id_salida)
            self.conexion.commit()

            print(f"\nSubcategoria registrada. ID: {id_registrado}")

        except (oracledb.Error, RuntimeError) as error:
            self.conexion.rollback()
            print(f"\nNo se pudo guardar: {error}")

        finally:
            cursor.close()

        self.pausa()

    def menu_presupuestos(self):
        while True:
            self.titulo("PRESUPUESTOS")

            print("1. Listar mis presupuestos")
            print("2. Consultar presupuesto")
            print("3. Insertar presupuesto")
            print("4. Actualizar presupuesto")
            print("5. Eliminar presupuesto")
            print("6. Administrar detalles")
            print("7. Crear presupuesto completo con detalles")
            print("8. Consultar balance mensual")
            print("9. Consultar resumen mensual de categoria")
            print("10. Cerrar presupuesto y mostrar resumen")
            print("0. Regresar")

            opcion = input("Seleccione una opcion: ").strip()

            if opcion == "1":
                estado = self.leer_valor_permitido(
                    "Estado [ACTIVO/CERRADO/BORRADOR] o Enter para todos: ",
                    ("ACTIVO", "CERRADO", "BORRADOR"),
                    True
                )

                self.ejecutar_consulta(
                    "SP_LISTAR_PRESUPUESTOS_USUARIO",
                    [self.usuario["id_usuario"], estado]
                )
                self.pausa()

            elif opcion == "2":
                id_presupuesto = self.leer_entero(
                    "ID de presupuesto: ", 1
                )

                self.ejecutar_consulta(
                    "SP_CONSULTAR_PRESUPUESTO",
                    [id_presupuesto]
                )
                self.pausa()

            elif opcion == "3":
                self.insertar_presupuesto()

            elif opcion == "4":
                self.actualizar_presupuesto()

            elif opcion == "5":
                id_presupuesto = self.leer_entero(
                    "ID de presupuesto: ", 1
                )

                if self.confirmar("¿Eliminar el presupuesto?"):
                    eliminado = self.ejecutar_cambio(
                        "SP_ELIMINAR_PRESUPUESTO",
                        [id_presupuesto]
                    )

                    if eliminado:
                        print("\nPresupuesto eliminado.")

                self.pausa()

            elif opcion == "6":
                self.menu_detalles()

            elif opcion == "7":
                self.crear_presupuesto_completo()

            elif opcion == "8":
                self.consultar_balance_mensual()

            elif opcion == "9":
                self.consultar_resumen_categoria_mes()

            elif opcion == "10":
                self.cerrar_presupuesto()

            elif opcion == "0":
                return

            else:
                print("\nOpcion invalida.")
                self.pausa()

    def insertar_presupuesto(self):
        nombre = self.leer_texto("Nombre del presupuesto: ")
        anio_inicio = self.leer_entero("Anio de inicio: ", 1)
        mes_inicio = self.leer_entero("Mes de inicio: ", 1, 12)
        anio_fin = self.leer_entero("Anio de finalizacion: ", 1)
        mes_fin = self.leer_entero("Mes de finalizacion: ", 1, 12)
        ingresos = self.leer_decimal("Ingresos planificados: ", 0)
        gastos = self.leer_decimal("Gastos planificados: ", 0)
        ahorro = self.leer_decimal("Ahorro planificado: ", 0)

        cursor = self.conexion.cursor()
        id_salida = cursor.var(oracledb.DB_TYPE_NUMBER)

        try:
            cursor.callproc(
                "SP_INSERTAR_PRESUPUESTO",
                [
                    self.usuario["id_usuario"],
                    nombre,
                    anio_inicio,
                    mes_inicio,
                    anio_fin,
                    mes_fin,
                    ingresos,
                    gastos,
                    ahorro,
                    id_salida
                ]
            )

            id_registrado = self.obtener_id(id_salida)
            self.conexion.commit()

            print(f"\nPresupuesto registrado. ID: {id_registrado}")

        except (oracledb.Error, RuntimeError) as error:
            self.conexion.rollback()
            print(f"\nNo se pudo guardar: {error}")

        finally:
            cursor.close()

        self.pausa()

    def actualizar_presupuesto(self):
        id_presupuesto = self.leer_entero("ID de presupuesto: ", 1)
        nombre = self.leer_texto("Nuevo nombre: ")
        anio_inicio = self.leer_entero("Anio de inicio: ", 1)
        mes_inicio = self.leer_entero("Mes de inicio: ", 1, 12)
        anio_fin = self.leer_entero("Anio de finalizacion: ", 1)
        mes_fin = self.leer_entero("Mes de finalizacion: ", 1, 12)
        ingresos = self.leer_decimal("Ingresos planificados: ", 0)
        gastos = self.leer_decimal("Gastos planificados: ", 0)
        ahorro = self.leer_decimal("Ahorro planificado: ", 0)

        estado = self.leer_valor_permitido(
            "Estado [ACTIVO/CERRADO/BORRADOR]: ",
            ("ACTIVO", "CERRADO", "BORRADOR")
        )

        actualizado = self.ejecutar_cambio(
            "SP_ACTUALIZAR_PRESUPUESTO",
            [
                id_presupuesto,
                nombre,
                anio_inicio,
                mes_inicio,
                anio_fin,
                mes_fin,
                ingresos,
                gastos,
                ahorro,
                estado
            ]
        )

        if actualizado:
            print("\nPresupuesto actualizado.")

        self.pausa()

    def menu_detalles(self):
        while True:
            self.titulo("DETALLES DEL PRESUPUESTO")

            print("1. Listar detalles")
            print("2. Consultar detalle")
            print("3. Insertar detalle")
            print("4. Actualizar monto")
            print("5. Eliminar detalle")
            print("6. Consultar ejecucion mensual de subcategoria")
            print("0. Regresar")

            opcion = input("Seleccione una opcion: ").strip()

            if opcion == "1":
                id_presupuesto = self.leer_entero(
                    "ID de presupuesto: ", 1
                )

                self.ejecutar_consulta(
                    "SP_LISTAR_DETALLES_PRESUPUESTO",
                    [id_presupuesto]
                )
                self.pausa()

            elif opcion == "2":
                id_detalle = self.leer_entero("ID del detalle: ", 1)

                self.ejecutar_consulta(
                    "SP_CONSULTAR_PRESUPUESTO_DETALLE",
                    [id_detalle]
                )
                self.pausa()

            elif opcion == "3":
                self.insertar_detalle()

            elif opcion == "4":
                id_detalle = self.leer_entero("ID del detalle: ", 1)
                monto = self.leer_decimal("Nuevo monto mensual: ", 0)

                actualizado = self.ejecutar_cambio(
                    "SP_ACTUALIZAR_PRESUPUESTO_DETALLE",
                    [id_detalle, monto]
                )

                if actualizado:
                    print("\nDetalle actualizado.")

                self.pausa()

            elif opcion == "5":
                id_detalle = self.leer_entero("ID del detalle: ", 1)

                if self.confirmar("¿Eliminar el detalle?"):
                    eliminado = self.ejecutar_cambio(
                        "SP_ELIMINAR_PRESUPUESTO_DETALLE",
                        [id_detalle]
                    )

                    if eliminado:
                        print("\nDetalle eliminado.")

                self.pausa()

            elif opcion == "6":
                self.consultar_ejecucion_mensual()

            elif opcion == "0":
                return

            else:
                print("\nOpcion invalida.")
                self.pausa()

    def insertar_detalle(self):
        id_presupuesto = self.leer_entero("ID de presupuesto: ", 1)
        id_subcategoria = self.leer_entero("ID de subcategoria: ", 1)
        monto = self.leer_decimal("Monto mensual: ", 0)
        observaciones = self.leer_texto("Observaciones: ")

        cursor = self.conexion.cursor()
        id_salida = cursor.var(oracledb.DB_TYPE_NUMBER)

        try:
            cursor.callproc(
                "SP_INSERTAR_PRESUPUESTO_DETALLE",
                [
                    id_presupuesto,
                    id_subcategoria,
                    monto,
                    observaciones,
                    id_salida
                ]
            )

            id_registrado = self.obtener_id(id_salida)
            self.conexion.commit()

            print(f"\nDetalle registrado. ID: {id_registrado}")

        except (oracledb.Error, RuntimeError) as error:
            self.conexion.rollback()
            print(f"\nNo se pudo guardar: {error}")

        finally:
            cursor.close()

        self.pausa()

    def menu_obligaciones(self):
        while True:
            self.titulo("OBLIGACIONES FIJAS")

            print("1. Listar obligaciones")
            print("2. Consultar obligacion")
            print("3. Insertar obligacion")
            print("4. Actualizar obligacion")
            print("5. Desactivar obligacion")
            print("6. Revisar obligaciones y alertas del mes")
            print("0. Regresar")

            opcion = input("Seleccione una opcion: ").strip()

            if opcion == "1":
                indicador = self.leer_valor_permitido(
                    "Estado [S/N] o Enter para todos: ",
                    ("S", "N"),
                    True
                )

                self.ejecutar_consulta(
                    "SP_LISTAR_OBLIGACIONES_USUARIO",
                    [self.usuario["id_usuario"], indicador]
                )
                self.pausa()

            elif opcion == "2":
                id_obligacion = self.leer_entero(
                    "ID de obligacion: ", 1
                )

                self.ejecutar_consulta(
                    "SP_CONSULTAR_OBLIGACION",
                    [id_obligacion]
                )
                self.pausa()

            elif opcion == "3":
                self.insertar_obligacion()

            elif opcion == "4":
                self.actualizar_obligacion()

            elif opcion == "5":
                id_obligacion = self.leer_entero(
                    "ID de obligacion: ", 1
                )

                if self.confirmar("¿Desactivar la obligacion?"):
                    desactivado = self.ejecutar_cambio(
                        "SP_ELIMINAR_OBLIGACION",
                        [id_obligacion]
                    )

                    if desactivado:
                        print("\nObligacion desactivada.")

                self.pausa()

            elif opcion == "6":
                self.procesar_obligaciones_mes()

            elif opcion == "0":
                return

            else:
                print("\nOpcion invalida.")
                self.pausa()

    def insertar_obligacion(self):
        id_subcategoria = self.leer_entero("ID de subcategoria: ", 1)
        nombre = self.leer_texto("Nombre: ")
        descripcion = self.leer_texto("Descripcion: ")
        monto = self.leer_decimal("Monto fijo mensual: ", 0.01)
        dia_mes = self.leer_entero("Dia de pago: ", 1, 31)

        fecha_inicio = self.leer_fecha(
            "Fecha de inicio [AAAA-MM-DD]: "
        )
        fecha_fin = self.leer_fecha(
            "Fecha final [AAAA-MM-DD] o Enter: ",
            True
        )

        cursor = self.conexion.cursor()
        id_salida = cursor.var(oracledb.DB_TYPE_NUMBER)

        try:
            cursor.callproc(
                "SP_INSERTAR_OBLIGACION",
                [
                    self.usuario["id_usuario"],
                    id_subcategoria,
                    nombre,
                    descripcion,
                    monto,
                    dia_mes,
                    "S",
                    fecha_inicio,
                    fecha_fin,
                    id_salida
                ]
            )

            id_registrado = self.obtener_id(id_salida)
            self.conexion.commit()

            print(f"\nObligacion registrada. ID: {id_registrado}")

        except (oracledb.Error, RuntimeError) as error:
            self.conexion.rollback()
            print(f"\nNo se pudo guardar: {error}")

        finally:
            cursor.close()

        self.pausa()

    def actualizar_obligacion(self):
        id_obligacion = self.leer_entero("ID de obligacion: ", 1)
        id_subcategoria = self.leer_entero("ID de subcategoria: ", 1)
        nombre = self.leer_texto("Nuevo nombre: ")
        descripcion = self.leer_texto("Nueva descripcion: ")
        monto = self.leer_decimal("Nuevo monto mensual: ", 0.01)
        dia_mes = self.leer_entero("Dia de pago: ", 1, 31)

        vigente = self.leer_valor_permitido(
            "Vigente [S/N]: ", ("S", "N")
        )

        fecha_inicio = self.leer_fecha(
            "Fecha de inicio [AAAA-MM-DD]: "
        )
        fecha_fin = self.leer_fecha(
            "Fecha final [AAAA-MM-DD] o Enter: ",
            True
        )

        actualizado = self.ejecutar_cambio(
            "SP_ACTUALIZAR_OBLIGACION",
            [
                id_obligacion,
                id_subcategoria,
                nombre,
                descripcion,
                monto,
                dia_mes,
                vigente,
                fecha_inicio,
                fecha_fin
            ]
        )

        if actualizado:
            print("\nObligacion actualizada.")

        self.pausa()

    def menu_transacciones(self):
        while True:
            self.titulo("TRANSACCIONES")

            print("1. Listar transacciones")
            print("2. Consultar transaccion")
            print("3. Registrar transaccion")
            print("4. Actualizar transaccion")
            print("5. Eliminar transaccion")
            print("0. Regresar")

            opcion = input("Seleccione una opcion: ").strip()

            if opcion == "1":
                id_presupuesto = self.leer_entero(
                    "ID de presupuesto: ", 1
                )
                anio = self.leer_entero(
                    "Anio o Enter: ", 1, opcional=True
                )
                mes = self.leer_entero(
                    "Mes o Enter: ", 1, 12, True
                )
                tipo = self.leer_valor_permitido(
                    "Tipo [INGRESO/GASTO/AHORRO] o Enter: ",
                    ("INGRESO", "GASTO", "AHORRO"),
                    True
                )

                self.ejecutar_consulta(
                    "SP_LISTAR_TRANSACCIONES_PRESUPUESTO",
                    [id_presupuesto, anio, mes, tipo]
                )
                self.pausa()

            elif opcion == "2":
                id_transaccion = self.leer_entero(
                    "ID de transaccion: ", 1
                )

                self.ejecutar_consulta(
                    "SP_CONSULTAR_TRANSACCION",
                    [id_transaccion]
                )
                self.pausa()

            elif opcion == "3":
                self.insertar_transaccion()

            elif opcion == "4":
                self.actualizar_transaccion()

            elif opcion == "5":
                id_transaccion = self.leer_entero(
                    "ID de transaccion: ", 1
                )

                if self.confirmar("¿Eliminar la transaccion?"):
                    eliminado = self.ejecutar_cambio(
                        "SP_ELIMINAR_TRANSACCION",
                        [id_transaccion]
                    )

                    if eliminado:
                        print("\nTransaccion eliminada.")

                self.pausa()

            elif opcion == "0":
                return

            else:
                print("\nOpcion invalida.")
                self.pausa()

    def leer_datos_transaccion(self, actualizar=False):
        datos = {}

        if actualizar:
            datos["id_transaccion"] = self.leer_entero(
                "ID de transaccion: ", 1
            )

        datos["id_presupuesto"] = self.leer_entero(
            "ID de presupuesto: ", 1
        )
        datos["anio"] = self.leer_entero(
            "Anio presupuestal: ", 1
        )
        datos["mes"] = self.leer_entero(
            "Mes presupuestal: ", 1, 12
        )
        datos["id_subcategoria"] = self.leer_entero(
            "ID de subcategoria: ", 1
        )
        datos["id_obligacion"] = self.leer_entero(
            "ID de obligacion o Enter: ",
            1,
            opcional=True
        )

        datos["tipo"] = self.leer_valor_permitido(
            "Tipo [INGRESO/GASTO/AHORRO]: ",
            ("INGRESO", "GASTO", "AHORRO")
        )

        datos["descripcion"] = self.leer_texto("Descripcion: ")
        datos["monto"] = self.leer_decimal("Monto: ", 0.01)
        datos["fecha"] = self.leer_fecha("Fecha [AAAA-MM-DD]: ")

        datos["metodo"] = self.leer_valor_permitido(
            "Metodo [EFECTIVO/TARJETA_DEBITO/TARJETA_CREDITO/TRANSFERENCIA]: ",
            (
                "EFECTIVO",
                "TARJETA_DEBITO",
                "TARJETA_CREDITO",
                "TRANSFERENCIA"
            )
        )

        datos["factura"] = self.leer_texto(
            "Numero de factura o recibo (opcional): ",
            False
        )
        datos["observaciones"] = self.leer_texto(
            "Observaciones (opcional): ",
            False
        )

        return datos

    def insertar_transaccion(self):
        datos = self.leer_datos_transaccion()
        cursor = self.conexion.cursor()

        try:
            id_salida = cursor.var(oracledb.DB_TYPE_NUMBER)
            advertencia_salida = cursor.var(str, size=4000)

            cursor.callproc(
                "SP_REGISTRAR_TRANSACCION_COMPLETA",
                [
                    self.usuario["id_usuario"],
                    datos["id_presupuesto"],
                    datos["anio"],
                    datos["mes"],
                    datos["id_subcategoria"],
                    datos["tipo"],
                    datos["descripcion"],
                    datos["monto"],
                    datos["fecha"],
                    datos["metodo"],
                    None,
                    id_salida,
                    advertencia_salida,
                    datos["id_obligacion"],
                    datos["factura"],
                    datos["observaciones"]
                ]
            )

            id_transaccion = self.obtener_id(id_salida)
            advertencia = advertencia_salida.getvalue()

            self.conexion.commit()

            print(f"\nTransaccion registrada. ID: {id_transaccion}")

            if advertencia:
                print(f"Aviso de Oracle: {advertencia}")

        except (oracledb.Error, RuntimeError) as error:
            self.conexion.rollback()
            print(f"\nNo se pudo registrar la transaccion: {error}")

        finally:
            cursor.close()

        self.pausa()

    def actualizar_transaccion(self):
        datos = self.leer_datos_transaccion(True)

        actualizado = self.ejecutar_cambio(
            "SP_ACTUALIZAR_TRANSACCION",
            [
                datos["id_transaccion"],
                self.usuario["id_usuario"],
                datos["id_presupuesto"],
                datos["anio"],
                datos["mes"],
                datos["id_subcategoria"],
                datos["id_obligacion"],
                datos["tipo"],
                datos["descripcion"],
                datos["monto"],
                datos["fecha"],
                datos["metodo"],
                datos["factura"],
                datos["observaciones"]
            ]
        )

        if actualizado:
            print("\nTransaccion actualizada.")

        self.pausa()

    @staticmethod
    def mostrar_numero(etiqueta, valor, sufijo=""):
        if valor is None:
            print(f"{etiqueta}: No calculable")
        else:
            print(f"{etiqueta}: {valor:,.2f}{sufijo}")

    def leer_periodo_mensual(self):
        anio = self.leer_entero("Anio: ", 1, 9999)
        mes = self.leer_entero("Mes: ", 1, 12)

        return anio, mes

    def crear_presupuesto_completo(self):
        self.titulo("CREAR PRESUPUESTO COMPLETO")

        nombre = self.leer_texto("Nombre del presupuesto: ")
        descripcion = self.leer_texto("Observaciones para los detalles: ")
        anio_inicio = self.leer_entero("Anio de inicio: ", 1, 9999)
        mes_inicio = self.leer_entero("Mes de inicio: ", 1, 12)
        anio_fin = self.leer_entero("Anio de finalizacion: ", 1, 9999)
        mes_fin = self.leer_entero("Mes de finalizacion: ", 1, 12)
        cantidad = self.leer_entero("Cantidad de subcategorias: ", 1)

        detalles = []

        for indice in range(cantidad):
            print(f"\nDetalle {indice + 1}")

            id_subcategoria = self.leer_entero("ID de subcategoria: ", 1)
            monto = self.leer_decimal("Monto mensual: ", 0)

            detalles.append((id_subcategoria, monto))

        lista_json = "[" + ",".join(
            '{"id_subcategoria": ' + str(id_subcategoria)
            + ', "monto_mensual": ' + format(monto, "f") + "}"
            for id_subcategoria, monto in detalles
        ) + "]"

        cursor = self.conexion.cursor()

        try:
            id_salida = cursor.var(oracledb.DB_TYPE_NUMBER)
            detalles_entrada = cursor.var(oracledb.DB_TYPE_CLOB)
            detalles_entrada.setvalue(0, lista_json)

            cursor.callproc(
                "SP_CREAR_PRESUPUESTO_COMPLETO",
                [
                    self.usuario["id_usuario"],
                    nombre,
                    descripcion,
                    date(anio_inicio, mes_inicio, 1),
                    date(anio_fin, mes_fin, 1),
                    detalles_entrada,
                    None,
                    id_salida
                ]
            )

            id_presupuesto = self.obtener_id(id_salida)
            self.conexion.commit()

            print(
                f"\nPresupuesto y detalles registrados. "
                f"ID: {id_presupuesto}"
            )

        except (oracledb.Error, RuntimeError) as error:
            self.conexion.rollback()
            print(f"\nNo se pudo crear el presupuesto: {error}")

        finally:
            cursor.close()

        self.pausa()

    def consultar_balance_mensual(self):
        self.titulo("BALANCE MENSUAL")

        id_presupuesto = self.leer_entero("ID de presupuesto: ", 1)
        anio, mes = self.leer_periodo_mensual()

        cursor = self.conexion.cursor()

        try:
            ingresos = cursor.var(oracledb.DB_TYPE_NUMBER)
            gastos = cursor.var(oracledb.DB_TYPE_NUMBER)
            ahorros = cursor.var(oracledb.DB_TYPE_NUMBER)
            balance = cursor.var(oracledb.DB_TYPE_NUMBER)

            cursor.callproc(
                "SP_CALCULAR_BALANCE_MENSUAL",
                [
                    self.usuario["id_usuario"],
                    id_presupuesto,
                    anio,
                    mes,
                    ingresos,
                    gastos,
                    ahorros,
                    balance
                ]
            )

            print()
            self.mostrar_numero("Ingresos registrados", ingresos.getvalue())
            self.mostrar_numero("Gastos registrados", gastos.getvalue())
            self.mostrar_numero("Ahorros registrados", ahorros.getvalue())
            self.mostrar_numero("Balance final", balance.getvalue())

        except oracledb.Error as error:
            print(f"\nError de Oracle: {error}")

        finally:
            cursor.close()

        self.pausa()

    def consultar_resumen_categoria_mes(self):
        self.titulo("RESUMEN MENSUAL DE CATEGORIA")

        id_presupuesto = self.leer_entero("ID de presupuesto: ", 1)
        id_categoria = self.leer_entero("ID de categoria: ", 1)
        anio, mes = self.leer_periodo_mensual()

        cursor = self.conexion.cursor()

        try:
            presupuestado = cursor.var(oracledb.DB_TYPE_NUMBER)
            ejecutado = cursor.var(oracledb.DB_TYPE_NUMBER)
            porcentaje = cursor.var(oracledb.DB_TYPE_NUMBER)

            cursor.callproc(
                "SP_OBTENER_RESUMEN_CATEGORIA_MES",
                [
                    id_categoria,
                    id_presupuesto,
                    anio,
                    mes,
                    presupuestado,
                    ejecutado,
                    porcentaje
                ]
            )

            print()
            self.mostrar_numero(
                "Monto presupuestado",
                presupuestado.getvalue()
            )
            self.mostrar_numero(
                "Monto ejecutado",
                ejecutado.getvalue()
            )
            self.mostrar_numero(
                "Porcentaje ejecutado",
                porcentaje.getvalue(),
                "%"
            )

        except oracledb.Error as error:
            print(f"\nError de Oracle: {error}")

        finally:
            cursor.close()

        self.pausa()

    def consultar_ejecucion_mensual(self):
        self.titulo("EJECUCION MENSUAL DE SUBCATEGORIA")

        id_presupuesto = self.leer_entero("ID de presupuesto: ", 1)
        id_subcategoria = self.leer_entero("ID de subcategoria: ", 1)
        anio, mes = self.leer_periodo_mensual()

        cursor = self.conexion.cursor()

        try:
            monto = cursor.var(oracledb.DB_TYPE_NUMBER)
            porcentaje = cursor.var(oracledb.DB_TYPE_NUMBER)

            cursor.callproc(
                "SP_CALCULAR_MONTO_EJECUTADO_MES",
                [id_subcategoria, id_presupuesto, anio, mes, monto]
            )

            cursor.callproc(
                "SP_CALCULAR_PORCENTAJE_EJECUCION_MES",
                [id_subcategoria, id_presupuesto, anio, mes, porcentaje]
            )

            print()
            self.mostrar_numero("Monto ejecutado", monto.getvalue())
            self.mostrar_numero(
                "Porcentaje ejecutado",
                porcentaje.getvalue(),
                "%"
            )

        except oracledb.Error as error:
            print(f"\nError de Oracle: {error}")

        finally:
            cursor.close()

        self.pausa()

    def procesar_obligaciones_mes(self):
        self.titulo("OBLIGACIONES Y ALERTAS DEL MES")

        id_presupuesto = self.leer_entero("ID de presupuesto: ", 1)
        anio, mes = self.leer_periodo_mensual()

        referencia = self.leer_fecha(
            "Fecha de referencia [AAAA-MM-DD] o Enter para hoy: ",
            True
        )

        self.ejecutar_consulta(
            "SP_PROCESAR_OBLIGACIONES_MES",
            antes=[
                self.usuario["id_usuario"],
                anio,
                mes,
                id_presupuesto
            ],
            despues=[] if referencia is None else [referencia]
        )

        self.pausa()

    def cerrar_presupuesto(self):
        self.titulo("CERRAR PRESUPUESTO")

        id_presupuesto = self.leer_entero("ID de presupuesto: ", 1)

        if not self.confirmar("¿Cerrar este presupuesto?"):
            return

        cursor = self.conexion.cursor()
        resultado = self.conexion.cursor()

        try:
            cursor.callproc(
                "SP_CERRAR_PRESUPUESTO",
                [id_presupuesto, None, resultado]
            )

            self.mostrar_cursor(resultado)
            self.conexion.commit()

            print("\nPresupuesto cerrado. Cambios guardados.")

        except oracledb.Error as error:
            self.conexion.rollback()
            print(f"\nNo se pudo cerrar el presupuesto: {error}")

        finally:
            resultado.close()
            cursor.close()

        self.pausa()


def main():
    conexion = None

    try:
        conexion = obtener_conexion()

        if conexion is None:
            print("No se pudo establecer la conexion con Oracle.")
            return

        conexion.autocommit = False

        sistema = SistemaPresupuestoConsola(conexion)
        sistema.menu_inicio()

    except oracledb.Error as error:
        print(f"Error de Oracle: {error}")

    except KeyboardInterrupt:
        print("\nPrograma interrumpido por el usuario.")

    finally:
        if conexion is not None:
            conexion.close()
            print("Conexion cerrada.")


if __name__ == "__main__":
    main()