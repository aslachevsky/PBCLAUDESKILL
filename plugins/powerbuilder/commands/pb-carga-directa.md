# Skill: PowerBuilder - Carga Directa (mantenedor sin lista previa)

> Genera ventanas de mantenimiento que son **su propio punto de entrada**: se abren desde el menú MDI,
> el usuario indica criterios de búsqueda, recupera un conjunto de registros y se desplaza por ellos de
> a uno editando sobre el formulario. Sin lista intermedia y sin ventana de zoom.
> Se invoca como `/pb-carga-directa`.
>
> Complementa a `/pb-mantenedor` y `/pb-maestro-detalle`, que generan el flujo clásico **lista → zoom**.

Ejecutar los pasos en orden estricto. No saltar pasos. Ante cualquier duda estructural, **preguntar antes de generar**.

---

## Despacho interno

| Argumento | Acción |
|---|---|
| *(sin argumento)* | Flujo completo (CD.1 → CD.14) |
| `<tabla>` | Igual, pero saltea la pregunta de tabla en CD.3 |
| `<tabla> <detalle1> [<detalle2> ...]` | Igual, y saltea también las preguntas de detalle en CD.4 |
| `config` | Solo CD.1 + CD.2, guardar/actualizar la configuración de conexión |

---

## Cuál de las tres skills corresponde

Preguntarse esto **antes de empezar**; si la respuesta no es carga directa, derivar a la skill correcta.

| El usuario dice | Skill |
|---|---|
| "quiero ver la grilla y elegir" / "listado con filtro" | `/pb-mantenedor` |
| "cabecera con líneas, abierto desde un listado" | `/pb-maestro-detalle` |
| "que entre directo al formulario" / "sin lista" / "el operador ya sabe el número" | **esta skill** |

La carga directa gana cuando la lista intermedia no aporta: quien carga pedidos todo el día no necesita ver
650 pedidos antes de escribir el que tiene enfrente.

---

## Los dos patrones que genera esta skill

Los ejemplos vivos están en `PowerFrameExample.pbl`:

| Patrón | Ancestro | Ejemplo | Cuándo |
|---|---|---|---|
| **A — Tabla simple** | `w_base_free_direct` | `w_product_direct.srw` | Una sola tabla |
| **B — Cabecera-detalle** | `w_base_master_detail_direct` | `w_order_direct.srw` | Cabecera + 1 tabla de detalle |

Los dos comparten el menú `m_base_free_direct`, que agrega las opciones de navegación por registro
(Primero / Anterior / Siguiente / Último).

**Antes de generar, releer siempre** los ancestros en la biblioteca del framework y los dos ejemplos citados.
El framework puede haber cambiado desde que se escribió esta skill. La guía del modelo está en
`MODELO_CARGA_DIRECTA_POWERFRAME.md`, en la raíz del proyecto.

> **Varias tablas de detalle:** no hay ancestro directo todavía. Ver CD.5.

---

## CD.1: Reconocer el proyecto, el formato de fuentes y la PBL destino

### CD.1.1: Verificar que el framework tiene los modelos de carga directa

Localizar la biblioteca del framework (se llama `PowerFrame.pbl/` o `MBAPBFrame.pbl/` según el proyecto;
identificarla por su contenido, no por el nombre) y verificar que existan:

- `w_base_free_direct.srw`
- `w_base_master_detail_direct.srw` (solo si se va a generar patrón B)
- `m_base_free_direct.srm`
- `u_base_dw.sru`

Si faltan, mostrar:

> ⚠️ **ADVERTENCIA:** No se encontraron los ancestros de carga directa (`w_base_free_direct.srw`,
> `w_base_master_detail_direct.srw`, `m_base_free_direct.srm`). Este proyecto todavía no tiene el modelo
> instalado: los objetos generados no compilarán.

Preguntar con AskUserQuestion si continuar igual o cancelar. **No continuar sin confirmación explícita.**

### CD.1.2: Verificar los mensajes del framework

El modelo usa dos mensajes propios. Comprobar que existan en la tabla `FRW_MESSAGES`:

```sql
SELECT ID, TEXT FROM FRW_MESSAGES WHERE ID IN ('FRW2680','FRW2681');
```

| Código | Texto |
|---|---|
| `FRW2680` | Debe indicar al menos un criterio de búsqueda antes de recuperar los datos. |
| `FRW2681` | No se encontraron registros con los criterios indicados. |

