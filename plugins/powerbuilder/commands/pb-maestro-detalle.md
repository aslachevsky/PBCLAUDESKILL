# Skill: PowerBuilder - Maestro-Detalle (cabecera + una o varias tablas de detalle)

> Genera el juego completo de objetos para mantener una **tabla cabecera con una o más tablas de detalle**
> usando el mecanismo **lista → zoom** de **PowerFrame**, leyendo la estructura real desde la base de datos.
> Se invoca como `/pb-maestro-detalle`.
>
> Complementa a `/pb-mantenedor`, que solo cubre el CRUD de **una** tabla.

Ejecutar los pasos en orden estricto. No saltar pasos. Ante cualquier duda estructural, **preguntar antes de generar**.

---

## Despacho interno

| Argumento | Acción |
|---|---|
| *(sin argumento)* | Flujo completo (MD.1 → MD.13) |
| `<tabla_cabecera>` | Igual, pero saltea la pregunta de tabla cabecera en MD.3 |
| `<tabla_cabecera> <detalle1> [<detalle2> ...]` | Igual, y saltea también las preguntas de detalle en MD.4 |
| `config` | Solo MD.1 + MD.2, guardar/actualizar la configuración de conexión |

---

## Los dos patrones que genera esta skill

Ambos son **ventanas de zoom** abiertas desde una lista de cabeceras (`w_base_list_with_zoom`).
Lo que cambia es cómo se ve el zoom. Los ejemplos vivos están en `PowerFrameExample.pbl`:

| Patrón | Ancestro del zoom | Ejemplo | Detalles soportados |
|---|---|---|---|
| **A — Maestro-Detalle en una sola ventana** | `w_base_master_detail` | `w_order_zoom.srw` | 1 nativo (2+ requiere extensiones, ver MD.5) |
| **B — Zoom con pestañas** | `w_base_tab` + `u_base_tabpage` | `w_order_zoom_tab.srw` + `u_order_tabpage_1/2.sru` | N (1 tabpage por detalle) |

**Antes de generar, releer siempre** `PowerFrame.pbl/w_base_master_detail.srw`, `PowerFrame.pbl/w_base_tab.srw`,
`PowerFrame.pbl/u_base_tabpage.sru` y los ejemplos citados. El framework puede haber cambiado desde que se
escribió esta skill.

> **Si el usuario no quiere lista previa** — que la ventana de cabecera-detalle sea el punto de entrada desde
> el menú, con búsqueda por criterios y navegación registro a registro — esta skill no es la correcta:
> **derivar a `/pb-carga-directa`**, que genera sobre `w_base_master_detail_direct`.

---

## MD.1: Reconocer el proyecto, el formato de fuentes y la PBL destino

### MD.1.1: Verificar que es un proyecto PowerFrame

Buscar `PowerFrame.pbl/` con los ancestros `w_base_master_detail.srw`, `w_base_tab.srw`, `u_base_tabpage.sru`,
`w_base_list_with_zoom.srw` y `u_base_dw.sru`.

Si falta alguno, mostrar:

> ⚠️ **ADVERTENCIA:** No se encontraron los ancestros de PowerFrame necesarios para el patrón maestro-detalle
> (`w_base_master_detail.srw`, `w_base_tab.srw`, `u_base_tabpage.sru`).
> Sin ellos los objetos generados no compilarán.

Preguntar con AskUserQuestion si continuar o cancelar. **No continuar sin confirmación explícita.**

### MD.1.2: Detectar el formato de fuentes

| Señal | Formato | Implicancia |
|---|---|---|
| Primera línea `forward`, existe `*.pblmeta` | **PBL-directorio** (PB 2019+) | **SIN** `$PBExportHeader$`. **UTF-8 con BOM**, CRLF |
| Primera línea `$PBExportHeader$nombre.srw` | **Export clásico** | **CON** header. **ANSI (1252) sin BOM**, CRLF |

Medir siempre sobre un archivo existente del mismo proyecto, nunca asumir:

```bash
head -c 4 archivo.srw | od -An -tx1     # ef bb bf ... => UTF-8 BOM
```

**Guardar el formato detectado.** Todo lo generado en MD.10 debe respetarlo.

### MD.1.3: Elegir la biblioteca destino

Listar los directorios `*.pbl/` excluyendo `PowerFrame.pbl/` y preguntar con AskUserQuestion.
Sugerir por defecto la que ya contiene ventanas de negocio.

---

## MD.2: Conexión a la base de datos

Idéntico a `/pb-mantenedor` M.2. Resumen operativo:

### MD.2.1: Reutilizar configuración previa

Si existe `.pb_mantenedor.json` en la raíz, leerlo y preguntar si usar esa conexión.

```json
{
  "motor": "SQLAnywhere",
  "dsn": "PB Demo DB V2025R2",
  "usuario": "dba",
  "pbl_destino": "PowerFrameExample.pbl",
  "menu_mdi": "m_mdi.srm"
}
```

> **Nunca guardar la contraseña.** Pedirla en cada ejecución.

### MD.2.2: Cliente de consulta

Para SQL Anywhere, **`dbisql` no sirve** en modo no interactivo desde este entorno.
Consultar por **ODBC desde PowerShell**:

```powershell
$c = New-Object System.Data.Odbc.OdbcConnection("DSN=<dsn>;UID=<user>;PWD=<pwd>")
$c.Open()
$cmd = $c.CreateCommand()
$cmd.CommandText = "<SQL>"
$r = $cmd.ExecuteReader()
while ($r.Read()) { "{0} | {1}" -f $r[0], $r[1] }
$c.Close()
```

Para SQL Server usar `sqlcmd`; para Oracle, `sqlplus`.

### MD.2.3: Probar la conexión

`SELECT @@version;` (ASA/SQL Server) antes de seguir. Si falla, mostrar el error tal cual y volver a pedir datos.
No inventar la causa. Guardar `.pb_mantenedor.json` sin contraseña.

Si se invocó como `/pb-maestro-detalle config`, **terminar aquí**.

---

## MD.3: Tabla cabecera

### MD.3.1: Elegir la tabla

Listar tablas de usuario y pedir la cabecera (o tomarla del argumento).

**SQL Anywhere:**
```sql
SELECT USER_NAME(t.creator) AS owner, t.table_name
  FROM SYS.SYSTABLE t
 WHERE t.table_type = 'BASE'
   AND USER_NAME(t.creator) NOT IN ('SYS','dbo','rs_systabgroup','diagnostics')
   AND t.table_name NOT LIKE 'ISYS%'
   AND t.table_name NOT LIKE 'sa_diagnostic%'
   AND t.table_name NOT LIKE 'pbcat%'
 ORDER BY owner, t.table_name;
```

Si el nombre existe en varios owners, **preguntar cuál usar** y verificar a cuál resuelve el nombre sin
calificar (`SELECT COUNT(*) FROM <tabla>`), porque ese es el que verán los DataWindows.

