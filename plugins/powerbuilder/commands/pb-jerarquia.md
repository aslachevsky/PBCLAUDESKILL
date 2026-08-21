# Skill: PowerBuilder - Jerarquía (N niveles encadenados en cascada)

> Genera una ventana CRUD para **tablas encadenadas**: A → B → C, donde cada tabla es hija de la
> anterior. La tabla principal va a la izquierda y cada nivel siguiente a su derecha, filtrándose en
> cascada según la fila seleccionada en el nivel anterior.
> Se invoca como `/pb-jerarquia`.
>
> El modelo que usa es `w_base_hierarchy`, documentado en `MODELO_JERARQUIA_POWERFRAME.md`.

Ejecutar los pasos en orden estricto. No saltar pasos. Ante cualquier duda estructural, **preguntar
antes de generar**.

---

## Despacho interno

| Argumento | Acción |
|---|---|
| *(sin argumento)* | Flujo completo (J.1 → J.13) |
| `<tabla_raiz>` | Igual, pero arranca J.3 con esa tabla como nivel 1 e intenta descubrir la cadena por FK |
| `<t1> <t2> [<t3> ...]` | Igual, tomando las tablas como los niveles 1..N **en ese orden** |
| `config` | Solo J.1 + J.2, guardar/actualizar la configuración de conexión |

---

## Cuál de las skills CRUD corresponde

Preguntarse esto **antes de empezar**; si la respuesta no es jerarquía, derivar a la skill correcta.

| El usuario dice | Skill |
|---|---|
| "una tabla, listado con filtro" | `/pb-mantenedor` |
| "cabecera con líneas" (pedido, factura) | `/pb-maestro-detalle` |
| "que entre directo al formulario, sin lista" | `/pb-carga-directa` |
| **"países, regiones y ciudades" / "cada una cuelga de la anterior" / "tres niveles"** | **esta skill** |

La diferencia con maestro-detalle: ahí hay **dos** niveles y el detalle no tiene hijos propios. Acá la
cadena es más larga y **cada nivel es a la vez hijo y padre**.

La diferencia con `/pb-maestro-detalle` patrón B (pestañas): las pestañas muestran tablas **hermanas**
que cuelgan todas de la misma cabecera; acá cuelgan una de otra.

> Si las tablas son sólo **dos** y el hijo no tiene hijos, avisar que `/pb-maestro-detalle` puede ser
> mejor opción y dejar elegir. Este modelo igual funciona con dos niveles.

---

## Lo que genera

| Objeto | Cantidad | Ancestro / tipo |
|---|---|---|
| `w_<nombre>_hierarchy.srw` | 1 | `w_base_hierarchy` |
| `d_<tabla>_nivel.srd` | 1 por nivel (2 a 5) | Grid actualizable, una tabla |
| Ítem de menú en el frame MDI | 1 | — |

**En el caso normal la ventana no lleva una sola línea de PowerScript.** Si al terminar J.4 hizo falta
`of_set_link()`, lleva un `ue_initialize`. Nada más.

**Antes de generar, releer siempre** `w_base_hierarchy.srw`, `u_base_dw_hierarchy.sru` y el ejemplo
`w_geo_hierarchy.srw` en la biblioteca del proyecto. El framework puede haber cambiado desde que se
escribió esta skill.

---

## J.1: Reconocer el proyecto, el formato de fuentes y la PBL destino

### J.1.1: Verificar que el framework tiene el modelo de jerarquía

Localizar la biblioteca del framework (se llama `PowerFrame.pbl/` o `MBAPBFrame.pbl/` según el
proyecto; identificarla por su contenido, no por el nombre) y verificar que existan:

- `u_base_dw_hierarchy.sru`
- `w_base_hierarchy.srw`
- `m_base_list_update.srm` — el modelo **no** trae menú propio, usa éste
- `u_base_dw.sru`

Si faltan, mostrar:

> ⚠️ **ADVERTENCIA:** No se encontraron los ancestros del modelo jerárquico (`u_base_dw_hierarchy.sru`,
> `w_base_hierarchy.srw`). Este proyecto todavía no tiene el modelo instalado: los objetos generados no
> compilarán.

Preguntar con AskUserQuestion si continuar igual o cancelar. **No continuar sin confirmación explícita.**

Verificar además cuántos niveles soporta el ancestro instalado, contando los controles `dw_level_N`
declarados en `w_base_hierarchy.srw`. No asumir 5: puede haber una versión con menos.

```bash
grep -o "^type dw_level_[0-9]* from u_base_dw_hierarchy" <framework>.pbl/w_base_hierarchy.srw | sort -u | wc -l
```