Si faltan, avisar y ofrecer insertarlos (están en `frw_messages.sql` del proyecto). Sin ellos la ventana
funciona, pero muestra el mensaje de error genérico del framework.

### CD.1.3: Detectar el formato de fuentes

| Señal | Formato | Implicancia |
|---|---|---|
| Primera línea `forward`, existe `*.pblmeta` | **PBL-directorio** (PB 2019+) | **SIN** `$PBExportHeader$`. **UTF-8 con BOM**, CRLF |
| Primera línea `$PBExportHeader$nombre.srw` | **Export clásico** | **CON** header. **ANSI (1252) sin BOM**, CRLF |

Medir siempre sobre un archivo existente del mismo proyecto, nunca asumir:

```bash
head -c 4 archivo.srw | od -An -tx1     # ef bb bf ... => UTF-8 BOM
```

**Guardar el formato detectado.** Todo lo generado en CD.11 debe respetarlo.

### CD.1.4: Elegir la biblioteca destino

Listar los directorios `*.pbl/` excluyendo la del framework y preguntar con AskUserQuestion.
Sugerir por defecto la que ya contiene ventanas de negocio.

---

## CD.2: Conexión a la base de datos

Idéntico a `/pb-mantenedor` M.2 y `/pb-maestro-detalle` MD.2.

Si existe `.pb_mantenedor.json` en la raíz, leerlo y preguntar si usar esa conexión.
**Nunca guardar la contraseña.** Pedirla en cada ejecución.

Para SQL Anywhere, **`dbisql` no sirve** en modo no interactivo desde este entorno. Consultar por **ODBC
desde PowerShell**:

```powershell
$c = New-Object System.Data.Odbc.OdbcConnection("DSN=<dsn>;UID=<user>;PWD=<pwd>")
$c.Open()
$cmd = $c.CreateCommand()
$cmd.CommandText = "<SQL>"
$r = $cmd.ExecuteReader()
while ($r.Read()) { "{0} | {1}" -f $r[0], $r[1] }
$c.Close()
```

Probar la conexión antes de seguir. Si falla, mostrar el error tal cual y volver a pedir datos: no inventar
la causa.

Si se invocó como `/pb-carga-directa config`, **terminar aquí**.

---

## CD.3: Tabla principal

Usar las consultas de catálogo de `/pb-maestro-detalle` MD.3 (listado de tablas, estructura, PK,
detección de columna autogenerada, muestra de datos). No repetirlas acá: leerlas de esa skill.

Lo que **esta** skill necesita además:

### CD.3.1: Volumen de la tabla

```sql
SELECT COUNT(*) FROM <owner>.<tabla>;
```

Define dos decisiones:

| Filas | `ib_selection_is_required` | `ib_auto_retrieve` |
|---|---|---|
| Tabla paramétrica chica (< ~200) | `False` | `True` — la ventana abre con todo cargado |
| Tabla de movimiento | `True` *(predeterminado)* | `False` — abre vacía y espera criterios |

Mostrarle el número al usuario y confirmar la elección con AskUserQuestion.

### CD.3.2: Columnas candidatas a criterio de búsqueda

Proponer como criterios la PK y las columnas por las que un operador buscaría de verdad (código, nombre,
estado). Verificar cuáles tienen índice:

**SQL Anywhere:**
```sql
SELECT i.index_name, c.column_name
  FROM SYS.SYSIDX i
  JOIN SYS.SYSIDXCOL ic ON ic.table_id = i.table_id AND ic.index_id = i.index_id
  JOIN SYS.SYSCOLUMN c  ON c.table_id = ic.table_id AND c.column_id = ic.column_id
  JOIN SYS.SYSTABLE t   ON t.table_id = i.table_id
 WHERE t.table_name = '<tabla>'
   AND USER_NAME(t.creator) = '<owner>';
```

> El filtro por owner no es opcional: en la demo, `product` existe en dos owners y sin él la consulta mezcla
> los índices de ambas tablas.

Avisar si un criterio propuesto no tiene índice: el `LIKE '%x%'` que genera el framework para columnas
carácter **no usa índice** en ningún motor, así que sobre tablas grandes conviene que haya al menos un
criterio numérico indexado.

---

## CD.4: Tabla de detalle (solo patrón B)