### MD.3.2: Leer estructura, PK y autogeneración

**SQL Anywhere:**
```sql
SELECT c.column_id, c.column_name, d.domain_name, c.width, c.scale,
       c.nulls, c.pkey, c."default"
  FROM SYS.SYSTABLE t
  JOIN SYS.SYSCOLUMN c ON c.table_id = t.table_id
  JOIN SYS.SYSDOMAIN d ON d.domain_id = c.domain_id
 WHERE t.table_name = '<tabla>' AND USER_NAME(t.creator) = '<owner>'
 ORDER BY c.column_id;
```

**SQL Server:**
```sql
SELECT c.column_id, c.name, ty.name AS domain_name, c.max_length, c.scale,
       c.is_nullable, c.is_identity,
       CASE WHEN k.column_id IS NOT NULL THEN 'Y' ELSE 'N' END AS pkey
  FROM sys.columns c
  JOIN sys.tables t ON t.object_id = c.object_id
  JOIN sys.types ty ON ty.user_type_id = c.user_type_id
  LEFT JOIN (SELECT ic.object_id, ic.column_id FROM sys.index_columns ic
             JOIN sys.indexes i ON i.object_id=ic.object_id AND i.index_id=ic.index_id
             WHERE i.is_primary_key=1) k
         ON k.object_id=c.object_id AND k.column_id=c.column_id
 WHERE t.name = '<tabla>'
 ORDER BY c.column_id;
```

**Detección de columna autogenerada** — es una decisión de diseño, no cosmética:

| Motor | Señal de autogenerada |
|---|---|
| SQL Anywhere | `SYSCOLUMN."default"` = `autoincrement`, `global autoincrement` o `identity` |
| SQL Server | `sys.columns.is_identity = 1` |
| Oracle | `identity_column = 'YES'` en `USER_TAB_COLS`, o trigger + secuencia |

> ⚠️ **Verificar, no copiar del ejemplo.** En la demo `sales_order.id` **no** tiene default `autoincrement`,
> y sin embargo `d_orders_list.srd` la marca `identity=yes` y `w_order_zoom` genera el valor a mano con
> `SELECT Max("id")`. Es una inconsistencia del ejemplo. Marcar `identity=yes` **solo** si el catálogo lo confirma.

**Nunca deducir nombres de columna por convención.** Siempre lo que devuelve el catálogo.

### MD.3.3: Muestra de datos

`SELECT * FROM <owner>.<tabla> ORDER BY <pk>` limitado a ~10 filas. Sirve para dimensionar anchos, detectar
dominios acotados y validar el SQL en MD.11.

---

## MD.4: Tablas de detalle (bucle, una por una)

Repetir este bloque completo por cada detalle. Al terminar cada uno, preguntar
**"¿Agregar otra tabla de detalle?"** hasta que el usuario responda que no.

### MD.4.1: Pedir la tabla de detalle

Ofrecer primero los **candidatos detectados automáticamente**: tablas que tienen una FK apuntando a la cabecera.

**SQL Anywhere:**
```sql
SELECT USER_NAME(ft.creator) AS fk_owner, ft.table_name AS tabla_detalle, fk.role
  FROM SYS.SYSFOREIGNKEY fk
  JOIN SYS.SYSTABLE ft ON ft.table_id = fk.foreign_table_id
  JOIN SYS.SYSTABLE pt ON pt.table_id = fk.primary_table_id
 WHERE pt.table_name = '<tabla_cabecera>'
   AND USER_NAME(pt.creator) = '<owner_cabecera>';
```

**SQL Server:**
```sql
SELECT SCHEMA_NAME(ft.schema_id) AS fk_owner, ft.name AS tabla_detalle, fk.name AS role
  FROM sys.foreign_keys fk
  JOIN sys.tables ft ON ft.object_id = fk.parent_object_id
  JOIN sys.tables pt ON pt.object_id = fk.referenced_object_id
 WHERE pt.name = '<tabla_cabecera>';
```

Mostrar la lista y dejar elegir; permitir además escribir una tabla que no aparezca (caso sin FK declarada).

### MD.4.2: Determinar la FK hacia la cabecera

**Intentar primero por catálogo.**

**SQL Anywhere:**
```sql
SELECT fk.role, fc.column_name AS col_detalle, pc.column_name AS col_cabecera
  FROM SYS.SYSFOREIGNKEY fk
  JOIN SYS.SYSTABLE ft ON ft.table_id = fk.foreign_table_id
  JOIN SYS.SYSTABLE pt ON pt.table_id = fk.primary_table_id
  JOIN SYS.SYSFKCOL k  ON k.foreign_table_id = fk.foreign_table_id
                      AND k.foreign_key_id   = fk.foreign_key_id
  JOIN SYS.SYSCOLUMN fc ON fc.table_id = ft.table_id AND fc.column_id = k.foreign_column_id
  JOIN SYS.SYSCOLUMN pc ON pc.table_id = pt.table_id AND pc.column_id = k.primary_column_id
 WHERE ft.table_name = '<tabla_detalle>' AND pt.table_name = '<tabla_cabecera>';
```

**SQL Server:**
```sql
SELECT fk.name AS role, fc.name AS col_detalle, pc.name AS col_cabecera
  FROM sys.foreign_key_columns fkc
  JOIN sys.foreign_keys fk ON fk.object_id = fkc.constraint_object_id
  JOIN sys.columns fc ON fc.object_id = fkc.parent_object_id      AND fc.column_id = fkc.parent_column_id
  JOIN sys.columns pc ON pc.object_id = fkc.referenced_object_id  AND pc.column_id = fkc.referenced_column_id
 WHERE OBJECT_NAME(fkc.parent_object_id) = '<tabla_detalle>'
   AND OBJECT_NAME(fkc.referenced_object_id) = '<tabla_cabecera>';
```

Casos y qué hacer:

| Resultado | Acción |
|---|---|
| **Exactamente una FK** | Usarla. Mostrar el mapeo `detalle.col = cabecera.col` y pedir confirmación |
| **Varias FKs** a la misma cabecera | Preguntar con AskUserQuestion cuál es la relación cabecera-detalle (mostrar `role` y columnas) |
| **Ninguna FK declarada** | **Pedirla al usuario**: qué columna(s) del detalle corresponden a qué columna(s) de la PK de la cabecera. Validar que las columnas existan y que los tipos coincidan antes de seguir |

**La FK puede ser compuesta.** Todo el código generado más adelante debe recorrer el arreglo de pares
`(col_detalle, col_cabecera)`, no asumir una sola columna.

### MD.4.3: Determinar la regla de borrado de la FK

Define el valor de `ib_cascade_delete_in_database` en el patrón A y si hace falta borrar los detalles a mano.

