# Skill: PowerBuilder - FaceLift (Estandarización Visual)

Estandarización visual y migración de proyectos PowerBuilder 2022 en adelante. Guía al usuario paso a paso para unificar el look & feel de ventanas, controles, DataWindows y reportes.

Ejecutar los pasos en orden estricto. No saltar pasos.

---

## Despacho interno

Este skill se invoca como `/pb-facelift`. Acepta un argumento opcional (case insensitive):

| Argumento | Acción |
|---|---|
| *(sin argumento)* | Ejecutar el flujo **FaceLift** completo (Paso 1 → Sección A → B → C) |
| `estandar` | Solo ajustar estándares + generar mock |
| `mock` | Solo generar mock HTML |

---

## Argumento especial: `estandar`

Si el skill se invoca como `/pb-facelift estandar`, NO ejecutar el flujo FaceLift completo. En su lugar:

1. Ejecutar únicamente el **paso A.1** (Revisar estándares visuales actuales) — leer los estándares, mostrarlos al usuario, preguntar si quiere modificar colores, tipografía o dimensiones, y si cambia algo actualizar `ESTANDARES_POWERBUILDER_2022.md` y `nvo_design_standards.sru`.
2. Al terminar A.1, ejecutar automáticamente el **flujo mock completo** (MOCK.1 → MOCK.4) para generar el HTML con los estándares actualizados y abrirlo en el navegador.

Esto permite al usuario ajustar estándares y ver el resultado visual inmediatamente sin ejecutar el flujo FaceLift.

---

## Argumento especial: `mock`

Si el skill se invoca como `/pb-facelift mock`, NO ejecutar el flujo FaceLift. En su lugar, generar un mock visual HTML.

### Paso MOCK.1: Leer estándares y estructura de datos

Leer `ESTANDARES_POWERBUILDER_2022.md` y `nvo_design_standards.sru` para obtener los valores vigentes:
- Paleta de colores (primary, secondary, success, danger, warning, info, light, dark, background, text_primary, text_secondary)
- Tipografía (fuente, tamaños)
- Dimensiones (campos, botones, espaciado)

Leer `database.md` del proyecto para obtener la estructura de datos real. Usar las tablas y columnas definidas ahí para:
- Generar los formularios de ejemplo con los campos reales de cada tabla
- Poblar la grilla/datawindow con datos de ejemplo coherentes con los tipos de dato
- Crear una ventana de ejemplo por cada tabla principal (ULCustomer, ULEmployee, ULProduct, ULOrder)
- Si `database.md` no existe, usar datos genéricos de ejemplo

### Paso MOCK.2: Preguntar tipo de menú

Preguntar al usuario usando AskUserQuestion:

- "¿Qué tipo de menú deseas para el mock?"
- Opciones:
  - "Menú clásico" — barra de menú tradicional con File, Edit, View, etc. estilo MDI de PowerBuilder
  - "Menú tipo Ribbon" — barra estilo Office con tabs, grupos y botones con íconos

### Paso MOCK.3: Generar archivo HTML

Crear un archivo `mock_powerbuilder.html` en la carpeta del proyecto con una página HTML autocontenida (sin dependencias externas) que muestre:

#### Estructura de la página:

1. **Barra de título** de la ventana simulando el frame de PowerBuilder con el título de la aplicación

2. **Menú** según lo seleccionado:
   - **Clásico:** barra con ítems `Archivo | Edición | Ver | Herramientas | Ayuda`, cada uno con un dropdown al hacer hover que muestre subítems típicos (Nuevo, Abrir, Guardar, Salir, etc.)
   - **Ribbon:** barra con tabs (`Inicio`, `Datos`, `Reportes`, `Configuración`), cada tab con grupos de botones con íconos unicode/emoji (ej: 💾 Guardar, 🖨️ Imprimir, 🔍 Buscar). El tab activo muestra su contenido, los demás se ocultan.

3. **Formularios basados en `database.md`** — generar una ventana de ejemplo por cada tabla principal del esquema. Cada formulario incluye:
   - Título con estilo `title` mostrando el nombre de la tabla (ej: "Gestión de Clientes - ULCustomer")
   - Labels con estilo `header` para cada columna de la tabla
   - Campos según el tipo de dato de la columna:
     - `VARCHAR` → `singlelineedit` con ancho proporcional al largo del VARCHAR
     - `INTEGER` → `editmask` con máscara numérica
     - `TIMESTAMP` → `editmask` con máscara de fecha/hora
     - `CHAR(1)` → `dropdownlistbox` o `editmask` de 1 carácter
     - Campos largos o `notes` → `multilineedit`
   - Indicador visual en campos NOT NULL (requeridos)
   - Botones:
     - "Guardar" con estilo `primary`
     - "Eliminar" con estilo `danger`
     - "Cancelar" con estilo `cancel`
     - "Exportar" con estilo `success`
   - Un `datawindow` simulado como tabla/grilla con las columnas de la tabla, headers estilizados y 5-8 filas de datos de ejemplo coherentes con los tipos de dato
   - Navegación entre formularios: tabs o sidebar con las tablas disponibles (ULCustomer, ULEmployee, ULProduct, ULOrder)

4. **Panel lateral de referencia** que muestre:
   - La paleta de colores completa como swatches (cuadrados de color con nombre, RGB y Hex)
   - Muestra de tipografía con cada tamaño (base, small, large, title, header)
   - Muestra de cada tipo de botón (primary, secondary, success, danger, warning, cancel)

#### Reglas del HTML:

- **CSS inline o en `<style>`** — sin archivos externos, sin CDN
- Usar los valores exactos de colores, fuentes y dimensiones del estándar vigente
- Simular el look de PowerBuilder: bordes sunken (inset) en campos, botones con aspecto 3D sutil
- Los modales de ejemplo (si se incluyen) NO deben cerrarse al hacer clic en el overlay
- Responsive no es necesario — simular resolución desktop fija (~1024x768)
- Incluir un `<title>` con "Mock PowerBuilder - Estándares Visuales"
- Agregar un footer con "Generado por /pb-facelift mock — {fecha actual}"

### Paso MOCK.4: Abrir el mock

Informar al usuario la ruta del archivo generado y sugerir abrirlo en el navegador.

Si es posible, ejecutar:
```
start mock_powerbuilder.html
```

---
---

# Flujo FaceLift

> Se ejecuta cuando el skill se invoca como `/pb-facelift` sin argumento (case insensitive).
> Ejecuta la estandarización visual completa: Windows → DataWindows CRUD → Reportes.

