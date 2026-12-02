# Instrucciones

Transcripción del enunciado *Proyecto Integrador · Diseño de Bases de Datos Relacionales* (parte general y caso del Equipo 5).

## 1. Objetivo general

El proyecto integrador articula el análisis de requerimientos, el modelado conceptual y lógico, la normalización, la implementación en MySQL y la consulta y optimización de datos. Cada equipo resolverá un escenario diferente, pero todos se evaluarán con las mismas especificaciones y la misma rúbrica.

Objetivo general: diseñar e implementar una base de datos relacional consistente, normalizada y funcional que responda a una problemática definida, justificando las decisiones de modelado y demostrando su operación en MySQL.

## 2. Organización

- La solución debe ser original y congruente con el escenario.
- Las entidades sugeridas son orientativas: no constituyen un modelo completo ni impiden proponer entidades adicionales justificadas.

## 3. Entregable 1. Reporte técnico

1. Documento de análisis: problema, actores, requerimientos funcionales y reglas de negocio.
2. Diagrama Entidad-Relación con entidades, atributos relevantes, relaciones y cardinalidades.
3. Modelo relacional con tablas, atributos, PK, FK y restricciones.
4. Documento de normalización hasta 3FN con justificaciones.
5. Script DDL completo para crear la base de datos y sus objetos.
6. Script DML para cargar datos de prueba coherentes.
7. Archivo con las 10 consultas SQL obligatorias y comentarios.
8. Documento de índices y optimización, incluyendo evidencia de EXPLAIN.
9. Evidencias de ejecución y demostración funcional.
10. Presentación final y defensa individual.

## 4. Entregable 2. Presentación

- Presentación del problema
- Modelo ER
- Modelo relacional y normalización
- Demostración en MySQL
- Consultas y optimización
- Preguntas

## 5. Entregable 3. Scripts para creación de consultas

(Sección sin contenido en el enunciado.)

## 6. Preguntas sugeridas

- ¿Por qué se creó esta entidad?
- ¿Qué regla de negocio representa esta relación?
- ¿Por qué la cardinalidad es 1:N o N:M?
- ¿Cómo se resolvió una relación N:M?
- ¿Cuál es la PK y por qué?
- ¿Qué anomalía se evita con la normalización?
- ¿Por qué el modelo cumple 3FN?
- ¿Qué garantiza esta FK o restricción?
- ¿Qué ocurre al eliminar un registro relacionado?
- ¿Por qué se creó este índice?
- ¿Qué hace el JOIN de esta consulta?
- ¿Cómo podría optimizarse?

## 7. Lista de verificación docente

(Sección 10 del enunciado.)

- El análisis presenta el problema, actores, al menos 10 requerimientos funcionales y reglas claras.
- El modelo contiene al menos 6 entidades principales y 6 relaciones.
- Se observan al menos 3 relaciones 1:N y 2 relaciones N:M correctamente resueltas.
- Todas las tablas tienen PK y las relaciones tienen FK apropiadas.
- Se justificó la normalización hasta 3FN.
- Las restricciones corresponden a reglas de negocio y dominios.
- Los datos de prueba son coherentes y suficientes para demostrar consultas.
- Las 10 consultas obligatorias se ejecutan y corresponden a niveles graduales.
- Se implementaron al menos 3 índices adicionales justificados.
- Se documentó EXPLAIN y un análisis de plan de consulta.
- La demostración funciona y cada integrante puede explicar decisiones de diseño.

## 8. Consideraciones finales

(Sección 11 del enunciado.)

El objetivo no es crear tablas sin justificación, sino transformar un problema en un modelo de datos coherente. No se aceptan relaciones N:M sin tabla asociativa, consultas que no se ejecuten sobre la base implementada ni documentación que contradiga el diseño físico. Los integrantes deben conocer el modelo conceptual, el modelo lógico, las restricciones y la implementación SQL.

Resultado esperado: una base de datos relacional funcional, normalizada, documentada y demostrable, con complejidad comparable entre los 16 equipos.

# Caso de análisis

## Equipo 5. Sistema de ventas e inventarios

### Contexto

Una empresa comercial necesita administrar catálogo, proveedores, clientes, ventas, pagos y movimientos de inventario.

### Descripción formal

Diseñar una base de datos para registrar ventas detalladas por producto y mantener un historial trazable de entradas y salidas de existencias.

### Requerimientos funcionales

- Administrar productos, categorías y proveedores.
- Registrar clientes y ventas.
- Capturar líneas de detalle con cantidad y precio aplicado.
- Registrar pagos de ventas.
- Consultar existencias y movimientos de inventario.

### Requerimientos de datos y entidades sugeridas

Producto, Categoría, Proveedor, Producto_Proveedor, Cliente, Venta, Detalle_Venta, Pago, Movimiento_Inventario.

El equipo debe definir atributos, dominios, claves, estados, fechas y datos históricos pertinentes; esta lista no es el modelo final.

### Reglas de negocio

- Cada producto pertenece a una categoría; la relación con proveedores puede ser N:M.
- Una venta contiene uno o más renglones de detalle.
- El precio unitario aplicado se conserva en el detalle aunque cambie el precio de catálogo.
- El inventario no puede quedar negativo, conforme a la regla definida.
- Los movimientos deben registrar producto, cantidad, tipo y fecha; no se debe inferir el historial solo del saldo actual.

### Relaciones y cardinalidades mínimas sugeridas

- Categoría 1:N Producto
- Producto N:M Proveedor (Producto_Proveedor)
- Cliente 1:N Venta
- Venta N:M Producto (Detalle_Venta)
- Venta 1:N Pago
- Producto 1:N Movimiento_Inventario

Además de estas relaciones, el modelo final deberá cumplir el mínimo común de 3 relaciones 1:N y 2 relaciones N:M, y contener al menos 6 relaciones en total. Si una cardinalidad sugerida requiere precisión temporal o participación opcional, el equipo debe explicitarla.

### Consultas SQL obligatorias (progresión)

1. Listar productos por nombre.
2. Consultar productos de una categoría.
3. Mostrar ventas de un cliente.
4. Listar productos debajo del umbral de existencias.
5. Calcular importe total de una venta.
6. Mostrar productos más vendidos (SUM y GROUP BY).
7. Encontrar clientes con mayor gasto (HAVING).
8. Identificar productos sin ventas (LEFT JOIN).
9. Consultar ventas mensuales.
10. Reporte de ventas por categoría y margen estimado, explicitando la fórmula usada.

### Criterios de demostración

Registrar catálogo y proveedor; insertar inventario inicial; realizar venta con varios productos y pagos; verificar detalle, movimientos y reporte.

La demostración debe usar datos ficticios, mostrar integridad de las relaciones y ejecutar al menos una consulta de cada nivel de dificultad.