> `grep -c` a secas **cuenta el doble**: cada control aparece declarado dos veces en el `.srw`, una en
> el bloque `forward` y otra en el cuerpo. Hay que deduplicar.

### J.1.2: Verificar los mensajes del framework

El modelo usa dos mensajes propios:

```sql
SELECT ID, TEXT FROM FRW_MESSAGES WHERE ID IN ('FRW2690','FRW2691');
```

| Código | Texto |
|---|---|
| `FRW2690` | Debe seleccionar un registro en '#1' antes de agregar un registro en '#2'. |
| `FRW2691` | No es posible eliminar este registro porque tiene #1 registro(s) asociado(s) en '#2'. |

Usa además `FRW2310` (datos modificados, ¿desea guardarlos?), que ya viene con el framework base.

Si faltan, avisar y ofrecer insertarlos (están en `frw_messages.sql` del proyecto). Sin ellos la ventana
funciona, pero muestra el mensaje genérico del framework.

### J.1.3: Detectar el formato de fuentes

| Señal | Formato | Implicancia |
|---|---|---|
| Primera línea `forward`, existe `*.pblmeta` | **PBL-directorio** (PB 2019+) | **SIN** `$PBExportHeader$`. **UTF-8 con BOM**, CRLF |
| Primera línea `$PBExportHeader$nombre.srw` | **Export clásico** | **CON** header. **ANSI (1252) sin BOM**, CRLF |

Medir siempre sobre un archivo existente del mismo proyecto, nunca asumir:

```bash
head -c 4 archivo.srw | od -An -tx1     # ef bb bf ... => UTF-8 BOM
```

**Guardar el formato detectado.** Todo lo generado en J.9 debe respetarlo.

### J.1.4: Elegir la biblioteca destino

Listar los directorios `*.pbl/` excluyendo la del framework y preguntar con AskUserQuestion.
Sugerir por defecto la que ya contiene ventanas de negocio.

---

## J.2: Conexión a la base de datos

Idéntico a `/pb-mantenedor` M.2 y `/pb-carga-directa` CD.2.

Si existe `.pb_mantenedor.json` en la raíz, leerlo y preguntar si usar esa conexión.
**Nunca guardar la contraseña.** Pedirla en cada ejecución.

Para SQL Anywhere consultar por **ODBC desde PowerShell** (`dbisql` no sirve en modo no interactivo):

```powershell
$c = New-Object System.Data.Odbc.OdbcConnection("DSN=<dsn>;UID=<user>;PWD=<pwd>")
$c.Open()
$cmd = $c.CreateCommand()
$cmd.CommandText = "<SQL>"
$r = $cmd.ExecuteReader()
while ($r.Read()) { "{0} | {1}" -f $r[0], $r[1] }
$c.Close()
```

Probar la conexión antes de seguir. Si falla, mostrar el error tal cual y volver a pedir datos: no
inventar la causa.

Si se invocó como `/pb-jerarquia config`, **terminar aquí**.

---

## J.3: Las tablas de la jerarquía

### J.3.1: Pedir la lista

Si el argumento ya trae las tablas, usarlas y saltar a J.3.3.

Listar las tablas de usuario con la consulta de `/pb-maestro-detalle` MD.3.1 y pedirle al usuario **la
lista de tablas, del nivel más alto al más bajo**:

> Indicá las tablas de la jerarquía separadas por espacios, **de la principal a la más específica**.
> Por ejemplo: `geo_pais geo_region geo_ciudad`.
> Si sólo indicás la primera, intento descubrir la cadena por las claves foráneas.

Si el nombre existe en varios owners, **preguntar cuál usar** y verificar a cuál resuelve el nombre sin
calificar (`SELECT COUNT(*) FROM <tabla>`), porque ése es el que verán los DataWindows.

### J.3.2: Descubrir la cadena por FK (si sólo dieron la raíz)

Desde la tabla raíz, buscar repetidamente las tablas que le apuntan:

**SQL Anywhere:**
```sql
SELECT USER_NAME(ft.creator) AS hijo_owner, ft.table_name AS tabla_hija, fk.role
  FROM SYS.SYSFOREIGNKEY fk
  JOIN SYS.SYSTABLE ft ON ft.table_id = fk.foreign_table_id
  JOIN SYS.SYSTABLE pt ON pt.table_id = fk.primary_table_id
 WHERE pt.table_name = '<tabla_padre>'
   AND USER_NAME(pt.creator) = '<owner_padre>';
```

**SQL Server:**
```sql
SELECT SCHEMA_NAME(ft.schema_id) AS hijo_owner, ft.name AS tabla_hija, fk.name AS role
  FROM sys.foreign_keys fk
  JOIN sys.tables ft ON ft.object_id = fk.parent_object_id
  JOIN sys.tables pt ON pt.object_id = fk.referenced_object_id
 WHERE pt.name = '<tabla_padre>';
```