---

## Paso 1: Seleccionar tipo de objetos a trabajar

Preguntar al usuario usando AskUserQuestion:

- "¿Qué tipo de objetos deseas estandarizar?"
- Opciones:
  - "Windows (ventanas / formularios)"
  - "DataWindows (CRUD)"
  - "Reportes"
  (multiSelect: true)

Según la selección, ejecutar la sección correspondiente:
- Si selecciona **Windows** → ir a **Sección A: Windows**
- Si selecciona **DataWindows (CRUD)** → ir a **Sección B: DataWindows**
- Si selecciona **Reportes** → ir a **Sección C: Reportes**

Si selecciona múltiples tipos, ejecutar cada sección en orden (A → B → C).

**Guardar la selección del usuario** para controlar las transiciones entre secciones (A.8 → B.1 y B.4 → C.1 solo si el usuario seleccionó esos tipos).

---

## Paso 2: Tipo de menú

Preguntar al usuario usando AskUserQuestion:

- "¿Qué tipo de menú utilizan o desean utilizar en la aplicación?"
- Opciones:
  - "Menú clásico (barra tradicional)" — menú estándar de PB con ítems de texto (Archivo, Edición, Ver, etc.), compatible con todas las versiones de PowerBuilder
  - "Menú tipo Ribbon" — barra estilo Office con tabs, grupos y botones con íconos. Disponible a partir de PowerBuilder 2017 R3

### Si el usuario elige Ribbon:

Mostrar un **WARNING** informativo:

> ⚠️ **NOTA:** El menú tipo Ribbon (RibbonBar) está disponible a partir de **PowerBuilder 2017 R3**. Si tu proyecto usa una versión anterior (PB 12.x o inferior), el Ribbon NO será compatible. PB 2022 y superior lo soportan nativamente.

Preguntar confirmación:
- "¿Tu versión de PowerBuilder soporta RibbonBar (PB 2017 R3 o superior)?"
- Opciones:
  - "Sí, usar Ribbon"
  - "No, cambiar a menú clásico"

### Aplicar según selección:

#### Menú clásico:
Al procesar los `.srw` en la Sección A, buscar los menús asociados a las ventanas (propiedad `MenuName` en el bloque `global type` de la ventana) y aplicar estándares al menú correspondiente (archivos `.srm`):

- `BackColor` del menú → `il_color_background`
- `TextColor` del menú → `il_color_text_primary`
- Font del menú → `is_font_name`, `ii_font_size_base`
- Items del menú: respetar estructura existente, solo cambiar colores y fuentes

#### Menú Ribbon (PB 2017 R3+):
**Paso clave para MDI Frame con Ribbon (PB 2019+):**

Al procesar ventanas MDI Frame (tipo `mdihelp!` o `mdi!`), verificar que el frame esté configurado para usar Ribbon:

1. **Buscar** si la ventana tiene un control `ribbonbar` declarado (ej: `type mdirbb_1 from ribbonbar within w_xxx`)
2. **Si existe el control ribbonbar**, la propiedad `MenuName` del frame **debe estar vacía o removida** — si existe un `MenuName` con un menú tradicional, PB usará el menú tradicional e ignorará el Ribbon
3. **Si no existe el control ribbonbar**, agregarlo en los bloques `forward` y en el `on create` del frame
4. **Informar al usuario** que debe configurar el contenido del Ribbon (tabs, groups, buttons) desde el IDE de PB — el Ribbon se configura visualmente, no es práctico generarlo desde el .srw exportado

Al aplicar estándares sobre el control ribbonbar:

- `RibbonBar.BackColor` → `il_color_primary`
- `RibbonBar.TextColor` → blanco (long `16777215`)
- Tab activo → `il_color_background` con texto `il_color_text_primary`
- Grupos → borde `il_color_border`
- Botones del ribbon → mismos estilos que `u_cb` (primary, secondary, etc.)
- Font → `is_font_name`, `ii_font_size_small` para labels de botones

Guardar la selección de menú para usarla en las secciones siguientes.

---
---

# Sección A: Windows (ventanas / formularios)

---

## A.0: Importar ancestros en el proyecto

**Antes de comenzar cualquier modificación**, recordar al usuario que debe importar los objetos ancestros en su proyecto PowerBuilder. Mostrar la lista completa:

> **Antes de continuar, asegurate de haber importado los siguientes archivos `.sru` / `.srw` en una PBL de tu proyecto PowerBuilder:**
>
> 1. `nvo_design_standards.sru` — Objeto NVO centralizado de estándares visuales
> 2. `w_std_window.srw` — Ventana ancestro estándar
> 3. `u_cb.sru` — Ancestro de CommandButton
> 4. `u_dw.sru` — Ancestro de DataWindow
> 5. `u_st.sru` — Ancestro de StaticText
> 6. `u_em.sru` — Ancestro de EditMask
> 7. `u_sle.sru` — Ancestro de SingleLineEdit
> 8. `u_ddlb.sru` — Ancestro de DropDownListBox
> 9. `u_mle.sru` — Ancestro de MultiLineEdit
>
> Sin estos ancestros importados, las ventanas modificadas no compilarán correctamente.

Preguntar al usuario usando AskUserQuestion:
- "¿Ya importaste todos los ancestros listados en tu proyecto PowerBuilder?"
- Opciones:
  - "Sí, ya están importados" — continuar con A.1
  - "No, necesito importarlos primero" — pausar y esperar a que el usuario confirme que terminó

**No continuar con A.1 hasta que el usuario confirme que los ancestros fueron importados.**

---

## A.1: Revisar estándares visuales actuales

Leer el archivo `ESTANDARES_POWERBUILDER_2022.md` que se encuentra en la carpeta del proyecto actual (`$ARGUMENTS` si se proporcionó, o el directorio de trabajo actual).

Si no existe el archivo, usar como referencia base la plantilla que viene con el plugin en `${CLAUDE_PLUGIN_ROOT}/assets/ESTANDARES_POWERBUILDER_2022.md` y copiarla al proyecto actual antes de modificarla.

Presentar al usuario los estándares actuales en formato resumido:

### Mostrar al usuario:

**Paleta de colores actual:**
- Primary: mostrar RGB y Hex
- Success: mostrar RGB y Hex
- Warning: mostrar RGB y Hex  
- Danger: mostrar RGB y Hex
- (y cualquier otro color definido)

**Tipografía:**
- Fuente principal y tamaños

**Dimensiones:**
- Campos, botones, espaciado

