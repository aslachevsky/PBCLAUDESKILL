# Skill: PowerBuilder - Análisis de Impacto

> Analiza el impacto de modificar un objeto de base de datos (tabla, columna, stored procedure, vista) sobre los objetos PowerBuilder del proyecto.
> Se invoca como `/pb-impacto`.

---

## IMP.1: Pedir la carpeta de fuentes

Preguntar al usuario usando AskUserQuestion:
- "¿En qué carpeta se encuentran los fuentes exportados del proyecto PowerBuilder?"
- Opciones:
  - "En la carpeta actual del proyecto"
  - "En otra carpeta (especificar)"

Validar que la carpeta existe y contenga archivos PB (`.sra`, `.srw`, `.srd`, `.sru`, `.srm`).

**Subcarpetas:** buscar de forma recursiva en todas las subcarpetas.

---

## IMP.2: Pedir el objeto de base de datos

Preguntar al usuario usando AskUserQuestion:
- "¿Qué tipo de objeto de base de datos vas a modificar?"
- Opciones:
  - "Tabla completa (renombrar, eliminar, cambiar estructura)"
  - "Columna específica (agregar, renombrar, eliminar, cambiar tipo)"
  - "Stored Procedure / Function"
  - "Vista"

### Según la selección:

#### Si elige Tabla completa:
Preguntar (texto libre):
> "Ingresa el nombre de la tabla:"

#### Si elige Columna específica:
Preguntar (texto libre):
> "Ingresa el nombre de la tabla y la columna en formato `tabla.columna` (ej: `ULCustomer.customer_id`):"

Parsear la respuesta para obtener nombre de tabla y nombre de columna por separado.

#### Si elige Stored Procedure / Function:
Preguntar (texto libre):
> "Ingresa el nombre del stored procedure o function:"

#### Si elige Vista:
Preguntar (texto libre):
> "Ingresa el nombre de la vista:"

Guardar el tipo de objeto y el nombre para usarlo en los pasos siguientes.

---

## IMP.3: Buscar referencias directas

Buscar en **todos** los archivos fuente del proyecto las referencias al objeto de BD indicado. La búsqueda es **case insensitive**.

### IMP.3.1: En DataWindows (.srd)

Para cada archivo `.srd`, buscar:

1. **En la sentencia SQL principal** (bloque `retrieve="`...`"`):
   - Si es **tabla**: buscar el nombre de tabla en cláusulas `FROM`, `JOIN`, `INTO`, `UPDATE`, `DELETE`
   - Si es **columna**: buscar `tabla.columna` o solo `columna` dentro del SQL (en SELECT, WHERE, ORDER BY, GROUP BY, SET, VALUES)
   - Si es **stored procedure**: buscar `EXECUTE` o `CALL` seguido del nombre
   - Si es **vista**: buscar como si fuera tabla (las vistas aparecen en FROM/JOIN)

2. **En las definiciones de columnas del DW** (bloques `column=(...)`):
   - Buscar atributos `dbname` que coincidan con el nombre de columna
   - Buscar atributos `table` que coincidan con el nombre de tabla

3. **En computed fields** (bloques `compute(...)`):
   - Buscar expresiones que referencien columnas de la tabla afectada

4. **En filtros y sorts** (propiedades `filter=` y `sort=`):
   - Buscar el nombre de columna en expresiones de filtro o sort definidos en el DW

Para cada hallazgo registrar:
- Nombre del DataWindow
- Tipo de presentación (Tabular/Freeform/Grid/Group/Composite/Crosstab)
- Dónde referencia al objeto (SQL principal, columna DW, computed field, filtro/sort)
- Texto del SQL o expresión relevante (extracto)

### IMP.3.2: En Windows (.srw), UserObjects (.sru), Application (.sra), Menus (.srm)

Para cada archivo, buscar en todo el código (eventos y funciones):

1. **SQL embebido:**
   - `SELECT` ... `FROM {tabla}` o `JOIN {tabla}`
   - `INSERT INTO {tabla}`
   - `UPDATE {tabla} SET`
   - `DELETE FROM {tabla}`
   - `EXECUTE {stored_procedure}`
   - `DECLARE ... CURSOR FOR SELECT ... FROM {tabla}`
   - Si es columna: buscar `{columna}` dentro de sentencias SQL que referencien la tabla

2. **Asignación dinámica de DataObject:**
   - `dw_xxx.DataObject = "d_nombre"` — registrar el DW para verificar si ese DW está afectado (impacto indirecto)

3. **Modificaciones dinámicas de SQL:**
   - `.Modify(` con expresiones que contengan el nombre de tabla o columna
   - `.SetSQLSelect(` con SQL que contenga el nombre de tabla o columna
   - `.SetFilter(` con expresiones que contengan el nombre de columna

4. **Referencias en strings:**
   - Buscar el nombre de tabla o columna dentro de strings literales (`"..."`) que puedan ser SQL dinámico o nombres de columna pasados como parámetro