Aplicar **completo** el bloque MD.4 de `/pb-maestro-detalle`: candidatos por FK, determinación de la FK
(puede ser compuesta), regla de borrado, PK del detalle y columna ítem, estrategia de numeración, y FKs
del detalle hacia catálogos.

Las conclusiones se usan igual que allá, con una diferencia de nombre:

| MD.4 dice | Acá se llama |
|---|---|
| `ib_cascade_delete_in_database` en `w_base_master_detail` | igual, en `w_base_master_detail_direct` |
| `ib_list_must_have_lines` | igual |

---

## CD.5: Elegir el patrón

| Detalles | Patrón |
|---|---|
| Ninguno | **A** — `w_base_free_direct` |
| 1 | **B** — `w_base_master_detail_direct` |
| 2 o más | Ver abajo |

**Con 2 o más detalles no hay ancestro.** Ofrecer con AskUserQuestion:

1. **Generar patrón B con el primer detalle** y agregar los demás a mano (implica sumar `dw_list_2` de
   `u_base_dw`, sus botones y groupbox, `idw_collection[3] = dw_list_2`, y sobrescribir `ue_save_before`,
   `ue_action_delete_all_rows` y `ue_master_row_changed` para que contemplen todos los detalles).
2. **Usar `/pb-maestro-detalle` patrón B** (zoom con pestañas), que sí soporta N detalles, aceptando que
   habrá lista previa.

Explicar el costo de cada una y dejar elegir. No generar el segundo detalle sin que el usuario lo pida
explícitamente.

---

## CD.6: Criterios de búsqueda — el contrato del DataWindow de selección

**Es el núcleo de este modelo.** Un error acá no rompe la compilación: rompe la búsqueda en tiempo de
ejecución, en silencio.

`u_base_dw::of_build_sql_using_selection_dw()` recorre las columnas del **DataWindow de datos**
(`dw_free`, no una lista) y para cada una busca en el DataWindow de selección una columna con:

| Nombre en el filtro | Cláusula generada |
|---|---|
| `<columna>` | `= valor` (numérico) / `LIKE '%valor%'` (char) |
| `<columna>_from` | `>= valor` |
| `<columna>_to` | `<= valor` |
| `<columna>_from` + `<columna>_to` | `BETWEEN a AND b` |
| `<columna>_1` … `<columna>_5` | `(c = v1) OR (c = v2) …` |
| `<columna>_null` (valor `NULL` / `NOT NULL`) | `IS NULL` / `IS NOT NULL` |

Reglas que hay que respetar sí o sí:

- El nombre debe coincidir **exactamente** con el `name=` de la columna en el DataWindow de datos.
- **Todas** las columnas del filtro llevan `edit.nilisnull=yes` / `editmask.nilisnull=yes`. Sin eso un
  numérico vacío vale `0` y genera un `= 0` espurio que no devuelve nada.
- El filtro **no lleva** `retrieve=` ni `update=`: es un DataWindow externo.
- En columnas carácter el comodín es automático (`Tee` → `LIKE '%Tee%'`). Si el usuario escribe su propio
  `*`, se respeta (`Tee*` → `LIKE 'Tee%'`).

> ⚠️ **No generar criterios de fecha sobre SQL Anywhere.** `of_get_column_for_sql()` arma los literales de
> fecha como `to_date('...','yyyy-mi-dd')` — sintaxis de Oracle (y con la máscara mal escrita: `mi` son
> minutos). SQL Anywhere responde *"Procedure 'to_date' not found"* y la recuperación falla entera.
> Es una limitación previa del framework, no de este modelo. Sobre ASA: proponer criterios numéricos o de
> texto. Si el usuario **necesita** filtrar por fecha, decírselo explícitamente y ofrecer arreglar
> `of_get_column_for_sql` (toca una función central usada por todas las listas del proyecto: pedir
> confirmación antes).

---

## CD.7: Estándar visual

Igual que MD.6 de `/pb-maestro-detalle`. Si el proyecto tiene `ESTANDARES_VISUALES_POWERFRAME.md`,
**leerlo y usar sus valores**.

Para el DataWindow de selección conviene copiar la "sopa de propiedades" de un filtro hermano ya existente
del mismo proyecto (`d_*_list_selection.srd`) y cambiar solo nombres, posiciones, tipos y anchos. Es más
seguro que escribirla de memoria.