**3DLook:**
- Activo: Sí/No (controla `BorderStyle=StyleLowered!` en design-time para SingleLineEdit, EditMask y MultiLineEdit)

Preguntar al usuario usando AskUserQuestion:
- "¿Los estándares visuales actuales están correctos o deseas modificar algo?" con opciones:
  - "Están correctos, continuar"
  - "Quiero modificar colores"
  - "Quiero modificar tipografía"
  - "Quiero modificar dimensiones y 3DLook"
  (multiSelect: true)

### Si el usuario quiere modificar:

- Para **colores**: preguntar qué color cambiar y cuál es el nuevo valor RGB. Validar formato RGB(r,g,b).
- Para **tipografía**: preguntar nueva fuente y/o tamaños.
- Para **dimensiones y 3DLook**: preguntar qué dimensión cambiar y el nuevo valor. Además preguntar si desea activar o desactivar 3DLook con opciones: "Sí (activar)" / "No (desactivar)". 3DLook controla si se aplica `BorderStyle=StyleLowered!` (design-time) a SingleLineEdit, EditMask, MultiLineEdit. DropDownListBox no tiene propiedad BorderStyle en PB. No se aplica a StaticText, GroupBox, Picture, DataWindow ni controles de solo visualización.

Después de cada cambio, **actualizar el archivo ESTANDARES_POWERBUILDER_2022.md** con los nuevos valores usando Edit.

También actualizar el archivo `nvo_design_standards.sru` con los nuevos valores en las variables correspondientes (il_color_primary, is_font_name, ii_field_height, ib_3dlook, etc.).

---

## A.2: Pedir la carpeta de archivos SRW

Preguntar al usuario usando AskUserQuestion:
- "¿En qué carpeta se encuentran los archivos .srw (ventanas exportadas de PowerBuilder)?"
- Opciones:
  - "En la carpeta actual del proyecto"
  - "En otra carpeta (especificar)"

Si elige otra carpeta, pedirle que la ingrese.

Validar que la carpeta existe y que contiene archivos `.srw`. Si no hay archivos .srw, informar al usuario y preguntar si la extensión es diferente (algunos proyectos usan .srw, otros exportan como .srd, .srm, etc.).

---

## A.3: Analizar ventanas existentes

Buscar todos los archivos `.srw` en la carpeta indicada (y subcarpetas).

Para cada archivo .srw, buscar el patrón de herencia. En PowerBuilder, las ventanas exportadas tienen esta estructura:

```
global type w_nombre_ventana from window
```

o también puede aparecer como:

```
global type w_nombre_ventana from w_otra_ventana
```

Clasificar las ventanas en dos grupos:
1. **Heredan directamente de `window`** - estas son candidatas a migrar a `w_std_window`
2. **Heredan de otra ventana** - estas ya tienen un padre personalizado, reportarlas pero no modificarlas automáticamente

Mostrar al usuario un resumen:
- Total de archivos .srw encontrados
- Cantidad que heredan de `window` (candidatas a migrar)
- Cantidad que heredan de otra ventana (no se tocan)
- Listar los nombres de las ventanas candidatas

Preguntar al usuario:
- "¿Deseas migrar todas las ventanas que heredan de `window` a `w_std_window`?"
- Opciones:
  - "Sí, migrar todas"
  - "Quiero seleccionar cuáles migrar"
  - "No, cancelar"

---

## A.4: Ejecutar la migración de ventanas

Para cada ventana candidata confirmada:

1. **Hacer backup** del archivo original: copiar `{nombre}.srw` a `{nombre}.srw.bak` antes de modificar
2. **Leer** el archivo .srw completo
3. **Verificar** que el archivo tiene header válido `$PBExportHeader$` en la primera línea. Si no lo tiene, **no modificar** e informar al usuario que el archivo puede estar corrupto.
4. **Reemplazar** las ocurrencias del patrón de herencia:
   - En el bloque `forward`: `global type w_xxx from window` → `global type w_xxx from w_std_window`
   - En la declaración `global type` (fuera de forward): `from window` → `from w_std_window`
5. **Verificar** que el evento `open` contenga `call super::open;`. Si existe el evento `open` pero NO tiene `call super::open`, **agregarlo** como primera línea del evento (antes de cualquier código existente). Si no existe el evento `open`, **crear** uno mínimo:
   ```
   event open;call super::open;
   end event
   ```
   **Ubicación del bloque nuevo:** insertarlo después de los bloques de declaración y antes de los bloques `type` de controles individuales. La estructura de un .srw exportado es:
   ```
   $PBExportHeader$...
   forward
   global type w_xxx from w_std_window
   ...
   end forward
   global type w_xxx from w_std_window
   ...
   end type
   global w_xxx w_xxx
   forward prototypes           ← puede existir o no
   ...
   end prototypes
   type variables               ← puede existir o no
   ...
   end variables
                                ← INSERTAR event open AQUÍ
   type st_xxx from u_st ...   ← antes de los bloques type de controles
   ```
   Regla: insertar DESPUÉS del último de estos bloques (en orden): `type variables...end variables` > `forward prototypes...end prototypes` > `global w_xxx w_xxx`. ANTES del primer bloque `type ... from ... within`.
   **NO agregar** llamada a `of_apply_standard_style()` — `w_std_window` ya la ejecuta automáticamente en su propio evento `open` vía `of_init()`, que se invoca por herencia con `call super::open`.
6. **Backup existente:** si ya existe `{nombre}.srw.bak`, renombrar a `{nombre}.srw.bak.{N}` donde N es un número incremental, para no perder backups previos.
7. **Guardar** el archivo modificado

### Importante - Patrones a buscar y reemplazar:

En el bloque `forward`:
```
global type w_xxx from window
```
Cambiar a:
```
global type w_xxx from w_std_window
```

En la declaración `global type` (fuera de forward):
```
global type w_xxx from window
```
Cambiar a:
```
global type w_xxx from w_std_window
```

NO modificar líneas que ya hereden de otro objeto que no sea `window` (por ejemplo, si hereda de `w_master`, dejarlo como está).

---

## A.4b: Migración de User Objects visuales (.sru)

Después de la migración de ventanas, buscar archivos `.sru` en la misma carpeta (y subcarpetas) que contengan User Objects visuales heredando de controles nativos.

### Detección:

Buscar en cada archivo `.sru` el patrón de herencia en el bloque `global type`:

```
global type u_xxx from commandbutton
global type u_xxx from datawindow
global type u_xxx from statictext
global type u_xxx from singlelineedit
global type u_xxx from editmask
global type u_xxx from dropdownlistbox
global type u_xxx from multilineedit
```