Para cada hallazgo registrar:
- Nombre del objeto PB
- Tipo (Window / UserObject / Application / Menu)
- Evento o función donde aparece la referencia
- Tipo de referencia (SQL embebido, DataObject dinámico, Modify, SetSQLSelect, SetFilter, string literal)
- Texto del código relevante (extracto de la línea)

---

## IMP.4: Resolver impactos indirectos

Después de encontrar todas las referencias directas, resolver la cadena de impacto indirecto:

### IMP.4.1: DataWindows → Ventanas

Para cada DataWindow afectado directamente (hallado en IMP.3.1), buscar qué ventanas lo usan:

1. **Uso estático:** buscar `DataObject="{nombre_dw}"` en los bloques `type` de controles DW dentro de archivos `.srw`
2. **Uso dinámico:** buscar `DataObject = "{nombre_dw}"` en el código de eventos/funciones de `.srw` y `.sru`

Registrar estas ventanas como **impacto indirecto** — no tocan la tabla directamente pero usan un DW que sí.

### IMP.4.2: Herencia

Para cada objeto PB afectado (directo o indirecto), verificar si tiene objetos hijos que hereden de él:

1. Buscar en todos los fuentes patrones `from {nombre_objeto_afectado}` en bloques `global type`
2. Los objetos hijos heredan el comportamiento del padre — si el padre hace un Retrieve de un DW afectado, los hijos también se ven afectados

Registrar los hijos como **impacto por herencia**.

### IMP.4.3: Cadena de llamadas

Para cada objeto PB afectado, buscar si otros objetos lo abren o lo invocan:

1. `Open({nombre_ventana_afectada}` o `OpenSheet(` o `OpenWithParm(`
2. `CREATE {nombre_uo_afectado}`
3. `{nombre_uo_afectado}.of_xxx(` — llamadas a funciones del objeto afectado

Registrar como **impacto por invocación** — estos objetos no tocan la BD directamente ni usan el DW, pero abren/invocan un objeto que sí lo hace.

---

## IMP.5: Clasificar nivel de impacto

Clasificar cada objeto encontrado según su nivel de impacto:

| Nivel | Descripción | Acción requerida |
|---|---|---|
| **DIRECTO - SQL** | El objeto tiene SQL (embebido o en DW) que referencia la tabla/columna/SP | Modificar el SQL obligatoriamente |
| **DIRECTO - DW** | Un DataWindow que el objeto usa referencia la tabla/columna | Verificar que el DW actualizado no rompa la ventana |
| **INDIRECTO - Herencia** | El objeto hereda de un objeto afectado | Verificar si el comportamiento heredado cambia |
| **INDIRECTO - Invocación** | El objeto abre o invoca un objeto afectado | Verificar si los parámetros o el flujo de datos cambian |
| **POSIBLE** | El objeto tiene una referencia en un string literal que podría ser SQL dinámico | Revisar manualmente |

---

## IMP.6: Generar reporte

Mostrar el reporte de impacto organizado en secciones:

```
## Análisis de Impacto: {tipo} "{nombre_objeto_bd}"

### Resumen

| Métrica | Cantidad |
|---|---|
| DataWindows afectados directamente | {n} |
| Objetos PB con SQL embebido afectado | {n} |
| Ventanas afectadas indirectamente (usan DW afectado) | {n} |
| Objetos afectados por herencia | {n} |
| Objetos afectados por invocación | {n} |
| Referencias posibles (strings) | {n} |
| **Total de objetos a revisar** | **{n}** |

---

### DIRECTO - DataWindows ({cantidad})

| DataWindow | Tipo DW | Referencia | Ubicación | SQL/Expresión |
|---|---|---|---|---|
| d_clientes_lista | Tabular | FROM ULCustomer | SQL principal | SELECT customer_id, name FROM ULCustomer... |
| d_clientes_form | Freeform | ULCustomer.email | Columna DW | column email dbname="email" |

### DIRECTO - SQL embebido ({cantidad})

| Objeto | Tipo | Evento/Función | Tipo SQL | Extracto |
|---|---|---|---|---|
| w_clientes | Window | cb_save::clicked | UPDATE | UPDATE ULCustomer SET name = :ls_name... |
| nvo_export | NVO | of_export_data() | SELECT | SELECT * FROM ULCustomer WHERE... |

### INDIRECTO - Ventanas que usan DW afectados ({cantidad})

| Ventana | Control DW | DataObject | Tipo de uso | DW afectado por |
|---|---|---|---|---|
| w_clientes | dw_lista | d_clientes_lista | Estático | SQL principal referencia ULCustomer |
| w_busqueda | dw_result | d_clientes_lista | Dinámico | SQL principal referencia ULCustomer |

### INDIRECTO - Herencia ({cantidad})

| Objeto | Hereda de | Objeto padre afectado por |
|---|---|---|
| w_clientes_vip | w_clientes | SQL embebido en cb_save::clicked |

### INDIRECTO - Invocación ({cantidad})

| Objeto | Invoca a | Tipo invocación | Objeto invocado afectado por |
|---|---|---|---|
| w_menu_principal | w_clientes | OpenSheet() | DW + SQL embebido |

### POSIBLE - Referencias en strings ({cantidad})

| Objeto | Evento/Función | Línea | Contexto |
|---|---|---|---|
| nvo_query | of_build_sql() | ls_sql += "ULCustomer" | Posible SQL dinámico — revisar manualmente |
```

