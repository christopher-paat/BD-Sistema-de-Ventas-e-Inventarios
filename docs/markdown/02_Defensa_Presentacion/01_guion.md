# Presentación final y defensa individual

**Proyecto integrador · Equipo 5 · Sistema de ventas e inventarios**

## 1. Guion de la presentación

Las referencias de la columna "Apoyo" son secciones del reporte técnico (`01_Reporte_Tecnico`).

| # | Sección | Qué decir (idea central) | Qué mostrar | Apoyo |
|---|---|---|---|---|
| 1 | Presentación del problema | Suministros Altamira controla ventas e inventario en hojas de cálculo. Pierde precios históricos, el inventario no cuadra, quedan existencias negativas y los pagos parciales no se controlan. | La tabla plana con sus anomalías | §1.2, §4.1 y §4.2 |
| 2 | Modelo ER | 12 entidades y 11 relaciones (9 de tipo 1:N y 2 N:M con tabla asociativa). El historial de movimientos es la fuente de verdad del inventario. | Diagramas ER conceptual y lógico, tabla de cardinalidades | §2 |
| 3 | Modelo relacional y normalización | Esquema en 3FN (y FNBC). Precio y costo históricos en el detalle. Existencia como redundancia controlada. Borrados `RESTRICT`. | Paso 1FN → 2FN → 3FN; tabla de FK y políticas | §3 y §4 |
| 4 | Demostración en MySQL | La base hace cumplir las reglas por sí misma: triggers, `CHECK`, FK y transacciones. | `05_demo.sql`, pasos 1 a 7 | §9.5 |
| 5 | Consultas y optimización | 10 consultas en 3 niveles. 4 índices justificados con `EXPLAIN` antes y después. | Paso 8 de la demo; tablas antes/después | `03_consultas.sql`, §8 |
| 6 | Preguntas | — | Banco de respuestas | `02_banco_respuestas.md` |

### Preparación de la demo

1. Verificar que el servidor MySQL 8 esté corriendo.
2. Recargar la base desde la carpeta del proyecto:
   `mysql -u root --default-character-set=utf8mb4 < sql/01_ddl.sql` y después lo mismo con `sql/02_dml.sql`.
   En PowerShell la redirección `<` no funciona: usar `cmd /c "…"` o abrir los archivos en MySQL Workbench.
3. Abrir `sql/05_demo.sql` en Workbench y ejecutarlo **paso por paso** (seleccionar el bloque y pulsar Ctrl+Shift+Enter).
4. Si se pide ver un error "crudo" en lugar de la fila RECHAZADO, copiar la sentencia que está entre comillas en el `demo_intentar` y ejecutarla sola. Para eso, desactivar antes *Query → Stop Script on Error*.
5. Para mostrar que las consultas sirven para cualquier caso, cambiar los valores de `@categoria`, `@cliente_id` o `@venta_id` en `03_consultas.sql`.

## 2. Reparto de la defensa individual

Cada integrante presenta sus secciones y es el primero en responder las preguntas de su bloque. **Todos** deben poder responder las preguntas 5, 7 y 9 del banco, porque son las que más se repiten en una defensa individual.

| Integrante | Secciones que presenta | Preguntas principales | Debe dominar |
|---|---|---|---|
| **Juan Ángel Canché Góngora** | 1. Problema · 2. Modelo ER | 1, 2, 3, 4 | §1 y §2 |
| **Mauricio Antonio De Lázaro Lara** | 3. Modelo relacional y normalización · 4. Demostración (pasos 1 a 7) | 5, 6, 7, 8, 9 y las adicionales sobre triggers, transacciones, el error 1442 y la concurrencia | §3, §4, `01_ddl.sql`, `05_demo.sql` |
| **Christopher May Paat** | 4. Demostración (paso 8) · 5. Consultas y optimización | 10, 11, 12 y las adicionales sobre margen y MySQL/MariaDB | §8, `03_consultas.sql`, `04_indices_explain.sql` |

**Cómo se equilibra:** Juan cubre la parte conceptual. Mauricio cubre la parte lógica y física (el modelo relacional desemboca en el DDL que se ve en la demo). Chris cubre consultas e índices, la parte más técnica del `EXPLAIN`.

**Relevo en la demo:** Mauricio ejecuta los pasos 1 a 7 y Chris toma el control en el paso 8. Así, las consultas que se muestran en vivo las explica quien las va a defender.

**Preparación cruzada:** antes de la defensa, cada integrante explica a los otros dos una pregunta de su bloque sin leer el banco de respuestas.

## 3. Lista de verificación

| Punto | Estado | Evidencia |
|---|---|---|
| Problema, actores, ≥10 RF y reglas claras | Cumple | 5 actores, 15 RF y 23 RN (§1) |
| ≥6 entidades y ≥6 relaciones | Cumple | 12 entidades y 11 relaciones (§2) |
| ≥3 relaciones 1:N y ≥2 N:M con tabla asociativa | Cumple | 9 de tipo 1:N y 2 N:M |
| PK en todas las tablas; FK apropiadas | Cumple | 12 PK y 13 FK (§3) |
| Normalización hasta 3FN justificada | Cumple | §4, que incluye FNBC |
| Restricciones ↔ reglas de negocio | Cumple | Trazabilidad RN → objeto (§1.7) |
| Datos coherentes y suficientes | Cumple | 60 ventas en 6 meses, con datos sembrados para cada consulta (§9.2) |
| 10 consultas ejecutables y graduales | Cumple | 4 básicas, 3 intermedias, 3 avanzadas (+1) (§9.3) |
| ≥3 índices adicionales justificados | Cumple | 4 índices (§8) |
| `EXPLAIN` documentado con análisis | Cumple | §8.4 y §9.4 |
| Demostración funcional | Cumple | `05_demo.sql` sin errores; 12 de 12 violaciones rechazadas (§9.5) |
| Cada integrante puede explicar el diseño | Pendiente | Depende del equipo: reparto de la sección 2 |