Reglas del descubrimiento:

| Situación | Acción |
|---|---|
| Exactamente una tabla hija | Agregarla como nivel siguiente y repetir desde ella |
| Varias tablas hijas | **Parar y preguntar** cuál seguir. Varias hijas son tablas *hermanas*: eso es `/pb-maestro-detalle` patrón B, no una cadena |
| Ninguna | Fin de la cadena |
| Una tabla ya presente en la cadena | **Parar**: hay un ciclo. Mostrarlo y pedir la lista a mano |

Mostrar la cadena descubierta y **pedir confirmación explícita** antes de seguir. El descubrimiento es
una propuesta, no una decisión.

### J.3.3: Validar la cantidad de niveles

| Niveles | Acción |
|---|---|
| 1 | No corresponde esta skill. Derivar a `/pb-mantenedor` |
| 2 | Avisar que `/pb-maestro-detalle` puede ser mejor y dejar elegir |
| 3 a *N* (el máximo de J.1.1) | Seguir |
| Más que *N* | Avisar el tope real del ancestro y ofrecer recortar la cadena o ampliar el framework |

Con 5 niveles cada panel queda muy angosto en una pantalla normal. Si son 5, decirlo.

---

## J.4: Verificar la jerarquía — el núcleo de esta skill

Repetir para **cada par consecutivo** (nivel *i* = padre, nivel *i+1* = hijo).

### J.4.1: Leer la FK del catálogo

**SQL Anywhere:**
```sql
SELECT fk.role, fc.column_name AS col_hijo, pc.column_name AS col_padre
  FROM SYS.SYSFOREIGNKEY fk
  JOIN SYS.SYSTABLE ft ON ft.table_id = fk.foreign_table_id
  JOIN SYS.SYSTABLE pt ON pt.table_id = fk.primary_table_id
  JOIN SYS.SYSFKCOL k  ON k.foreign_table_id = fk.foreign_table_id
                      AND k.foreign_key_id   = fk.foreign_key_id
  JOIN SYS.SYSCOLUMN fc ON fc.table_id = ft.table_id AND fc.column_id = k.foreign_column_id
  JOIN SYS.SYSCOLUMN pc ON pc.table_id = pt.table_id AND pc.column_id = k.primary_column_id
 WHERE ft.table_name = '<tabla_hija>'  AND USER_NAME(ft.creator) = '<owner_hijo>'
   AND pt.table_name = '<tabla_padre>' AND USER_NAME(pt.creator) = '<owner_padre>';
```

**SQL Server:**
```sql
SELECT fk.name AS role, fc.name AS col_hijo, pc.name AS col_padre
  FROM sys.foreign_key_columns fkc
  JOIN sys.foreign_keys fk ON fk.object_id = fkc.constraint_object_id
  JOIN sys.columns fc ON fc.object_id = fkc.parent_object_id     AND fc.column_id = fkc.parent_column_id
  JOIN sys.columns pc ON pc.object_id = fkc.referenced_object_id AND pc.column_id = fkc.referenced_column_id
 WHERE OBJECT_NAME(fkc.parent_object_id)     = '<tabla_hija>'
   AND OBJECT_NAME(fkc.referenced_object_id) = '<tabla_padre>';
```

Casos y qué hacer:

| Resultado | Acción |
|---|---|
| **Exactamente una FK** | Usarla. Mostrar el mapeo `hijo.col = padre.col` y pedir confirmación |
| **Varias FKs** al mismo padre | Preguntar con AskUserQuestion cuál es la relación jerárquica (mostrar `role` y columnas) |
| **Ninguna FK** | Probar la dirección inversa (J.4.2). Si tampoco, pedirla al usuario (J.4.3) |

**La FK puede ser compuesta y normalmente lo es a partir del nivel 3**, porque el hijo arrastra también
las columnas del abuelo. Todo lo que sigue tiene que recorrer el arreglo de pares
`(col_hijo, col_padre)`, nunca asumir una sola columna.

### J.4.2: Verificar que el orden no esté invertido

Si no hubo FK del hijo al padre, correr la misma consulta **al revés** (padre como tabla hija). Si ahí sí
aparece, el usuario dio las tablas en orden invertido:

> La clave foránea va de `<tabla_padre>` hacia `<tabla_hija>`, no al revés. Parece que el orden de los
> niveles está invertido. ¿Doy vuelta la cadena?

Ofrecer con AskUserQuestion invertir toda la cadena o dejarla como está y declarar la relación a mano.

### J.4.3: Pedir la relación cuando no hay FK declarada

