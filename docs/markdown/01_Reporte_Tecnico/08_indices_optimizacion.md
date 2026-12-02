# 8. Índices y optimización

Motor: **MySQL 8.4.13**. Script: `sql/04_indices_explain.sql`, ejecutado después de
`sql/04b_volumen_benchmark.sql`. Salida completa: `evidencias/04_explain_salida.txt` (sección 9.4).

Las columnas `type`, `key`, `rows` y `Extra` salen del `EXPLAIN` del script. Las filas y los
tiempos **reales** se midieron con `EXPLAIN ANALYZE` el 29/11/2026; varían un poco entre ejecuciones.

## 8.1 Punto de partida: índices que ya existen

InnoDB crea un índice por cada PK, cada `UNIQUE` y cada FK que no tenga uno. Por eso ya están
indexados, entre otros:

- `producto.sku`;
- `venta.cliente_id`;
- `detalle_venta.producto_id`;
- `movimiento_inventario.producto_id`.

**Criterio:** un índice adicional solo se justifica si resuelve algo que esos índices **no**
resuelven: un orden, un rango sobre otra columna o cubrir la consulta. Por eso se descartó un índice
sobre `detalle_venta(producto_id)`: sería idéntico al de la FK.

## 8.2 Índices adicionales

| # | Índice | Columnas | Consultas que atiende |
|---|---|---|---|
| 1 | `idx_producto_nombre` | `producto (nombre)` | 1 (listado por nombre) y 1b (búsqueda por prefijo) |
| 2 | `idx_venta_fecha_estado` | `venta (fecha, estado)` | 9 (ventas mensuales) y reportes por periodo |
| 3 | `idx_mov_producto_fecha` | `movimiento_inventario (producto_id, fecha)` | 11 (historial / kárdex por periodo) |
| 4 | `idx_detalle_producto_cubriente` | `detalle_venta (producto_id, cantidad, precio_unitario)` | 6 (productos más vendidos) |

**Efecto lateral:** al crear los índices 3 y 4, MySQL **eliminó automáticamente** los índices de
FK `fk_mov_producto` y `fk_detalle_producto`. Los índices nuevos empiezan con `producto_id`, así que
ya pueden respaldar la FK. Resultado: los índices compuestos **no duplican almacenamiento** de lo que
ya existía. MariaDB 10.4 hace lo mismo.

## 8.3 Por qué la evidencia usa volumen adicional

Con los datos de prueba (30 productos y 60 ventas), las tablas son tan pequeñas que leerlas
completas cuesta casi lo mismo que usar un índice: los planes cambian poco y los tiempos son de
fracciones de milisegundo (sección 8.6). Para que el efecto de cada índice sea medible se agregó un
volumen sintético de:

- 3,000 productos;
- 20,000 ventas (de nov-2024 a nov-2026);
- 40,000 renglones;
- 43,000 movimientos.

Todo pasa por los mismos triggers, así que las reglas de negocio se siguen cumpliendo y la
conciliación de inventario queda en diferencia 0. La carga tarda de unos segundos a un minuto,
según el equipo, porque cada renglón dispara la cadena de triggers. Los índices se crearon
después de cargar ese volumen, para medir cada plan antes y después.

### Cómo leer `EXPLAIN`

| Columna | Significado |
|---|---|
| `type` | `ALL` = recorre toda la tabla · `index` = recorre todo un índice · `range` = solo un rango del índice · `ref` / `eq_ref` = búsqueda puntual |
| `key` | Índice elegido (`NULL` = ninguno) |
| `rows` | Filas que el optimizador **estima** examinar |
| `filtered` | Porcentaje estimado de esas filas que cumple el filtro |
| `actual rows` / `actual time` | Filas y tiempo **reales** de cada paso, medidos con `EXPLAIN ANALYZE` |
| `Using filesort` | Ordena los resultados aparte |
| `Using index` | Índice cubriente: no lee la fila de la tabla |
| `Using index condition` | El filtro se evalúa dentro del índice |

## 8.4 Evidencia `EXPLAIN` antes y después (con volumen)

### Índice 1 · `idx_producto_nombre ON producto (nombre)`

**Justificación:** la consulta 1 ordena por nombre y la búsqueda 1b filtra con `LIKE 'texto%'`.
Un `LIKE` con comodín **solo al final** se puede resolver como rango del índice. Un `LIKE '%texto'`
no podría.

**Consulta 1b · `WHERE nombre LIKE 'Llave%' ORDER BY nombre`**

| | type | key | rows | Extra | Tiempo real |
|---|---|---|---|---|---|
| Antes | `ALL` | — | 3,030 | Using where; **Using filesort** | 2.97 ms |
| Después | **`range`** | `idx_producto_nombre` | **152** | Using index condition | **1.27 ms** |

**Análisis:** pasa de recorrer los 3,030 productos y ordenarlos a leer solo el rango de 152 nombres
que empiezan con "Llave". Esos nombres ya salen ordenados del índice, así que desaparece el
**filesort**. Las filas examinadas bajan **95 %** y el tiempo, **57 %**.

