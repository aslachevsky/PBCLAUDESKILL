# Skill: PowerBuilder - Mantenedor (generar ventanas CRUD desde una tabla)

> Genera el juego completo de objetos de mantenimiento de una tabla (DataWindows + ventanas + entrada de menú)
> siguiendo los patrones de ancestros de **PowerFrame**, leyendo la estructura real desde la base de datos.
> Se invoca como `/pb-mantenedor`.

Ejecutar los pasos en orden estricto. No saltar pasos. Ante cualquier duda estructural, **preguntar antes de generar**.

---

## Despacho interno

| Argumento | Acción |
|---|---|
| *(sin argumento)* | Flujo completo (M.1 → M.11) |
| `<nombre_tabla>` | Igual, pero saltea la pregunta de tabla en M.3 usando ese nombre |
| `config` | Solo ejecutar M.1 + M.2 y guardar/actualizar la configuración de conexión |

---

## M.1: Reconocer el proyecto y la biblioteca destino

### M.1.1: Verificar que es un proyecto PowerFrame

Buscar en el directorio de trabajo:
- `PowerFrame.pbl/` (biblioteca del framework, con `w_base_list.srw`, `u_base_dw.sru`, etc.)
- `ESTANDARES_VISUALES_POWERFRAME.md`
- Algún `.pbsln` / `.pbproj`

Si **no** existe `PowerFrame.pbl/` o equivalente con los ancestros `w_base_*`, mostrar:

> ⚠️ **ADVERTENCIA:** No se encontraron los ancestros de PowerFrame (`PowerFrame.pbl/w_base_list.srw`, `u_base_dw.sru`).
> Esta skill genera objetos que heredan de la jerarquía PowerFrame. Sin esos ancestros los objetos no compilarán.

Preguntar con AskUserQuestion si continuar igual o cancelar. **No continuar sin confirmación explícita.**

### M.1.2: Detectar el formato de fuentes del proyecto

Leer un `.srw` existente cualquiera y determinar:

| Señal | Formato | Implicancia |
|---|---|---|
| Primera línea es `forward`, existe `*.pblmeta` con `"version": "250"` o similar | **PBL-directorio** (PB 2019+ source format) | **SIN** línea `$PBExportHeader$`. Codificación **UTF-8 con BOM**, CRLF |
| Primera línea es `$PBExportHeader$nombre.srw` | **Export clásico** | **CON** header. Codificación **ANSI (Windows-1252) sin BOM**, CRLF |

Verificar la codificación real con:
```bash
head -c 4 archivo.srw | od -An -tx1     # ef bb bf ... => UTF-8 BOM
```

**Guardar el formato detectado.** Todo archivo generado en M.8 debe respetarlo. Nunca asumir — siempre medir sobre un archivo existente del mismo proyecto.

### M.1.3: Elegir la biblioteca destino

Listar los directorios `*.pbl/` del proyecto (excluyendo la del framework `PowerFrame.pbl/`) y preguntar con AskUserQuestion en cuál crear los objetos nuevos. Por defecto sugerir aquella que ya contiene ventanas de negocio (`w_*_list.srw` que no sean `w_base_*`).

---

## M.2: Conexión a la base de datos

### M.2.1: Reutilizar configuración previa

Si existe `.pb_mantenedor.json` en la raíz del proyecto, leerlo y mostrar la conexión guardada:

```json
{
  "motor": "SQLAnywhere",
  "dsn": "PB Demo DB V2025R2",
  "usuario": "dba",
  "cliente": "C:\\Program Files\\SQL Anywhere 17\\Bin64\\dbisql.com",
  "pbl_destino": "PowerFrameExample.pbl",
  "menu_mdi": "m_mdi.srm"
}
```

Preguntar con AskUserQuestion: "¿Usar esta conexión?" → "Sí, usar la guardada" / "Configurar otra conexión".

> **Nunca guardar la contraseña en el archivo de configuración.** Pedirla en cada ejecución.

### M.2.2: Pedir los datos de conexión

Si no hay configuración o el usuario eligió reconfigurar, preguntar con AskUserQuestion:

**Pregunta 1 — Motor:**
- "SQL Anywhere / SAP ASA" (cliente `dbisql`)
- "SQL Server" (cliente `sqlcmd`)
- "Oracle" (cliente `sqlplus`)
- "Otro / ODBC genérico"