Preguntar qué columna(s) del hijo corresponden a qué columna(s) del padre, diciendo explícitamente que
**no se pudo leer del catálogo**. Sugerir como punto de partida las columnas del hijo cuyo nombre coincida
con alguna columna de la PK del padre.

Validar antes de aceptarla, en este orden:

1. **Las columnas existen** en cada tabla (contra la estructura leída en J.5).
2. **Los tipos coinciden** (dominio y ancho). Si no, avisar y pedir confirmación explícita.
3. **Los datos cierran.** Contar los hijos huérfanos:

```sql
SELECT COUNT(*)
  FROM <tabla_hija> h
 WHERE NOT EXISTS ( SELECT 1 FROM <tabla_padre> p
                     WHERE p.<col_padre_1> = h.<col_hijo_1>
                       AND p.<col_padre_2> = h.<col_hijo_2> );
```

| Huérfanos | Lectura |
|---|---|
| 0 | La relación propuesta es consistente con los datos |
| > 0 pero pocos | Puede ser suciedad de datos. Mostrar el número y pedir confirmación |
| = total de filas del hijo | **La relación está mal.** No aceptarla: volver a preguntar |

Este chequeo es el que más valor tiene cuando no hay FK: una relación inventada sobre columnas
homónimas se detecta acá y no en producción.

### J.4.4: ¿El enlace se deduce solo?

El modelo deduce el enlace por **coincidencia de nombre**: cada columna clave del DataWindow padre que
exista también en el hijo forma un par.

Comparar el mapeo obtenido en J.4.1/J.4.3 contra lo que deduciría el framework:

| Condición | Consecuencia |
|---|---|
| Para todo par, `col_hijo` = `col_padre` **y** `col_padre` es PK del padre | Se deduce solo → **cero código** |
| Algún nombre difiere, o la columna del padre no es PK | Hay que emitir `of_set_link()` en `ue_initialize` |

Anotar la conclusión por nivel: define si la ventana lleva código o no.

> Ojo con el caso parcial: si el padre tiene PK compuesta y el hijo sólo trae **algunas** de esas
> columnas, la deducción automática produce un enlace incompleto. Tratarlo como "hay que emitir
> `of_set_link()`" con el mapeo real.

### J.4.5: Las columnas de enlace no pueden ser autogeneradas

**Es la limitación dura del modelo.** El hijo necesita el valor de la clave del padre *antes* de guardar,
y una columna `AUTOINCREMENT` / `IDENTITY` no lo tiene hasta después del `INSERT`.

Verificar cada `col_padre` del enlace con la detección de autogeneración de `/pb-maestro-detalle` MD.3.2:

| Motor | Señal |
|---|---|
| SQL Anywhere | `SYSCOLUMN."default"` = `autoincrement`, `global autoincrement` o `identity` |
| SQL Server | `sys.columns.is_identity = 1` |
| Oracle | `identity_column = 'YES'` en `USER_TAB_COLS`, o trigger + secuencia |

Si alguna lo es, avisar sin adornos:

> ⚠️ La columna de enlace `<tabla_padre>.<col>` es autogenerada por la base. En este modelo, dar de alta
> un padre y un hijo **en la misma pantalla sin guardar en el medio** no va a funcionar: el hijo no puede
> conocer la clave hasta que el padre esté grabado.

Ofrecer con AskUserQuestion:

1. **Generar igual**, documentando que hay que guardar el padre antes de agregarle hijos.
2. **Cambiar el enlace** a una clave natural, si la tabla tiene un índice único alternativo que sirva.
3. **Cancelar.**

> Una columna autogenerada en el **último** nivel no es problema: de él no cuelga nadie. Verificar sólo
> las columnas que participan de un enlace.

### J.4.6: Regla de borrado

Leerla con la consulta de `/pb-maestro-detalle` MD.4.3.

> **En SQL Anywhere, que la consulta no devuelva filas significa `RESTRICT`**, no que no se haya podido
> determinar: el motor crea el trigger de sistema únicamente para `CASCADE`, `SET NULL` y `SET DEFAULT`.
> `RESTRICT` es además el comportamiento por omisión cuando la FK se declaró sin `ON DELETE`.

Sólo se usa para el reporte final y para explicarle al usuario qué va a pasar: el modelo bloquea el borrado de filas con descendencia **antes** de llegar a la
base (`FRW2691`), así que la regla de la FK actúa únicamente como red de seguridad.

Si la regla es `CASCADE`, mencionarlo: el usuario puede querer `ib_check_children_before_delete = False`
en algún nivel para aprovechar la cascada en vez de que el framework le bloquee el borrado.

---

## J.5: Estructura y datos de cada tabla

Por cada nivel, con las consultas de `/pb-maestro-detalle` MD.3.2 y MD.3.3:

- Columnas: nombre, tipo, ancho, escala, nullable, `pkey`, default.
- PK.
- Muestra de ~10 filas.
- **Volumen**: `SELECT COUNT(*) FROM <owner>.<tabla>`.

El volumen del **nivel 1** importa: es el único que se recupera sin filtrar. Si tiene muchas filas,
mencionarlo en el reporte. **No** usar `ii_maximum_number_of_retrieved_rows` para acotarlo: sobre SQL
Anywhere el framework inyecta `ROWNUM`, que es de Oracle.

---

## J.6: Columnas a mostrar por nivel

Cada nivel es un panel angosto. Con `N` niveles y una ventana de ~3400 PBU, el ancho útil de cada grilla
es aproximadamente:

```
ancho_grilla ≈ (3400 − 80 − 24×(N−1)) / N − 48
```

| Niveles | Ancho aprox. por grilla |
|---|---|
| 2 | ~1600 PBU |
| 3 | ~1040 PBU |
| 4 | ~770 PBU |
| 5 | ~600 PBU |

### Primero: las columnas que NO se pueden dejar afuera

**Antes de elegir por estética, resolver esto.** PowerBuilder arma el `INSERT` con las columnas que están
en el DataWindow y nada más. Una columna `NOT NULL` **sin default** que quede afuera hace que el alta
falle en tiempo de ejecución con violación de `NOT NULL` — y no se nota hasta que alguien intenta dar de
alta, porque la consulta y la edición andan perfecto.

Listarlas antes de decidir nada:

```sql
-- SQL Anywhere
SELECT c.column_name, d.domain_name, c.width
  FROM SYS.SYSTABLE t
  JOIN SYS.SYSCOLUMN c ON c.table_id = t.table_id
  JOIN SYS.SYSDOMAIN d ON d.domain_id = c.domain_id
 WHERE t.table_name = '<tabla>' AND USER_NAME(t.creator) = '<owner>'
   AND c.nulls = 'N' AND c."default" IS NULL
 ORDER BY c.column_id;
```

```sql
-- SQL Server
SELECT c.name, ty.name, c.max_length
  FROM sys.columns c
  JOIN sys.tables t ON t.object_id = c.object_id
  JOIN sys.types ty ON ty.user_type_id = c.user_type_id
 WHERE t.name = '<tabla>' AND c.is_nullable = 0 AND c.is_identity = 0
   AND NOT EXISTS (SELECT 1 FROM sys.default_constraints dc
                    WHERE dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id);
```

Todas las que devuelva **van sí o sí**, aunque no aporten nada visualmente y aunque hagan pasar de 5
columnas. Las únicas excepciones son las autogeneradas por la base (que se excluyen a propósito, ver
J.8.1) y las que el framework completa solo (las de enlace con el padre).

Si alguna es larga y no entra, dejarla **angosta pero presente**: es preferible una columna apretada a un
alta que no funciona.

### Después: el resto, por prioridad

Completar hasta **3 a 5 columnas** en total, en este orden:

1. Las columnas de enlace con el padre (van protegidas; se pueden omitir si el ancho aprieta, porque el
   framework las completa igual — no participan del problema anterior).
2. El resto de la PK — es lo que identifica la fila.
3. La columna descriptiva principal (nombre, descripción).
4. Una o dos columnas de estado o clasificación.

Proponer la selección al usuario y dejar ajustar. **No meter todas las columnas de la tabla**: no entran.

Repartir el ancho: código y flags angostos, la descripción se lleva el resto.

---

## J.7: Nombres de los objetos

| Objeto | Nombre |
|---|---|
| DW de cada nivel | `d_<tabla>_nivel.srd` |
| Ventana | `w_<nombre>_hierarchy.srw` |

`<nombre>` sale del dominio, no de la tabla raíz: para `geo_pais / geo_region / geo_ciudad` la ventana es
`w_geo_hierarchy`, no `w_geo_pais_hierarchy`. Proponerlo y dejar corregir.

Si en el proyecto ya hay un DataWindow de lista para esa tabla, **no reutilizarlo**: el de nivel tiene
otras reglas (sin `WHERE` propio, sin argumentos de recuperación, columnas de enlace incluidas). Generar
uno nuevo.

**Antes de escribir nada, verificar que ninguno exista.** Si existe, preguntar si sobrescribir (con backup
`.bak`) o cambiar el nombre.

---

## J.8: Generar el código

### J.8.0: Contrato del modelo jerárquico

Entender esto antes de escribir:

1. La ventana se abre **sin `nv_parms`**. `w_base::open` cae en `ib_auto_retrieve` (que `w_base` pone en
   `True`) y llama a `inv_dw_collection.of_retrieve(False)`.