**SQL Anywhere** (la cascada se implementa como trigger de sistema):
```sql
SELECT tr.referential_action
  FROM SYS.SYSTRIGGER tr
 WHERE tr.foreign_table_id = (SELECT table_id FROM SYS.SYSTABLE WHERE table_name = '<tabla_detalle>')
   AND tr.event = 'D';
-- 'C' = CASCADE, 'N' = SET NULL, 'D' = SET DEFAULT, 'R' = RESTRICT
```

**SQL Server:**
```sql
SELECT name, delete_referential_action_desc FROM sys.foreign_keys
 WHERE parent_object_id = OBJECT_ID('<tabla_detalle>');
```

| Regla en la BD | `ib_cascade_delete_in_database` | Consecuencia |
|---|---|---|
| CASCADE | `True` | El framework hace `dw_list.Reset()` y borra solo la cabecera |
| RESTRICT / NO ACTION / SET NULL | `False` | El framework borra primero las filas del detalle y luego la cabecera |

Si no se pudo determinar, **preguntar al usuario** y decirle explícitamente que no se pudo leer del catálogo.

### MD.4.4: PK del detalle y columna ítem

Leer la PK del detalle con la misma consulta de MD.3.2 y clasificar sus columnas:

```
PK_detalle  =  { columnas con pkey='Y' }
FK_hacia_cabecera = { col_detalle de MD.4.2 }
COLUMNAS_ITEM = PK_detalle − FK_hacia_cabecera
```

| `COLUMNAS_ITEM` | Interpretación | Qué hacer |
|---|---|---|
| **Exactamente 1** | Caso clásico: PK compuesta `(fk_cabecera, item)` — ej. `sales_order_items(id, line_id)` | Es la columna ítem. Seguir con MD.4.5 |
| **0** | La PK del detalle es exactamente la FK → relación 1:1, o el detalle no tiene PK propia | Avisar al usuario. Si es 1:1 real, sugerir que la información va en la cabecera; si igual quiere el detalle, no hay ítem que generar |
| **2 o más** | PK compuesta con más de un discriminador | **Preguntar con AskUserQuestion cuál es la columna ítem** (la correlativa de línea). Las demás se tratan como datos obligatorios de la clave y deben ser ingresadas o derivadas |
| **PK ausente o surrogate** (ej. `salesorderdetailid` autoincrement, FK aparte) | El correlativo lo pone la BD | Marcar la columna `identity=yes`, **no** asignarla en `ue_insert_after`, y si se quiere numeración visible usar un **computed field** `GetRow()` en el DW, no una columna de la tabla |

Mostrar al usuario el resultado de la clasificación y **pedir confirmación antes de seguir**.

### MD.4.5: ¿La columna ítem es autogenerada?

Aplicar la detección de MD.3.2 sobre la columna ítem.

**Si es autogenerada por la BD:**
- En el `.srd` la columna lleva `identity=yes` y **no** se asigna en `ue_insert_after`.
- No incluirla en la secuencia de tabulación editable (`tabsequence=0`) y protegerla.
- Advertir: con `identity`, el valor recién insertado solo se conoce después del `Update`; si otra lógica lo
  necesita en el momento del alta, hay que releer la fila.

**Si NO es autogenerada**, preguntar con AskUserQuestion la estrategia de generación:

| Opción | Código en `ue_insert_after` | Cuándo |
|---|---|---|
| **Máximo en el DataWindow + 1** *(recomendado)* | recorre las filas cargadas y toma el mayor | Todas las líneas de la cabecera están en el DW (es lo normal en un zoom). Robusto ante borrados intermedios |
| **`RowCount()`** | `this.object.<item>[al_row] = this.RowCount()` | Es lo que hace el ejemplo `w_order_zoom`. Simple, pero **repite números si se borra una línea intermedia y luego se agrega otra** |
| **`SELECT Max(<item>)` en la BD** | consulta acotada por la FK | Cuando el DW puede no tener todas las líneas (retrieve filtrado o paginado) |
| **Secuencia / tabla de folios propia** | pedir al usuario el nombre del objeto y la forma de invocarlo | Cuando la numeración es de negocio y no puede tener huecos |

Plantilla de la opción recomendada (declarar todas las variables al inicio):

```
event dw_list::ue_insert_after;call super::ue_insert_after;long ll_max
long i

// Propagar la FK desde la cabecera (una línea por cada columna de la FK)
this.object.<col_detalle>[al_row] = dw_free.object.<col_cabecera>[1]

// Correlativo de línea = máximo cargado + 1
ll_max = 0

FOR i = 1 TO this.RowCount()
	IF i <> al_row THEN
		IF this.object.<item>[i] > ll_max THEN
			ll_max = this.object.<item>[i]
		END IF
	END IF
END FOR

this.object.<item>[al_row] = ll_max + 1
end event
```

### MD.4.6: Otras FKs del detalle (catálogos)

Buscar FKs del detalle hacia tablas que **no** son la cabecera (ej. `sales_order_items.prod_id → product.id`).
Para cada una, preguntar cómo resolverla:

| Opción | Genera |
|---|---|
| **DropDownDataWindow** | `d_dddw_<tabla_padre>.srd` + `dddw.name=... dddw.displaycolumn=... dddw.datacolumn=...` |
| **Ventana lookup** *(como el ejemplo)* | `ue_lookup_open` con `as_lookup_window_name`, `as_lookup_columns[]`, `as_synchronize_columns[]` + `ue_validate_item` que valida el código contra la tabla padre y rellena la descripción |
| **Edit simple** | Nada; solo `ue_validate_item` con `FRW2002` si el código no existe |

La ventana lookup debe existir; si no existe, avisar y ofrecer DDDW o edit simple.

---

## MD.5: Elegir el patrón de presentación

Preguntar con AskUserQuestion. Recomendación según la cantidad de detalles:

| Detalles | Recomendación |
|---|---|
| **1** | Patrón A (`w_base_master_detail`) — encaja exacto con el ancestro, sin extensiones |
| **2 o más** | Patrón B (`w_base_tab`) — **una tabpage por cada tabla de detalle**, sin excepción |

> **Regla del patrón B:** nunca agrupar dos tablas de detalle en la misma tabpage. Si hay 3 detalles, la ventana
> tiene 4 tabpages: 1 para la cabecera + 3 de detalle. Y **el texto de cada tab de detalle es el nombre de la
> tabla** (ver MD.9.3).

Explicar las limitaciones reales de cada uno:

**Patrón A con 2+ detalles.** El ancestro trae **un solo** `dw_list` con sus botones `pb_list_insert` /
`pb_list_delete` y su `gb_list`. Agregar un segundo detalle exige:
- agregar controles nuevos a la ventana heredada (`dw_list_2` de `u_base_dw`, botones y groupbox),
- registrarlo: `idw_collection[3] = dw_list_2` en `ue_initialize`,
- **sobrescribir** `ue_save_before` (el del ancestro solo valida `dw_list`),
- **sobrescribir** `ue_action_delete_all_rows` y `dw_free::ue_insert_after` / `ue_copy_after`
  (el ancestro solo hace `dw_list.Reset()`),
