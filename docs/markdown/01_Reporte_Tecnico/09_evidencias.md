# 9. Evidencias de ejecución

Esta sección muestra los **resultados reales** de ejecutar los scripts SQL, en orden, sobre una base de datos vacía.

- **Motor:** MySQL 8.4.13 (configuración por defecto: `ONLY_FULL_GROUP_BY` y registro binario activos).
- **Fecha:** 01/12/2026.
- **Comando:** `sh sql/ejecutar_todo.sh`, que ejecuta los scripts y guarda cada salida completa en `evidencias/`.

| Script | Log completo | Resultado |
|---|---|---|
| `01_ddl.sql` | `01_ddl_salida.txt` | 12 tablas, 18 triggers, 2 funciones, 2 procedimientos y 3 vistas, sin errores |
| `02_dml.sql` | `02_dml_salida.txt` | 60 ventas, 59 pagos y 197 movimientos; conciliación sin diferencias |
| `03_consultas.sql` | `03_consultas_salida.txt` | 10 consultas obligatorias + 1 complementaria, sin errores |
| `04_indices_explain.sql` | `04_explain_salida.txt` | 4 índices creados y 16 planes `EXPLAIN` (antes y después), sin errores |
| `05_demo.sql` | `05_demo_salida.txt` | Flujo completo sin errores y **12 de 12** operaciones inválidas rechazadas |

`ejecutar_todo.sh` corre `01`, `02`, `03` y `05` sobre la base recién cargada. Para `04` vuelve a cargar la base y agrega el volumen de `04b_volumen_benchmark.sql`, para que el efecto de los índices sea visible (sección 8.3). Al terminar, deja la base con los datos de prueba limpios.

## 9.1 Creación de la base de datos (`01_ddl.sql`)

| Objeto | Cantidad | Detalle |
|---|---|---|
| Tablas | 12 | Las 12 del modelo relacional |
| Restricciones CHECK | 20 | Todas con nombre `ck_…` |
| Llaves foráneas | 13 | Todas con nombre `fk_…` |
| Triggers | 18 | `producto` 2, `producto_proveedor` 2, `venta` 2, `detalle_venta` 4, `pago` 4, `movimiento_inventario` 4 |
| Funciones | 2 | `fn_total_venta`, `fn_pagado_venta` |
| Procedimientos | 2 | `registrar_venta`, `cancelar_venta` |
| Vistas | 3 | `v_existencias`, `v_conciliacion_inventario`, `v_venta_saldos` |

MySQL emitió 4 advertencias informativas: una porque `DROP DATABASE IF EXISTS` no encontró la base (primera ejecución) y tres 1681 (*Integer display width is deprecated*) por las columnas `TINYINT(1)` de las banderas `activo` y `es_principal`. No afectan el funcionamiento.

#### Extracto del log (primera línea de cada sentencia y su resultado)