**Pregunta 2 — Forma de conexión:**
- "Por DSN ODBC" — solo hace falta el nombre del DSN
- "Por host/puerto/base" — servidor, puerto y nombre de base

Luego pedir como **texto libre** (una pregunta por vez, no en AskUserQuestion):
1. DSN (o host/puerto/base según corresponda)
2. Usuario
3. Contraseña

### M.2.3: Localizar el cliente de línea de comandos

Buscar el ejecutable según el motor:

```bash
where dbisql dbisqlc sqlcmd sqlplus 2>&1
```

Para SQL Anywhere preferir **`dbisql.com`** (no `.exe`) y usar siempre `-nogui`, porque `dbisql.exe` abre la GUI y bloquea:

```
"<ruta>\dbisql.com" -nogui -c "DSN=<dsn>;UID=<user>;PWD=<pwd>" "<sentencia SQL>"
```

Si no se encuentra ningún cliente, informar al usuario y pedir la ruta completa del ejecutable.

### M.2.4: Probar la conexión

Ejecutar una consulta trivial antes de seguir:

| Motor | Sentencia de prueba |
|---|---|
| SQL Anywhere | `SELECT @@version;` |
| SQL Server | `SELECT @@VERSION;` |
| Oracle | `SELECT banner FROM v$version WHERE rownum=1;` |

- **Si falla:** mostrar el error tal cual devolvió el cliente, y volver a M.2.2. No inventar la causa.
- **Si funciona:** informar la versión obtenida y guardar `.pb_mantenedor.json` (sin contraseña).

Si el skill se invocó como `/pb-mantenedor config`, **terminar aquí**.

---

## M.3: Elegir la tabla y leer su estructura real

### M.3.1: Listar tablas de usuario

Consultar el catálogo excluyendo las tablas de sistema.

**SQL Anywhere:**
```sql
SELECT USER_NAME(t.creator) AS owner, t.table_name, t.count AS filas
  FROM SYS.SYSTABLE t
 WHERE t.table_type = 'BASE'
   AND USER_NAME(t.creator) NOT IN ('SYS','dbo','rs_systabgroup','diagnostics')
   AND t.table_name NOT LIKE 'ISYS%'
   AND t.table_name NOT LIKE 'sa_diagnostic%'
   AND t.table_name NOT LIKE 'spt_%'
   AND t.table_name NOT LIKE 'pbcat%'
 ORDER BY owner, t.table_name;
```

**SQL Server:**
```sql
SELECT s.name AS owner, t.name AS table_name
  FROM sys.tables t JOIN sys.schemas s ON s.schema_id = t.schema_id
 ORDER BY s.name, t.name;
```

Si se pasó el nombre de tabla como argumento del skill, saltear la pregunta y usarlo.
Si no, mostrar la lista agrupada por owner y pedir la tabla como texto libre.

### M.3.2: Desambiguar owner/esquema

**Crítico:** una misma tabla puede existir en varios esquemas (ej: `DBA.product` y `production.product`).
Si la consulta devuelve más de una coincidencia para el nombre elegido, **preguntar con AskUserQuestion cuál owner usar**, mostrando la cantidad de columnas y filas de cada una para que el usuario distinga.

Verificar además a cuál resuelve el nombre **sin calificar** para el usuario de conexión — es la que verán los DataWindows:
```sql
SELECT COUNT(*) FROM <tabla>;   -- comparar con el count de cada owner
```
Si el nombre sin calificar no resuelve al owner elegido, avisar y usar el nombre calificado (`owner.tabla`) en los `dbname` de los DataWindows.

### M.3.3: Leer columnas, tipos, nulabilidad y clave primaria

**SQL Anywhere:**
```sql
SELECT c.column_id, c.column_name, d.domain_name, c.width, c.scale, c.nulls, c.pkey, c."default"
  FROM SYS.SYSTABLE t
  JOIN SYS.SYSCOLUMN c ON c.table_id = t.table_id
  JOIN SYS.SYSDOMAIN d ON d.domain_id = c.domain_id
 WHERE t.table_name = '<tabla>' AND USER_NAME(t.creator) = '<owner>'
 ORDER BY c.column_id;
```