2. `nv_dw_collection` recorre `idw_collection[]` **de 1 a N**. El orden del arreglo es el orden de la
   jerarquía, y eso resuelve dos cosas: al recuperar, cada nivel lee la fila activa del anterior (que ya
   quedó posicionado en su fila 1); al guardar, el padre se graba antes que el hijo, que es lo que
   necesita la clave foránea.
3. `w_base_hierarchy::ue_initialize` arma `idw_collection[]` solo, contando los `dw_level_N` que tienen
   `dataobject`. **Se cuentan desde el 1 y se corta en el primero vacío**: los niveles tienen que estar
   asignados en orden y sin huecos.
4. Cada nivel tiene `ib_auto_retrieve = False` y decide en `ue_retrieve` si sale a la base. Sin padre
   seleccionado no consulta: queda vacío.
5. El `WHERE` lo arma `of_build_parent_where()` con los nombres **calificados** (`dbName`) y literales
   ANSI, y lo inyecta `of_change_sql_where_clause("Add", ...)`.
6. `ue_insert_after` copia las columnas de enlace desde la fila activa del padre y vacía los niveles
   inferiores.
7. `ue_delete_before` bloquea el borrado si el nivel siguiente tiene filas.

### J.8.1: Los DataWindows de nivel

Uno por tabla. Reglas **obligatorias** — cada una rompe algo distinto si se ignora:

| Regla | Qué rompe si falta |
|---|---|
| **Sin argumentos de recuperación** | `ue_retrieve` no puede hacer `Retrieve()` y el nivel queda vacío siempre |
| **Sin `WHERE` propio en el SELECT** | Se mezcla con el `WHERE` del padre de forma impredecible |
| **Columnas clave marcadas `key=yes`** | El enlace automático no se deduce y el `UPDATE` no encuentra la fila |
| **Las columnas de enlace incluidas en el DataWindow** | El framework no tiene dónde escribir la clave del padre al insertar |
| **`ORDER BY` sólo sobre columnas del SELECT** | El DataWindow no valida en el painter |
| Actualizable (`update="<tabla>"`) | No hay CRUD |

Plantilla del bloque `table(...)`:

```
table(column=(type=<tipo> update=yes updatewhereclause=<yes|no> [key=yes] name=<col> dbname="<tabla>.<col>" [initial="<v>"] )
 ...
 retrieve="SELECT <tabla>.<col1>, ... FROM <tabla> ORDER BY <tabla>.<col> ASC" update="<tabla>" updatewhere=0 updatekeyinplace=yes )
```

Decisiones a tomar por DataWindow:

- **`updatewhere`**: usar `0` (sólo columnas clave) en tablas de catálogo con columnas `char`. El bloqueo
  optimista (`updatewhere=1`) genera falsos conflictos de concurrencia por diferencias de blancos al
  final. Si el usuario prefiere bloqueo optimista, `1`.
- **`tabsequence`**: `0` en las columnas de enlace (se protegen igual en tiempo de ejecución, pero
  dejarlas fuera del tab hace la grilla más usable) y en las autogeneradas; correlativo (10, 20, 30…) en
  el resto.
- **Columna autogenerada**: `update=no`, sin `key=yes`, y usar como clave del DataWindow la clave natural
  que tenga índice único. Si no hay clave natural, dejarla como `key=yes` y advertir en el reporte que la
  fila recién insertada no se puede volver a editar sin recuperar.
- **`edit.required=yes`** en las columnas `NOT NULL` sin default: el framework lee ese atributo y valida
  solo, sin código.
- **`initial="<v>"`** copiando el default de la base, para que el alta arranque con el mismo valor.

Fondo de columna: blanco (`16777215`) para editables, amarillo pálido (`14155775`) para protegidas.
Copiar el resto de los atributos (fuente, bordes, alturas de banda) de un `.srd` reciente **del mismo
proyecto**, no de esta skill.

### J.8.2: La ventana

Caso normal — todos los enlaces se deducen (J.4.4) — **sin una línea de código**:

```
forward
global type w_<nombre>_hierarchy from w_base_hierarchy
end type
end forward

global type w_<nombre>_hierarchy from w_base_hierarchy
integer width = 3406
integer height = 1712
string title = "<Título>"
end type
global w_<nombre>_hierarchy w_<nombre>_hierarchy

on w_<nombre>_hierarchy.create
call super::create
end on

on w_<nombre>_hierarchy.destroy
call super::destroy
end on

type dw_level_1 from w_base_hierarchy`dw_level_1 within w_<nombre>_hierarchy
string dataobject = "d_<tabla1>_nivel"
end type