- resolver la geometría vertical, que queda muy apretada.

**Patrón B con 2+ detalles.** El ancestro `w_base_tab` trae **exactamente 2 tabpages**. Con 1 detalle no hay que
agregar nada (tabpage_1 = cabecera, tabpage_2 = detalle). Con N detalles hay que **agregar tabpages a un control
heredado**, que es la parte más frágil de generar por texto (ver MD.9.3).
Si el usuario prefiere no arriesgar, ofrecerle: **crear las tabpages adicionales en el painter de PowerBuilder**
(Insert ▸ Tab Page) y que la skill genere solo los `u_*_tabpage_N.sru` y el código de eventos.

---

## MD.6: Estándar visual

Preguntar con AskUserQuestion:

- **"Estándar PowerFrame actual (Parte A)"** *(recomendado)* — consistente con las ventanas existentes
- **"Estándar moderno (Parte B del MD)"** — solo para objetos nuevos

> Si el proyecto tiene `ESTANDARES_VISUALES_POWERFRAME.md`, **leerlo** y usar sus valores. Lo de abajo es fallback.

### Parte A — PowerFrame actual

| Uso | Long PB | Hex |
|---|---|---|
| Fondo ventana / `datawindow()` / tabpage / groupbox | `33153744` | `#D0E2F9` |
| Fondo campo editable en band `detail` de lista | `30932991` | `#FFFFD7` |
| Fondo campo en freeform | `16777215` | `#FFFFFF` |
| Texto de header y labels | `30539776` | `#0000D2` |
| Texto de datos | `33554432` | `#000000` |
| Transparente | `536870912` + `background.mode="1"` | — |

- Fuente DW: `MS Sans Serif` o `@Arial Unicode MS`, `font.height="-8"`, `font.weight="400"`
- Bordes: `text()` header → `border="6"`; `column()` → `border="5"`
- Alturas en listas: `header(height=120)`, `detail(height=76)` (valores reales de `d_order_items_list.srd`)

> ⚠️ Recalcular siempre el long desde el RGB con `R + G*256 + B*65536`. La tabla 4.1 del MD de estándares tiene
> dos valores mal calculados (`il_color_primary` correcto es `10377241`, `il_color_field_editable` es `14744831`).

---

## MD.7: Definir columnas por objeto

Proponer y dejar ajustar. **Proponer, no imponer.**

### Lista de cabeceras (`d_<cab_plural>_list`)
- PK + 6-8 columnas descriptivas. **La PK debe llevar `key=yes`**: de ahí salen `is_calling_key_columns[]` y
  la cláusula WHERE que recibe el zoom.
- Columnas calculadas del detalle (ej. "cantidad de ítems", "total") → columnas de tipo `long`/`decimal` **fuera
  del `retrieve`** (`dbname` propio, sin `update`), rellenadas en `dw_list::ue_retrieve_after` con un `SELECT`
  por fila, y refrescadas al volver del zoom vía `ue_zoom_callback_info_synchronize`. Es lo que hace
  `comp_num_of_items` en `w_orders_list`.
- Numéricos y fechas `alignment="1"`, texto `alignment="0"`.

### Filtro (`d_<cab_plural>_list_selection`)

Los nombres de columna del filtro son un **contrato** con `u_base_dw::of_build_sql_using_selection_dw()`:
recorre las columnas de la lista, toma su `dbName` y busca en el filtro una columna con:

| Nombre en el filtro | Cláusula generada |
|---|---|
| `<columna>` | `= valor` (numérico) / `LIKE '%valor%'` (char) |
| `<columna>_from` | `>= valor` |
| `<columna>_to` | `<= valor` |
| `<columna>_from` + `<columna>_to` | `BETWEEN a AND b` |
| `<columna>_1` … `<columna>_5` | `(c = v1) OR (c = v2) …` |
| `<columna>_null` | `IS NULL` / `IS NOT NULL` |

- El nombre debe coincidir **exactamente** con el `name=` de la columna en el DW de lista.
- **Todas** las columnas del filtro llevan `edit.nilisnull=yes` / `editmask.nilisnull=yes`. Sin eso un numérico
  vacío vale `0` y genera un `>= 0` espurio.
- El filtro no lleva `retrieve=` ni `update=`.

### Cabecera del zoom (`d_<cab_sing>_free`)
- Freeform, todas las columnas editables salvo BLOBs, `rowguid`, `modifieddate`/`rowversion`.
- **Sin WHERE en el `retrieve`**: el framework lo agrega vía `ue_retrieve_set_where` con
  `iw_parent_window.is_calling_sql_where_clause`.
- La PK con `key=yes`; si es autogenerada, además `identity=yes`.
- `edit.required=yes` en NOT NULL sin default; `edit.nilisnull=yes` en nullables; `edit.limit=<largo>`.
- **Toda columna del free que también exista en la lista debe llamarse igual**: la sincronización de vuelta
  (`of_synchronize_datawindows_columns`) copia por coincidencia de nombre.

### Detalles (`d_<det>_list`, uno por tabla de detalle)

Grilla editable con **argumento de retrieve por cada columna de la FK**:

```
table(column=(type=long update=yes updatewhereclause=yes key=yes name=<fk> dbname="<det>.<fk>" )
 column=(type=long update=yes updatewhereclause=yes key=yes name=<item> dbname="<det>.<item>" )
 column=(type=long update=yes updatewhereclause=yes name=<col> dbname="<det>.<col>" )
 ...
 retrieve="PBSELECT( VERSION(400) TABLE(NAME=~"<det>~" ) COLUMN(NAME=~"<det>.<fk>~") COLUMN(NAME=~"<det>.<item>~") ... WHERE(    EXP1 =~"~~~"<det>~~~".~~~"<fk>~~~"~"   OP =~"=~"    EXP2 =~":ai_<fk>~" ) ) ARG(NAME = ~"ai_<fk>~" TYPE = number) " update="<det>" updatewhere=0 updatekeyinplace=no arguments=(("ai_<fk>", number)) )
```

Detalles de sintaxis que rompen la importación:
- Comillas dentro de `retrieve=` se escapan con tilde: `~"`.
- Dentro de `WHERE( EXP1 = ...)` el nombre calificado lleva **triple tilde**: `~~~"<det>~~~".~~~"<fk>~~~"`.
- `TYPE = number` para FK numérica, `TYPE = string` para char; el `arguments=(...)` al final debe coincidir.
- FK compuesta → un `COLUMN`/`ARG`/`arguments` por columna, unidos con `AND` en el `WHERE`.
- El `ORDER(...)` va **fuera** del paréntesis de cierre de `PBSELECT`.
- Ordenar por `<item>` ascendente.