**SQL Server:**
```sql
SELECT c.column_id, c.name, ty.name AS domain_name, c.max_length, c.scale, c.is_nullable,
       CASE WHEN k.column_id IS NOT NULL THEN 'Y' ELSE 'N' END AS pkey
  FROM sys.columns c
  JOIN sys.tables t  ON t.object_id = c.object_id
  JOIN sys.types ty  ON ty.user_type_id = c.user_type_id
  LEFT JOIN (SELECT ic.object_id, ic.column_id FROM sys.index_columns ic
             JOIN sys.indexes i ON i.object_id=ic.object_id AND i.index_id=ic.index_id
             WHERE i.is_primary_key=1) k
         ON k.object_id=c.object_id AND k.column_id=c.column_id
 WHERE t.name = '<tabla>'
 ORDER BY c.column_id;
```

**Nunca deducir los nombres de columna del nombre de la tabla ni de convenciones.** Usar siempre lo que devuelve el catálogo. Es habitual que columnas se llamen distinto de lo esperado (ej: `prod_size` en vez de `size`, porque `size` es palabra reservada).

### M.3.4: Traer una muestra de datos

```sql
SELECT * FROM <owner>.<tabla> ORDER BY <pk> ;   -- limitar a ~10 filas
```

Sirve para: dimensionar anchos de columna razonables, detectar dominios acotados (candidatos a DropDownListBox) y validar en M.9.

### M.3.5: Detectar claves foráneas (para posibles DropDownDataWindow)

**SQL Anywhere:**
```sql
SELECT fk.role, USER_NAME(pt.creator) AS pk_owner, pt.table_name AS pk_table,
       fc.column_name AS fk_column, pc.column_name AS pk_column
  FROM SYS.SYSFOREIGNKEY fk
  JOIN SYS.SYSTABLE ft ON ft.table_id = fk.foreign_table_id
  JOIN SYS.SYSTABLE pt ON pt.table_id = fk.primary_table_id
  JOIN SYS.SYSFKCOL k  ON k.foreign_table_id = fk.foreign_table_id AND k.foreign_key_id = fk.foreign_key_id
  JOIN SYS.SYSCOLUMN fc ON fc.table_id = ft.table_id AND fc.column_id = k.foreign_column_id
  JOIN SYS.SYSCOLUMN pc ON pc.table_id = pt.table_id AND pc.column_id = k.primary_column_id
 WHERE ft.table_name = '<tabla>';
```

Guardar el resultado para ofrecerlo en M.6.

### M.3.6: Mostrar la estructura y confirmar

Presentar al usuario una tabla con: columna, tipo, largo/escala, nullable, PK, FK →.
Marcar explícitamente las columnas que **se excluirán por defecto**:
- `long binary` / `image` / `varbinary(max)` / BLOB → no se pueden editar en un DataWindow común
- `uniqueidentifier` / `rowguid`, `timestamp` de auditoría (`modifieddate`, `rowversion`) → normalmente gestionados por la BD

Preguntar si la selección de exclusiones es correcta antes de seguir.

---

## M.4: Elegir el patrón de ventana

Preguntar con AskUserQuestion cuál ancestro de PowerFrame usar. Presentar solo los que apliquen al caso "mantenedor de una tabla":

| Opción | Ancestro lista | Ancestro detalle | Cuándo |
|---|---|---|---|
| **Lista + ventana de detalle (zoom)** *(recomendado)* | `w_base_list_with_zoom` | `w_base_free_zoom` | Patrón CRUD estándar: grilla de solo lectura arriba, alta/edición en ventana aparte |
| **Lista editable en grilla** | `w_base_list_update` | — | Tablas simples/paramétricas, edición directa en la grilla |
| **Solo formulario libre** | `w_base_free` | — | Tabla de configuración de un solo registro |
| **Carga directa (sin lista)** | `w_base_free_direct` | — | La ventana es el punto de entrada: el usuario busca por criterios y navega registro a registro, sin grilla intermedia → **usar `/pb-carga-directa`**. Si el usuario elige esta opción acá, ofrecer cambiar a esa skill |
| **Maestro-detalle** | `w_base_master_detail` / `w_base_tab` | — | Cabecera con una o más tablas de detalle → **usar `/pb-maestro-detalle`**, que pide la FK, la columna ítem y su forma de generación. Si el usuario elige esta opción acá, ofrecer cambiar a esa skill |
| **Solo reporte** | `w_base_report_with_selection` | — | Consulta con filtro, sin edición |

