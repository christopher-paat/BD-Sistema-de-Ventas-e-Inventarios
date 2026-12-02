# Banco de respuestas

Respuestas a las 12 preguntas sugeridas del enunciado y a otras preguntas probables. Cada respuesta tiene una frase corta para decir y una sección del reporte técnico para respaldarla. La regla es no memorizar.

## 1. Las 12 preguntas sugeridas

### 1. ¿Por qué se creó esta entidad?

**Regla general:** cada entidad representa un hecho independiente que tiene sus propios atributos, o resuelve una relación N:M.

| Entidad | Respuesta corta |
|---|---|
| `movimiento_inventario` | El escenario exige que el historial **no se infiera del saldo**. Cada entrada, salida o ajuste es un hecho con fecha. El saldo se deriva de él. |
| `tipo_movimiento` | No es solo un nombre: guarda el **signo** (+1/−1) que dice si el movimiento suma o resta. Por ese atributo es una tabla y no un `ENUM`. |
| `empleado` | Responde "¿quién registró esta venta o este ajuste?" y representa a los actores internos (vendedor, almacenista). |
| `metodo_pago` | Controla el dominio: evita "Efectivo", "efectivo" y "EFECTIVO" como tres valores distintos. |
| `detalle_venta` | Resuelve venta N:M producto y guarda lo que solo existe en esa combinación: cantidad, precio y costo aplicados. |
| `producto_proveedor` | Resuelve producto N:M proveedor y guarda el costo de compra de cada proveedor. |

**Dónde mostrarlo:** §2.3.

### 2. ¿Qué regla de negocio representa esta relación?

| Relación | Regla |
|---|---|
| Categoría 1:N Producto | RN-01: cada producto pertenece a exactamente una categoría (FK `NOT NULL`). |
| Venta N:M Producto | RN-07: una venta tiene **uno o más** renglones y un producto aparece una sola vez por venta (PK compuesta). |
| Venta 1:N Pago | RN-13: se permiten pagos parciales y su suma no supera el total. |
| Producto 1:N Movimiento | RN-15: todo cambio de existencia queda registrado. |
| Venta 0..1:N Movimiento | RN-18: cada salida por venta y cada devolución dice qué venta la originó. |

**Dónde mostrarlo:** §2.4, columna "Regla".

### 3. ¿Por qué la cardinalidad es 1:N o N:M?

Se pregunta en los dos sentidos:

- **1:N Categoría–Producto:** el escenario dice que *cada* producto pertenece a *una* categoría. Si pudiera estar en varias, sería N:M.
- **N:M Producto–Proveedor:** un tornillo lo surten varios distribuidores y un distribuidor surte muchos productos.
- **N:M Venta–Producto:** una venta lleva varios productos y un producto se vende muchas veces.
- **1:N Venta–Pago:** los pagos parciales exigen varios pagos por venta, y cada pago abona a una sola venta.
- **Participación:**
    - una venta **debe** tener al menos un renglón (1..N);
    - un producto **puede** no tener ventas (0..N), y eso es lo que encuentra la consulta 8;
    - un movimiento **puede** no tener venta (0..1): las entradas y los ajustes no vienen de ventas.

### 4. ¿Cómo se resolvió una relación N:M?

Con una **tabla asociativa** cuya PK es la combinación de las dos FK:

- `detalle_venta (venta_id, producto_id)`;
- `producto_proveedor (producto_id, proveedor_id)`.

Cada N:M se convierte en dos relaciones 1:N. La PK compuesta impide pares repetidos: si se intenta registrar el mismo producto dos veces en una venta, MySQL responde con el error 1062 (llave duplicada). Además, la tabla guarda **atributos de la relación**: `cantidad` y `precio_unitario` no son del producto ni de la venta, sino de *ese producto en esa venta*.

**Dónde mostrarlo:** diagrama ER lógico (§2.2).

### 5. ¿Cuál es la PK y por qué?

- **Tablas principales: PK entera sustituta** (`producto_id`, `venta_id`…).
    - Es corta, estable (nunca cambia) y hace las FK eficientes.
    - Las claves naturales se conservan como `UNIQUE`: `sku`, `rfc`, `email`.
    - El RFC no puede ser PK de cliente porque el público en general no tiene RFC.
    - Un SKU puede corregirse, y si fuera PK habría que cambiarlo en todas las FK.
- **Asociativas: PK compuesta.** Ahí la identidad **es** la combinación. Un renglón *es* "producto X en la venta Y".

### 6. ¿Qué anomalía se evita con la normalización?

Con el ejemplo de la tabla plana (§4.2):

