# Skill: PowerBuilder - Documentar

> Genera documentación técnica del proyecto PowerBuilder analizando los fuentes exportados.
> Se invoca como `/pb-documentar`.

Ejecutar los pasos en orden estricto. No saltar pasos.

---

## D.1: Pedir la carpeta de fuentes

Preguntar al usuario usando AskUserQuestion:
- "¿En qué carpeta se encuentran los fuentes exportados del proyecto PowerBuilder?"
- Opciones:
  - "En la carpeta actual del proyecto"
  - "En otra carpeta (especificar)"

Validar que la carpeta existe y contenga archivos PB (`.srw`, `.srd`, `.sru`, `.srf`, `.srm`, `.sra`, etc.).

**Subcarpetas:** buscar de forma recursiva en todas las subcarpetas.

---

## D.2: Verificar documentación existente

Buscar si ya existe la carpeta `documentacion_pb` dentro del directorio del proyecto.

### Si la carpeta ya existe:

Preguntar al usuario usando AskUserQuestion:
- "Ya existe documentación previa en `documentacion_pb`. ¿Qué deseas hacer?"
- Opciones:
  - "Sobreescribir" — eliminar todo y generar desde cero
  - "Actualizar" — tomar solo los cambios desde la última actualización/creación
  - "Comentar" — modo interactivo para agregar descripciones manuales a cada objeto

### Si la carpeta NO existe:

Preguntar al usuario usando AskUserQuestion:
- "No existe documentación previa. ¿Qué deseas hacer?"
- Opciones:
  - "Crear documentación desde cero" — genera toda la documentación
  - "Comentar" — modo interactivo para agregar descripciones manuales a cada objeto

---

## D.3: Generar documentación HTML (Sobreescribir / Actualizar / Crear desde cero)

Si la opción elegida es **Sobreescribir**, **Actualizar** o **Crear desde cero**, ejecutar los siguientes pasos.

La documentación se genera como un **sitio HTML autocontenido y navegable** (sin dependencias externas, sin CDN). Cada objeto tiene su propia página con el código organizado por evento/función.

### D.3.1: Crear carpeta `documentacion_pb`

Si no existe, crear la carpeta `documentacion_pb` en el directorio del proyecto.

Si la opción es **Sobreescribir**, eliminar el contenido previo de la carpeta.

Crear la siguiente estructura de carpetas:
```
documentacion_pb/
├── index.html              ← Página principal con navegación
├── jerarquias.html         ← Árbol de herencia interactivo
├── datawindows.html        ← Índice de DataWindows con SQL
├── sql_objetos.html        ← SQL embebido en objetos visuales
├── dw_por_ventana.html     ← Mapa de DW usados por ventana
├── duplicados.html         ← Objetos duplicados y DW inexistentes
├── css/
│   └── style.css           ← Estilos compartidos del sitio
├── objetos/
│   ├── app_miapp.html      ← Página del objeto Application
│   ├── w_clientes.html     ← Una página por cada objeto
│   ├── w_productos.html
│   ├── d_clientes_lista.html
│   └── ...
└── descripciones.html      ← Descripciones manuales (si se usó Comentar)
```

### D.3.2: Estilos CSS del sitio

Crear `documentacion_pb/css/style.css` con estilos para:

- **Layout:** sidebar de navegación fija a la izquierda + contenido principal a la derecha
- **Sidebar:** lista colapsable de objetos agrupados por tipo (Application, Windows, UserObjects, DataWindows, Menus)
- **Código:** bloques `<pre><code>` con syntax highlighting básico para PowerScript (keywords en azul, strings en verde, comentarios en gris, SQL en naranja)
- **Tablas:** estilo zebra, bordes suaves, headers con fondo oscuro
- **Árbol jerárquico:** nodos expandibles/colapsables con CSS+JS inline
- **Búsqueda:** campo de filtro rápido en la sidebar que filtra objetos por nombre
- **Responsive:** no necesario, diseñar para desktop (~1200px+)
- **Tipografía:** monospace para código, sans-serif para texto

### D.3.3: Página de cada objeto (`objetos/*.html`)

Para **cada** archivo fuente (`.sra`, `.srw`, `.sru`, `.srm`, `.srd`), generar una página HTML individual.

#### Para Windows (.srw) y UserObjects (.sru):

Leer el archivo completo y extraer:

1. **Encabezado:**
   - Nombre del objeto
   - Tipo (Window / Visual UO / NonVisual Object / Menu)
   - Herencia (de quién hereda)
   - Lista de controles declarados (con tipo de cada uno)

2. **Variables de instancia:** extraer el bloque `type variables ... end variables`

3. **Eventos:** para cada evento encontrado (`event {nombre};` ... `end event`), mostrar:
   - Nombre del evento
   - Código completo con syntax highlighting
   - Si contiene SQL, resaltarlo especialmente

4. **Funciones:** para cada función/subrutina (`public/private/protected function/subroutine`), mostrar:
   - Firma completa (nombre, parámetros, retorno)
   - Código completo con syntax highlighting
   - Si contiene SQL, resaltarlo especialmente

5. **Navegación interna:** tabla de contenidos al inicio de la página con links ancla a cada evento/función

Formato de la página:
```html
<h1>w_clientes</h1>
<p class="meta">Window — hereda de w_std_window</p>

<h2>Controles</h2>
<table>...</table>

<h2>Variables de instancia</h2>
<pre><code>...</code></pre>

<h2>Eventos</h2>
<nav class="toc">open | close | cb_guardar::clicked | ...</nav>

<h3 id="evt-open">event open</h3>
<pre><code class="powerscript">...</code></pre>

<h3 id="evt-cb_guardar-clicked">event cb_guardar::clicked</h3>
<pre><code class="powerscript">...</code></pre>

<h2>Funciones</h2>
<h3 id="fn-of_validar">function boolean of_validar()</h3>
<pre><code class="powerscript">...</code></pre>
```

#### Para DataWindows (.srd):

1. **Encabezado:**
   - Nombre del DataWindow
   - Tipo de presentación (Tabular, Freeform, Grid, Group, Composite, Crosstab)
   - Tablas involucradas

2. **SQL:** extraer la sentencia SELECT completa, mostrarlo con highlighting SQL
   - Tablas (FROM, JOIN)
   - Columnas seleccionadas
   - Condiciones WHERE
   - Parámetros de retrieval (argumentos)
   - Explicación breve generada del propósito

3. **Columnas del DW:** listar todas las columnas definidas con su tipo de dato

4. **Computed fields:** si existen, listar con su expresión

5. **Ventanas que lo usan:** links a las páginas de las ventanas que referencian este DW (estático o dinámico)

#### Para Menus (.srm):

1. **Encabezado:** nombre, herencia
2. **Estructura de ítems:** árbol de menú con los ítems y sub-ítems
3. **Eventos:** código de cada ítem (clicked, etc.)

#### Para Application (.sra):

El objeto Application es el punto de entrada de la aplicación PB. Existe un solo `.sra` por proyecto.

1. **Encabezado:**
   - Nombre de la aplicación
   - Tipo: Application
   - Propiedades generales (AppName, DisplayName, etc.)

2. **Variables globales:** extraer el bloque `global variables ... end variables` y el bloque `shared variables ... end variables` (si existen). Estas variables están disponibles en toda la aplicación.

3. **Declaraciones (global type):** extraer el bloque `global type ... end type` con las propiedades de la aplicación (DWMessageTitle, MicroHelpDefault, ToolbarFrameTitle, etc.)

4. **Funciones globales:** para cada función global declarada (`global function` / `global subroutine`), mostrar:
   - Firma completa (nombre, parámetros, retorno)
   - Código completo con syntax highlighting
   - Si contiene SQL, resaltarlo especialmente

5. **Eventos de la aplicación:** para cada evento encontrado, mostrar:
   - `open` — inicialización de la aplicación (conexión a BD, splash screen, ventana principal)
   - `close` — limpieza al cerrar la aplicación
   - `idle` — manejo de inactividad del usuario
   - `systemerror` — manejo de errores globales del sistema
   - `connectionbegin` / `connectionend` — eventos de conexión (si aplica)
   - Cualquier otro evento personalizado
   - Código completo con syntax highlighting

6. **Navegación interna:** tabla de contenidos al inicio de la página con links ancla a cada variable global, función global y evento

Formato de la página:
```html
<h1>app_miapp</h1>
<p class="meta">Application</p>

<h2>Variables Globales</h2>
<pre><code>...</code></pre>

<h2>Declaración (global type)</h2>
<pre><code>...</code></pre>

<h2>Funciones Globales</h2>
<nav class="toc">gf_conectar_bd | gf_format_date | ...</nav>

<h3 id="fn-gf_conectar_bd">global function boolean gf_conectar_bd()</h3>
<pre><code class="powerscript">...</code></pre>

<h2>Eventos</h2>
<nav class="toc">open | close | idle | systemerror | ...</nav>

<h3 id="evt-open">event open</h3>
<pre><code class="powerscript">...</code></pre>

<h3 id="evt-close">event close</h3>
<pre><code class="powerscript">...</code></pre>
```