**Consulta 1 paginada · `ORDER BY nombre LIMIT 20`**

| | type | key | Filas leídas (reales) | Extra | Tiempo real |
|---|---|---|---|---|---|
| Antes | `ALL` | — | 3,030 | Using filesort | 5.38 ms |
| Después (elección del optimizador) | `ALL` | — | 3,030 | Using filesort | 5–12 ms |
| Con `FORCE INDEX (idx_producto_nombre)` | `index` | `idx_producto_nombre` | **20** | sin filesort | **0.20 ms** |

**Análisis:** MySQL 8.4 **no eligió** el índice para el listado paginado y mantuvo el recorrido
completo con ordenamiento. El índice no cubre `sku`, `precio_venta` ni `existencia`, así que usarlo
implica buscar cada fila en la tabla, y el optimizador lo descartó. Con `FORCE INDEX`, el plan lee
solo los 20 primeros nombres, no ordena y tarda 0.20 ms en lugar de ~5 ms.

Posible optimización: indicar `FORCE INDEX` en la consulta paginada, o crear un índice cubriente
`(nombre, sku, precio_venta, existencia)` que evite las búsquedas de fila.

### Índice 2 · `idx_venta_fecha_estado ON venta (fecha, estado)`

**Justificación:**

- La consulta 9 filtra un **rango de fechas**, y ese es el filtro selectivo.
- `estado` va como segunda columna para evaluar `estado <> 'CANCELADA'` dentro del índice.
- InnoDB agrega la PK (`venta_id`) a todo índice secundario, así que el índice **cubre** toda la
  parte de `venta` de la consulta (`venta_id`, `fecha`, `estado`).
- `fecha` va primero porque `estado` solo tiene 3 valores, y una desigualdad (`<>`) en la primera
  columna impediría aprovechar el rango de fechas.

**Consulta 9 · ventas mensuales de jun a nov 2026 (tabla `v` dentro de la tabla derivada)**

| | type | key | rows (estimadas) | Filas leídas (reales) | Extra | Tiempo real de la lectura de `venta` |
|---|---|---|---|---|---|---|
| Antes | `ALL` | — | 19,809 | **20,060** | Using where; Using temporary | 22.3 ms |
| Después | **`range`** | `idx_venta_fecha_estado` | 4,584 | **4,584** | Using where; **Using index**; Using temporary | **9.6 ms** |

**Análisis:**

- Antes se leían las 20,060 ventas para quedarse con 4,581 del periodo. Después solo se lee el
  rango de 6 meses: **4,584 filas, 77 % menos**, y la lectura de `venta` baja de 22.3 ms a 9.6 ms.
- `Using index` (en `EXPLAIN ANALYZE`, *Covering index range scan*) indica que ni siquiera se lee la
  fila de la tabla.
- El tiempo total de la consulta casi no cambia (104 ms antes, 102 ms después), porque lo domina la
  agregación en dos niveles con tablas temporales (`GROUP BY` por venta y luego por mes sobre
  `DATE_FORMAT`), que ningún índice evita. El índice reduce la parte que sí depende del acceso a
  datos; su efecto crece con el tamaño del historial, porque el rango de 6 meses se mantiene
  constante mientras la tabla sigue creciendo.

### Índice 3 · `idx_mov_producto_fecha ON movimiento_inventario (producto_id, fecha)`

**Justificación:** el índice de la FK (`producto_id`) encuentra los movimientos de un producto, pero
**no puede** filtrar un rango de fechas ni entregarlos ordenados. El kárdex siempre se consulta por
producto **y** en orden cronológico.

**Kárdex de ME-004 desde 2026-09-01 · `WHERE producto_id = 16 AND fecha >= … ORDER BY fecha`**

| | type | key | rows | Extra | Tiempo real |
|---|---|---|---|---|---|
| Antes | `ref` | `fk_mov_producto` | 15 | Using where; **Using filesort** | 0.104 ms |
| Después | **`range`** | `idx_mov_producto_fecha` | **7** | Using index condition | **0.065 ms** |

**Análisis:**

- Antes, el plan leía los 15 movimientos del producto, descartaba los anteriores a septiembre y
  ordenaba.
- Después lee directamente los 7 del periodo, ya ordenados: **no hay filesort**.
- El efecto se ve **incluso sin volumen adicional**, porque el problema era el orden y no el tamaño.
- Con miles de movimientos por producto (años de historia), la diferencia crece en proporción.

### Índice 4 · `idx_detalle_producto_cubriente ON detalle_venta (producto_id, cantidad, precio_unitario)`

**Justificación:** la consulta 6 suma `cantidad` y `cantidad × precio_unitario` por producto. El
índice de la FK solo localiza los renglones, y después hay que leer cada fila completa. Este índice
contiene esas columnas más la PK (`venta_id`), así que es **cubriente** para `detalle_venta`.

**Consulta 6 · productos más vendidos**