**Antes de generar, releer el ancestro elegido** desde `PowerFrame.pbl/` para confirmar qué controles trae, qué eventos expone y qué variables de instancia inicializa en `ue_initialize`. No asumir la estructura — el framework puede haber cambiado.

Si el usuario elige un patrón distinto del recomendado, ajustar los objetos generados en M.7 (por ejemplo, `w_base_list_update` no necesita ventana free ni `ue_zoom_open`).

---

## M.5: Elegir el estándar visual

Preguntar con AskUserQuestion:

- **"Estándar PowerFrame actual (Parte A)"** *(recomendado por defecto)* — encaja con las ~90 ventanas existentes
- **"Estándar moderno (Parte B del MD)"** — look renovado, solo para objetos nuevos

> Si el proyecto tiene `ESTANDARES_VISUALES_POWERFRAME.md`, **leerlo** y usar sus valores en lugar de los de este documento. Los de abajo son el fallback.

### Parte A — PowerFrame actual

| Uso | Long PB | Hex |
|---|---|---|
| Fondo ventana / `datawindow()` | `33153744` | `#D0E2F9` |
| Fondo campo editable en band `detail` de lista | `30932991` | `#FFFFD7` |
| Fondo campo en freeform | `16777215` | `#FFFFFF` |
| Texto de header y de labels | `30539776` | `#0000D2` |
| Texto de datos | `33554432` | `#000000` |
| Fondo transparente (labels de freeform) | `536870912` + `background.mode="1"` | — |

- Fuente DataWindow: `@Arial Unicode MS`, `font.height="-8"`, `font.weight="400"`
- Fuente controles de ventana: `MS Sans Serif`, `TextSize=-8`, `Weight=400`
- Bordes: `text()` de header → `border="6"` (Lowered); `column()` → `border="5"` (Raised)
- Alturas: `header(height=68)`, `detail(height=72)` en listas

### Parte B — Moderno

| Variable | RGB | Long PB **correcto** |
|---|---|---|
| `il_color_background` | 255,255,255 | `16777215` |
| `il_color_primary` | 25,88,158 | `10377241` |
| `il_color_field_editable` | 255,252,224 | `14744831` |
| `il_color_success` | 40,167,69 | `4564776` |
| `il_color_danger` | 220,53,69 | `4535772` |
| `il_color_warning` | 255,193,7 | `508415` |
| `il_color_border` | 206,212,218 | `14341326` |
| `il_color_text_primary` | 33,37,41 | `2696481` |
| `il_color_text_header` | 255,255,255 | `16777215` |
| `il_color_disabled` | 200,200,200 | `13158600` |

- Fuente: `Segoe UI`, base `-9` peso 400, headers `-9` peso **700**
- `header(height=80)`, `detail(height=88)`, bordes planos `border="2"`

> ⚠️ **Siempre recalcular el long desde el RGB con `R + G*256 + B*65536`** en vez de copiar de una tabla.
> La tabla de la sección 4.1 de `ESTANDARES_VISUALES_POWERFRAME.md` tiene dos valores mal calculados
> (`il_color_primary` figura `10358297` y `il_color_field_editable` figura `14745343`); los correctos
> son `10377241` y `14744831`. Si el MD todavía no fue corregido, usar los valores calculados.

---

## M.6: Definir columnas por objeto

Presentar una propuesta y dejar que el usuario la ajuste. **Proponer, no imponer.**

### Lista (`d_<entidad>_list`)
- Por defecto: PK + las primeras 6-8 columnas descriptivas (char/numéricas/fecha), excluyendo BLOBs y campos largos (>100 chars)
- Alineación: numéricos y fechas `alignment="1"` (derecha), texto `alignment="0"`
- Ancho sugerido en PBU ≈ `largo_columna * 22`, acotado entre 178 y 700

### Filtro (`d_<entidad>_list_selection`)

**Esta es la parte más delicada: los nombres de columna del filtro son un contrato con el framework.**