**NO incluir** los ancestros propios del skill (`u_cb`, `u_dw`, `u_st`, `u_em`, `u_sle`, `u_ddlb`, `u_mle`) — estos ya son los ancestros base.

**NO incluir** objetos que ya hereden de uno de nuestros ancestros (`from u_cb`, `from u_dw`, etc.).

Clasificar en dos grupos:
1. **Heredan de un control nativo** — candidatos a migrar
2. **Heredan de otro User Object o de nuestros ancestros** — no tocar

### Presentación al usuario:

Mostrar resumen:
- Total de archivos .sru con UO visuales encontrados
- Cantidad que heredan de control nativo (candidatos)
- Cantidad que ya heredan de otro UO (no se tocan)
- Listar cada UO candidato con su herencia actual y la herencia propuesta

Ejemplo:
| User Object | Hereda de | Propuesta |
|---|---|---|
| `u_dwstandard` | `datawindow` | `u_dw` |
| `u_custom_button` | `commandbutton` | `u_cb` |
| `u_search_field` | `singlelineedit` | `u_sle` |

Preguntar al usuario usando AskUserQuestion:
- "¿Deseas migrar los User Objects visuales a la nueva jerarquía de ancestros?"
- Opciones:
  - "Sí, migrar todos"
  - "Quiero seleccionar cuáles migrar"
  - "No, dejar como están"

### Si el usuario acepta:

Para cada UO candidato confirmado:

1. **Hacer backup** del archivo `.sru` → `.sru.bak`
2. **Reemplazar** la herencia usando el mismo mapeo de controles:
   - `from commandbutton` → `from u_cb`
   - `from datawindow` → `from u_dw`
   - `from statictext` → `from u_st`
   - `from editmask` → `from u_em`
   - `from singlelineedit` → `from u_sle`
   - `from dropdownlistbox` → `from u_ddlb`
   - `from multilineedit` → `from u_mle`
3. **Reemplazar** en AMBOS bloques: `forward` y `global type`
4. **Verificar** que el `event constructor` tenga `call super::constructor;` si necesita heredar la inicialización del ancestro. Si no existe, agregarlo.
5. **Guardar** con CRLF + ANSI

**Importante — Cadena de herencia:** Si el proyecto tiene una jerarquía existente donde otras ventanas o UOs heredan del UO migrado, la migración es transparente: al cambiar `u_dwstandard from datawindow` → `u_dwstandard from u_dw`, todos los objetos que hereden de `u_dwstandard` automáticamente heredan los estándares vía `u_dw`.

Mostrar al usuario un resumen de cuántos UOs se migraron y de qué tipo.

---

## A.5: Migración de controles a ancestros

Después de la migración de ventanas y User Objects (o si se omitieron), preguntar al usuario usando AskUserQuestion:

- "¿Deseas reemplazar los controles nativos por los ancestros estandarizados en los archivos .srw?"
- Opciones:
  - "Sí, reemplazar controles"
  - "No, dejar los controles nativos"

### Si el usuario acepta:

Buscar en cada archivo .srw las declaraciones de controles nativos y reemplazarlas por el ancestro correspondiente.

**Mapeo de controles:**

| Control nativo | Ancestro | Descripción |
|---|---|---|
| `commandbutton` | `u_cb` | Botones con estilos primary/secondary/success/danger/warning/cancel |
| `datawindow` | `u_dw` | DataWindows con estilos de header, readonly y clear |
| `statictext` | `u_st` | Etiquetas con estilos title/header/subtitle/base/small |
| `editmask` | `u_em` | EditMask con tamaños y validación visual de requerido |
| `singlelineedit` | `u_sle` | SingleLineEdit con tamaños y validación visual de requerido |
| `dropdownlistbox` | `u_ddlb` | DropDownListBox con estilos estándar |
| `multilineedit` | `u_mle` | MultiLineEdit con estilos y validación visual de requerido |

**Patrón a buscar y reemplazar en cada .srw:**

En archivos .srw exportados, los controles se declaran con el formato `type ... from ... within ...`. Buscar en bloques `forward`, `global type` y en los bloques `type ... end type` de cada control:

```
type cb_xxx from commandbutton within w_xxx
```
Cambiar a:
```
type cb_xxx from u_cb within w_xxx
```

Y de la misma forma para todos los controles del mapeo:
- `from commandbutton within` → `from u_cb within`
- `from datawindow within` → `from u_dw within`
- `from statictext within` → `from u_st within`
- `from editmask within` → `from u_em within`
- `from singlelineedit within` → `from u_sle within`
- `from dropdownlistbox within` → `from u_ddlb within`
- `from multilineedit within` → `from u_mle within`

**NO reemplazar** si el control ya hereda de otro ancestro personalizado (por ejemplo, si dice `from u_cb_custom within`, dejarlo).

Mostrar al usuario un resumen de cuántos controles de cada tipo se reemplazaron por archivo.

---

## A.6: Aplicar estándares directamente sobre los objetos

Después de los pasos anteriores, preguntar al usuario usando AskUserQuestion:

- "¿Deseas aplicar los estándares visuales directamente sobre las propiedades de los controles en los .srw?"
- Opciones:
  - "Sí, aplicar estándares ahora"
  - "No, los ancestros ya lo hacen en runtime"

### Si el usuario acepta:

Leer los valores vigentes desde `nvo_design_standards.sru` (las variables `il_color_*`, `is_font_*`, `ii_font_size_*`, `ii_field_*`, `ii_button_*`, `ib_3dlook`).

Para cada archivo .srw ya procesado, buscar los bloques `type ... end type` de cada control y modificar sus propiedades inline según el tipo de control:

#### Para commandbutton / u_cb:
Buscar bloques como:
```
type cb_xxx from u_cb within w_xxx
int X=...
int Y=...
int Width=...
int Height=...
int TabOrder=...
string Text="..."
...
end type
```

Aplicar dentro del bloque:
- `int Height={ii_button_height}` (valor PBU del estándar, ej: 112)
- `string FaceName="{is_font_name}"` (ej: "Segoe UI")
- `int TextSize=-{ii_font_size_base}` (negativo del tamaño en puntos, ej: 10pt → -10. SIN comillas, es int)
- `int Weight=700`

Para `BackColor` y `TextColor` de cada botón, **inferir el estilo a partir del nombre del control**:

| Patrón de nombre del control | Estilo | BackColor | TextColor |
|---|---|---|---|
| `cb_guardar`, `cb_save`, `cb_ok`, `cb_aceptar`, `cb_confirmar` | primary | `il_color_primary` | blanco (16777215) |
| `cb_eliminar`, `cb_delete`, `cb_borrar`, `cb_remove` | danger | `il_color_danger` | blanco (16777215) |
| `cb_cancelar`, `cb_cancel`, `cb_cerrar`, `cb_salir`, `cb_close` | cancel | `il_color_light` | `il_color_text_primary` |
| `cb_exportar`, `cb_export`, `cb_imprimir`, `cb_print` | success | `il_color_success` | blanco (16777215) |
| Cualquier otro `cb_*` | secondary | `il_color_secondary` | blanco (16777215) |

Si no existe la propiedad dentro del bloque, agregarla antes del `end type`.

#### Para singlelineedit / u_sle:
Aplicar:
- `int Height={ii_field_height}` (valor PBU, ej: 88)
- `string FaceName="{is_font_name}"`
- `int TextSize=-{ii_font_size_base}` (SIN comillas, ej: -40)
- `long BackColor={il_color_background}` (ej: 16777215)
- `long TextColor={il_color_text_primary}` (ej: 2696481)
- `BorderStyle BorderStyle=StyleLowered!` (si `ib_3dlook = true`) o `BorderStyle BorderStyle=StyleBox!` (si `ib_3dlook = false`)

#### Para editmask / u_em:
Mismas propiedades que singlelineedit (misma lógica de BorderStyle).

#### Para statictext / u_st:
Aplicar:
- `string FaceName="{is_font_name}"`
- `int TextSize=-{ii_font_size_base}` (SIN comillas, ej: -40)
- `long TextColor={il_color_text_primary}`
- `long BackColor={67108864}` (transparente en PB)
- **NO aplicar 3DLook** (control de solo visualización)

#### Para datawindow / u_dw:
Aplicar:
- `long BackColor={il_color_background}`

**Nota sobre DataWindow:** NO aplicar `3DLook`, `Border3D` ni `BackColor` como propiedades de design-time ni de runtime en el control DataWindow del .srw. El aspecto visual del DataWindow se controla internamente vía `.Object.DataWindow.Color` en código o directamente en el archivo .srd.

#### Para dropdownlistbox / u_ddlb:
Aplicar:
- `int Height={ii_field_height}` (valor PBU, ej: 88)
- `string FaceName="{is_font_name}"`
- `int TextSize=-{ii_font_size_base}`
- `long BackColor={il_color_background}`
- `long TextColor={il_color_text_primary}`
- **NO aplicar `BorderStyle`** — DropDownListBox no tiene esta propiedad en PB; su aspecto visual incluye el botón desplegable y no es configurable vía BorderStyle

#### Para multilineedit / u_mle:
Aplicar:
- `int Height={ii_field_height_tall}` (valor PBU para campo tall)
- `string FaceName="{is_font_name}"`
- `int TextSize=-{ii_font_size_base}`
- `long BackColor={il_color_background}`
- `long TextColor={il_color_text_primary}`
- `BorderStyle BorderStyle=StyleLowered!` (si `ib_3dlook = true`) o `StyleBox!` (si false)

#### Para listbox, treeview, listview, tab (si existen):
No tienen propiedad `3DLook` ni `Border3D` en la exportación .srw. Aplicar `BorderStyle` solo si el control lo soporta.

#### Para la ventana misma (w_xxx):
Buscar el bloque principal:
```
global type w_xxx from w_std_window
int X=...
int Y=...
int Width=...
int Height=...
...
end type
```

Aplicar:
- `long BackColor={il_color_background}`

**NO aplicar `TextColor` a la ventana** — `window` no tiene esta propiedad en PB.

### Reglas de modificación:

1. **Si la propiedad ya existe** en el bloque del control, reemplazar su valor con el del estándar.
2. **Si la propiedad no existe**, agregarla en una línea nueva antes del `end type` del bloque.
3. **No tocar** propiedades de posición (`X`, `Y`) ni `Width` de los controles (el layout lo decide el desarrollador).
4. **No tocar** `TabOrder`, `Tag`, `Text`, ni propiedades funcionales.
5. **Convertir colores RGB a long** para PB: usar la fórmula `R + (G * 256) + (B * 65536)`. Ejemplo: `RGB(25, 103, 171)` → `25 + (103 * 256) + (171 * 65536)` = `11233049`.
6. **TextSize en PB** se expresa como valor negativo del tamaño en puntos. Ejemplo: 10pt → `-10`, 14pt → `-14`. NO multiplicar por 4.

Mostrar al usuario cuántas propiedades se modificaron por archivo y por tipo de control.

---

## A.7: Limitaciones de propiedades en runtime

**IMPORTANTE:** En PowerBuilder, la mayoría de propiedades visuales de controles (fuentes, colores, bordes) **solo se pueden definir en design-time** — es decir, en el bloque `type ... end type` del archivo exportado. Intentar modificarlas en runtime (código de eventos/funciones) genera errores de compilación `C0019: Incompatible property`.

Por esta razón, los ancestros (`u_cb`, `u_dw`, `u_st`, `u_em`, `u_sle`, `u_ddlb`, `u_mle`) y la ventana base (`w_std_window`) aplican estilos **únicamente a través de sus propiedades de design-time** en el bloque `type`, NO en runtime.

Las funciones `of_apply_standard_*` en `w_std_window` solo pueden modificar propiedades que PB permite en runtime:
- `Height` y `Width` en la mayoría de controles
- `window.BackColor`
- `datawindow.Object.DataWindow.*` (usa Modify internamente)

Las funciones de estilo como `of_set_style()` en `u_cb.sru` solo guardan el nombre del estilo — no pueden cambiar la apariencia visual en runtime.

Informar al usuario de esta limitación. El paso A.6 (aplicar estándares directamente en las propiedades de design-time) es la forma correcta y principal de estandarizar la apariencia visual. El código runtime solo complementa con `Height`/`Width` y operaciones sobre DataWindow vía `.Object.DataWindow.*`.

Consultar la sección "Reglas de formato de archivos PB exportados" → "Propiedades incompatibles en runtime" al final de este documento para la tabla completa de limitaciones.

---

## A.8: Reporte final de Windows

Al terminar la sección Windows, mostrar un resumen consolidado:

### Migración de ventanas (A.3-A.4):
- Archivos .srw analizados
- Ventanas migradas de `window` → `w_std_window`
- Ventanas no modificadas (ya tenían otra herencia)

