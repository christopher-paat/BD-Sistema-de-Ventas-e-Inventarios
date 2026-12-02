# Sistema de Ventas e Inventarios: Proyecto Integrador (Equipo 5)

Base de datos relacional en **MySQL 8** para *Suministros Altamira* (empresa ficticia de ferretería). Registra catálogo, proveedores, clientes, ventas detalladas por producto con precio y costo históricos, pagos parciales y un **historial trazable e inmutable** de movimientos de inventario. Las reglas de negocio las hace cumplir la propia base con restricciones, triggers y transacciones.

**Equipo:** Mauricio Antonio De Lázaro Lara · Christopher May Paat · Juan Ángel Canché Góngora

## Entregable 1: Reporte técnico

| # | Elemento solicitado | Archivo |
|---|---|---|
| 1 | Documento de análisis: problema, actores, requerimientos funcionales y reglas de negocio | [docs/markdown/01_Reporte_Tecnico/01_analisis.md](docs/markdown/01_Reporte_Tecnico/01_analisis.md) |
| 2 | Diagrama Entidad-Relación con entidades, atributos, relaciones y cardinalidades | [docs/markdown/01_Reporte_Tecnico/02_diagrama_er.md](docs/markdown/01_Reporte_Tecnico/02_diagrama_er.md) |
| 3 | Modelo relacional con tablas, atributos, PK, FK y restricciones | [docs/markdown/01_Reporte_Tecnico/03_modelo_relacional.md](docs/markdown/01_Reporte_Tecnico/03_modelo_relacional.md) |
| 4 | Documento de normalización hasta 3FN con justificaciones | [docs/markdown/01_Reporte_Tecnico/04_normalizacion.md](docs/markdown/01_Reporte_Tecnico/04_normalizacion.md) |
| 5 | Script DDL completo (tablas, restricciones, triggers, funciones, procedimientos y vistas) | [sql/01_ddl.sql](sql/01_ddl.sql) |
| 6 | Script DML con datos de prueba coherentes | [sql/02_dml.sql](sql/02_dml.sql) |
| 7 | Las 10 consultas SQL obligatorias, comentadas (+1 complementaria) | [sql/03_consultas.sql](sql/03_consultas.sql) |
| 8 | Documento de índices y optimización con evidencia EXPLAIN | [docs/markdown/01_Reporte_Tecnico/08_indices_optimizacion.md](docs/markdown/01_Reporte_Tecnico/08_indices_optimizacion.md) · [sql/04_indices_explain.sql](sql/04_indices_explain.sql) |
| 9 | Evidencias de ejecución y demostración funcional | [docs/markdown/01_Reporte_Tecnico/09_evidencias.md](docs/markdown/01_Reporte_Tecnico/09_evidencias.md) · [sql/05_demo.sql](sql/05_demo.sql) · [evidencias/](docs/markdown/01_Reporte_Tecnico/evidencias/) |
| 10 | Presentación final y defensa individual (guion y banco de respuestas) | [docs/markdown/02_Defensa_Presentacion/](docs/markdown/02_Defensa_Presentacion/) |

Los PDF generados están en [out/](out/): portada, reporte técnico, defensa y los diagramas en PNG, SVG y PDF.
Se generan con [pdu](https://github.com/Emmanuel-Flores-Noh/Procesador-Documentos-Universal) (Procesador Universal de Documentos) desde la raíz del repositorio:

```bash
pdu all docs -o out --estilo docs/extras/estilo.css
```

`docs/extras/estilo.css` es el estilo `default` de pdu con ajustes para tablas anchas (columnas ajustadas al contenido y filas que no se parten entre páginas) y una composición más compacta (márgenes, tipografía y espaciado).

## Resumen del modelo

- **12 tablas:** `categoria`, `producto`, `proveedor`, `producto_proveedor`, `cliente`, `empleado`, `metodo_pago`, `tipo_movimiento`, `venta`, `detalle_venta`, `pago`, `movimiento_inventario`
- **11 relaciones:** 9 de 1:N y 2 de N:M (Producto–Proveedor vía `producto_proveedor`, Venta–Producto vía `detalle_venta`)
- **Integridad:** PK, 13 FK (RESTRICT en todo lo transaccional), UNIQUE, 20 CHECK y 18 triggers para las reglas que involucran otras filas o la fecha actual
- **2 funciones** (total y pagado de una venta), **2 procedimientos** (registrar y cancelar venta) y **3 vistas** (existencias, conciliación de inventario, saldos de ventas)
- Normalizado hasta **3FN** (también cumple FNBC)

## Ejecución rápida

Requiere MySQL 8.0.16+ (las evidencias se generaron en MySQL 8.4.13). También funciona en MariaDB 10.4+ (XAMPP).

```bash
mysql -u root -p --default-character-set=utf8mb4    < sql/01_ddl.sql        # crea la BD ventas_equipo5
mysql -u root -p --default-character-set=utf8mb4    < sql/02_dml.sql        # datos de prueba
mysql -u root -p --default-character-set=utf8mb4 -t < sql/03_consultas.sql
mysql -u root -p --default-character-set=utf8mb4 -t < sql/05_demo.sql       # demostración
```

**Índices.** Para ver su efecto con volumen: recargar con `01` y `02`, ejecutar `sql/04b_volumen_benchmark.sql` (opcional, de segundos a un minuto) y después `sql/04_indices_explain.sql`. Para volver a los datos limpios, ejecutar de nuevo `01` y `02`.

O todo junto, regenerando las evidencias: `sh sql/ejecutar_todo.sh root` (si hay contraseña: `export MYSQL_PWD=...`).

> En PowerShell, la redirección `<` no funciona: usa `cmd /c "…"`, Git Bash o abre los archivos en MySQL Workbench. `01_ddl.sql` **borra y vuelve a crear** la base `ventas_equipo5`; las demás bases del servidor no se tocan.

### Compatibilidad MySQL / MariaDB

- Un `CHECK` violado da el error **3819** en MySQL 8 y el **4025** en MariaDB. El nombre de la restricción aparece en ambos.
- Para ver las filas reales de un plan se usa `EXPLAIN ANALYZE …` en MySQL 8.0.18+ y `ANALYZE SELECT …` en MariaDB.
- MySQL 8 emite 3 advertencias 1681 por las columnas `TINYINT(1)` (ancho de despliegue obsoleto); no afectan el funcionamiento.

## Estructura

```
├── README.md
├── docs/
│   ├── extras/                        # enunciado (Instrucciones.md) y estilo de los PDF (estilo.css)
│   ├── diagramas/                     # diagramas Mermaid (.mmd)
│   └── markdown/
│       ├── 00_Portada/                # portada y logo
│       ├── 01_Reporte_Tecnico/        # reporte técnico (secciones 1-4, 8 y 9)
│       │   └── evidencias/            # salidas reales de ejecución
│       └── 02_Defensa_Presentacion/   # guion y banco de respuestas
├── out/                               # PDF generados y diagramas exportados
└── sql/
    ├── 01_ddl.sql  02_dml.sql  03_consultas.sql
    ├── 04_indices_explain.sql  04b_volumen_benchmark.sql  05_demo.sql
    └── ejecutar_todo.sh
```

Las secciones 5, 6 y 7 del reporte técnico son los scripts `01_ddl.sql`, `02_dml.sql` y `03_consultas.sql`; por eso la numeración de `01_Reporte_Tecnico/` salta del 04 al 08.