| Sentencia | Resultado |
|---|---|
| `DROP DATABASE IF EXISTS ventas_equipo5` | Query OK, 0 rows affected, 1 warning |
| `CREATE DATABASE ventas_equipo5` | Query OK, 1 row affected |
| `CREATE TABLE categoria` | Query OK, 0 rows affected |
| `CREATE TABLE producto` | Query OK, 0 rows affected, 1 warning |
| `CREATE TABLE proveedor` | Query OK, 0 rows affected |
| `CREATE TABLE producto_proveedor` | Query OK, 0 rows affected, 1 warning |
| `CREATE TABLE cliente` | Query OK, 0 rows affected |
| `CREATE TABLE empleado` | Query OK, 0 rows affected, 1 warning |
| `CREATE TABLE metodo_pago` | Query OK, 0 rows affected |
| `CREATE TABLE tipo_movimiento` | Query OK, 0 rows affected |
| `CREATE TABLE venta` | Query OK, 0 rows affected |
| `CREATE TABLE detalle_venta` | Query OK, 0 rows affected |
| `CREATE TABLE pago` | Query OK, 0 rows affected |
| `CREATE TABLE movimiento_inventario` | Query OK, 0 rows affected |
| `CREATE FUNCTION fn_total_venta` | Query OK, 0 rows affected |
| `CREATE FUNCTION fn_pagado_venta` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_producto_bi` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_producto_bu` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_producto_proveedor_bi` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_producto_proveedor_bu` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_venta_bi` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_venta_bu` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_detalle_venta_bi` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_detalle_venta_ai` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_detalle_venta_bu` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_detalle_venta_bd` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_pago_bi` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_pago_ai` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_pago_bu` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_pago_bd` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_movimiento_bi` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_movimiento_ai` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_movimiento_bu` | Query OK, 0 rows affected |
| `CREATE TRIGGER trg_movimiento_bd` | Query OK, 0 rows affected |
| `CREATE PROCEDURE registrar_venta` | Query OK, 0 rows affected |
| `CREATE PROCEDURE cancelar_venta` | Query OK, 0 rows affected |
| `CREATE VIEW v_existencias` | Query OK, 0 rows affected |
| `CREATE VIEW v_conciliacion_inventario` | Query OK, 0 rows affected |
| `CREATE VIEW v_venta_saldos` | Query OK, 0 rows affected |


## 9.2 Carga de datos (`02_dml.sql`)

Resumen que imprime el script al terminar:

| tabla | filas |
|---|---|
| categoria | 8 |
| producto | 30 |
| proveedor | 6 |
| producto_proveedor | 41 |
| cliente | 21 |
| empleado | 5 |
| venta | 60 |
| detalle_venta | 156 |
| pago | 59 |
| movimiento_inventario | 197 |

| estado | ventas |
|---|---|
| CANCELADA | 3 |
| PAGADA | 51 |
| PENDIENTE | 6 |

La última verificación del script (`SELECT * FROM v_conciliacion_inventario WHERE diferencia <> 0`) devuelve **Empty set**: la existencia de cada producto coincide con su historial de movimientos.

#### Datos sembrados para las consultas

| Para | Resultado obtenido |
|---|---|
| Consulta 4: bajo umbral | HE-001 (1 de mínimo 2), PL-001 (4/10), ME-004 (20/25), SI-002 (3/15) |
| Consulta 8: sin ventas | HE-003, PI-002, SI-004 y JA-002 (descontinuado, `activo = 0`) |
| Consulta 7: mayor gasto | Tres clientes superan \$10,000 |
| Saldos pendientes | V22, V31, V35 y V49 con pago parcial; V55 y V57 sin pagos |
| RN-09: precio histórico | HM-001: vendido a \$150 en junio–julio y a \$165 desde agosto |

## 9.3 Consultas obligatorias (`03_consultas.sql`)

Ejecución sobre la base recién cargada. Las 11 consultas terminaron sin errores y todas devuelven filas.

| Parámetro | Valor |
|---|---|
| Búsqueda por prefijo (1b) | `'Llave'` |
| Categoría (2) | `'Material eléctrico'` |
| Cliente (3) | `2` · Constructora Robles |
| Venta (5) | `31` |
| Gasto mínimo (7) | `$10,000` |
| Periodo (9) | `2026-06-01` a `2026-12-01` (sin incluir) |
| Producto (11) | `16` · ME-004 Foco LED |

### Consulta 1 · Productos por nombre (básica)

| sku | nombre | categoria | precio_venta | existencia | activo |
|---|---|---|---|---|---|
| TF-003 | Ancla expansiva 3/8" | Tornillería y fijación | 12.00 | 170 | 1 |
| ME-003 | Apagador sencillo | Material eléctrico | 38.00 | 48 | 1 |
| SI-004 | Botas de seguridad con casquillo | Seguridad industrial | 899.00 | 6 | 1 |
| PI-003 | Brocha de cerda 4" | Pinturas | 69.00 | 32 | 1 |
| ME-001 | Cable THW calibre 12 (rollo 100 m) | Material eléctrico | 1450.00 | 8 | 1 |
| SI-001 | Casco de seguridad | Seguridad industrial | 149.00 | 14 | 1 |
| PL-003 | Cinta teflón 3/4" | Plomería | 18.00 | 125 | 1 |
| ME-002 | Contacto dúplex polarizado | Material eléctrico | 45.00 | 94 | 1 |
| HM-002 | Desarmador plano 1/4" | Herramienta manual | 60.00 | 45 | 1 |
| PI-002 | Esmalte alquidálico negro 4 L | Pinturas | 489.00 | 15 | 1 |
| HE-002 | Esmeriladora angular 4 1/2" | Herramienta eléctrica | 999.00 | 6 | 1 |
| ME-004 | Foco LED 9 W luz blanca | Material eléctrico | 39.00 | 20 | 1 |
| SI-002 | Guantes de carnaza (par) | Seguridad industrial | 59.00 | 3 | 1 |
| HM-003 | Juego de llaves combinadas 12 piezas | Herramienta manual | 549.00 | 6 | 1 |
| SI-003 | Lentes de seguridad | Seguridad industrial | 45.00 | 34 | 1 |
| PL-001 | Llave de paso 1/2" | Plomería | 95.00 | 4 | 1 |
| PL-004 | Llave mezcladora para lavabo | Plomería | 649.00 | 4 | 1 |
| JA-001 | Manguera reforzada 1/2" x 15 m | Jardinería | 299.00 | 9 | 1 |
| HM-001 | Martillo de uña 16 oz | Herramienta manual | 165.00 | 28 | 1 |
| JA-003 | Pala cuadrada con mango de madera | Jardinería | 259.00 | 8 | 1 |
| PI-001 | Pintura vinílica blanca 19 L | Pinturas | 1250.00 | 9 | 1 |
| HM-004 | Pinza de electricista 8" | Herramienta manual | 189.00 | 20 | 1 |
| PI-004 | Rodillo de felpa 9" | Pinturas | 95.00 | 12 | 1 |
| HE-003 | Rotomartillo SDS 800 W | Herramienta eléctrica | 2899.00 | 3 | 1 |
| HE-004 | Sierra caladora 500 W | Herramienta eléctrica | 1149.00 | 4 | 1 |
| HE-001 | Taladro percutor 1/2" 650 W | Herramienta eléctrica | 1299.00 | 1 | 1 |
| TF-002 | Taquete plástico 1/4" (bolsa 100) | Tornillería y fijación | 49.00 | 61 | 1 |
| JA-002 | Tijera para podar (descontinuada) | Jardinería | 229.00 | 8 | 0 |
| TF-001 | Tornillo para tablaroca 1" (caja 100) | Tornillería y fijación | 75.00 | 56 | 1 |
| PL-002 | Tubo PVC hidráulico 1/2" x 6 m | Plomería | 89.00 | 51 | 1 |

**Consulta 1b · Búsqueda por prefijo `'Llave'`**

| sku | nombre | precio_venta | existencia |
|---|---|---|---|
| PL-001 | Llave de paso 1/2" | 95.00 | 4 |
| PL-004 | Llave mezcladora para lavabo | 649.00 | 4 |

### Consulta 2 · Productos de la categoría "Material eléctrico" (básica)

| categoria | sku | nombre | precio_venta | existencia |
|---|---|---|---|---|
| Material eléctrico | ME-003 | Apagador sencillo | 38.00 | 48 |
| Material eléctrico | ME-001 | Cable THW calibre 12 (rollo 100 m) | 1450.00 | 8 |
| Material eléctrico | ME-002 | Contacto dúplex polarizado | 45.00 | 94 |
| Material eléctrico | ME-004 | Foco LED 9 W luz blanca | 39.00 | 20 |

### Consulta 3 · Ventas de Constructora Robles (básica)

| venta_id | fecha | cliente | vendedor | estado |
|---|---|---|---|---|
| 1 | 2026-06-02 09:40:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PAGADA |
| 5 | 2026-06-11 12:30:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PAGADA |
| 13 | 2026-07-07 16:00:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PAGADA |
| 20 | 2026-07-30 12:00:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PAGADA |
| 26 | 2026-08-18 12:35:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PAGADA |
| 31 | 2026-09-01 09:20:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PENDIENTE |
| 38 | 2026-09-22 14:10:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PAGADA |
| 45 | 2026-10-16 16:50:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PAGADA |
| 51 | 2026-11-03 10:20:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PAGADA |
| 57 | 2026-11-17 10:35:00 | Constructora Robles, S.A. de C.V. | Ana Pérez Luna | PENDIENTE |

### Consulta 4 · Productos debajo del umbral de existencias (básica)

| sku | nombre | categoria | existencia | stock_minimo | faltante |
|---|---|---|---|---|---|
| SI-002 | Guantes de carnaza (par) | Seguridad industrial | 3 | 15 | 12 |
| PL-001 | Llave de paso 1/2" | Plomería | 4 | 10 | 6 |
| ME-004 | Foco LED 9 W luz blanca | Material eléctrico | 20 | 25 | 5 |
| HE-001 | Taladro percutor 1/2" 650 W | Herramienta eléctrica | 1 | 2 | 1 |

### Consulta 5 · Importe total de la venta 31 (intermedia)

Renglones de la venta:

| venta_id | sku | nombre | cantidad | precio_unitario | subtotal |
|---|---|---|---|---|---|
| 31 | PL-003 | Cinta teflón 3/4" | 30 | 18.00 | 540.00 |
| 31 | PL-001 | Llave de paso 1/2" | 5 | 95.00 | 475.00 |
| 31 | PL-004 | Llave mezcladora para lavabo | 2 | 649.00 | 1298.00 |
| 31 | PL-002 | Tubo PVC hidráulico 1/2" x 6 m | 25 | 89.00 | 2225.00 |

Total, pagado y saldo:

| venta_id | fecha | cliente | estado | renglones | piezas | total | pagado | saldo |
|---|---|---|---|---|---|---|---|---|
| 31 | 2026-09-01 09:20:00 | Constructora Robles, S.A. de C.V. | PENDIENTE | 4 | 62 | 4538.00 | 2269.00 | 2269.00 |

### Consulta 6 · Productos más vendidos, top 10 (intermedia, `SUM` y `GROUP BY`)

| sku | nombre | unidades_vendidas | ventas | importe |
|---|---|---|---|---|
| TF-003 | Ancla expansiva 3/8" | 230 | 6 | 2760.00 |
| ME-002 | Contacto dúplex polarizado | 86 | 6 | 3870.00 |
| PL-003 | Cinta teflón 3/4" | 80 | 9 | 1440.00 |
| ME-003 | Apagador sencillo | 72 | 6 | 2736.00 |
| PL-002 | Tubo PVC hidráulico 1/2" x 6 m | 69 | 5 | 6141.00 |
| ME-004 | Foco LED 9 W luz blanca | 60 | 10 | 2340.00 |
| SI-002 | Guantes de carnaza (par) | 37 | 10 | 2183.00 |
| PI-001 | Pintura vinílica blanca 19 L | 31 | 8 | 38750.00 |
| PI-004 | Rodillo de felpa 9" | 28 | 8 | 2660.00 |
| PI-003 | Brocha de cerda 4" | 28 | 7 | 1932.00 |

### Consulta 7 · Clientes con gasto mayor a \$10,000 (intermedia, `HAVING`)

| cliente_id | cliente | ventas | gasto_total |
|---|---|---|---|
| 4 | Pinturas y Acabados del Norte, S.A. | 6 | 38962.00 |
| 3 | Instalaciones Eléctricas Mendoza, S.C. | 7 | 27823.00 |
| 2 | Constructora Robles, S.A. de C.V. | 10 | 26091.00 |

### Consulta 8 · Productos sin ventas (avanzada, `LEFT JOIN`)

| sku | nombre | categoria | existencia | activo |
|---|---|---|---|---|
| SI-004 | Botas de seguridad con casquillo | Seguridad industrial | 6 | 1 |
| PI-002 | Esmalte alquidálico negro 4 L | Pinturas | 15 | 1 |
| HE-003 | Rotomartillo SDS 800 W | Herramienta eléctrica | 3 | 1 |
| JA-002 | Tijera para podar (descontinuada) | Jardinería | 8 | 0 |

### Consulta 9 · Ventas mensuales de junio a noviembre de 2026 (avanzada)

| mes | ventas | piezas | importe | ticket_promedio |
|---|---|---|---|---|
| 2026-06 | 10 | 175 | 19215.00 | 1921.50 |
| 2026-07 | 10 | 143 | 22253.00 | 2225.30 |
| 2026-08 | 9 | 147 | 20334.00 | 2259.33 |
| 2026-09 | 10 | 190 | 21540.00 | 2154.00 |
| 2026-10 | 9 | 150 | 17907.00 | 1989.67 |
| 2026-11 | 9 | 89 | 13677.00 | 1519.67 |

### Consulta 10 · Ventas por categoría y margen estimado (avanzada)

Fórmula: `margen = Σ cantidad × (precio_unitario − costo_unitario)` y `margen_pct = margen / ingreso × 100`, con los precios y costos **históricos** del detalle y sin ventas canceladas.

| categoria | unidades | ingreso | costo | margen | margen_pct |
|---|---|---|---|---|---|
| Pinturas | 87 | 43342.00 | 27744.00 | 15598.00 | 35.99 |
| Material eléctrico | 230 | 26346.00 | 16568.00 | 9778.00 | 37.11 |
| Plomería | 181 | 13945.00 | 8038.00 | 5907.00 | 42.36 |
| Herramienta eléctrica | 9 | 10791.00 | 7100.00 | 3691.00 | 34.20 |
| Tornillería y fijación | 273 | 5491.00 | 2480.00 | 3011.00 | 54.84 |
| Herramienta manual | 36 | 6939.00 | 4146.00 | 2793.00 | 40.25 |
| Seguridad industrial | 68 | 5242.00 | 2616.00 | 2626.00 | 50.10 |
| Jardinería | 10 | 2830.00 | 1700.00 | 1130.00 | 39.93 |

### Consulta 11 (complementaria) · Historial de movimientos de ME-004 (avanzada)

Saldo acumulado con una función de ventana (`SUM … OVER`). Termina en 20, igual que la existencia de la consulta 1.

| movimiento_id | fecha | tipo | efecto | saldo | venta_id | capturo | observacion |
|---|---|---|---|---|---|---|---|
| 16 | 2026-05-25 08:00:00 | ENTRADA | 80 | 80 | NULL | Raúl Soto Medina | Inventario inicial |
| 40 | 2026-06-05 16:20:00 | SALIDA_VENTA | -10 | 70 | 3 | NULL | Salida por venta #3 |
| 54 | 2026-06-25 15:30:00 | SALIDA_VENTA | -6 | 64 | 9 | NULL | Salida por venta #9 |
| 60 | 2026-07-02 09:30:00 | SALIDA_VENTA | -8 | 56 | 11 | NULL | Salida por venta #11 |
| 77 | 2026-07-23 09:15:00 | SALIDA_VENTA | -4 | 52 | 18 | NULL | Salida por venta #18 |
| 89 | 2026-08-05 11:40:00 | SALIDA_VENTA | -10 | 42 | 22 | NULL | Salida por venta #22 |
| 109 | 2026-08-27 13:30:00 | SALIDA_VENTA | -3 | 39 | 29 | NULL | Salida por venta #29 |
| 110 | 2026-08-27 13:50:00 | DEVOLUCION | 3 | 42 | 29 | Luis Gómez Arriaga | Devolución por cancelación de venta #29 |
| 123 | 2026-09-06 10:10:00 | SALIDA_VENTA | -8 | 34 | 33 | NULL | Salida por venta #33 |
| 136 | 2026-09-25 16:35:00 | SALIDA_VENTA | -3 | 31 | 39 | NULL | Salida por venta #39 |
| 158 | 2026-10-20 11:05:00 | SALIDA_VENTA | -2 | 29 | 46 | NULL | Salida por venta #46 |
| 168 | 2026-10-29 14:55:00 | SALIDA_VENTA | -5 | 24 | 49 | NULL | Salida por venta #49 |
| 185 | 2026-11-12 11:55:00 | SALIDA_VENTA | -4 | 20 | 55 | NULL | Salida por venta #55 |
| 191 | 2026-11-18 13:20:00 | SALIDA_VENTA | -2 | 18 | 58 | NULL | Salida por venta #58 |
| 194 | 2026-11-18 13:30:00 | DEVOLUCION | 2 | 20 | 58 | Luis Gómez Arriaga | Devolución por cancelación de venta #58 |

## 9.4 Planes de ejecución (`04_indices_explain.sql`)

Ejecución con el volumen adicional (3,030 productos y 20,060 ventas). Los planes se analizan en la sección **8.4**. Resumen del `EXPLAIN`:

| Índice | Consulta | Antes | Después |
|---|---|---|---|
| `idx_producto_nombre` | 1b | `ALL`, 3,030 filas + filesort | `range`, 152 filas, sin filesort |
| `idx_producto_nombre` | 1 paginada | `ALL`, 3,030 filas + filesort | Sin cambio: el optimizador no elige el índice |
| `idx_venta_fecha_estado` | 9 | `ALL` sobre `venta`, 19,809 filas (estimadas) | `range`, 4,584 filas, `Using index` |
| `idx_mov_producto_fecha` | kárdex | `ref`, 15 filas + filesort | `range`, 7 filas, sin filesort |
| `idx_detalle_producto_cubriente` | 6 | Inicia en `venta` y lee cada renglón | Inicia en `producto`; `detalle_venta` con `Using index` |
| `idx_detalle_producto_cubriente` | 8 | `ref` por la FK, `Using index` | Igual (ya era cubriente) |

Índices creados al final del script:

| tabla | indice | columnas |
|---|---|---|
| detalle_venta | idx_detalle_producto_cubriente | producto_id, cantidad, precio_unitario |
| movimiento_inventario | idx_mov_producto_fecha | producto_id, fecha |
| producto | idx_producto_nombre | nombre |
| venta | idx_venta_fecha_estado | fecha, estado |

## 9.5 Demostración (`05_demo.sql`)

Ejecución sobre la base recién cargada. Terminó sin errores. Las operaciones de la demostración usan la fecha y hora de ejecución (2026-12-01 23:08:27).

### Paso 1: catálogo y proveedor

Nueva categoría "Adhesivos y selladores", 3 productos y un proveedor principal. Los productos nacen con existencia 0.

| sku | nombre | categoria | precio_venta | costo | existencia | proveedor_principal |
|---|---|---|---|---|---|---|
| AS-001 | Silicón transparente 280 ml | Adhesivos y selladores | 89.00 | 48.00 | 0 | Adhesivos Industriales del Golfo, S.A. de C.V. |
| AS-002 | Pegamento de contacto 1 L | Adhesivos y selladores | 199.00 | 115.00 | 0 | Adhesivos Industriales del Golfo, S.A. de C.V. |
| AS-003 | Espuma de poliuretano 750 ml | Adhesivos y selladores | 169.00 | 98.00 | 0 | Adhesivos Industriales del Golfo, S.A. de C.V. |

### Paso 2: inventario inicial

Tres movimientos `ENTRADA`; el trigger actualiza la existencia.

| sku | nombre | existencia | stock_minimo | bajo_umbral |
|---|---|---|---|---|
| AS-001 | Silicón transparente 280 ml | 40 | 10 | 0 |
| AS-002 | Pegamento de contacto 1 L | 12 | 5 | 0 |
| AS-003 | Espuma de poliuretano 750 ml | 15 | 5 | 0 |

### Paso 3: venta con varios productos

`registrar_venta` creó la **venta 61** (Constructora Robles) con 4 renglones. Precio y costo se copiaron del catálogo vigente; el martillo ya tiene el precio de \$165.

| venta_id | sku | nombre | cantidad | precio_unitario | costo_unitario | subtotal |
|---|---|---|---|---|---|---|
| 61 | HM-001 | Martillo de uña 16 oz | 2 | 165.00 | 95.00 | 330.00 |
| 61 | AS-001 | Silicón transparente 280 ml | 12 | 89.00 | 48.00 | 1068.00 |
| 61 | AS-002 | Pegamento de contacto 1 L | 8 | 199.00 | 115.00 | 1592.00 |
| 61 | AS-003 | Espuma de poliuretano 750 ml | 4 | 169.00 | 98.00 | 676.00 |

### Paso 4: pagos

Después del anticipo del 50 %:

| venta_id | estado | total | pagado | saldo |
|---|---|---|---|---|
| 61 | PENDIENTE | 3666.00 | 1833.00 | 1833.00 |

Después de la liquidación, el estado cambia a `PAGADA` automáticamente:

| venta_id | estado | total | pagado | saldo |
|---|---|---|---|---|
| 61 | PAGADA | 3666.00 | 3666.00 | 0.00 |

### Paso 5: verificaciones

Movimientos generados por la venta (trigger, con la fecha y el número de la venta):

| movimiento_id | fecha | tipo | sku | cantidad | venta_id | observacion |
|---|---|---|---|---|---|---|
| 203 | 2026-12-01 23:08:27 | SALIDA_VENTA | AS-001 | 12 | 61 | Salida por venta #61 |
| 204 | 2026-12-01 23:08:27 | SALIDA_VENTA | AS-002 | 8 | 61 | Salida por venta #61 |
| 205 | 2026-12-01 23:08:27 | SALIDA_VENTA | AS-003 | 4 | 61 | Salida por venta #61 |
| 206 | 2026-12-01 23:08:27 | SALIDA_VENTA | HM-001 | 2 | 61 | Salida por venta #61 |

Existencias después de la venta (AS-002 queda bajo su mínimo):

| sku | nombre | existencia | stock_minimo | bajo_umbral |
|---|---|---|---|---|
| AS-001 | Silicón transparente 280 ml | 28 | 10 | 0 |
| AS-002 | Pegamento de contacto 1 L | 4 | 5 | 1 |
| AS-003 | Espuma de poliuretano 750 ml | 11 | 5 | 0 |

Precio histórico: se subió el precio de catálogo de AS-001 a \$99; la venta conserva \$89.

| sku | precio_catalogo_hoy | precio_en_la_venta |
|---|---|---|
| AS-001 | 99.00 | 89.00 |

Conciliación del inventario (existencia almacenada contra el historial):

| productos | con_diferencia |
|---|---|
| 33 | 0 |

Ventas y margen de la nueva categoría:

| categoria | ingreso | margen |
|---|---|---|
| Adhesivos y selladores | 3336.00 | 1448.00 |

### Paso 6: cancelación

Se registró la **venta 62** con 5 piezas de AS-003 (existencia 6) y después se canceló. La devolución repone las 5 piezas.

| venta_id | estado |
|---|---|
| 62 | CANCELADA |

| sku | existencia |
|---|---|
| AS-003 | 11 |

Historial de AS-003 con saldo acumulado:

| fecha | tipo | efecto | saldo | venta_id | observacion |
|---|---|---|---|---|---|
| 2026-12-01 23:08:27 | ENTRADA | 15 | 15 | NULL | Demo: inventario inicial |
| 2026-12-01 23:08:27 | SALIDA_VENTA | -4 | 11 | 61 | Salida por venta #61 |
| 2026-12-01 23:08:27 | SALIDA_VENTA | -5 | 6 | 62 | Salida por venta #62 |
| 2026-12-01 23:08:27 | DEVOLUCION | 5 | 11 | 62 | Devolución por cancelación de venta #62 |

### Paso 7: operaciones inválidas

Cada intento busca romper una regla. **Los 12 fueron rechazados** por la base de datos:

| # | Intento | Error | Mensaje de MySQL |
|---|---|---|---|
| 1 | RN-16 vender más de lo que hay en existencia | 1644 | RN-16: existencia insuficiente del producto 32 (disponible = 4, solicitado = 50) |
| 2 | FK venta a un cliente inexistente | 1452 | Cannot add or update a child row: a foreign key constraint fails (`ventas_equipo5`.`venta`, CONSTRAINT `fk_venta_cliente` FOREIGN KEY (`cliente_id`) REFERENCES `cliente` (`cliente_id`) ON DELETE RESTRICT ON UPDATE RESTRICT) |
| 3 | RN-13 pago mayor que el saldo pendiente | 1644 | RN-13: el pago excede el saldo pendiente de la venta (saldo = 2269.00) |
| 4 | RN-13 pago a una venta cancelada | 1644 | RN-13: no se aceptan pagos para una venta CANCELADA |
| 5 | RN-07 venta sin productos | 1644 | RN-07: la venta debe contener al menos un renglón |
| 6 | RN-17 borrar un movimiento de inventario | 1644 | RN-17: el historial de inventario no se elimina; registre un ajuste |
| 7 | RN-19 editar la existencia directamente | 1644 | RN-19: la existencia no se edita directamente; registre un movimiento |
| 8 | RESTRICT borrar un producto que ya se vendió | 1451 | Cannot delete or update a parent row: a foreign key constraint fails (`ventas_equipo5`.`detalle_venta`, CONSTRAINT `fk_detalle_producto` FOREIGN KEY (`producto_id`) REFERENCES `producto` (`producto_id`) ON DELETE RESTRICT ON UPDATE RESTRICT) |
| 9 | RN-12 cancelar una venta ya PAGADA | 1644 | RN-12: solo se cancelan ventas PENDIENTE |
| 10 | RN-03 producto con precio negativo | 3819 | Check constraint 'ck_producto_precio' is violated. |
| 11 | RN-07 cerrar como PAGADA una venta sin renglones | 1644 | RN-07: una venta sin renglones no puede pasar a PAGADA |
| 12 | RN-13 pagar una venta sin renglones | 1644 | RN-13: el pago excede el saldo pendiente de la venta (saldo = 0.00) |

Ninguno de los intentos dejó rastro: la conciliación sigue sin diferencias.

| productos_con_diferencia |
|---|
| 0 |

### Paso 8: una consulta de cada nivel

**Básica:** productos bajo su umbral (ahora incluye AS-002).

| sku | nombre | existencia | stock_minimo | faltante |
|---|---|---|---|---|
| SI-002 | Guantes de carnaza (par) | 3 | 15 | 12 |
| PL-001 | Llave de paso 1/2" | 4 | 10 | 6 |
| ME-004 | Foco LED 9 W luz blanca | 20 | 25 | 5 |
| HE-001 | Taladro percutor 1/2" 650 W | 1 | 2 | 1 |
| AS-002 | Pegamento de contacto 1 L | 4 | 5 | 1 |

**Intermedia:** clientes con gasto mayor a \$10,000 (Constructora Robles sube por la venta 61).

| cliente | ventas | gasto_total |
|---|---|---|
| Pinturas y Acabados del Norte, S.A. | 6 | 38962.00 |
| Constructora Robles, S.A. de C.V. | 11 | 29757.00 |
| Instalaciones Eléctricas Mendoza, S.C. | 7 | 27823.00 |

**Avanzada:** productos sin ventas (`LEFT JOIN`).

| sku | nombre | existencia | activo |
|---|---|---|---|
| SI-004 | Botas de seguridad con casquillo | 6 | 1 |
| PI-002 | Esmalte alquidálico negro 4 L | 15 | 1 |
| HE-003 | Rotomartillo SDS 800 W | 3 | 1 |
| JA-002 | Tijera para podar (descontinuada) | 8 | 0 |
