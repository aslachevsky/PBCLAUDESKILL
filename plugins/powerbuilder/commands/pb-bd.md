# Skill: PowerBuilder - Base de Datos

> Genera o linkea documentación de la base de datos del proyecto.
> Se invoca como `/pb-bd`.

Ejecutar los pasos en orden estricto. No saltar pasos.

---

## BD.1: Verificar que existe documentación del proyecto

Antes de cualquier acción, verificar que la carpeta `documentacion_pb` existe y contiene archivos HTML generados por el flujo Documentar (al menos `index.html` o archivos en `objetos/`).

### Si NO existe documentación:

Mostrar un **WARNING** claro y detener el proceso:

> ⚠️ **ADVERTENCIA:** No se encontró documentación del proyecto en `documentacion_pb/`. El flujo BD requiere que la documentación haya sido generada previamente con `/pb-documentar` para poder analizar el código fuente y extraer la estructura de base de datos.
>
> Ejecuta primero `/pb-documentar` y luego vuelve a ejecutar `/pb-bd`.

**NO continuar.** Fin del flujo.

### Si existe documentación:

Continuar con BD.2.

---

## BD.2: Elegir origen de la documentación de BD

Preguntar al usuario usando AskUserQuestion:
- "¿Cómo deseas obtener la documentación de base de datos?"
- Opciones:
  - "Linkear archivo existente" — ya tengo un archivo de reversa/documentación de BD que quiero asociar al proyecto
  - "Crear en base a la documentación" — generar una aproximación de la estructura de BD analizando el código fuente PB

---

## BD.3a: Linkear archivo existente

Si el usuario eligió **Linkear archivo existente**:

Preguntar al usuario (como texto libre):

> "Ingresa el nombre del archivo de documentación de BD (debe estar en la carpeta de trabajo):"

Esperar la respuesta del usuario.

### Validar:

1. Verificar que el archivo existe en la carpeta de trabajo actual
2. Si no existe, informar al usuario y preguntar nuevamente:
   > "El archivo `{nombre}` no se encontró en `{carpeta_trabajo}`. Verifica el nombre e intenta de nuevo, o escribe 'cancelar' para salir."
3. Si existe, confirmar:
   > "Archivo encontrado: `{nombre}`. Se usará como referencia de base de datos del proyecto."

### Registrar el link:

Guardar la referencia al archivo en `documentacion_pb/bd_config.json`:
```json
{
  "origen": "linkear",
  "archivo": "{nombre_archivo}",
  "ruta_completa": "{ruta_absoluta}",
  "fecha_link": "{fecha actual}"
}
```

Fin del flujo BD.

---

## BD.3b: Crear en base a la documentación

Si el usuario eligió **Crear en base a la documentación**:

### BD.3b.1: Analizar fuentes

Escanear la documentación generada y los fuentes originales para extraer toda la información de BD:

1. **Desde `datawindows.html` / archivos `.srd`:** extraer todas las sentencias SQL de los DataWindows:
   - Tablas referenciadas (FROM, JOIN)
   - Columnas seleccionadas (nombre y alias)
   - Tipos de dato inferidos de las columnas del DW
   - Relaciones implícitas (JOINs entre tablas)
   - Parámetros de retrieval (pueden inferir columnas indexadas)

2. **Desde `sql_objetos.html` / archivos `.srw`, `.sru`:** extraer SQL embebido:
   - INSERT → inferir estructura de tablas (columnas + tipos por los valores/variables)
   - UPDATE → inferir columnas modificables
   - DELETE → inferir claves primarias (WHERE)
   - EXECUTE → stored procedures utilizados
   - DECLARE CURSOR → queries adicionales

3. **Desde variables host:** analizar las variables PowerScript usadas en SQL (`:ls_nombre`, `:ll_id`, `:ld_fecha`) para inferir tipos de dato:
   - `ls_` → string/varchar
   - `ll_` → long/integer
   - `li_` → integer
   - `ld_` → date
   - `lt_` → time
   - `ldt_` → datetime/timestamp
   - `ldc_` → decimal

4. **Desde DataWindow column definitions:** extraer tipos de dato exactos declarados en los `.srd` (atributos `dbtype`, `coltype`)

### BD.3b.2: Construir esquema aproximado

Con toda la información recopilada, construir un esquema de base de datos:

Para cada tabla detectada:
- Nombre de la tabla
- Columnas detectadas (nombre, tipo inferido, nullable si se puede determinar)
- Clave primaria probable (inferida de WHEREs en UPDATE/DELETE)
- Relaciones/Foreign Keys probables (inferidas de JOINs)
- Stored procedures que la afectan

### BD.3b.3: Generar `databasepb.md`

Crear archivo `databasepb.md` en la carpeta de trabajo con el siguiente formato:

```markdown
# Documentación de Base de Datos (Aproximación)

> ⚠️ **NOTA IMPORTANTE:** Este documento es una **aproximación** de la estructura de base de datos
> generada automáticamente a partir del análisis del código fuente PowerBuilder.
> No reemplaza una reversa directa de la BD. Las tablas, columnas y relaciones aquí
> descritas son las que se **utilizan en la aplicación** — pueden existir más objetos
> en la base de datos que no aparecen aquí porque no son referenciados por el código.
>
> Generado: {fecha actual}
> Fuente: Análisis de {N} archivos .srd y {M} archivos .srw/.sru

---

## Resumen

| Métrica | Cantidad |
|---|---|
| Tablas detectadas | {n} |
| Columnas totales | {n} |
| Relaciones inferidas | {n} |
| Stored Procedures | {n} |
| DataWindows analizados | {n} |
| Objetos con SQL embebido | {n} |

---

## Tablas

### {nombre_tabla}

| Columna | Tipo | Nullable | PK | FK → | Observaciones |
|---|---|---|---|---|---|
| {col} | {tipo} | {si/no/?} | {si/no} | {tabla.col} | {de dónde se infirió} |

**Usada en:**
- DataWindows: d_xxx, d_yyy
- SQL embebido: w_zzz (evento clicked), nvo_aaa (función of_save)

**Relaciones:**
- → {otra_tabla} via {columna} (detectada en JOIN de d_xxx)

---

## Stored Procedures

### {nombre_sp}

- **Llamado desde:** {objeto} — {evento/función}
- **Parámetros detectados:** {lista}

---

## Relaciones entre Tablas (Diagrama textual)

{tabla_a} ──┬── {tabla_b}     via {columna}
            └── {tabla_c}     via {columna}

---

## Columnas con tipo incierto

| Tabla | Columna | Tipo inferido | Razón de incertidumbre |
|---|---|---|---|
| {tabla} | {col} | {tipo?} | Solo aparece en SELECT sin tipo explícito |
```

### BD.3b.4: Registrar configuración

Guardar referencia en `documentacion_pb/bd_config.json`:
```json
{
  "origen": "generado",
  "archivo": "databasepb.md",
  "fecha_generacion": "{fecha actual}",
  "fuentes_analizados": {N},
  "tablas_detectadas": {N}
}
```

### BD.3b.5: Informar al usuario

Mostrar resumen:
- Archivo generado: `databasepb.md`
- Tablas detectadas: {cantidad}
- Columnas totales: {cantidad}
- Relaciones inferidas: {cantidad}
- Recordar que es una aproximación y sugerir validar contra la BD real