---

## CD.8: Definir columnas por objeto

Proponer y dejar ajustar. **Proponer, no imponer.**

### Formulario de datos (`d_<sing>_free`)

- Freeform, todas las columnas editables salvo BLOBs, `rowguid`, `modifieddate`/`rowversion`.
- **Sin `WHERE` y sin argumentos de recuperación.** Es obligatorio: el framework inyecta el `WHERE` armado
  con los criterios, y solo lo hace si el DataWindow no tiene argumentos propios
  (`ib_retrieval_argments_are_used` se detecta leyendo `DataWindow.Table.Arguments`).
- La PK con `key=yes`; si es autogenerada, además `identity=yes`.
- `edit.required=yes` en NOT NULL sin default; `edit.nilisnull=yes` en nullables; `edit.limit=<largo>`.

> **Reutilizar el que ya existe.** Si el proyecto ya tiene un `d_<sing>_free` usado por una ventana de zoom,
> sirve tal cual para carga directa — es lo que hacen los ejemplos `w_product_direct` y `w_order_direct`.
> Un DataWindow de datos sirve para los dos modelos. Verificar solo que no tenga argumentos de recuperación.

### Filtro (`d_<sing>_direct_selection`)

Las columnas elegidas en CD.3.2, con el contrato de CD.6. Una sola band `detail` de una o dos filas de alto;
no lleva `header` ni `summary`.

### Detalle (`d_<det>_list`, solo patrón B)

Idéntico a MD.7 de `/pb-maestro-detalle`: grilla editable **con** argumento de retrieve por cada columna de
la FK. Acá sí van argumentos, al revés que en el formulario de datos.

---

## CD.9: Nombres de los objetos

| Objeto | Nombre |
|---|---|
| DW del formulario | `d_<sing>_free.srd` *(reutilizar si ya existe)* |
| DW de criterios | `d_<sing>_direct_selection.srd` |
| DW del detalle | `d_<det_plural>_list.srd` *(reutilizar si ya existe)* |
| Ventana patrón A | `w_<sing>_direct.srw` |
| Ventana patrón B | `w_<sing>_direct.srw` |

El sufijo `_direct` es lo que distingue estas ventanas de las de zoom (`w_<sing>_free`, `w_<sing>_zoom`).

**Antes de escribir nada, verificar que ninguno exista.** Si existe, preguntar si sobrescribir (con backup
`.bak`) o cambiar el nombre.

---

## CD.10: Generar el código

### CD.10.0: Contrato del modelo de carga directa

Entender esto antes de escribir código:

1. La ventana se abre **sin `nv_parms`**, así que `is_action` queda vacío y `w_base::open` no entra al camino
   de zoom: cae en `ib_auto_retrieve`, que el ancestro pone en `False`. **La ventana abre vacía.**
2. El usuario carga criterios y dispara la recuperación con Enter (`dw_selection::se_key_down`) o con la
   opción *Recuperar* del menú. Ambas terminan en `inv_dw_collection.of_retrieve(True)`.
3. `dw_free::ue_retrieve_before` valida que haya al menos un criterio si `ib_selection_is_required` está en
   `True`; si no hay, muestra `FRW2680` y **aborta toda** la recuperación.
4. `dw_free::ue_retrieve_set_where` arma el `WHERE` con `of_build_sql_using_selection_dw( dw_selection )`.
5. El conjunto recuperado queda en el buffer de `dw_free`, que trabaja en modo `FreeForm`: muestra un
   registro a la vez. La navegación la hace `of_row_scroll()`, que valida la fila, ofrece guardar lo
   pendiente y recién entonces se mueve.
6. **Patrón B:** cualquier cambio de fila de la cabecera dispara `ue_master_row_changed( al_row )`, que
   recupera el detalle. Si la cabecera está en estado `New!` / `NewModified!`, vacía el detalle en vez de
   salir a la base.
7. Durante la recuperación el framework pone `ib_ignore_rowfocus_changed = True`, así que el detalle no se
   recupera dos veces.

**La misma ventana sirve como zoom.** El ancestro conserva `idw_zoom_datawindow`, de modo que si alguien la
abre con `nv_parms` y un código de acción se comporta como zoom de una lista. No hace falta duplicarla para
tener los dos accesos; mencionarlo en el reporte final.

### CD.10.1: Patrón A — tabla simple

