#!/usr/bin/env sh
# Ejecuta los scripts en orden y guarda las salidas como evidencia.
# Uso:  sh sql/ejecutar_todo.sh [usuario]      (si hay contraseña: export MYSQL_PWD=...)
# Otro cliente (por ejemplo, MySQL en Docker):
#       MYSQL_CLI="docker exec -i ve5-mysql mysql" sh sql/ejecutar_todo.sh root
#
# Orden de ejecución:
#   1. 01_ddl, 02_dml, 03_consultas y 05_demo sobre la base recién cargada.
#   2. Se recarga la base, se agrega el volumen de 04b_volumen_benchmark y se
#      ejecuta 04_indices_explain (así el EXPLAIN antes/después es visible).
#   3. Se recarga la base para dejarla con los datos de prueba limpios.
set -e
cd "$(dirname "$0")/.."
U="${1:-root}"
CLI="${MYSQL_CLI:-$(command -v mysql || command -v mariadb)}"
EV=docs/markdown/01_Reporte_Tecnico/evidencias
mkdir -p "$EV"

run()   { $CLI -u "$U" --default-character-set=utf8mb4 --skip-comments --table -vvv "$@"; }
quiet() { $CLI -u "$U" --default-character-set=utf8mb4 "$@" > /dev/null; }

echo "1/5 DDL";       run < sql/01_ddl.sql         > "$EV/01_ddl_salida.txt" 2>&1
echo "2/5 DML";       run < sql/02_dml.sql         > "$EV/02_dml_salida.txt" 2>&1
echo "3/5 Consultas"; run < sql/03_consultas.sql   > "$EV/03_consultas_salida.txt" 2>&1
echo "4/5 Demo";      run --force < sql/05_demo.sql > "$EV/05_demo_salida.txt" 2>&1
echo "5/5 EXPLAIN (recarga + volumen, ~1 min)"
quiet < sql/01_ddl.sql; quiet < sql/02_dml.sql
quiet < sql/04b_volumen_benchmark.sql
run < sql/04_indices_explain.sql > "$EV/04_explain_salida.txt" 2>&1
quiet < sql/01_ddl.sql; quiet < sql/02_dml.sql
echo "Listo. Evidencias en $EV/"