La columna FK normalmente **no se dibuja** en la band `detail` (solo existe en `table()`), como en
`d_order_items_list.srd`. La columna ítem se dibuja pero protegida si es autogenerada.

---

## MD.8: Nombres de los objetos

| Objeto | Nombre |
|---|---|
| DW lista de cabeceras | `d_<cab_plural>_list.srd` |
| DW filtro | `d_<cab_plural>_list_selection.srd` |
| DW cabecera del zoom | `d_<cab_sing>_free.srd` |
| DW de cada detalle | `d_<det_plural>_list.srd` |
| Ventana lista | `w_<cab_plural>_list.srw` |
| Zoom patrón A | `w_<cab_sing>_zoom.srw` |
| Zoom patrón B | `w_<cab_sing>_zoom_tab.srw` |
| Tabpage cabecera (patrón B) | `u_<cab_sing>_tabpage_1.sru` — tab con `text = "<tabla_cabecera>"` |
| Tabpage del detalle k (patrón B) | `u_<det_sing>_tabpage_<k+1>.sru` — tab con `text = "<tabla_detalle_k>"` |

En el patrón B el número de tabpage es **el orden del detalle + 1**: detalle 1 → `tabpage_2`,
detalle 2 → `tabpage_3`, etc. El sufijo del `.sru` lleva ese mismo número, no el orden del detalle.

**Antes de escribir nada, verificar que ninguno exista.** Si existe, preguntar si sobrescribir (con backup `.bak`)
o cambiar el nombre.

Para la "sopa de propiedades" de los `.srd`, **copiar desde un `.srd` hermano del mismo proyecto** y cambiar solo
nombre, posición, tamaño, tipo y colores. Es más seguro que escribirla de memoria.

---

## MD.9: Generar el código

### MD.9.0: Contrato del mecanismo zoom (aplica a los dos patrones)

Entender esto antes de escribir código, porque de acá salen todas las variables usadas:

1. `dw_list.of_zoom_open("Update"|"New")` en la lista arma `is_calling_key_columns` (valores de las columnas
   clave concatenados con `##`) y `is_calling_sql_where_clause`, y abre la ventana de zoom.
2. Las **columnas clave** salen de `key=yes` en el DW (`is_database_key_columns[]`). Si alguna columna tiene un
   `tag` que **contenga la subcadena "key"**, se usa ese conjunto como clave lógica en vez del anterior.
   Cuidado con tags accidentales.
3. En el zoom, `w_base::of_get_input_parms()` parte `is_calling_key_columns` por `##` en el arreglo
   `is_calling_key_columns[]`, **en el orden de las columnas del DW de la lista**.
4. Si `idw_zoom_datawindow` está asignado, `of_zoom_process_action()` decide:
   `"New"` → `of_insert_row()`; `"Update"`/`"Extend"` → `inv_dw_collection.of_retrieve(False)`;
   `"Copy"` → retrieve + `of_copy_row(1)`.
5. Al guardar, `of_zoom_info_synchronize()` dispara `ue_zoom_info_synchronize` en el DW de la cabecera
   (donde se cargan valores extra en `aany_parms[]`) y luego `ue_zoom_callback_info_synchronize` en el DW de la
   lista llamadora (donde se asignan a las columnas calculadas).
6. **En acción "New"**, `is_calling_key_columns[1]` vale `"Zoom"` (de `##Zoom##`), no la clave real.
   Todo código de detalle que use esa variable **debe guardar contra valor 0/vacío**.

### MD.9.1: Ventana de lista de cabeceras (ambos patrones)

```
forward
global type w_<cab>_list from w_base_list_with_zoom
end type
end forward

global type w_<cab>_list from w_base_list_with_zoom
integer width = <ancho>
string title = "Lista de <Cabeceras>"
end type
global w_<cab>_list w_<cab>_list

on w_<cab>_list.create
call super::create
end on

on w_<cab>_list.destroy
call super::destroy
if IsValid(MenuID) then destroy(MenuID)
end on

type dw_selection from w_base_list_with_zoom`dw_selection within w_<cab>_list
integer x = 5
integer y = 12
integer width = <ancho_dw>
integer height = <alto_filtro>
string dataobject = "d_<cab>_list_selection"
end type

type dw_list from w_base_list_with_zoom`dw_list within w_<cab>_list
integer width = <ancho_dw>
integer height = <alto_lista>
string dataobject = "d_<cab>_list"
end type

event dw_list::ue_zoom_open;call super::ue_zoom_open;
as_zoom_window_name = "w_<cab_sing>_zoom"

RETURN True

end event
```

El acento grave en `` w_base_list_with_zoom`dw_selection `` es obligatorio.

Si hay columnas calculadas del detalle, agregar además:

```
event dw_list::ue_retrieve_after;call super::ue_retrieve_after;long ll_rows, i
long ll_key
long ll_count

ll_rows = this.RowCount()

FOR i = 1 TO ll_rows
	ll_key = this.object.<pk>[i]

	SELECT Count(*)
		INTO :ll_count
		FROM "<tabla_detalle>"
		WHERE "<fk>" = :ll_key ;

	this.object.comp_num_items[i] = ll_count
END FOR
end event

event dw_list::ue_zoom_callback_info_synchronize;call super::ue_zoom_callback_info_synchronize;
this.object.comp_num_items[al_row] = Integer(aany_parms[1])
end event
```

> Si el usuario quiere **ambos** patrones desde la misma lista (como `w_orders_list`), agregar dos
> `commandbutton`, una variable de instancia `il_zoom_mode`, `of_action_set(1, cb_...)` en `ue_initialize`, y
> elegir el nombre de ventana en `ue_zoom_open` según el modo.

### MD.9.2: Patrón A — `w_base_master_detail`

Ventana:

```
forward
global type w_<cab_sing>_zoom from w_base_master_detail
end type
end forward

global type w_<cab_sing>_zoom from w_base_master_detail
integer width = <ancho>
string title = "Propiedades de <Cabecera>"
end type
global w_<cab_sing>_zoom w_<cab_sing>_zoom

on w_<cab_sing>_zoom.create
call super::create
end on

on w_<cab_sing>_zoom.destroy
call super::destroy
if IsValid(MenuID) then destroy(MenuID)
end on

event ue_initialize;call super::ue_initialize;
ib_close_window_after_save = False

ib_cascade_delete_in_database = <True|False según MD.4.3>