### Migración de controles (A.5):
- Controles migrados a ancestros por tipo (u_cb, u_dw, u_st, u_em, u_sle, u_ddlb, u_mle)
- Controles no modificados (ya tenían ancestro personalizado)

### Estándares aplicados (A.6):
- Propiedades visuales modificadas por tipo de control
- Propiedades agregadas vs actualizadas

### User Objects visuales (A.4b):
- UOs migrados a ancestros por tipo (u_cb, u_dw, u_st, u_em, u_sle, u_ddlb, u_mle)
- UOs no modificados (ya tenían ancestro personalizado o son nuestros propios ancestros)

### Limitaciones runtime (A.7):
- Propiedades visuales se aplican en design-time, no en runtime

### Archivos necesarios en el proyecto PB:
Listar todos los archivos que el usuario debe importar en su biblioteca:
1. `nvo_design_standards.sru` — objeto centralizado de estándares
2. `w_std_window.srw` — ventana ancestro
3. `u_cb.sru` — ancestro commandbutton
4. `u_dw.sru` — ancestro datawindow
5. `u_st.sru` — ancestro statictext
6. `u_em.sru` — ancestro editmask
7. `u_sle.sru` — ancestro singlelineedit
8. `u_ddlb.sru` — ancestro dropdownlistbox
9. `u_mle.sru` — ancestro multilineedit

### Pasos manuales pendientes:
1. Importar los .sru/.srw listados arriba en una PBL del proyecto
2. Reimportar los .srw modificados en PowerBuilder IDE
3. Recompilar el proyecto completo (Full Build)
4. Probar las ventanas migradas
5. Si of_init fue desactivado y en el futuro se necesita reactivar: descomentar las líneas marcadas con `//` en los ancestros y en w_std_window

### Transición a DataWindows:

**Solo si el usuario seleccionó "DataWindows (CRUD)" en el Paso 1**, continuar automáticamente con la Sección B. Si no lo seleccionó, verificar si seleccionó "Reportes" e ir a la Sección C. Si no seleccionó ninguno de los dos, finalizar el flujo FaceLift.

---
---

# Sección B: DataWindows (CRUD)

---

## B.1: Pedir la carpeta de archivos SRD

**Si la Sección A fue ejecutada**, este paso se ejecuta automáticamente al finalizarla. Si el usuario solo seleccionó DataWindows en el Paso 1 (sin Windows), este es el primer paso del flujo.

Preguntar al usuario usando AskUserQuestion:
- "¿En qué carpeta se encuentran los archivos .srd (DataWindows CRUD exportados de PowerBuilder)?"
- Opciones (adaptar según contexto):
  - Si la Sección A se ejecutó: "En la misma carpeta de los .srw" / "En la carpeta actual del proyecto" / "En otra carpeta (especificar)"
  - Si la Sección A NO se ejecutó: "En la carpeta actual del proyecto" / "En otra carpeta (especificar)"

Validar que la carpeta existe y contenga archivos `.srd`.

**Importante — Subcarpetas:** En todos los casos, buscar archivos `.srd` de forma recursiva. Si la carpeta indicada contiene subcarpetas, también se deben procesar los `.srd` dentro de ellas. Informar al usuario cuántos `.srd` se encontraron y en qué subcarpetas.

---

## B.2: Detectar tipo de presentación de cada DataWindow

Buscar todos los archivos `.srd` en la carpeta indicada (y subcarpetas).

Para cada archivo `.srd`, leer su contenido y determinar el tipo de presentación analizando la estructura:

### Regla de detección:

1. **Buscar `processing=`** en la línea `datawindow(...)`:
   - `processing=1` → **Group**
   - `processing=2` → **Composite**
   - `processing=3` → **Crosstab**
   - `processing=0` → continuar al paso 2

2. **Si `processing=0`**, analizar los bands:
   - Buscar si existen propiedades `grid.columns` o `grid.` en la sección `datawindow(` → **Grid**
   - Si NO es Grid, analizar el **detail band**:
     - Buscar todos los controles dentro del bloque `detail(` hasta el siguiente band o fin de sección
     - Contar ocurrencias de `text(` (labels estáticos) y `column(` (campos de datos)
     - **Si el detail band contiene `text(` Y `column(`** → **Freeform**
     - **Si el detail band contiene solo `column(` (sin `text(`)** y el **header band contiene `text(`** → **Tabular**

### Tabla resumen de detección:

| processing | grid.columns | detail tiene text( | header tiene text( | Tipo |
|---|---|---|---|---|
| 1 | — | — | — | Group |
| 2 | — | — | — | Composite |
| 3 | — | — | — | Crosstab |
| 0 | Sí | — | — | Grid |
| 0 | No | Sí | — | Freeform |
| 0 | No | No | Sí | Tabular |

Mostrar al usuario un resumen:
- Total de archivos .srd encontrados
- Cantidad por tipo: Tabular, Freeform, Grid, Group, Composite, Crosstab
- Listar cada DataWindow con su tipo detectado

---

## B.3: Aplicar estándares a DataWindows

Preguntar al usuario usando AskUserQuestion:

- "¿Qué tipos de DataWindow deseas estandarizar?"
- Opciones:
  - "Tabular"
  - "Freeform"
  - "Grid"
  - "Todos los detectados"
  (multiSelect: true)

### Para cada .srd seleccionado, aplicar estándares según su tipo:

#### Sintaxis de propiedades en archivos .srd:
En archivos SRD, las propiedades numéricas (color, font.size, font.weight) NO llevan comillas. Solo las propiedades string (font.name) llevan comillas. Ejemplo correcto: `color={valor_long}  font.name="{nombre}"  font.size={tamaño}`.

#### Tabular:
En la sección `datawindow(`:
- `color={il_color_background}` (fondo del detalle — valor long sin comillas)
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_base}`

En el band `header(`:
- `color={il_color_primary}` (fondo del header)

Para cada `text(` dentro del header:
- `color={il_color_background}` (texto blanco sobre fondo primary)
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_header}`
- `font.weight=700`

Para cada `column(` dentro del detail:
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_base}`
- `color="{il_color_text_primary}~tif(GetRow() = CurrentRow(), {il_color_background}, {il_color_text_primary})"` (texto blanco en fila seleccionada)
- `background.color="{il_color_background}~tif(GetRow() = CurrentRow(), {il_color_primary}, {il_color_background})"` (fondo primary en fila seleccionada)

La sintaxis `"valor_default~texpresion"` es el formato PB para propiedades con expresión condicional. `~t` separa el valor por defecto de la expresión. `GetRow() = CurrentRow()` detecta la fila activa.

#### Freeform:
En la sección `datawindow(`:
- `color={il_color_background}`
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_base}`

Para cada `text(` dentro del detail (labels):
- `color={il_color_text_primary}`
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_header}`
- `font.weight=700`

Para cada `column(` dentro del detail (campos):
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_base}`
- `color={il_color_text_primary}`
- `background.color={il_color_background}`
- `border=6` (si `ib_3dlook = true` → Lowered/3D) o `border=2` (si false → Box). Valores válidos en DW: 0=NoBorder, 1=ShadowBox, 2=Box, 3=Resize, 4=Underline, 5=Raised, 6=Lowered

#### Grid:
En la sección `datawindow(`:
- `color={il_color_background}`
- `grid.columns=` (no modificar la cantidad de columnas)

Para headers y columnas: mismas reglas que Tabular.

Adicional:
- `grid.lines=1` (líneas visibles)

---

## B.4: Reporte final de DataWindows

Mostrar resumen:
- DataWindows procesados por tipo
- Propiedades modificadas por archivo
- DataWindows no modificados (tipos no seleccionados)

### Transición a Reportes:

**Solo si el usuario seleccionó "Reportes" en el Paso 1**, continuar automáticamente con la Sección C. Si no lo seleccionó, finalizar el flujo FaceLift.

---
---

# Sección C: Reportes

---

## C.1: Confirmar colores para Reportes

Los reportes usan una paleta diferente a las ventanas CRUD, optimizada para impresión y lectura en pantalla. Los valores por defecto son:

- **Fondo:** Blanco (`RGB(255, 255, 255)` → long `16777215`)
- **Labels y headers:** Negro (`RGB(0, 0, 0)` → long `0`)
- **Columnas de datos:** Negro (`RGB(0, 0, 0)` → long `0`)

Para todo lo demás (tipografía, tamaños de fuente, dimensiones, bordes) se mantiene el mismo esquema visual definido en `ESTANDARES_POWERBUILDER_2022.md` y `nvo_design_standards.sru`.

Presentar al usuario los colores propuestos para reportes:

**Colores para Reportes:**
| Elemento | Color | RGB | Hex |
|---|---|---|---|
| Fondo | Blanco | RGB(255, 255, 255) | #FFFFFF |
| Labels / Headers | Negro | RGB(0, 0, 0) | #000000 |
| Columnas de datos | Negro | RGB(0, 0, 0) | #000000 |

**Tipografía y dimensiones:** Se mantienen los valores del estándar general (`is_font_name`, `ii_font_size_base`, `ii_font_size_header`, etc.)

Preguntar al usuario usando AskUserQuestion:
- "¿Los colores para Reportes están correctos o deseas modificar alguno?"
- Opciones:
  - "Están correctos, continuar"
  - "Quiero cambiar el color de fondo"
  - "Quiero cambiar el color de labels/headers"
  - "Quiero cambiar el color de columnas de datos"
  (multiSelect: true)

### Si el usuario quiere modificar:

- Para cada color que quiera cambiar, preguntar el nuevo valor RGB. Validar formato `RGB(r,g,b)`.
- Convertir a long con la fórmula `R + (G * 256) + (B * 65536)`.
- Guardar los valores elegidos para usarlos en los pasos siguientes.

**Nota:** Estos colores de reporte NO modifican `ESTANDARES_POWERBUILDER_2022.md` ni `nvo_design_standards.sru`, ya que son específicos para reportes y no afectan la UI de ventanas CRUD.

---

## C.2: Pedir la carpeta de archivos SRD de Reportes

Preguntar al usuario usando AskUserQuestion:
- "¿En qué carpeta se encuentran los archivos .srd de Reportes?"
- Opciones:
  - "En la misma carpeta de los DataWindows CRUD"
  - "En la carpeta actual del proyecto"
  - "En otra carpeta (especificar)"

Validar que la carpeta existe y contenga archivos `.srd`.

**Importante — Subcarpetas:** En todos los casos, buscar archivos `.srd` de forma recursiva. Si la carpeta indicada contiene subcarpetas, también se deben procesar los `.srd` dentro de ellas. Informar al usuario cuántos `.srd` se encontraron y en qué subcarpetas.

---

## C.3: Detectar y clasificar DataWindows de Reportes

Buscar todos los archivos `.srd` en la carpeta indicada (y subcarpetas).

Para cada archivo `.srd`, determinar el tipo de presentación usando la **misma regla de detección del paso B.2**:
- `processing=1` → Group
- `processing=2` → Composite
- `processing=3` → Crosstab
- `processing=0` + `grid.columns` → Grid
- `processing=0` + detail con `text(` y `column(` → Freeform
- `processing=0` + detail solo `column(` + header con `text(` → Tabular

Mostrar al usuario un resumen:
- Total de archivos .srd encontrados
- Cantidad por tipo: Tabular, Freeform, Grid, Group, Composite, Crosstab
- Listar cada DataWindow con su tipo detectado

---

## C.4: Aplicar estándares de Reporte

Usar los colores confirmados en C.1 (fondo, labels/headers, columnas de datos) y la tipografía/dimensiones del estándar general.

Para cada `.srd` encontrado, aplicar según su tipo:

Misma regla de sintaxis SRD que en B.3: propiedades numéricas sin comillas, solo `font.name` con comillas.

#### Tabular:
En la sección `datawindow(`:
- `color={color_fondo_reporte}` (fondo — default blanco `16777215`)
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_base}`

En el band `header(`:
- `color={color_fondo_reporte}` (fondo del header — blanco para reportes, no primary)

Para cada `text(` dentro del header:
- `color={color_labels_reporte}` (texto negro para reportes)
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_header}`
- `font.weight=700`

Para cada `column(` dentro del detail:
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_base}`
- `color={color_columnas_reporte}` (texto negro para reportes)
- `background.color={color_fondo_reporte}`

#### Freeform:
En la sección `datawindow(`:
- `color={color_fondo_reporte}`
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_base}`

Para cada `text(` dentro del detail (labels):
- `color={color_labels_reporte}`
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_header}`
- `font.weight=700`

Para cada `column(` dentro del detail (campos):
- `font.name="{is_font_name}"`
- `font.size={ii_font_size_base}`
- `color={color_columnas_reporte}`
- `background.color={color_fondo_reporte}`

#### Grid:
En la sección `datawindow(`:
- `color={color_fondo_reporte}`
- `grid.columns=` (no modificar la cantidad de columnas)

Para headers y columnas: mismas reglas que Tabular de reportes.

Adicional:
- `grid.lines=1` (líneas visibles)

#### Group:
Mismas reglas que Tabular para headers y columnas. Adicionalmente, para cada band de grupo (`group(` o `trailer(`):
- `color={color_fondo_reporte}`
- Textos dentro de grupos → `color={color_labels_reporte}`

#### Composite / Crosstab:
Aplicar color de fondo general:
- `color={color_fondo_reporte}`
- Tipografía estándar donde sea posible

Mostrar progreso al usuario: informar cada archivo procesado y cuántas propiedades se modificaron.

---

## C.5: Reporte final de Reportes

Mostrar resumen:
- Total de DataWindows de reporte procesados por tipo
- Propiedades modificadas por archivo
- DataWindows no modificados (si algún tipo se excluyó)
- Colores aplicados (fondo, labels, columnas)
- Tipografía aplicada

### Pasos manuales pendientes:
1. Reimportar los .srd modificados en PowerBuilder IDE
2. Recompilar el proyecto completo (Full Build)
3. Previsualizar los reportes para verificar apariencia

---
---

# Reglas generales del skill

- Siempre hacer backup: antes de modificar un .srw o .srd, verificar que el usuario quiere proceder
- No modificar archivos .srf o .srm a menos que se indique explícitamente
- Los modales nunca se cierran al hacer clic en el overlay
- Ser conservador: si hay duda sobre si una ventana o datawindow debe migrarse, preguntar
- Mostrar progreso al usuario durante la migración
- Subcarpetas: siempre buscar de forma recursiva en subcarpetas cuando se indica una carpeta

---

# Reglas de formato de archivos PB exportados

**CRÍTICO:** Cada vez que el skill genere o modifique archivos `.sru`, `.srw` o `.srd`, DEBE cumplir TODAS estas reglas. Un archivo que viole cualquiera de ellas fallará al importarse en PowerBuilder.

## Formato de archivo

1. **Terminaciones de línea:** SIEMPRE CRLF (`\r\n`). Nunca LF solo. Después de escribir o editar un archivo PB, verificar y convertir a CRLF usando PowerShell:
   ```powershell
   $path = "ruta\archivo.sru"
   $text = [System.IO.File]::ReadAllText($path, [System.Text.Encoding]::GetEncoding(1252))
   $text = $text.Replace("`r`n", "`n").Replace("`n", "`r`n")
   [System.IO.File]::WriteAllBytes($path, [System.Text.Encoding]::GetEncoding(1252).GetBytes($text))
   ```

2. **Codificación:** SIEMPRE ANSI (Windows-1252). Nunca UTF-8. Nunca BOM. Las herramientas Edit y Write de Claude Code guardan en UTF-8 por defecto — después de cada escritura, reconvertir a ANSI con el script del punto 1.

3. **Header:** Primera línea DEBE ser `$PBExportHeader$nombre_objeto.sr{x}` (ej: `$PBExportHeader$nvo_design_standards.sru`). NO usar formato `nombre.pbl.nombre` — solo `nombre.srx`.

4. **Funciones y subrutinas:** El código comienza en la misma línea que la declaración, separado por `;`:
   ```
   public function long of_get_color (string as_color_name);long ll_return
   ll_return = 16777215
   ...
   end function
   ```

5. **Caracteres especiales en strings:** Usar escape PB con tilde: `~o` para ó, `~a` para á, `~e` para é, `~n` para ñ, `~E` para É, etc. No usar caracteres acentuados directamente.

## Reglas de código en type variables

6. **No usar funciones en inicialización de variables de instancia.** Solo literales. `RGB()` NO es válido:
   ```
   // INCORRECTO — error de importación:
   long il_color = RGB(25, 103, 171)
   
   // CORRECTO:
   long il_color = 11233049
   ```
   Usar la fórmula `R + (G * 256) + (B * 65536)` para precalcular.

7. **No agregar bloques de comentarios decorativos** (líneas de solo `// ====...`) en la sección `type variables`. Solo comentarios inline después de la declaración.

## Reglas de código en funciones/eventos

8. **Declarar variables locales al inicio** de la función/subrutina, antes de cualquier código ejecutable. No declarar dentro de bloques `if`, `try`, `for`, `choose case`.

9. **No usar inicialización inline con expresiones** en variables locales. Separar declaración y asignación:
   ```
   // INCORRECTO:
   integer li_height = inv_standards.of_get_control_height("button")
   
   // CORRECTO:
   integer li_height
   li_height = inv_standards.of_get_control_height("button")
   ```

10. **Evitar try/catch** en archivos exportados. Puede causar problemas de parseo en algunas versiones de PB.

## Propiedades incompatibles en runtime

**CRÍTICO:** Las siguientes propiedades NO se pueden modificar en runtime (código de eventos/funciones). Solo se definen en design-time (bloque `type ... end type` del archivo exportado):

| Control | Propiedades NO disponibles en runtime |
|---|---|
| `window` | `TextColor` |
| `commandbutton` | `BackColor`, `TextColor`, `Font.Name`, `Font.Size`, `Font.Weight`, `BevelRaised` |
| `datawindow` | `BackColor`, `Border3D` |
| `statictext` | `Font.Name`, `Font.Size`, `Font.Weight`, `TextAlign` |
| `dropdownlistbox` | `Font.Name`, `Font.Size`, `BackColor`, `TextColor` |
| `singlelineedit` | `Font.Name`, `Font.Size` |
| `editmask` | `Font.Name`, `Font.Size` |
| `multilineedit` | `Font.Name`, `Font.Size` |

**Propiedades de design-time** en bloques `type` del archivo exportado (SÍ funcionan):
- `FaceName` (equivale a Font.Name), `TextSize` (equivale a Font.Size, negativo de puntos: 10pt → -10), `Weight` (equivale a Font.Weight)
- `BackColor`, `TextColor` (como `long`)
- `BorderStyle BorderStyle=StyleLowered!`
- `Height`, `Width`, `X`, `Y`

**Propiedades que SÍ funcionan en runtime:**
- `window.BackColor`
- `singlelineedit/editmask/multilineedit`: `Height`, `Width`, `BackColor` (para cambio visual en getfocus/losefocus)
- `commandbutton/statictext`: `Height`, `Width`
- `datawindow.Object.DataWindow.*` (usa Modify internamente — es un mecanismo diferente)
