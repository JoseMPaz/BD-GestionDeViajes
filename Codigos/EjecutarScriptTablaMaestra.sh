#!/bin/bash
/opt/mssql-tools18/bin/sqlcmd \
-S localhost \
-U sa \
-P 'P@z2026Segura!' \
-C \
-d GD1C2026 \
-i gd_esquema.Schema.sql,gd_esquema.Maestra.sql,parsed_dump.sql \
-o resultado_output.txt