`u_base_dw::of_build_sql_using_selection_dw()` recorre las columnas de la **lista**, toma su `dbName`, y busca en el DW de filtro una columna con:

| Nombre en el filtro | Cláusula generada |
|---|---|
| `<columna>` | `= valor` si es numérica; `LIKE '%valor%'` si es char |
| `<columna>_from` | `>= valor` |
| `<columna>_to` | `<= valor` |
| `<columna>_from` + `<columna>_to` | `BETWEEN a AND b` |
| `<columna>_1` … `<columna>_5` | `(c = v1) OR (c = v2) …` (hasta 5 valores) |
| `<columna>_null` | `IS NULL` / `IS NOT NULL` (el usuario escribe `NULL` o `NOT NULL`) |

Reglas al generar el filtro:
- El nombre debe coincidir **exactamente** con el `name=` de la columna en el DW de lista, no con el nombre en la BD
- Rangos (`_from`/`_to`) para numéricos y fechas; búsqueda parcial para char
- **Todas** las columnas del filtro llevan `edit.nilisnull=yes` (o `editmask.nilisnull=yes`). Sin esto, un numérico vacío vale `0` y genera un `>= 0` espurio que ensucia el filtro
- El filtro **no** lleva `retrieve=` ni `update=` — es un DW sin origen de datos; los `dbname` son el mismo nombre de la columna
- `detail(height=280)` con 3 filas de campos entra cómodo; ajustar si hay más

En `LIKE`, el framework convierte `*` en `%` y envuelve el valor con `%` si el usuario no escribió ninguno.

### Detalle / freeform (`d_<entidad>_free`)
- Todas las columnas editables, excluyendo lo definido en M.3.6
- `edit.required=yes` en las columnas NOT NULL sin default
- `edit.nilisnull=yes` en las nullables
- `edit.limit=<largo>` según el catálogo
- Numéricos con decimales → `format` y `editmask.mask` (ej: `###,##0.00`)
- Fechas → `editmask.mask="dd/mm/yy"`
- **Toda columna del free que también exista en la lista debe llamarse igual**: la sincronización de vuelta tras guardar (`of_zoom_callback_info_synchronize`) copia por coincidencia de nombre. Columnas extra en el free simplemente se ignoran
- Si en la lista hay una columna decodificada que no está en el free (ej: `department_name` traído por JOIN), hace falta sincronizarla a mano con `ue_zoom_info_synchronize` (en el free, deja el valor en `aany_parms[]`) + `ue_zoom_callback_info_synchronize` (en la lista, lo asigna). Avisar al usuario si se da este caso

### DropDownDataWindow para claves foráneas

Si M.3.5 detectó FKs, preguntar si generar un `d_dddw_<tabla_padre>` por cada una y asociarlo con:
```
dddw.name=d_dddw_xxx dddw.displaycolumn=<desc> dddw.datacolumn=<pk> dddw.percentwidth=100 dddw.lines=12 dddw.allowedit=no dddw.vscrollbar=yes
```
Si el usuario no lo quiere, dejar la columna como edit simple.

---

## M.7: Generar los objetos

Nombres según la convención de la sección 2 del MD de estándares:

| Objeto | Nombre |
|---|---|
| DW de lista | `d_<entidad_plural>_list.srd` |
| DW de filtro | `d_<entidad_plural>_list_selection.srd` |
| DW de detalle | `d_<entidad_singular>_free.srd` |
| Ventana de lista | `w_<entidad_plural>_list.srw` |
| Ventana de detalle | `w_<entidad_singular>_free.srw` |

**Antes de escribir nada, verificar que ninguno de esos archivos ya existe.** Si alguno existe, preguntar si sobrescribir (haciendo backup `.bak`) o cambiar el nombre.

### M.7.1: Mapeo de tipos BD → tipo PB en el DataWindow