### D.3.4: Página de Jerarquías (`jerarquias.html`)

Generar un árbol interactivo (expandible/colapsable con JavaScript inline) mostrando:

- **Application:** objeto Application del proyecto (link a su página)
- **Ventanas:** árbol de herencia completo
  - Nodos ancestro (tienen hijas) con ícono diferente
  - Nodos hoja con link a su página individual
- **UserObjects:** árbol separado
- **Menus:** árbol separado
- **DataWindows:** agrupados por prefijo de nombre (ej: `d_clientes_*`, `d_rpt_*`)

Cada nodo del árbol es un link clickeable a la página del objeto en `objetos/`.

### D.3.5: Página de DataWindows y SQL (`datawindows.html`)

Tabla resumen de todos los DataWindows con columnas:

| Nombre | Tipo | Tablas | Parámetros | Link |
|---|---|---|---|---|

Click en cada fila expande inline el SQL completo, o link a la página individual.

Incluir filtro por tipo de presentación (checkboxes: Tabular, Freeform, Grid, etc.).

### D.3.6: SQL en Objetos Visuales (`sql_objetos.html`)

Buscar en todos los `.sra`, `.srw`, `.sru`, `.srm` (NO en `.srd`) sentencias SQL embebidas.

Patrones a buscar:
- `SELECT ` (sentencias SELECT inline)
- `INSERT ` (sentencias INSERT inline)
- `UPDATE ` (sentencias UPDATE inline)
- `DELETE ` (sentencias DELETE inline)
- `EXECUTE ` (llamadas a stored procedures)
- `DECLARE ... CURSOR` (cursores)

Para cada hallazgo mostrar en una tabla:

| Objeto | Evento/Función | Tipo SQL | Tablas | Ver código |
|---|---|---|---|---|

"Ver código" es un link ancla a la página del objeto, directamente al evento/función donde está el SQL.

### D.3.7: DataWindows por Ventana (`dw_por_ventana.html`)

Para cada ventana, mostrar una sección con:

| Control DW | DataObject Estático | DataObjects Dinámicos | Link DW |
|---|---|---|---|

Detectar:
1. **DataObjects estáticos:** propiedad `DataObject=` en bloques `type` de controles DW
2. **Cambios dinámicos:** buscar en código patrones:
   - `dw_xxx.DataObject = "d_nombre"`
   - `.DataObject =`

Cada nombre de DW es un link a su página en `objetos/`. Si el DW no existe como archivo, marcarlo en **rojo** con tooltip "No encontrado".

### D.3.8: Duplicados e Inexistentes (`duplicados.html`)

#### Objetos duplicados:
- Archivos con mismo nombre de objeto en diferentes carpetas
- DataWindows con SQL idéntico o casi idéntico (mismas tablas, mismas columnas, diferente nombre)
- Mostrar con botón "Comparar" que expande ambos SQL lado a lado

#### DataWindows referenciados pero inexistentes:
- Recopilar todos los DW referenciados en `.srw` (estáticos + dinámicos)
- Comparar contra lista de `.srd` encontrados
- Mostrar en rojo los que no existen

Tabla:
| DataWindow | Referenciado en | Control | Tipo | Estado |
|---|---|---|---|---|

Estado: "OK" (verde) o "No encontrado" (rojo).

### D.3.9: Página principal (`index.html`)

Página de entrada del sitio con:

- **Header:** "Documentación Proyecto PowerBuilder" + fecha de generación
- **Estadísticas:** cantidad de objetos por tipo (application, ventanas, DW, UO, menus)
- **Navegación principal:** links a cada sección (Jerarquías, DataWindows, SQL, DW por Ventana, Duplicados)
- **Sidebar:** lista completa de objetos con filtro de búsqueda
- **Hallazgos importantes:** si hay DW inexistentes o duplicados, mostrar alerta visual

### D.3.10: Reglas del HTML generado