- **Actualización:** el correo de Constructora Robles repetido en cada venta. Al cambiarlo en una fila y no en otra, el cliente queda con dos correos.
- **Inserción:** no se podía dar de alta un producto que aún no se vendía.
- **Borrado:** al borrar la única venta de la pintura vinílica se perdía el producto y su proveedor.

Cada tabla final evita una de estas anomalías (§4.7.4).

### 7. ¿Por qué el modelo cumple 3FN?

- **1FN:** valores atómicos, sin listas en celdas.
- **2FN:** ningún atributo depende de *parte* de una PK compuesta. En `detalle_venta`, `cantidad` y `precio_unitario` dependen de `(venta_id, producto_id)` completo.
- **3FN:** ningún atributo no clave depende de otro no clave. Por ejemplo, la descripción de la categoría salió de `producto` y el signo salió de `movimiento_inventario`.
- Además cumple **FNBC**: todo determinante es clave candidata.

**Preguntas trampa:**

- *¿El `precio_unitario` en el detalle no repite el precio del producto?* No. `sku ↛ precio_unitario`: el martillo se vendió a \$150 y luego a \$165. Es el precio **de esa venta**, un hecho histórico (§4.7.1).
- *¿Y `producto.existencia`?* Depende solo de la PK, así que no viola la 3FN. Es redundancia **entre tablas**, controlada por trigger y verificada por `v_conciliacion_inventario` (§4.7.2).
- *¿Por qué no se guarda el total de la venta?* Porque se calcula barato del detalle y guardarlo crearía otra fuente de inconsistencia (§4.7.3).

### 8. ¿Qué garantiza esta FK o restricción?

| Restricción | Garantiza |
|---|---|
| `fk_venta_cliente` | No hay ventas de clientes inexistentes (demo: error 1452). |
| `ck_detalle_cantidad` (`cantidad > 0`) | No hay renglones con cantidad 0 o negativa. |
| `uq_producto_sku` | Dos productos no comparten código. |
| `ck_tipo_movimiento_signo` | El signo solo puede ser +1 o −1. |
| `ck_venta_estado` | El estado es uno de los 3 válidos. |
| `trg_movimiento_bi` | La existencia nunca queda negativa (RN-16). |
| `trg_pago_bi` | Los pagos no superan el total (RN-13). |

**Distinción clave:**

- Un `CHECK` valida una fila **sola**.
- Las reglas que necesitan **otras filas** (saldo de pagos, existencia) o la **fecha actual** van en triggers, porque un `CHECK` no puede consultar otras tablas ni usar `NOW()`.

Tabla completa: §3.6.

### 9. ¿Qué ocurre al eliminar un registro relacionado?

Respuesta preparada en §3.4:

- **Producto vendido:** error 1451 (`RESTRICT`). Se da de baja con `activo = 0`.
- **Venta:** error 1451. Las ventas **no se borran, se cancelan** con `cancelar_venta`, que repone el stock.
- **Movimiento:** siempre rechazado por trigger (RN-17). El historial es inmutable.
- **Proveedor sin historial:** se permite, y sus ofertas en `producto_proveedor` se borran en `CASCADE`.

**El argumento fuerte:** en MySQL y MariaDB, un `ON DELETE CASCADE` **no dispara triggers**. Si `detalle_venta` borrara en cascada, el inventario quedaría descuadrado sin ningún error. Por eso todo lo transaccional es `RESTRICT`.

### 10. ¿Por qué se creó este índice?

Para cada índice existe la tabla antes/después (§8.4):

| Índice | Una frase |
|---|---|
| `producto(nombre)` | La búsqueda `LIKE 'Llave%'` pasa de leer 3,030 filas y ordenarlas a leer 152 ya ordenadas. |
| `venta(fecha, estado)` | La consulta 9 pasa de leer las 20,060 ventas a leer 4,584, y sin tocar la tabla (índice cubriente). |
| `movimiento(producto_id, fecha)` | El historial sale ya ordenado y filtrado por fecha (sin filesort). |
| `detalle(producto_id, cantidad, precio_unitario)` | La consulta 6 suma desde el índice sin leer ninguna fila. |

**Si preguntan por qué no se indexó `detalle_venta(producto_id)`:** porque InnoDB ya lo indexa por la FK. Un índice repetido solo gasta espacio y hace más lentas las escrituras.

### 11. ¿Qué hace el JOIN de esta consulta?

| Consulta | JOIN | Explicación |
|---|---|---|
| 2, 3, 4 | `INNER JOIN` | Solo filas con pareja en ambas tablas (todo producto tiene categoría). |
| 7 | `INNER JOIN` + `HAVING` | Une cliente → venta → detalle, agrupa por cliente y filtra **después** de sumar. `WHERE` filtra filas y `HAVING` filtra grupos. |
| **8** | **`LEFT JOIN … IS NULL`** | Conserva todos los productos. Los que no tienen renglón quedan con `NULL` y se filtran (anti-join). La condición `estado <> 'CANCELADA'` va en el **`ON`**: en el `WHERE` eliminaría justo las filas `NULL` que se buscan. |
| 10 | 3 `INNER JOIN` | categoría → producto → detalle → venta, para agrupar por categoría y excluir canceladas. |
| 11 | `LEFT JOIN empleado` | Las salidas por venta no tienen capturista; con `INNER` desaparecerían del historial. |