| Tipo BD | Tipo en `table(column=(type=...))` |
|---|---|
| `integer`, `int`, `smallint` | `long` |
| `bigint` | `longlong` |
| `numeric(p,s)`, `decimal(p,s)`, `money` | `decimal(s)` |
| `float`, `real`, `double` | `number` |
| `char(n)`, `varchar(n)`, `nchar(n)`, `nvarchar(n)` | `char(n)` |
| `date` | `date` |
| `time` | `time` |
| `timestamp`, `datetime` | `datetime` |
| `bit` | `char(1)` con `values="Sí\tY/No\tN/"` o `number` según uso |
| `long varchar`, `text` | `char(n)` con `n` grande, o excluir |
| `long binary`, `image` | **excluir** |

En el DW de filtro los numéricos van como `type=number` (basta para `of_get_column_for_sql`).

### M.7.2: Sintaxis del `table(...)` y del `retrieve`

Lista (solo lectura, pero necesita la key para el mecanismo de zoom):
```
table(column=(type=long update=yes updatewhereclause=yes key=yes name=<pk> dbname="<tabla>.<pk>" )
 column=(type=char(n) updatewhereclause=yes name=<col> dbname="<tabla>.<col>" )
 ...
 retrieve="PBSELECT( VERSION(400) TABLE(NAME=~"<tabla>~" ) COLUMN(NAME=~"<tabla>.<col1>~") ... ) ORDER(NAME=~"<tabla>.<pk>~" ASC=yes ) " update="<tabla>" updatewhere=0 updatekeyinplace=no )
```

Detalle (actualizable):
```
 ... todas las columnas con update=yes updatewhereclause=yes, la PK además con key=yes ...
 retrieve="PBSELECT( VERSION(400) TABLE(NAME=~"<tabla>~" ) COLUMN(...) ... ) " update="<tabla>" updatewhere=1 updatekeyinplace=yes
```

Detalles de sintaxis que rompen la importación si se equivocan:
- Las comillas dentro de `retrieve=` se escapan con **tilde**: `~"`
- El bloque `ORDER(...)` va **fuera** del paréntesis de cierre de `PBSELECT`, después de `))`
- El `retrieve` del freeform **no lleva WHERE**: el framework lo agrega solo, vía `ue_retrieve_set_where` con `is_calling_sql_where_clause`

### M.7.3: Bloques base de los `.srd`

Copiar la "sopa de propiedades" desde un `.srd` existente y equivalente del mismo proyecto (ej: `d_employees_list.srd` para una lista), cambiando solo nombre, posición, tamaño, tipo y colores. **Es más seguro que escribirla de memoria** — PB es estricto y las propiedades faltantes generan objetos corruptos.

Elementos mínimos de cada `.srd`:
1. `release <n>;` — usar el mismo `release` que los `.srd` equivalentes del proyecto
2. `datawindow(...)` con `color=<fondo>` y `processing=0`
3. `header(...)`, `summary(height=0 ...)`, `footer(height=0 ...)`, `detail(...)`
4. `table(...)` con columnas + `retrieve` + `update`
5. `text(band=...)` y `column(band=...)` con `x`, `y`, `width`, `height`, `name`, colores y fuente
6. Cola: `htmltable`, `htmlgen`, `export.xml`, `import.xml`, `export.pdf`

### M.7.4: Ventana de lista

```
forward
global type w_<ent>_list from w_base_list_with_zoom
end type
end forward

global type w_<ent>_list from w_base_list_with_zoom
integer width = <ancho>
integer height = <alto>
string title = "Lista de <Entidad>"
windowanimationstyle openanimation = bottomroll!
end type
global w_<ent>_list w_<ent>_list

on w_<ent>_list.create
call super::create
end on

on w_<ent>_list.destroy
call super::destroy
if IsValid(MenuID) then destroy(MenuID)
end on

event open;call super::open;this.OpenAnimation = TopRoll!
end event

type dw_selection from w_base_list_with_zoom`dw_selection within w_<ent>_list
integer x = 14
integer width = <ancho_dw>
integer height = <alto_filtro>
string dataobject = "d_<ent>_list_selection"
end type

type dw_list from w_base_list_with_zoom`dw_list within w_<ent>_list
integer x = 14
integer y = <y_lista>
integer width = <ancho_dw>
integer height = <alto_lista>
string dataobject = "d_<ent>_list"
end type

event dw_list::ue_zoom_open;call super::ue_zoom_open;
as_zoom_window_name = "w_<ent_sing>_free"

RETURN True

end event
```