| | Tabla que inicia el join | Acceso a `detalle_venta` | Extra en `detalle_venta` | Tiempo real |
|---|---|---|---|---|
| Antes | `venta` (recorre las 20,060 ventas) | `ref` por `PRIMARY` (`venta_id`), 20,057 búsquedas | lee cada fila | 594 ms |
| Después | `producto` (3,030 productos) | `ref` por `idx_detalle_producto_cubriente`, ~13 renglones por producto | **Using index** | **365 ms** |

**Análisis:**

- Con el índice cubriente, el optimizador **cambia el orden del join**: recorre los productos y
  suma `cantidad` y `cantidad × precio_unitario` directamente desde el índice, sin leer las filas de
  `detalle_venta`. El tiempo baja **39 %**.
- El `Using temporary; Using filesort` que queda sobre `producto` viene de ordenar por la suma
  (`ORDER BY unidades DESC`). Un ranking sobre un agregado no se puede indexar.

**Consulta 8 · productos sin ventas:** el plan **no cambió**. Antes ya era *Covering index lookup*
(`Using index`) con el índice de la FK, porque el anti-join solo necesita `producto_id` y `venta_id`,
y esa PK ya va dentro de cualquier índice secundario. Los tiempos medidos (317 ms antes y 413 ms
después) están dentro de la variación normal entre ejecuciones y no indican mejora.
**Este índice no se justifica por la consulta 8**, sino por la 6.

## 8.5 Resumen de la mejora (con volumen)

| Índice | Consulta | Antes | Después | Mejora |
|---|---|---|---|---|
| `idx_producto_nombre` | 1b | `ALL` 3,030 + filesort · 2.97 ms | `range` 152 · 1.27 ms | −95 % filas, −57 % tiempo, sin filesort |
| `idx_venta_fecha_estado` | 9 | `ALL` 20,060 reales · 22.3 ms | `range` 4,584 reales, cubriente · 9.6 ms | −77 % filas en `venta` |
| `idx_mov_producto_fecha` | 11 / kárdex | `ref` 15 + filesort · 0.104 ms | `range` 7 · 0.065 ms | −53 % filas, sin filesort |
| `idx_detalle_producto_cubriente` | 6 | lectura de filas · 594 ms | índice cubriente · 365 ms | −39 % tiempo |

Cumple el requisito: **4 índices adicionales justificados** (mínimo 3), con `EXPLAIN` antes y
después y análisis del plan.

## 8.6 Contraste: los mismos índices sin volumen adicional

Creando los índices solo con los datos de prueba (30 productos, 60 ventas):

| Índice | Plan después | ¿Se aprovecha? |
|---|---|---|
| 1 (búsqueda 1b) | `range`, 2 filas | Sí |
| 2 (consulta 9) | `index` (recorre las 60 entradas del índice) | Parcial: el rango abarca todas las ventas, así que no hay nada que descartar |
| 3 (kárdex) | `range`, 7 filas, sin filesort | Sí |
| 4 (consulta 6) | `ref` cubriente (`Using index`); el plan empieza por `producto` | Sí, aunque con 60 ventas la diferencia es mínima. En MariaDB 10.4, con los mismos datos, el optimizador no lo usaba |

**Conclusión:** un índice no garantiza que se use. El optimizador decide por costo
según el volumen y las estadísticas (`ANALYZE TABLE`). Los índices se diseñan para el volumen
esperado en operación, no para el de prueba.

## 8.7 Índices descartados y por qué

| Candidato | Razón para no crearlo |
|---|---|
| `detalle_venta (producto_id)` | Idéntico al índice de la FK. |
| `venta (estado)` | Solo 3 valores. Un índice sobre una columna de tan baja cardinalidad casi nunca se elige. |
| Índice para "existencia < stock_minimo" (consulta 4) | Compara dos columnas de la misma fila, y un índice B-tree no resuelve esa condición. Haría falta una columna generada `bajo_umbral` indexada, y con 30–3,000 productos no compensa. |
| `producto (categoria_id, nombre)` | La consulta 2 ya usa el índice de la FK `categoria_id`. Con ~4 productos por categoría el orden es trivial. |

## 8.8 Optimizaciones adicionales posibles

1. **`venta (cliente_id, fecha)`** para la consulta 3. Elimina el filesort del historial de un
   cliente y reemplazaría al índice de la FK `cliente_id`.
2. **Listado paginado desde el índice:** `FORCE INDEX (idx_producto_nombre)` en la consulta, o un
   índice cubriente `producto (nombre, sku, precio_venta, existencia)` que evite las búsquedas de
   fila (sección 8.4, índice 1).
3. **Tabla resumen mensual** (ventas por mes y categoría) actualizada por trigger o por un proceso
   nocturno. Las consultas 9 y 10 leerían decenas de filas en lugar de miles. Sería redundancia
   controlada, igual que `producto.existencia`.
4. **Particionar `movimiento_inventario` por año** si el historial crece a millones de filas.
5. **Evitar funciones sobre columnas indexadas en el `WHERE`**: `WHERE YEAR(fecha) = 2026` anula el
   índice. Por eso las consultas usan rangos (`fecha >= … AND fecha < …`).