### 12. ¿Cómo podría optimizarse?

En §8.8:

- `venta(cliente_id, fecha)` para el historial de un cliente;
- un índice cubriente para el listado paginado;
- una tabla resumen mensual;
- particionar el historial por año;
- usar rangos de fecha en lugar de `YEAR(fecha)`.

**Mostrar que se entendió el optimizador:** el listado paginado **no** usó el índice con 3,030 productos, porque leer y ordenar resultó más barato. Y con solo 60 ventas casi ningún índice se usa (§8.6). Un índice se diseña para el volumen real de operación.

## 2. Preguntas adicionales probables

| Pregunta | Respuesta |
|---|---|
| ¿Por qué validar en la base y no en la aplicación? | Porque la base es el único punto por el que pasan **todos** los accesos: la aplicación, Workbench o un script. Si la regla vive solo en la aplicación, un `UPDATE` manual la rompe. La demo lo prueba: cada intento se rechaza aunque se ejecute directamente en SQL. |
| ¿Cómo se garantiza que una venta tenga al menos un renglón? | No se puede declarar con `CHECK`, porque al insertar la venta todavía no tiene renglones, y MySQL no tiene restricciones diferidas. Hay dos capas: `registrar_venta` inserta la venta y sus renglones en **una transacción** y hace `ROLLBACK` si recibe 0 renglones o si cualquier renglón falla; y `trg_venta_bu` impide que una venta sin renglones pase a `PAGADA` (demo, paso 7, intentos 5 y 11). |
| ¿Qué pasa si un renglón falla a mitad de la venta? | `ROLLBACK` completo: no queda la venta ni los renglones anteriores ni sus salidas de inventario. La demo lo muestra con la venta que pide 50 piezas (paso 7, intento 1): la conciliación sigue en 0. |
| ¿Puede alguien cambiar la existencia a mano? | No. `trg_producto_bu` solo acepta una existencia igual a `Σ signo × cantidad` del historial, así que cualquier `UPDATE` directo se rechaza (demo, paso 7, intento 7). |
| ¿Qué es el error 1442 y cómo lo evitaron? | MySQL no deja que un trigger modifique una tabla que está usando la sentencia que lo disparó. Por eso `registrar_venta` lee el precio con `SELECT … INTO` y luego hace `INSERT … VALUES`, en lugar de `INSERT … SELECT FROM producto`. |
| ¿Por qué hay huecos en los folios de venta? | `AUTO_INCREMENT` no retrocede con `ROLLBACK`, así que una venta rechazada consume su número. El folio identifica, no cuenta. |
| ¿Cómo se calcula el margen? | `Σ cantidad × (precio_unitario − costo_unitario)` con los valores **históricos** del detalle, excluyendo las ventas canceladas. El porcentaje es margen / ingreso × 100 (consulta 10). |
| ¿Qué pasa con dos ventas simultáneas del último artículo? | `trg_movimiento_bi` lee la existencia con `SELECT … FOR UPDATE`. La segunda transacción espera a que termine la primera y después ve el saldo real, así que una de las dos se rechaza por RN-16. |
| ¿Por qué no se puede cancelar una venta pagada? | Implicaría un reembolso, que quedó fuera del alcance (§1.3). Solo se cancelan ventas `PENDIENTE` sin pagos. |
| ¿Es MySQL o MariaDB? | MySQL 8.4.13: ahí se generaron todas las evidencias, con su configuración por defecto (`ONLY_FULL_GROUP_BY` y registro binario activos). Los scripts evitan funciones exclusivas de un motor, así que también corren en MariaDB 10.4+ (XAMPP); la diferencia más visible es el código de error de `CHECK`: 3819 en MySQL y 4025 en MariaDB. |
| ¿Por qué el `EXPLAIN` del listado paginado no usa el índice? | El optimizador estimó más barato leer los 3,030 productos y ordenarlos que recorrer el índice y buscar cada fila (el índice no cubre las demás columnas). Con `FORCE INDEX` lee solo 20 filas: es la optimización propuesta. |
| ¿Por qué la consulta 9 casi no cambia de tiempo total? | Porque la domina la agregación con tablas temporales. El índice reduce 77 % las filas leídas de `venta`; el resto del tiempo es el `GROUP BY` por mes, que ningún índice evita. |