ib_list_must_have_lines = <True si el negocio exige al menos una línea>
end event
```

Eventos a generar, en este orden lógico:

| Objeto / evento | Qué generar | Condición |
|---|---|---|
| `dw_free::ue_initialize` | `ib_protect_keys_on_update_mode = True` | siempre |
| `dw_free::ue_insert_after` | valor de la PK (`SELECT Max(<pk>)+1` o nada si es `identity`) + defaults (`Today()` en fechas NOT NULL sin default) | si la PK no es autogenerada |
| `dw_free::ue_changed_key` | propagar la clave nueva a **todas** las filas ya cargadas del/los detalle(s) | si la PK es editable |
| `dw_free::ue_zoom_info_synchronize` | cargar `aany_parms[]` con los valores calculados que la lista necesita refrescar | si la lista tiene columnas calculadas |
| `dw_free::ue_delete_before` | `dw_list.Reset()` | solo si la BD borra en cascada |
| `dw_list::ue_initialize` | `is_selection_mode = "Hand"`, `is_insert_row_default = "Last"` | siempre |
| `dw_list::ue_retrieve` | `this.Retrieve( dw_free.object.<pk>[1] )` — un argumento por columna de FK | siempre |
| `dw_list::ue_insert_after` | FK desde la cabecera + columna ítem según MD.4.5 | siempre |
| `dw_list::ue_lookup_open` / `ue_validate_item` | resolución de FKs a catálogos (MD.4.6) | si aplica |
| `gb_free.text` / `gb_list.text` | títulos legibles de cada sección | siempre |

`dw_list::ue_retrieve` con guarda (la cabecera puede estar vacía en alta):

```
event dw_list::ue_retrieve;call super::ue_retrieve;long ll_key

IF dw_free.RowCount() <= 0 THEN
	RETURN True
END IF

ll_key = dw_free.object.<pk>[1]

IF ll_key > 0 THEN
	this.Retrieve( ll_key )
END IF

RETURN True

end event
```

`dw_free::ue_changed_key` (propagación de clave):

```
event dw_free::ue_changed_key;call super::ue_changed_key;long ll_key
long ll_rows, i

ll_key  = this.object.<pk>[1]

ll_rows = dw_list.RowCount()

FOR i = 1 TO ll_rows
	dw_list.object.<fk>[i] = ll_key
END FOR
end event
```

> ⚠️ El ejemplo `w_order_zoom` escribe `dw_list.object.id[1]` dentro del `FOR` (siempre fila 1). Es un bug del
> ejemplo: usar `[i]`.

**Con 2+ detalles en patrón A**, además: registrar `idw_collection[3] = dw_list_2` en `ue_initialize` y
sobrescribir `ue_save_before`, `ue_action_delete_all_rows`, `dw_free::ue_insert_after` y `dw_free::ue_copy_after`
para que contemplen todos los detalles (el ancestro solo conoce `dw_list`).

### MD.9.3: Patrón B — `w_base_tab`

#### Estructura de tabpages y sus títulos — regla fija

- **Una tabpage por cada tabla de detalle.** Con N detalles la ventana tiene **N+1** tabpages:
  `tabpage_1` = cabecera, `tabpage_2` … `tabpage_<N+1>` = detalles, en el mismo orden en que el usuario los
  declaró en MD.4.
- **Nunca** meter dos tablas de detalle en la misma tabpage, aunque sean chicas o estén relacionadas entre sí.
- **El texto de la tab es el nombre de la tabla**, tal como lo devolvió el catálogo, sin el owner y sin
  reformatear (no pasar a Título, no reemplazar `_` por espacios, no pluralizar). El `text` de la tabpage
  y el user object correspondiente quedan así:

| Tabpage | `string text` | User object |
|---|---|---|
| `tabpage_1` (cabecera) | `<tabla_cabecera>` | `u_<cab_sing>_tabpage_1` |
| `tabpage_2` (detalle 1) | `<tabla_detalle_1>` | `u_<det1_sing>_tabpage_2` |
| `tabpage_3` (detalle 2) | `<tabla_detalle_2>` | `u_<det2_sing>_tabpage_3` |
| … | … | … |

Ejemplo con `sales_order` + `sales_order_items`: las tabs se llaman `sales_order` y `sales_order_items`.

> Esto se aparta del ejemplo `w_order_zoom_tab.srw`, cuyas tabs dicen "General" y "Lista de Ítems". La regla
> vigente es el nombre de la tabla. Si el usuario pide títulos descriptivos para un caso puntual, respetarlo,
> pero **no ofrecerlo ni preguntarlo**: el nombre de la tabla es el comportamiento por defecto.

Al mostrar la propuesta de objetos a generar (MD.8) listar las tabpages con su texto, para que el usuario vea
el mapeo tabla → tab antes de que se escriba nada.

**Tabpage de la cabecera** (`u_<cab_sing>_tabpage_1.sru`):

```
forward
global type u_<cab>_tabpage_1 from u_base_tabpage
end type
type dw_<cab> from u_base_dw within u_<cab>_tabpage_1
end type
end forward

global type u_<cab>_tabpage_1 from u_base_tabpage
integer width = <ancho>
integer height = <alto>
dw_<cab> dw_<cab>
end type
global u_<cab>_tabpage_1 u_<cab>_tabpage_1

on u_<cab>_tabpage_1.create
int iCurrent
call super::create
this.dw_<cab>=create dw_<cab>
iCurrent=UpperBound(this.Control)
this.Control[iCurrent+1]=this.dw_<cab>
end on

on u_<cab>_tabpage_1.destroy
call super::destroy
destroy(this.dw_<cab>)
end on

event ue_initialize;call super::ue_initialize;idw_collection[1] = dw_<cab>

end event

type dw_<cab> from u_base_dw within u_<cab>_tabpage_1
integer x = 41
integer y = 44
integer width = <ancho_dw>
integer height = <alto_dw>
integer taborder = 10
string dataobject = "d_<cab_sing>_free"
boolean border = false
borderstyle borderstyle = stylebox!
end type
```

Eventos obligatorios del DW de la cabecera:

```
event ue_retrieve_set_where;call super::ue_retrieve_set_where;IF iw_parent_window.is_calling_sql_where_clause > "" THEN
	as_add_to_where_clause = iw_parent_window.is_calling_sql_where_clause
END IF

end event

event ue_save_after;call super::ue_save_after;
IF this.RowCount() > 0 THEN
	iw_parent_window.is_calling_key_columns[1] = String(this.object.<pk>[1])
END IF

RETURN True

end event
```

> `ue_save_after` es **imprescindible**: en alta, hasta que la cabecera no se guarda,
> `is_calling_key_columns[1]` vale `"Zoom"`. Este evento publica la clave real para que las tabpages de detalle
> puedan recuperar e insertar. Con PK compuesta, asignar `is_calling_key_columns[1..n]` en el mismo orden en
> que las columnas clave aparecen en el DW.

Y, si la lista necesita refrescar calculadas:

```
event ue_zoom_info_synchronize;call super::ue_zoom_info_synchronize;w_<cab_sing>_zoom_tab lw_parent_window

lw_parent_window = iw_parent_window

IF this.RowCount() > 0 THEN
	aany_parms[1] = this.of_get_column_displayed_value( "<col>", 1 )
	aany_parms[2] = lw_parent_window.tab_1.tabpage_2.uo_2.dw_<det>.RowCount()
