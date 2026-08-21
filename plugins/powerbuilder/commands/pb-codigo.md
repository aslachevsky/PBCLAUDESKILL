# Skill: PowerBuilder - Código

> Asistente de desarrollo que sugiere qué crear o modificar basándose en la documentación existente del proyecto.
> Se invoca como `/pb-codigo`.

Ejecutar los pasos en orden estricto. No saltar pasos.

---

## COD.1: Verificar que existe documentación y BD

Verificar que existan **ambos** recursos:

1. **Documentación del proyecto:** carpeta `documentacion_pb` con archivos HTML generados (al menos `index.html` o archivos en `objetos/`)
2. **Documentación de BD:** archivo `documentacion_pb/bd_config.json` que apunte a un archivo de BD válido (ya sea linkeado o generado)

### Si falta alguno:

Mostrar un **WARNING** claro indicando qué falta y detener el proceso:

> ⚠️ **ADVERTENCIA:** El flujo Código requiere documentación previa para poder asistir con el desarrollo.

Si falta la documentación del proyecto:
> Falta: `documentacion_pb/` — Ejecuta primero `/pb-documentar`

Si falta la documentación de BD:
> Falta: Documentación de BD — Ejecuta primero `/pb-bd`

**NO continuar.** Fin del flujo.

### Si existe todo:

Leer `documentacion_pb/bd_config.json` para obtener la ruta del archivo de BD. Leer el archivo de BD para tener contexto de tablas, columnas y relaciones. Continuar con COD.2.

---

## COD.2: Tipo de tarea

Preguntar al usuario usando AskUserQuestion:
- "¿Qué tipo de tarea de desarrollo necesitas?"
- Opciones:
  - "Modificar algo existente" — cambiar funcionalidad, agregar campos, ajustar lógica en objetos que ya existen
  - "Crear algo nuevo" — nuevo formulario, nuevo reporte, nueva funcionalidad completa
  - "Explicar algo existente" — entender qué hace un objeto, qué tablas toca, flujo de datos y dependencias

---

## COD.3: Describir la tarea

Preguntar al usuario (como texto libre):

> "Describe qué necesitas hacer:"

Esperar la respuesta del usuario. Esta descripción es el requerimiento funcional a partir del cual se generarán las sugerencias.

Ejemplos de lo que el usuario podría pedir:
- "Agregar un campo de email al formulario de clientes"
- "Crear un reporte de ventas por mes"
- "Que al guardar un pedido valide stock antes de confirmar"
- "Nuevo CRUD para una tabla de proveedores"
- "Modificar la búsqueda de productos para que filtre por categoría"

---

## COD.4a: Modificar algo existente

Si el usuario eligió **Modificar algo existente**:

### COD.4a.1: Analizar el requerimiento

Usando la documentación existente:

1. **Leer las páginas HTML de `objetos/`** relevantes al requerimiento para entender el código actual
2. **Consultar la BD** (`databasepb.md` o archivo linkeado) para entender la estructura de datos involucrada
3. **Revisar `dw_por_ventana.html`** para entender qué DataWindows participan
4. **Revisar `sql_objetos.html`** para entender qué SQL embebido existe relacionado
5. **Revisar `jerarquias.html`** para entender la cadena de herencia afectada

### COD.4a.2: Generar plan de modificación

Presentar al usuario un **plan detallado** con las sugerencias organizadas por objeto:

```
## Plan de Modificación: {resumen del requerimiento}

### Objetos a modificar:

#### 1. {nombre_objeto} ({tipo})
- **Archivo:** {ruta}
- **Qué modificar:**
  - {evento/función}: {descripción del cambio}
  - {evento/función}: {descripción del cambio}
- **Razón:** {por qué este objeto necesita cambios}

#### 2. {nombre_datawindow} ({tipo DW})
- **Archivo:** {ruta}
- **Qué modificar:**
  - SQL: {descripción del cambio en el query}
  - Columnas: {agregar/quitar/modificar}
- **Razón:** {por qué este DW necesita cambios}

#### 3. Base de datos
- **Tabla:** {nombre}
- **Cambios sugeridos:**
  - {ALTER TABLE / nueva columna / nuevo índice}
- **Razón:** {por qué se necesita el cambio en BD}

### Orden de ejecución recomendado:
1. {primer cambio — generalmente BD}
2. {segundo cambio — generalmente DW}
3. {tercer cambio — generalmente ventana/código}

### Impacto:
- Objetos que podrían verse afectados indirectamente: {lista}
- DataWindows que usan las mismas tablas: {lista}
- Ventanas que usan los mismos DW: {lista}
```

