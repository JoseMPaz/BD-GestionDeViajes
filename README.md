# BD-GestionDeViajes

Este repositorio contiene el Trabajo Práctico de la materia **Bases de Datos** de la **UTN FRBA**.

## Problemas encontrados en los archivos provistos por la cátedra

Al descargar y ejecutar los archivos enviados por la cátedra se detectaron distintos problemas que impedían realizar correctamente la carga de datos en SQL Server 2022 bajo Linux/Ubuntu.

---

# 1. Error en el archivo `gd_esquema.Schema.sql`

El archivo `gd_esquema.Schema.sql` hacía referencia a una base de datos incorrecta.

## Problema original

La primera línea del archivo era:

```sql
USE [GD2C2026]
```

Sin embargo, el resto de los scripts utilizaban:

```sql
USE [GD1C2026]
```

Esto generaba el error:

```text
La base de datos 'GD2C2026' no existe
```

## Solución

Modificar la primera línea del archivo `gd_esquema.Schema.sql` por:

```sql
USE [GD1C2026]
```

---

# 2. Problema de encoding en `gd_esquema.Maestra.Table.sql`

El archivo comprimido `gd_esquema.Maestra.Table.rar` contiene el archivo:

```text
gd_esquema.Maestra.Table.sql
```

Este archivo se encuentra codificado en formato:

```text
UTF-16 LE
```

Al ejecutarlo con `sqlcmd` en Linux/Ubuntu, se producían errores de parsing, strings truncados y problemas con las comillas.

Ejemplo de error:

```text
Falta la comilla de cierre después de la cadena de caracteres...
```

## Solución

Convertir el archivo a UTF-8 utilizando `iconv`.

### Verificar encoding original

```bash
file gd_esquema.Maestra.Table.sql
```

### Resultado del comando

```bash
gd_esquema.Maestra.Table.sql: Unicode text, UTF-16, little-endian text, with very long lines (4519), with CRLF line terminators
```

Es decir, el archivo se encuentra codificado en UTF-16 LE.

### Convertir a UTF-8

```bash
iconv -f UTF-16LE -t UTF-8 \
gd_esquema.Maestra.Table.sql \
-o parsed_dump.sql
```

Esto genera el nuevo archivo:

```text
parsed_dump.sql
```

que será utilizado posteriormente en la carga.

---

# 3. Borrar y recrear la Base de Datos

## Conectarse a SQL Server

```bash
/opt/mssql-tools18/bin/sqlcmd \
-S localhost \
-U sa \
-P 'TU_PASSWORD' \
-C
```

En mi caso la contraseña utilizada fue configurada localmente.

## Ejecutar dentro de `sqlcmd`

```sql
DROP DATABASE GD1C2026;
GO

CREATE DATABASE GD1C2026;
GO

EXIT
```

---

# 4. Ejecutar nuevamente la carga de datos

El archivo original `EjecutarScriptTablaMaestra.bat` provisto por la cátedra contenía:

```bat
sqlcmd \
-S localhost/SQLSERVER2022 \
-i gd_esquema.Schema.sql,gd_esquema.Maestra.sql,gd_esquema.Maestra.Table.sql \
-a 32767 \
-o resultado_output.txt
```

Para Ubuntu/Linux fue necesario modificar la ejecución debido a:

* El uso del archivo convertido `parsed_dump.sql`
* Problemas SSL producidos por `-a 32767`
* Necesidad de especificar usuario, contraseña y base de datos

Por este motivo se creó un nuevo archivo:

```text
EjecutarScriptTablaMaestra.sh
```

con el siguiente contenido:

```bash
#!/bin/bash

/opt/mssql-tools18/bin/sqlcmd \
-S localhost \
-U sa \
-P 'TU_PASSWORD' \
-C \
-d GD1C2026 \
-i gd_esquema.Schema.sql,gd_esquema.Maestra.sql,parsed_dump.sql \
-o resultado_output.txt
```

## Dar permisos de ejecución

```bash
chmod +x EjecutarScriptTablaMaestra.sh
```

## Ejecutar el script

```bash
./EjecutarScriptTablaMaestra.sh
```

Este comando ejecuta, en orden:

1. `gd_esquema.Schema.sql`
2. `gd_esquema.Maestra.sql`
3. `parsed_dump.sql`

El archivo `resultado_output.txt` contendrá el resultado completo de la ejecución y posibles errores.

## Importante

NO utilizar:

```bash
-a 32767
```

ya que en Linux/Ubuntu genera errores SSL del tipo:

```text
SSL Provider: Packet size too large for SSL Encrypt/Decrypt operations
```

---

# 5. Verificar cantidad de registros cargados

Ingresar nuevamente a `sqlcmd`:

```bash
/opt/mssql-tools18/bin/sqlcmd \
-S localhost \
-U sa \
-P 'TU_PASSWORD' \
-C \
-d GD1C2026
```

y ejecutar:

```sql
SELECT COUNT(*) FROM gd_esquema.Maestra;
GO
```

La cantidad correcta de registros cargados debe ser:

```text
264988
```

---

# 6. Monitorear el progreso de carga

Mientras se ejecuta la carga masiva, puede monitorearse el archivo de salida en tiempo real con:

```bash
tail -f resultado_output.txt
```

---

# Observaciones

* La base de datos fue ejecutada localmente sobre Ubuntu/Linux.
* Se utilizó SQL Server 2022 junto con `sqlcmd`.
* La carga completa puede tardar varios minutos dependiendo del hardware disponible. En mi caso demoró aproximadamente 10 minutos.
* El archivo `parsed_dump.sql` pesa aproximadamente 2.3 GB y no se recomienda abrirlo con editores como VS Code debido al alto consumo de memoria.