END IF

RETURN True

end event
```

**Tabpage de cada detalle** (`u_<det_sing>_tabpage_<N>.sru`): misma estructura, con `idw_collection[1] = dw_<det>`
y estos eventos:

```
event ue_initialize;call super::ue_initialize;
is_selection_mode = "Hand"

is_insert_row_default = "Last"

end event

event ue_retrieve;call super::ue_retrieve;long ll_key

ll_key = Long(iw_parent_window.is_calling_key_columns[1])

IF ll_key > 0 THEN
	this.Retrieve( ll_key )
END IF

RETURN True

end event

event ue_insert_after;call super::ue_insert_after;long ll_key
long ll_max
long i

ll_key = Long(iw_parent_window.is_calling_key_columns[1])

this.object.<fk>[al_row] = ll_key

ll_max = 0

FOR i = 1 TO this.RowCount()
	IF i <> al_row THEN
		IF this.object.<item>[i] > ll_max THEN
			ll_max = this.object.<item>[i]
		END IF
	END IF
END FOR

this.object.<item>[al_row] = ll_max + 1

end event

event ue_save_after;call super::ue_save_after;w_<cab_sing>_zoom_tab lw_parent_window

lw_parent_window = iw_parent_window

lw_parent_window.tab_1.tabpage_1.uo_1.dw_<cab>.of_zoom_info_synchronize()

RETURN True

end event
```

Agregar además una guarda para que no se puedan cargar líneas antes de guardar la cabecera:

```
event ue_insert_before;call super::ue_insert_before;
IF Long(iw_parent_window.is_calling_key_columns[1]) <= 0 THEN
	gnv_messages.of_display("FRW9999","Primero debe guardar la cabecera.")
	RETURN False
END IF

RETURN True

end event
```

**Ventana del zoom con pestañas:**

```
forward
global type w_<cab_sing>_zoom_tab from w_base_tab
end type
type uo_1 from u_<cab>_tabpage_1 within tabpage_1
end type
type uo_2 from u_<det>_tabpage_2 within tabpage_2
end type
end forward

global type w_<cab_sing>_zoom_tab from w_base_tab
integer width = <ancho>
integer height = <alto>
string title = "Zoom de <Cabecera>"
end type
global w_<cab_sing>_zoom_tab w_<cab_sing>_zoom_tab

on w_<cab_sing>_zoom_tab.create
int iCurrent
call super::create
end on

on w_<cab_sing>_zoom_tab.destroy
call super::destroy
if IsValid(MenuID) then destroy(MenuID)
end on

event ue_initialize;call super::ue_initialize;
idw_zoom_datawindow = tab_1.tabpage_1.uo_1.dw_<cab>

ib_close_window_after_save = False

this.Title = "<Cabecera> número " + this.is_calling_key_columns[1]
end event
```

Más los bloques `type tabpage_1 ... uo_1 uo_1 end type` con sus `on create` / `on destroy`, exactamente como en
`w_order_zoom_tab.srw`, **redefiniendo el `text` de cada tabpage heredada con el nombre de su tabla**:

```
type tabpage_1 from w_base_tab`tabpage_1 within tab_1
integer width = <ancho>
integer height = <alto>
string text = "<tabla_cabecera>"
uo_1 uo_1
end type
```

```
type tabpage_2 from w_base_tab`tabpage_2 within tab_1
integer width = <ancho>
integer height = <alto>
string text = "<tabla_detalle_1>"
uo_2 uo_2
end type
```

> `idw_zoom_datawindow` **debe** apuntar al DW de la cabecera. Sin eso, `of_zoom_process_action()` no corre y el
> zoom no recupera ni inserta nada.

**Tabpages adicionales (3ª en adelante = detalle 2 en adelante).** El ancestro solo trae `tabpage_1` y
`tabpage_2`, así que a partir del **segundo detalle** hay que agregar controles a un contenedor heredado.
Repetir este bloque completo por cada detalle extra, incrementando el número. La sintaxis es:

```
forward
global type w_<cab_sing>_zoom_tab from w_base_tab
end type
type tabpage_3 from userobject within tab_1
end type
type uo_3 from u_<det2_sing>_tabpage_3 within tabpage_3
end type
end forward
```

```
type tab_1 from w_base_tab`tab_1 within w_<cab_sing>_zoom_tab
integer x = 18
integer y = 20
integer width = <ancho>
integer height = <alto>
tabpage_3 tabpage_3
end type

on tab_1.create
int iCurrent
call super::create
this.tabpage_3=create tabpage_3
iCurrent=UpperBound(this.Control)
this.Control[iCurrent+1]=this.tabpage_3
end on

on tab_1.destroy
call super::destroy
destroy(this.tabpage_3)
end on

type tabpage_3 from userobject within tab_1
integer x = 18
integer y = 100
integer width = <ancho>
integer height = <alto>
long backcolor = 33153744
string text = "<tabla_detalle_2>"
long tabtextcolor = 33554432
long tabbackcolor = 33153744
long picturemaskcolor = 536870912
uo_3 uo_3
end type

on tabpage_3.create
this.uo_3=create uo_3
int iCurrent
call super::create
iCurrent=UpperBound(this.Control)
this.Control[iCurrent+1]=this.uo_3
end on

on tabpage_3.destroy
call super::destroy
destroy(this.uo_3)
end on

type uo_3 from u_<det2_sing>_tabpage_3 within tabpage_3
integer x = 32
integer y = 28
integer taborder = 40
end type

on uo_3.destroy
call u_<det2_sing>_tabpage_3::destroy
end on
```

> ⚠️ **Este bloque es la parte más frágil que genera la skill.** No hay ningún ejemplo en el proyecto de una
> tabpage agregada a un tab heredado. Al reportar en MD.13 hay que decir explícitamente que **no se pudo
> verificar** y que la alternativa segura es crear la tabpage en el painter de PowerBuilder
> (Insert ▸ Tab Page ▸ arrastrar el user object) y dejar que la skill genere solo los `.sru` y los eventos.

### MD.9.4: Reglas de PowerScript en objetos exportados

- Declarar **todas** las variables locales al inicio del evento, antes de cualquier código ejecutable.
- No inicializar variables con expresiones en la línea de declaración.
- El cuerpo arranca en la misma línea que el `event ...;` tras `call super::...;`.
- Validaciones entre columnas van en `ue_validate_row`; entre DataWindows, en `ue_validate` de la ventana o de
  la tabpage.
- Códigos de mensaje del framework (verificar en `frw_messages.sql` del proyecto):
  `FRW2002` código inexistente · `FRW2003` debe ser positivo · `FRW2005` positivo o cero ·
  `FRW2008` valor duplicado · `FRW2010` fuera de rango · `FRW2650` falta al menos una línea.

---

## MD.10: Normalizar el formato de los archivos