---

## IMP.7: Preguntar tipo de cambio para recomendaciones

Después del reporte, preguntar al usuario usando AskUserQuestion:
- "¿Qué tipo de cambio vas a realizar sobre este objeto de BD?"
- Opciones:
  - "Eliminar (DROP tabla/columna/SP)"
  - "Renombrar"
  - "Cambiar tipo de dato de una columna"
  - "Solo quiero el reporte, sin recomendaciones"

### Si elige Eliminar:

Mostrar advertencia y lista de acciones requeridas:

> ⚠️ **ATENCIÓN:** Eliminar `{nombre}` romperá **{n}** objetos PowerBuilder.
>
> **Acciones obligatorias antes de eliminar:**

Para cada objeto con impacto DIRECTO:
- DataWindows: "Modificar SQL de `{dw_name}` para quitar la referencia a `{nombre}`"
- SQL embebido: "Modificar `{objeto}` → `{evento/función}` para quitar la sentencia SQL que referencia `{nombre}`"

### Si elige Renombrar:

Preguntar (texto libre):
> "¿Cuál será el nuevo nombre?"

Mostrar lista de búsqueda y reemplazo:

```
### Cambios necesarios para renombrar "{nombre_viejo}" → "{nombre_nuevo}"

| Archivo | Objeto | Ubicación | Buscar | Reemplazar |
|---|---|---|---|---|
| d_clientes_lista.srd | d_clientes_lista | SQL principal | ULCustomer | ULCustomer_v2 |
| w_clientes.srw | w_clientes | cb_save::clicked | ULCustomer | ULCustomer_v2 |
```

Preguntar usando AskUserQuestion:
- "¿Deseas que aplique los reemplazos automáticamente en los fuentes?"
- Opciones:
  - "Sí, aplicar (con backup)" — hacer backup y reemplazar
  - "No, solo mostrar la lista" — el usuario hará los cambios manualmente

Si acepta, para cada archivo:
1. Hacer backup (`.bak`)
2. Reemplazar el nombre viejo por el nuevo (case insensitive, respetando el case del original)
3. Guardar con CRLF + ANSI
4. Informar cuántos reemplazos se hicieron por archivo

### Si elige Cambiar tipo de dato:

Mostrar lista de DataWindows y código que podrían necesitar ajuste:

```
### Objetos a revisar por cambio de tipo de dato en "{columna}"

| Objeto | Ubicación | Tipo actual en PB | Acción sugerida |
|---|---|---|---|
| d_clientes_form | Columna DW | string(50) | Verificar largo si cambia el tipo |
| w_clientes | cb_save::clicked | variable ls_email | Verificar tipo de variable host |
```

---

## IMP.8: Generar reporte HTML (opcional)

Preguntar al usuario usando AskUserQuestion:
- "¿Deseas generar un reporte HTML del análisis de impacto?"
- Opciones:
  - "Sí, generar HTML"
  - "No, el resumen en pantalla es suficiente"

### Si acepta:

Generar archivo `impacto_{nombre_objeto_bd}.html` en la carpeta del proyecto (o en `documentacion_pb/` si existe).

El HTML incluye:
- Resumen visual con contadores por nivel de impacto
- Tablas colapsables por sección (Directo, Indirecto, Posible)
- Código relevante con syntax highlighting
- Links a páginas de objetos en `documentacion_pb/objetos/` si la documentación existe
- CSS autocontenido, sin dependencias externas
- Los modales (si los hay) NO se cierran al hacer clic en el overlay

Abrir el reporte:
```
start impacto_{nombre_objeto_bd}.html
```

---

## IMP.9: Resumen final

Mostrar resumen:
- Objeto de BD analizado: `{tipo}` `{nombre}`
- Total de archivos fuente escaneados
- Total de objetos PB afectados por nivel
- Si se aplicaron cambios automáticos (renombrar): cantidad de archivos modificados
- Recordar al usuario:
  1. Reimportar los archivos modificados en PowerBuilder IDE
  2. Ejecutar los cambios de BD en el servidor
  3. Recompilar el proyecto completo (Full Build)
  4. Probar los objetos listados como afectados

---

# Reglas generales

- La búsqueda de nombres de objetos de BD es siempre **case insensitive**
- Siempre hacer backup antes de modificar archivos fuente
- Los modales nunca se cierran al hacer clic en el overlay
- Subcarpetas: siempre buscar de forma recursiva
- Al modificar archivos PB, guardar con CRLF + ANSI (Windows-1252)