Notas:
- El acento grave en `` w_base_list_with_zoom`dw_selection `` es obligatorio (sintaxis PB de control heredado)
- No agregar `boolean righttoleft = true` salvo que el proyecto lo use — es herencia RTL de PowerFrame, la mayoría de las ventanas no lo llevan
- Geometría: ancho ventana ≈ `x_dw + ancho_dw + 60`; alto ventana ≈ `y_lista + alto_lista + 240` (el delta cubre título + toolbar)

### M.7.5: Ventana de detalle

```
forward
global type w_<ent_sing>_free from w_base_free_zoom
end type
end forward

global type w_<ent_sing>_free from w_base_free_zoom
integer width = <ancho>
integer height = <alto>
string title = "Propiedades de <Entidad>"
end type
global w_<ent_sing>_free w_<ent_sing>_free

on w_<ent_sing>_free.create
call super::create
end on

on w_<ent_sing>_free.destroy
call super::destroy
if IsValid(MenuID) then destroy(MenuID)
end on

type dw_free from w_base_free_zoom`dw_free within w_<ent_sing>_free
integer x = 14
integer y = 36
integer width = <ancho_dw>
integer height = <alto_dw>
string dataobject = "d_<ent_sing>_free"
end type
```

### M.7.6: Validaciones generadas

Agregar `event dw_free::ue_validate_item` con las validaciones derivables del catálogo. Usar los códigos de mensaje del framework (verificarlos leyendo `frw_messages.sql` del proyecto):

| Regla derivada de | Código | Uso |
|---|---|---|
| PK numérica | `FRW2003` | debe ser positivo |
| PK en alta | `FRW2008` | valor duplicado (verificar con `SELECT` antes de insertar) |
| Numérico que no debe ser negativo | `FRW2005` | positivo o cero |
| Rango conocido | `FRW2010` | debe estar entre #1 y #2 |
| FK sin DropDownDataWindow | `FRW2002` | código inexistente en la tabla padre |

Plantilla:
```
event dw_free::ue_validate_item;call super::ue_validate_item;string 	ls_count
long		ll_key


CHOOSE CASE as_column
	CASE "<pk>"
		ll_key = Long(as_data)

		IF ll_key <= 0 THEN
			gnv_messages.of_display("FRW2003",this.of_get_column_title(as_column),as_data)
			RETURN False
		END IF

		IF iw_parent_window.is_action = "New" OR iw_parent_window.is_action = "Copy" THEN
			SELECT '1'
				INTO :ls_count
				FROM "<tabla>"
				WHERE "<pk>" = :ll_key ;

			IF SQLCA.SQLCode = 0 THEN
				gnv_messages.of_display("FRW2008",this.of_get_column_title(as_column),as_data)
				RETURN False
			END IF
		END IF

END CHOOSE


RETURN True

end event
```

Reglas de código PowerScript en objetos exportados:
- Declarar **todas** las variables locales al inicio del evento, antes de cualquier código ejecutable
- No inicializar variables con expresiones en la línea de declaración
- El cuerpo arranca en la misma línea que el `event ...;` tras `call super::...;`
- Validaciones entre columnas van en `ue_validate_row`, no en `ue_validate_item`

---

## M.8: Normalizar el formato de los archivos

**Obligatorio después de escribir cualquier `.srw` / `.srd` / `.sru` / `.srm`.** Las herramientas Write/Edit no producen el formato que PowerBuilder espera.

Aplicar el formato detectado en **M.1.2**:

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
En este formato, además: primera línea `$PBExportHeader$<nombre>.<ext>` y acentos escapados con tilde PB (`~o`, `~a`, `~e`, `~n`).

Verificar el resultado antes de continuar:
```bash
head -c 4 archivo.srw | od -An -tx1
```

---

## M.9: Verificar el SQL contra la base de datos

**No dar por bueno un DataWindow sin haber corrido su SQL.** Reconstruir a mano la sentencia que generará cada DW y ejecutarla con el cliente de M.2.3:

1. **SELECT de la lista**, tal como quedaría con el `ORDER BY`:
   ```sql
   SELECT <cols> FROM <tabla> ORDER BY <pk> ASC;
   ```