En el caso simple **no hace falta escribir una sola línea de código**: alcanza con heredar y asignar los dos
`dataobject`.

```
forward
global type w_<sing>_direct from w_base_free_direct
end type
end forward

global type w_<sing>_direct from w_base_free_direct
integer width = <ancho>
integer height = <alto>
string title = "<Entidades> - Carga Directa"
end type
global w_<sing>_direct w_<sing>_direct

on w_<sing>_direct.create
call super::create
end on

on w_<sing>_direct.destroy
call super::destroy
if IsValid(MenuID) then destroy(MenuID)
end on

event ue_initialize;call super::ue_initialize;
ib_selection_is_required = <True|False según CD.3.1>
end event

type dw_selection from w_base_free_direct`dw_selection within w_<sing>_direct
integer width = <ancho_dw>
string dataobject = "d_<sing>_direct_selection"
end type

type st_position from w_base_free_direct`st_position within w_<sing>_direct
integer y = <debajo del formulario>
end type

type dw_free from w_base_free_direct`dw_free within w_<sing>_direct
integer width = <ancho_dw>
integer height = <alto_form>
string dataobject = "d_<sing>_free"
end type
```

El acento grave en `` w_base_free_direct`dw_free `` es obligatorio.

Eventos opcionales, según lo detectado en CD.3:

| Evento | Qué generar | Condición |
|---|---|---|
| `dw_free::ue_initialize` | `ib_protect_keys_on_update_mode = True` | siempre que la PK no deba editarse sobre registros existentes |
| `dw_free::ue_insert_after` | `SELECT Max(<pk>)` + 1 y defaults (`Today()` en fechas NOT NULL sin default) | si la PK **no** es autogenerada |
| `dw_free::ue_validate_item` | validaciones de dominio y unicidad de la PK en el alta | si aplica |

**Unicidad de la PK: no copiar el patrón del zoom.** `w_product_free` decide si es un alta mirando
`iw_parent_window.is_action`, que en carga directa está **vacío**. Acá hay que mirar el estado de la fila:

```
event dw_free::ue_validate_item;call super::ue_validate_item;string ls_count
long ll_id

CHOOSE CASE as_column
	CASE "<pk>"
		ll_id = Long(as_data)

		CHOOSE CASE this.GetItemStatus( al_row, 0, Primary! )
			CASE New!, NewModified!
				SELECT '1'
					INTO :ls_count
					FROM "<tabla>"
					WHERE "<pk>" = :ll_id ;

				IF SQLCA.SQLCode = 0 THEN
					gnv_messages.of_display("FRW2008",this.of_get_column_title(as_column),as_data)
					RETURN False
				END IF
		END CHOOSE
END CHOOSE

RETURN True
end event
```

### CD.10.2: Patrón B — cabecera-detalle

Igual que el anterior heredando de `w_base_master_detail_direct`, más los eventos del detalle.

```
event ue_initialize;call super::ue_initialize;
ib_selection_is_required = <True|False>

ib_cascade_delete_in_database = <True|False según CD.4 / MD.4.3>

ib_list_must_have_lines = <True si el negocio exige al menos una línea>
end event
```

Eventos a generar:

| Objeto / evento | Qué generar | Condición |
|---|---|---|
| `dw_free::ue_initialize` | `ib_protect_keys_on_update_mode = True` | siempre |
| `dw_free::ue_insert_after` | valor de la PK + defaults | si la PK no es autogenerada |
| `dw_free::ue_changed_key` | propagar la clave nueva a las filas ya cargadas del detalle | si la PK es editable |
| `dw_list::ue_initialize` | `is_selection_mode = "Hand"`, `is_insert_row_default = "Last"` | siempre |
| `dw_list::ue_retrieve` | recuperar por la clave de la **fila activa** de la cabecera | **siempre — obligatorio** |
| `dw_list::ue_insert_after` | FK desde la fila activa + columna ítem según MD.4.5 | **siempre — obligatorio** |
| `dw_list::ue_lookup_open` / `ue_validate_item` | resolución de FKs a catálogos | si aplica |
| `gb_free.text` / `gb_list.text` | títulos legibles de cada sección | siempre |