type dw_level_2 from w_base_hierarchy`dw_level_2 within w_<nombre>_hierarchy
string dataobject = "d_<tabla2>_nivel"
end type

type gb_level_1 from w_base_hierarchy`gb_level_1 within w_<nombre>_hierarchy
string text = " <Título nivel 1> "
end type

type gb_level_2 from w_base_hierarchy`gb_level_2 within w_<nombre>_hierarchy
string text = " <Título nivel 2> "
end type
```

Un bloque `dw_level_N` y uno `gb_level_N` por nivel, **en orden y sin huecos**. Los niveles no usados no
se declaran: el ancestro los oculta solo.

El texto del groupbox es también el nombre que aparece en los mensajes (*"Debe seleccionar un registro en
'Países'…"*), así que tiene que ser un sustantivo legible, no el nombre de la tabla. **Con sus tildes**: es
texto que ve el usuario final, no un identificador.

### J.8.3: Cuando hace falta `of_set_link()`

Sólo si J.4.4 concluyó que algún enlace no se deduce:

```
event ue_initialize;call super::ue_initialize;
string ls_hijo[]
string ls_padre[]

ls_hijo[1]  = "<col_hijo_1>"
ls_padre[1] = "<col_padre_1>"
ls_hijo[2]  = "<col_hijo_2>"
ls_padre[2] = "<col_padre_2>"

dw_level_2.of_set_link( ls_hijo[], ls_padre[] )

end event
```

Un `of_set_link()` por nivel que lo necesite. Para una sola columna con el mismo nombre en ambos lados
alcanza `dw_level_2.of_set_link( "<col>" )`.

### J.8.4: Reglas de PowerScript en objetos exportados

- Declarar **todas** las variables locales al inicio del evento, antes de cualquier código ejecutable.
- No inicializar variables con expresiones en la línea de declaración.
- El cuerpo arranca en la misma línea que el `event ...;` tras `call super::...;`.
- Reusar los arreglos locales por nivel no sirve: declarar un par de arreglos por cada `of_set_link()` o
  reasignarlos completos entre llamadas.

---

## J.9: Normalizar el formato de los archivos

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

## J.10: Verificar el SQL contra la base de datos

**No dar por bueno un DataWindow sin haber corrido su SQL.** Acá hay que verificar dos cosas distintas: el
`SELECT` de cada nivel y el `WHERE` que el framework le va a inyectar.

1. **El `SELECT` de cada nivel tal cual queda en el `.srd`**, sin filtro. Debe ser válido y traer filas.
   Confirma de paso que el `ORDER BY` no referencia columnas fuera del `SELECT`.

2. **El `SELECT` de cada nivel hijo con el `WHERE` del padre**, imitando `of_build_parent_where()` — nombres
   calificados y literales ANSI:

   ```sql
   SELECT <cols> FROM <tabla_hija>
    WHERE <tabla_hija>.<col_1> = '<valor real del padre>'
      AND <tabla_hija>.<col_2> = '<valor real del padre>'
    ORDER BY <...>;
   ```

   Usar valores **reales** tomados de la muestra de J.5, y elegir un padre que sí tenga hijos para que el
   resultado sea distinto de cero. Un 0 acá significa que el enlace está mal.

3. **Un padre sin hijos**, para confirmar que devuelve 0 filas y no un error.

4. **La cadena completa**, encadenando los valores nivel a nivel, para comprobar que el filtro compuesto
   del nivel 3 en adelante (que arrastra columnas del abuelo) funciona.

5. Si alguna columna de enlace es de tipo carácter y los datos pueden contener comilla simple, verificar
   el escape:
   ```sql
   SELECT <col> FROM <tabla> WHERE <col> = 'O''Higgins';
   ```

**No ejecutar INSERT/UPDATE/DELETE de prueba** sin permiso explícito del usuario.

---

## J.11: Registrar la ventana en el menú MDI

La ventana generada **sí** va al menú: es su punto de entrada.

Preguntar con AskUserQuestion si agregarla. Localizar el `.srm` del frame MDI buscando `gnv_windows.of_open(`.

Un menú PB exportado requiere tocar **cinco lugares**; omitir cualquiera rompe la compilación:

1. Bloque `forward`: declaración del ítem, más la redeclaración del título con su ítem adentro
2. `global type m_mdi from menu` (o el título correspondiente): agregar `m_<nuevo> m_<nuevo>`.
   **Ojo:** ese bloque aparece **dos veces** en el archivo (dentro del `forward` y fuera); hay que
   modificar los dos
3. `on <padre>.create`: `this.m_<nuevo>=create m_<nuevo>` y `this.Item[UpperBound(this.Item)+1]=this.m_<nuevo>`
4. `on <padre>.destroy`: `destroy(this.m_<nuevo>)`
5. Al final: los bloques `type ... end type`, `on ....create` (con **todas** las propiedades de estilo
   copiadas de un ítem hermano del mismo menú), `on ....destroy` y el `event clicked` con
   `gnv_windows.of_open( "w_<nombre>_hierarchy", "<nombre>_hierarchy" )`

Al parchear con un script, usar anclas que **incluyan una línea del cuerpo** (por ejemplo
`... end type\n\non m_reports.create`) para no confundir la declaración del `forward` con la del cuerpo, y
**afirmar la cantidad de coincidencias antes de reemplazar**. Un reemplazo en el lugar equivocado deja el
menú roto de una forma difícil de leer.

Íconos: reutilizar el `toolbaritemname` / `menuimage` de un ítem hermano, o recursos stock de PB
(`custom001!`…`custom120!`). **No** copiar rutas absolutas tipo `C:\pb11.5\Icons\...`.

---

## J.12: Compilar

**Este paso sí se puede hacer desde la línea de comandos**, incluso en proyectos con formato
PBL-directorio. Pasarle el **`.pbsln`**, no el `.pbproj`:

```powershell
& 'C:\Program Files (x86)\Appeon\PowerBuilder 25.0\pbautobuild250.exe' /pbc /f /c '<ruta>\<solucion>.pbsln'
```

- Requiere que PowerBuilder **no esté corriendo** sobre el mismo workspace (`Get-Process PB250,PBCC`).
- La salida viene en UTF-16 con nulos intercalados: limpiarla con ``-replace "`0",''`` antes de filtrar.
- Éxito = `EXIT 0` y última línea `Bye (-_-)`.
- Error = `EXIT -11` y líneas `[Error] <ruta>(línea,col): ... Error C####: ...`.

Verificar además que se generaron los binarios de los objetos nuevos: un objeto con error **no** genera
binario.

```
build\<app>\obj\<libreria>.pbl\<objeto>.win    ventanas
build\<app>\obj\<libreria>.pbl\<objeto>.dwo    DataWindows
```

Si hay errores de compilación, **corregirlos y volver a compilar** antes de pasar al reporte. No entregar
objetos que no compilan.

---

## J.13: Reporte final

### Jerarquía detectada
Tabla por nivel (owner, PK, cantidad de filas) y, para cada par, el mapeo de columnas del enlace, diciendo
**si salió del catálogo o lo dio el usuario**. Si se descubrió la cadena por FK, decirlo.

### Objetos creados
Tabla con: archivo, tipo, ancestro/dataobject, columnas incluidas.

### Enlaces
Por nivel: pares `(col_hijo, col_padre)`, si se deduce automáticamente o lleva `of_set_link()`, y si alguna
columna de enlace es autogenerada.

### Verificaciones ejecutadas
Conexión y versión del motor; las consultas de J.10 con su resultado (filas devueltas por cada una);
existencia de `FRW2690`/`FRW2691`; formato de archivo confirmado (codificación + fin de línea); resultado
de la compilación con el exit code y los binarios generados.

### Lo que NO se pudo verificar
Ser explícito. Como mínimo:
> La ventana no fue ejecutada: se verificó que compila y que el SQL de filtrado devuelve lo correcto, pero
> el comportamiento visual (reparto de ancho de los paneles, refresco al hacer clic, mensajes) no se
> observó en pantalla.

### Pasos manuales pendientes
1. Abrir el workspace en el IDE y verificar que los objetos aparecen en la PBL destino
2. Abrir la ventana desde el menú y confirmar que los paneles se reparten el ancho
3. **Cascada**: moverse en el nivel 1 y confirmar que los niveles inferiores se refiltran; repetir desde
   el nivel 2
4. **Alta en un nivel hijo**: verificar que las columnas de enlace vienen completas y protegidas
5. **Alta sin padre seleccionado**: debe aparecer `FRW2690`
6. **Borrado de una fila con descendencia**: debe aparecer `FRW2691`
7. **Guardado**: dar de alta un padre y un hijo en la misma pantalla y guardar; confirmar que el padre se
   graba primero
8. Redimensionar la ventana y confirmar que los paneles acompañan

### Notas para el usuario
Mencionar los comportamientos propios del modelo, para que no se reporten como errores:
- **Al insertar en un nivel, los inferiores se vacían.** La fila nueva todavía no existe en la base, así
  que no puede tener descendencia. Si había cambios sin guardar ahí abajo, primero se ofrece guardarlos.
- **Cambiar la clave de un padre que ya tiene hijos lo rechaza la base.** El framework protege las columnas
  de enlace en el hijo, no la clave propia del padre.
- **El control de descendencia antes de borrar sólo cubre la fila activa.** Borrar otras filas queda a
  cargo de la clave foránea.