2. **SELECT de la lista con un filtro de ejemplo**, imitando lo que arma `of_build_sql_using_selection_dw` — al menos un `LIKE` y un `BETWEEN`:
   ```sql
   SELECT <cols> FROM <tabla> WHERE ( <col_char> LIKE '%x%' ) AND ( <col_num> BETWEEN 1 AND 100 );
   ```

3. **SELECT del freeform con WHERE por clave**, como lo arma `of_build_where_clause_based_on_key`:
   ```sql
   SELECT <cols_free> FROM <tabla> WHERE <pk> = <valor_real_de_la_muestra>;
   ```

Si alguna falla, corregir el `.srd` y volver a probar. Causas típicas: nombre de columna mal escrito, palabra reservada sin comillas, owner incorrecto.

**No ejecutar INSERT/UPDATE/DELETE de prueba** sin pedir permiso explícito al usuario.

---

## M.10: Registrar la ventana en el menú MDI

Preguntar con AskUserQuestion si agregar la entrada al menú.

Si sí, localizar el `.srm` del frame MDI (por defecto `m_mdi.srm` en la PBL destino; confirmarlo buscando `gnv_windows.of_open(` dentro de los `.srm`).

Replicar **exactamente** la estructura de un ítem existente, cambiando solo nombres y textos. Un menú PB exportado requiere tocar **cinco lugares**; omitir cualquiera rompe la compilación:

1. Bloque `forward`: declaración del título y del ítem, más la redeclaración del título con su ítem adentro
2. `global type m_mdi from menu`: agregar `m_<nuevo> m_<nuevo>`
3. `on m_mdi.create`: `this.m_<nuevo>=create m_<nuevo>` y `this.Item[UpperBound(this.Item)+1]=this.m_<nuevo>`
4. `on m_mdi.destroy`: `destroy(this.m_<nuevo>)`
5. Al final del archivo: los bloques `type ... end type`, `on ....create` (con **todas** las propiedades de estilo copiadas de un ítem hermano), `on ....destroy` y el `event clicked` con `gnv_windows.of_open( "w_<ent>_list", "<ent>_list" )`

Para los íconos: usar nombres de recurso stock de PB (`custom001!`…`custom120!`, `arrangetables5!`, `checkstatus!`). **No** copiar rutas absolutas tipo `C:\pb11.5\Icons\...` de otros ítems: apuntan a archivos que probablemente no existan en la máquina destino.

---

## M.11: Reporte final

Mostrar:

### Objetos creados
Tabla con: archivo, tipo, ancestro/dataobject, cantidad de columnas.

### Contrato del filtro
Listar cada columna del DW de filtro y la cláusula SQL que producirá, para que el usuario pueda validarlo.

### Verificaciones ejecutadas
- Conexión y versión del motor
- Consultas de M.9 que se ejecutaron y su resultado (filas devueltas)
- Formato de archivo confirmado (codificación + fin de línea)

### Lo que NO se pudo verificar
Ser explícito. Como mínimo:
> Los objetos no fueron compilados: esta skill no ejecuta el IDE de PowerBuilder. Hay que abrir el
> workspace, incorporarlos al target y hacer un Full Build para confirmar que compilan.

### Pasos manuales pendientes
1. Abrir el workspace en el IDE de PowerBuilder
2. Verificar que los objetos nuevos aparecen en la PBL destino (regenerar la librería si hace falta)
3. Full Build
4. Probar: abrir la lista, filtrar, hacer alta / modificación / baja desde la ventana de detalle
5. Revisar que al guardar en el detalle la fila se refresque en la lista

---

# Reglas generales del skill

- **Leer la BD, no adivinar.** Nombres de columna, tipos, largos, nulabilidad y PK salen siempre del catálogo.
- **Leer los ancestros antes de heredar.** El framework puede haber cambiado desde que se escribió esta skill.
- **Copiar la sopa de propiedades de un `.srd` hermano** en vez de escribirla de memoria.
- **Nunca sobrescribir un objeto existente sin backup y confirmación.**
- **No guardar contraseñas** en archivos de configuración.
- **No ejecutar DML de prueba** contra la base sin permiso explícito.
- Reportar con honestidad qué se verificó y qué no. Si el SQL no se pudo probar, decirlo; no afirmar que "funciona".
- Los modales generados nunca se cierran al hacer clic en el overlay.