**Obligatorio después de escribir cualquier `.srw` / `.srd` / `.sru` / `.srm`.** Write/Edit no producen el
formato que PowerBuilder espera.

**PBL-directorio (UTF-8 con BOM + CRLF):**
```powershell
$enc = New-Object System.Text.UTF8Encoding($true)
foreach ($p in $archivos) {
  $t = [System.IO.File]::ReadAllText($p)
  $t = ($t -replace "`r`n", "`n") -replace "`n", "`r`n"
  [System.IO.File]::WriteAllText($p, $t, $enc)
}
```

**Export clásico (ANSI 1252, sin BOM + CRLF):**
```powershell
$enc = [System.Text.Encoding]::GetEncoding(1252)
foreach ($p in $archivos) {
  $t = [System.IO.File]::ReadAllText($p, $enc)
  $t = ($t -replace "`r`n", "`n") -replace "`n", "`r`n"
  [System.IO.File]::WriteAllBytes($p, $enc.GetBytes($t))
}
```
En export clásico además: primera línea `$PBExportHeader$<nombre>.<ext>` y acentos escapados con tilde PB
(`~o`, `~a`, `~e`, `~n`).

Verificar: `head -c 4 archivo.srw | od -An -tx1`.

---

## MD.11: Verificar el SQL contra la base de datos

**No dar por bueno un DataWindow sin haber corrido su SQL.** Reconstruir a mano cada sentencia y ejecutarla:

1. Lista de cabeceras con su `ORDER BY`.
2. Lista de cabeceras con un filtro de ejemplo (al menos un `LIKE` y un `BETWEEN`), imitando
   `of_build_sql_using_selection_dw`.
3. Freeform de la cabecera con `WHERE <pk> = <valor real de la muestra>`, como arma
   `of_build_where_clause_based_on_key`.
4. **Cada detalle** con su argumento sustituido:
   ```sql
   SELECT <cols> FROM <det> WHERE <fk> = <valor real> ORDER BY <item>;
   ```
5. **Verificar la relación**: que ese `<valor real>` devuelva filas. Si devuelve 0 en todas las cabeceras de la
   muestra, la FK elegida en MD.4.2 probablemente está mal.
6. Si la columna ítem no es autogenerada, comprobar el máximo actual para validar la estrategia de MD.4.5:
   ```sql
   SELECT <fk>, Max(<item>), Count(*) FROM <det> GROUP BY <fk> ORDER BY 1;
   ```

**No ejecutar INSERT/UPDATE/DELETE de prueba** sin permiso explícito del usuario.

---

## MD.12: Registrar la ventana de lista en el menú MDI

Preguntar con AskUserQuestion si agregarla. Localizar el `.srm` del frame MDI buscando `gnv_windows.of_open(`.

Un menú PB exportado requiere tocar **cinco lugares**; omitir cualquiera rompe la compilación:

1. Bloque `forward`: declaración del título y del ítem, más la redeclaración del título con su ítem adentro
2. `global type m_mdi from menu`: agregar `m_<nuevo> m_<nuevo>`
3. `on m_mdi.create`: `this.m_<nuevo>=create m_<nuevo>` y `this.Item[UpperBound(this.Item)+1]=this.m_<nuevo>`
4. `on m_mdi.destroy`: `destroy(this.m_<nuevo>)`
5. Al final: los bloques `type ... end type`, `on ....create` (con **todas** las propiedades de estilo copiadas
   de un ítem hermano), `on ....destroy` y el `event clicked` con
   `gnv_windows.of_open( "w_<cab>_list", "<cab>_list" )`

Íconos: usar recursos stock de PB (`custom001!`…`custom120!`). **No** copiar rutas absolutas tipo
`C:\pb11.5\Icons\...` de otros ítems.

Solo se registra la **ventana de lista**. Las de zoom se abren desde ella, nunca desde el menú.

---

## MD.13: Reporte final

### Modelo detectado
Tabla con: cabecera (owner, PK, autogenerada sí/no) y, por cada detalle: tabla, FK usada (y si se leyó del
catálogo o la dio el usuario), PK, columna ítem, si es autogenerada, estrategia de generación elegida y regla
de borrado de la FK.

### Objetos creados
Tabla con: archivo, tipo, ancestro/dataobject, cantidad de columnas.

### Contrato del filtro
Cada columna del DW de filtro y la cláusula SQL que producirá.

### Verificaciones ejecutadas
Conexión y versión del motor; consultas de MD.11 con su resultado (filas devueltas); formato de archivo
confirmado (codificación + fin de línea).

### Lo que NO se pudo verificar
Ser explícito. Como mínimo:
> Los objetos no fueron compilados: esta skill no ejecuta el IDE de PowerBuilder. Hay que abrir el workspace,
> incorporarlos al target y hacer un Full Build.

Y si se generaron tabpages adicionales (MD.9.3), decir que ese bloque de sintaxis no tiene precedente en el
proyecto y debe validarse en el painter.

### Pasos manuales pendientes
1. Abrir el workspace en el IDE de PowerBuilder
2. Verificar que los objetos aparecen en la PBL destino (regenerar la librería si hace falta)
3. Full Build
4. Probar el ciclo completo: abrir la lista → filtrar → **alta** de cabecera → agregar líneas en cada detalle →
   guardar → cerrar → reabrir en **modificación** → agregar y borrar líneas → guardar → **borrar** la cabecera
5. Confirmar que al guardar el zoom se refrescan las columnas calculadas en la lista
6. Confirmar que en alta no se pueden cargar líneas antes de guardar la cabecera
7. Confirmar el comportamiento del borrado según la regla real de la FK (cascada o no)
8. **Patrón B:** confirmar que hay exactamente una tab por tabla de detalle y que cada una muestra el nombre
   de su tabla

---

# Reglas generales del skill

- **Leer la BD, no adivinar.** Columnas, tipos, PK, FK, reglas de borrado y autogeneración salen del catálogo.
- **La FK y la columna ítem son la decisión central.** Si el catálogo no las da, preguntarlas; nunca inferirlas
  del nombre de la tabla.
- **Leer los ancestros y los ejemplos antes de heredar** (`w_order_zoom.srw`, `w_order_zoom_tab.srw`,
  `u_order_tabpage_1/2.sru`). El framework puede haber cambiado.
- **Los ejemplos tienen bugs conocidos** (`identity=yes` sin autoincrement real; `dw_list.object.id[1]` dentro
  de un `FOR` en `ue_changed_key`). Copiar el patrón, no los errores.
- **Copiar la sopa de propiedades de un `.srd` hermano** en vez de escribirla de memoria.
- **Nunca sobrescribir un objeto existente sin backup y confirmación.**
- **No guardar contraseñas** en archivos de configuración.
- **No ejecutar DML de prueba** sin permiso explícito.
- Reportar con honestidad qué se verificó y qué no. Si algo no se pudo probar, decirlo.