> ⚠️ **La diferencia crítica con `/pb-maestro-detalle`.** En el zoom la cabecera tiene **una sola** fila y el
> código puede escribir `dw_free.object.<pk>[1]`. Acá la cabecera tiene **N filas** en el buffer y el usuario
> navega entre ellas: hay que leer siempre `dw_free.GetRow()`. Usar `[1]` hace que el detalle muestre las
> líneas del primer registro sin importar en cuál esté parado el usuario — y que las líneas nuevas se graben
> contra la cabecera equivocada.

```
event dw_list::ue_retrieve;call super::ue_retrieve;long ll_master_row
long ll_key

ll_master_row = dw_free.GetRow()

IF ll_master_row <= 0 OR dw_free.RowCount() <= 0 THEN
	RETURN True
END IF

ll_key = dw_free.object.<pk>[ll_master_row]

this.Retrieve( ll_key )

RETURN True
end event
```

```
event dw_list::ue_insert_after;call super::ue_insert_after;long ll_master_row
long ll_max
long i

ll_master_row = dw_free.GetRow()

IF ll_master_row > 0 THEN
	this.object.<fk>[al_row] = dw_free.object.<pk>[ll_master_row]
END IF

// Correlativo de línea = máximo cargado + 1 (ver MD.4.5 para las otras estrategias)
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

`dw_free::ue_changed_key` propaga la clave nueva usando `[i]`, nunca `[1]`, dentro del `FOR`:

```
event dw_free::ue_changed_key;call super::ue_changed_key;long ll_key
long ll_rows, i

ll_key = this.object.<pk>[al_row]

ll_rows = dw_list.RowCount()

FOR i = 1 TO ll_rows
	dw_list.object.<fk>[i] = ll_key