### COD.4a.3: Confirmar y generar código

Preguntar al usuario usando AskUserQuestion:
- "¿Deseas que genere el código para estas modificaciones?"
- Opciones:
  - "Sí, generar el código" — genera los archivos .srw/.srd/.sru modificados
  - "Ajustar el plan primero" — el usuario quiere cambiar algo antes de generar
  - "Solo quiero el plan, no generar código" — finalizar con el plan

#### Si acepta generar código:

Para cada objeto del plan:
1. Leer el archivo fuente original completo
2. Aplicar las modificaciones propuestas
3. Guardar el archivo modificado
4. Mostrar un diff resumido de lo que cambió

#### Si quiere ajustar:

Preguntar (texto libre):
> "¿Qué quieres ajustar del plan?"

Incorporar los cambios y volver a presentar el plan (repetir COD.4a.2).

---

## COD.4b: Crear algo nuevo

Si el usuario eligió **Crear algo nuevo**:

### COD.4b.1: Analizar el requerimiento

Usando la documentación existente:

1. **Consultar la BD** para entender qué tablas existen y cuáles se necesitarían
2. **Revisar objetos existentes similares** — buscar en la documentación ventanas, DWs o funcionalidad parecida a lo solicitado para usar como referencia/base
3. **Revisar `jerarquias.html`** para determinar de qué ancestros deben heredar los nuevos objetos
4. **Leer `ESTANDARES_POWERBUILDER_2022.md`** para aplicar estándares visuales a los objetos nuevos

### COD.4b.2: Generar plan de creación

Presentar al usuario un **plan detallado** con los nuevos objetos sugeridos:

```
## Plan de Creación: {resumen del requerimiento}

### Objetos nuevos a crear:

#### 1. Ventana: {w_nombre_sugerido}
- **Hereda de:** w_std_window
- **Propósito:** {descripción}
- **Controles sugeridos:**
  - {tipo} {nombre}: {descripción} (ancestro: {u_xxx})
  - {tipo} {nombre}: {descripción} (ancestro: {u_xxx})
- **Eventos principales:**
  - open: {qué hará}
  - {control}::clicked: {qué hará}
- **Basado en:** {objeto existente similar, si hay} o diseño nuevo

#### 2. DataWindow: {d_nombre_sugerido}
- **Tipo:** {Tabular/Freeform/Grid}
- **Propósito:** {descripción}
- **SQL sugerido:**
  SELECT {columnas}
  FROM {tablas}
  WHERE {condiciones}
- **Parámetros:** {lista}
- **Basado en:** {DW existente similar, si hay} o diseño nuevo

#### 3. DataWindow: {d_nombre_sugerido_2}
- (ídem para cada DW adicional necesario)

#### 4. NonVisual Object: {nvo_nombre} (si se necesita)
- **Hereda de:** nonvisualobject
- **Propósito:** {descripción}
- **Funciones:**
  - {of_xxx}: {descripción}

#### 5. Base de datos (si se necesitan cambios)
- **Nuevas tablas:** {CREATE TABLE ...}
- **Cambios en tablas existentes:** {ALTER TABLE ...}
- **Nuevos índices:** {CREATE INDEX ...}

### Orden de creación recomendado:
1. {BD primero si hay cambios}
2. {DataWindows}
3. {NVO si hay}
4. {Ventana}
5. {Menú si hay que agregar entrada}

### Objetos existentes relacionados:
- Ventanas similares: {lista con links}
- DataWindows similares: {lista con links}
- Tablas de BD involucradas: {lista}
```

### COD.4b.3: Confirmar y generar código

Preguntar al usuario usando AskUserQuestion:
- "¿Deseas que genere el código para estos objetos nuevos?"
- Opciones:
  - "Sí, generar el código" — genera los nuevos archivos .srw/.srd/.sru
  - "Ajustar el plan primero" — el usuario quiere cambiar algo antes de generar
  - "Solo quiero el plan, no generar código" — finalizar con el plan

#### Si acepta generar código:

Para cada objeto nuevo del plan:
1. Generar el archivo fuente PB completo (`.srw`, `.srd`, `.sru` según corresponda)
2. Aplicar los estándares visuales del proyecto (herencia de ancestros, colores, fuentes, 3DLook)
3. Incluir el SQL validado contra la estructura de BD conocida
4. Guardar en la carpeta de fuentes del proyecto
5. Mostrar resumen de cada archivo creado

#### Si quiere ajustar:

Preguntar (texto libre):
> "¿Qué quieres ajustar del plan?"

Incorporar los cambios y volver a presentar el plan (repetir COD.4b.2).

---

## COD.4c: Explicar algo existente

Si el usuario eligió **Explicar algo existente**:

### COD.4c.1: Identificar el objeto

Preguntar al usuario (como texto libre):

> "¿Qué objeto o funcionalidad quieres entender? (puede ser un nombre de ventana, DataWindow, función, o una descripción general como 'el flujo de guardar un pedido')"

### COD.4c.2: Analizar y recopilar

Usando la documentación existente:

1. **Leer la página HTML del objeto** en `objetos/` para obtener código completo por evento/función
2. **Consultar la BD** para entender qué tablas están involucradas
3. **Revisar `dw_por_ventana.html`** para ver qué DataWindows usa el objeto
4. **Revisar `sql_objetos.html`** para ver qué SQL embebido tiene
5. **Revisar `jerarquias.html`** para ver de quién hereda y quién hereda de él
6. **Buscar objetos relacionados** que llamen o sean llamados por el objeto analizado

### COD.4c.3: Presentar explicación

Generar una explicación estructurada:

```
## Explicación: {nombre_objeto}

### Qué es
- Tipo: {Window / DataWindow / UserObject / NonVisual}
- Herencia: {de quién hereda}
- Propósito: {explicación del propósito funcional del objeto}

### Qué hace
Para cada evento/función relevante, explicar en lenguaje simple:
- **open:** {qué pasa cuando se abre la ventana}
- **cb_guardar::clicked:** {qué pasa cuando el usuario hace click en guardar}
- **of_validar():** {qué valida y qué retorna}

### Tablas que toca
| Tabla | Operación | Desde dónde |
|---|---|---|
| ULCustomer | SELECT | d_clientes_lista (DW estático en dw_lista) |
| ULCustomer | UPDATE | cb_guardar::clicked (SQL embebido) |

### DataWindows que usa
| Control | DataObject | Tipo DW | Propósito |
|---|---|---|---|
| dw_lista | d_clientes_lista | Tabular | Grilla de clientes |
| dw_detalle | d_clientes_form | Freeform | Formulario de edición |

### Flujo de datos
Descripción paso a paso de cómo fluyen los datos:
1. Al abrir la ventana → retrieves d_clientes_lista → muestra listado
2. Al seleccionar un registro → retrieves d_clientes_form con el ID
3. Al guardar → valida campos → UPDATE en BD → re-retrieves la grilla

### Dependencias
- **Este objeto depende de:** {lista de objetos que llama o usa}
- **Dependen de este objeto:** {lista de objetos que lo llaman o lo heredan}

### Impacto de cambios
Si se modifica este objeto, podrían verse afectados:
- {lista de objetos y por qué}
```

### COD.4c.4: Preguntas de seguimiento

Después de la explicación, preguntar:

> "¿Quieres profundizar en algún evento, función o aspecto específico? (o escribe 'fin' para terminar)"

Si el usuario pide más detalle, leer el código del evento/función específico y explicar línea por línea. Repetir hasta que el usuario escriba "fin".

---

## COD.5: Reporte final

Mostrar resumen:
- Tarea: {modificar/crear/explicar} — {descripción del requerimiento}
- Objetos afectados/creados/explicados: {lista con tipo}
- Archivos generados o modificados: {lista con ruta} (si aplica)
- Cambios de BD sugeridos (si los hay)
- Recordar al usuario (si se generó/modificó código):
  1. Importar/reimportar los archivos en PowerBuilder IDE
  2. Si hay cambios de BD, ejecutarlos en el servidor antes de probar
  3. Recompilar el proyecto (Full Build)
  4. Probar la funcionalidad

---
---

# Reglas de formato de archivos PB exportados

**CRÍTICO:** Cada vez que este skill genere o modifique archivos `.sru`, `.srw` o `.srd`, DEBE cumplir TODAS estas reglas. Un archivo que viole cualquiera de ellas fallará al importarse en PowerBuilder.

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