- **Sin dependencias externas:** todo CSS y JS es inline o en archivos locales dentro de `documentacion_pb/`
- **Links relativos:** todas las navegaciones son links relativos entre archivos HTML
- **Syntax highlighting PowerScript:** usar clases CSS para colorear:
  - Keywords PB (`if`, `then`, `else`, `end if`, `for`, `next`, `do`, `loop`, `while`, `choose case`, `try`, `catch`, `return`, `create`, `destroy`) → azul
  - Tipos (`integer`, `long`, `string`, `boolean`, `date`, `time`, `datetime`, `decimal`, `any`) → cian
  - Strings (`"..."`) → verde
  - Comentarios (`//` y `/* */`) → gris
  - SQL keywords (`SELECT`, `FROM`, `WHERE`, `INSERT`, `UPDATE`, `DELETE`, `JOIN`, `ORDER BY`, `GROUP BY`) → naranja
  - Números → púrpura
- **JavaScript mínimo** (inline en cada página): solo para expandir/colapsar árboles, filtrar sidebar, expandir SQL inline
- Los modales (si los hay) NO se cierran al hacer clic en el overlay
- Incluir `<title>` descriptivo en cada página
- Cada página incluye breadcrumb de navegación: `Inicio > Sección > Objeto`

### D.3.11: Modo Actualizar

Si la opción elegida fue **Actualizar**:

- Leer la fecha de última generación del `index.html` existente (buscar en el header la fecha)
- Analizar solo los archivos fuente modificados después de esa fecha (usar fecha de modificación del archivo)
- Regenerar únicamente las páginas HTML de los objetos modificados
- Actualizar las páginas de índice (jerarquías, datawindows, sql_objetos, dw_por_ventana, duplicados) con los cambios
- Actualizar la fecha en `index.html`: `Última actualización: {fecha actual}`

---

## D.4: Modo Comentar

Si la opción elegida es **Comentar**, ejecutar un flujo interactivo:

### D.4.1: Recopilar objetos

Escanear la carpeta de fuentes y clasificar todos los objetos encontrados en este orden:

1. **Application (.sra)** — objeto aplicación (variables globales, funciones globales, eventos de la app)
2. **Windows (.srw)** — ventanas/formularios
3. **Visual UserObjects (.sru con herencia de controles visuales)** — objetos visuales custom
4. **NonVisual Objects (.sru con herencia de nonvisualobject)** — objetos no visuales

### D.4.2: Desplegar objetos uno a uno

Presentar al usuario **un objeto a la vez**, en el orden definido arriba. Para cada objeto mostrar:

- Nombre del archivo
- Tipo de objeto (Application / Window / Visual UserObject / NonVisual Object)
- De quién hereda (para Application: N/A)
- Lista de controles o métodos principales que contiene (resumen breve). Para Application: listar variables globales y funciones globales.

Luego preguntar al usuario (como texto libre, NO AskUserQuestion con opciones):

> "Describe brevemente el propósito de **{nombre_objeto}**:"

Esperar la respuesta del usuario antes de pasar al siguiente objeto.

Si el usuario responde con texto vacío, "skip", "saltar" o similar, marcar como "Sin descripción" y continuar con el siguiente.

Si el usuario responde "fin", "terminar", "stop" o similar, detener el flujo y guardar lo recopilado hasta ese punto.

### D.4.3: Guardar comentarios

Crear o actualizar archivo: `documentacion_pb/descripciones.html`

Generar una página HTML con tabla de descripciones:

| Objeto | Tipo | Herencia | Descripción |
|---|---|---|---|

Cada nombre de objeto es un link a su página en `objetos/` (si existe).

Si ya existe documentación previa (de una sesión anterior de "Comentar"), mostrar los objetos que ya tienen descripción como referencia y solo preguntar por los que no la tienen o los que el usuario quiera actualizar.

### D.4.4: Integrar en navegación

Agregar link a `descripciones.html` en la sidebar y en `index.html`.

---

## D.5: Abrir documentación y reporte final

### Abrir en navegador:

Ejecutar:
```
start documentacion_pb/index.html
```

### Mostrar resumen:

- Carpeta creada/actualizada: `documentacion_pb/`
- Cantidad de archivos HTML generados
- Cantidad de objetos documentados por tipo
- Si hubo DataWindows inexistentes o duplicados, resaltar como hallazgo importante
- Si fue modo Comentar: cantidad de objetos descritos vs. pendientes

---

# Reglas generales

- Los modales nunca se cierran al hacer clic en el overlay
- Subcarpetas: siempre buscar de forma recursiva en subcarpetas cuando se indica una carpeta