END FOR
end event
```

### CD.10.3: Reglas de PowerScript en objetos exportados

- Declarar **todas** las variables locales al inicio del evento, antes de cualquier código ejecutable.
- No inicializar variables con expresiones en la línea de declaración.
- El cuerpo arranca en la misma línea que el `event ...;` tras `call super::...;`.
- Validaciones entre columnas van en `ue_validate_row`; entre DataWindows, en `ue_validate` de la ventana.
- Códigos de mensaje del framework (verificar en `frw_messages.sql` del proyecto):
  `FRW2002` código inexistente · `FRW2003` debe ser positivo · `FRW2005` positivo o cero ·
  `FRW2008` valor duplicado · `FRW2010` fuera de rango · `FRW2650` falta al menos una línea ·
  `FRW2680` falta criterio de búsqueda · `FRW2681` la búsqueda no devolvió registros.

---

## CD.11: Normalizar el formato de los archivos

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
En export clásico además: primera línea `$PBExportHeader$<nombre>.<ext>` y acentos escapados con tilde PB.

Verificar: `head -c 4 archivo.srw | od -An -tx1`.

---

## CD.12: Verificar el SQL contra la base de datos

**No dar por bueno un DataWindow sin haber corrido su SQL.** Reconstruir a mano cada sentencia y ejecutarla:

1. El `SELECT` del formulario **sin** filtro (debe ser válido y traer filas).
2. El mismo `SELECT` **con** el `WHERE` que armaría cada criterio, imitando
   `of_build_sql_using_selection_dw`. Como mínimo un `=` numérico y un `LIKE '%x%'`:
   ```sql
   SELECT <cols> FROM <tabla> WHERE <tabla>.<col> LIKE '%<valor real>%';
   ```
   Usar valores reales de la muestra de CD.3, para que el resultado sea distinto de cero y demuestre que el
   criterio funciona.
3. Si se generó algún criterio `_from`/`_to`, probar el `BETWEEN`.
4. **Patrón B:** el detalle con su argumento sustituido por una clave real, y comprobar que devuelve filas:
   ```sql
   SELECT <cols> FROM <det> WHERE <fk> = <valor real> ORDER BY <item>;
   ```
   Si devuelve 0 en todas las cabeceras de la muestra, la FK elegida está mal.
5. Si la columna ítem no es autogenerada, verificar el máximo actual:
   ```sql
   SELECT <fk>, Max(<item>), Count(*) FROM <det> GROUP BY <fk> ORDER BY 1;
   ```

**No ejecutar INSERT/UPDATE/DELETE de prueba** sin permiso explícito del usuario.

---

## CD.13: Registrar la ventana en el menú MDI

A diferencia de las otras dos skills, acá la ventana generada **sí** va al menú: es el punto de entrada.

Preguntar con AskUserQuestion si agregarla. Localizar el `.srm` del frame MDI buscando `gnv_windows.of_open(`.

Un menú PB exportado requiere tocar **cinco lugares**; omitir cualquiera rompe la compilación:

1. Bloque `forward`: declaración del ítem, más la redeclaración del título con su ítem adentro
2. `global type m_mdi from menu` (o el título correspondiente): agregar `m_<nuevo> m_<nuevo>`
3. `on <padre>.create`: `this.m_<nuevo>=create m_<nuevo>` y `this.Item[UpperBound(this.Item)+1]=this.m_<nuevo>`
4. `on <padre>.destroy`: `destroy(this.m_<nuevo>)`
5. Al final: los bloques `type ... end type`, `on ....create` (con **todas** las propiedades de estilo
   copiadas de un ítem hermano del mismo menú), `on ....destroy` y el `event clicked` con
   `gnv_windows.of_open( "w_<sing>_direct", "w_<sing>_direct" )`

Si la tabla ya tiene su ventana de lista en el menú, agregar la nueva **como ítem hermano dentro del mismo
título** (ej. *Productos ▸ Lista de Productos* y *Productos ▸ Productos - Carga Directa*), no como título
nuevo.

Íconos: reutilizar el `toolbaritemname` / `menuimage` del ítem hermano, o recursos stock de PB
(`custom001!`…`custom120!`). **No** copiar rutas absolutas tipo `C:\pb11.5\Icons\...`.

---

## CD.14: Reporte final

### Modelo detectado
Tabla principal (owner, PK, autogenerada sí/no, cantidad de filas), patrón elegido, y si hay detalle: tabla,
FK usada (y si se leyó del catálogo o la dio el usuario), columna ítem, estrategia de numeración y regla de
borrado.

### Objetos creados
Tabla con: archivo, tipo, ancestro/dataobject, cantidad de columnas. Indicar cuáles se **reutilizaron** sin
tocar (típicamente el `d_<sing>_free` que ya usaba el zoom).

### Contrato del filtro
Cada columna del DataWindow de criterios y la cláusula SQL que producirá.

### Configuración aplicada
Valores de `ib_selection_is_required`, `ib_auto_retrieve`, `ii_maximum_number_of_retrieved_rows` y, en
patrón B, `ib_list_must_have_lines` e `ib_cascade_delete_in_database`, con el motivo de cada uno.

### Verificaciones ejecutadas
Conexión y versión del motor; consultas de CD.12 con su resultado (filas devueltas); existencia de
`FRW2680`/`FRW2681`; formato de archivo confirmado (codificación + fin de línea).

### Lo que NO se pudo verificar
Ser explícito. Como mínimo:
> Los objetos no fueron compilados: esta skill no ejecuta el IDE de PowerBuilder, y en proyectos con formato
> PBL-directorio tampoco sirven `orcascr` ni `pbautobuild` desde la línea de comandos. Hay que abrir el
> workspace y hacer un Full Build.

### Pasos manuales pendientes
1. Abrir el workspace en el IDE de PowerBuilder
2. Verificar que los objetos aparecen en la PBL destino (regenerar la librería si hace falta)
3. Full Build
4. Probar el ciclo: abrir la ventana → **verificar que abre vacía** → recuperar sin criterios (debe aparecer
   `FRW2680` si `ib_selection_is_required` está en `True`) → buscar con criterios → navegar con **F7/F8** y
   confirmar que el indicador "Registro X de N" acompaña
5. Editar un registro, moverse a otro **sin guardar** y confirmar que ofrece guardar antes de salir
6. **Alta**: dar *Nuevo*, cargar, guardar; confirmar la numeración de la PK
7. **Patrón B**: confirmar que al navegar entre cabeceras el detalle cambia, que las líneas nuevas quedan
   contra la cabecera correcta, y el comportamiento del borrado según la regla real de la FK
8. Confirmar que una búsqueda sin resultados muestra `FRW2681`

### Notas para el usuario
Mencionar dos comportamientos propios del modelo, para que no se reporten como errores:
- **Insertar descarta la fila actual del buffer** (`is_datawindow_mode = "FreeForm"`): después de un alta el
  conjunto de navegación queda desactualizado; volver a recuperar lo restablece.
- **La misma ventana sirve como zoom** si se la abre con `nv_parms` y un código de acción.
