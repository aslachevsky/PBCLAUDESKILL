# Skill: PowerBuilder - Analizar

> Análisis de calidad de código: detecta problemas, código muerto, malas prácticas y oportunidades de mejora.
> Se invoca como `/pb-analizar`.

Ejecutar los pasos en orden estricto. No saltar pasos.

---

## AN.1: Pedir la carpeta de fuentes

Preguntar al usuario usando AskUserQuestion:
- "¿En qué carpeta se encuentran los fuentes del proyecto PowerBuilder?"
- Opciones:
  - "En la carpeta actual del proyecto"
  - "En otra carpeta (especificar)"

Validar que la carpeta existe y contenga archivos PB. Buscar recursivamente en subcarpetas.

---

## AN.2: Seleccionar tipos de análisis

Preguntar al usuario usando AskUserQuestion:
- "¿Qué análisis deseas ejecutar?"
- Opciones:
  - "Código muerto (funciones/eventos no utilizados)"
  - "Problemas de SQL (SELECT *, sin WHERE, N+1)"
  - "Variables no usadas y malas prácticas"
  - "Todos los análisis"
  (multiSelect: true)

---

## AN.3: Código muerto

Analizar todos los fuentes para detectar:

### Funciones nunca llamadas:
- Para cada función declarada en `.srw`, `.sru`, buscar si es invocada desde algún otro lugar
- Excluir funciones de eventos estándar PB (open, close, clicked, etc.) y funciones de ancestros que podrían ser llamadas polimórficamente
- Excluir funciones con prefijo `of_` que sean overrides de ancestros

### Eventos vacíos:
- Buscar eventos declarados pero sin código (solo `call super::` o vacíos)
- Estos son candidatos a eliminar

### Variables de instancia no referenciadas:
- Para cada variable en `type variables`, buscar si es usada en algún evento o función del mismo objeto
- Reportar las que no tienen ninguna referencia

### DataWindows huérfanos:
- Archivos `.srd` que no son referenciados por ningún `.srw` (ni estático ni dinámico)
- Pueden ser DW obsoletos o de testing

### Objetos sin uso:
- Ventanas (`.srw`) que no son abiertas desde ningún otro objeto (`Open(`, `OpenSheet(`, `OpenWithParm(`)
- UserObjects (`.sru`) que no son instanciados ni heredados

Formato del reporte:

```
## Código Muerto

### Funciones nunca llamadas ({cantidad})

| Objeto | Función | Líneas de código | Riesgo |
|---|---|---|---|
| w_clientes | of_export_old() | 45 | Bajo — no referenciada en ningún objeto |
| nvo_utils | of_format_v1() | 12 | Medio — posible llamada dinámica |

### Eventos vacíos ({cantidad})

| Objeto | Evento | Contenido |
|---|---|---|
| w_productos | resize | solo call super |
| w_ordenes | other | vacío |

### Variables no referenciadas ({cantidad})

| Objeto | Variable | Tipo |
|---|---|---|
| w_clientes | is_old_filter | string |

### DataWindows huérfanos ({cantidad})

| DataWindow | Archivo | Última modificación |
|---|---|---|
| d_test_grid | d_test_grid.srd | 2024-01-15 |

### Objetos sin uso ({cantidad})

| Objeto | Tipo | Archivo |
|---|---|---|
| w_about_old | Window | w_about_old.srw |
```

---

## AN.4: Problemas de SQL

Analizar sentencias SQL en `.srd` y SQL embebido en `.srw`/`.sru`:

### SELECT * (antipatrón):
- Buscar `SELECT *` o `SELECT tabla.*`
- Reportar con recomendación de listar columnas explícitamente

### SELECT sin WHERE:
- Queries que traen toda la tabla sin filtro
- Excluir tablas de lookup/catálogo pequeñas (si se conoce la BD)
- Reportar con el riesgo de rendimiento

### Posibles N+1:
- Buscar patrones donde dentro de un loop (`for`, `do while`) se ejecuta un SELECT o un Retrieve
- Buscar `dw.Retrieve(` dentro de eventos que se ejecutan por fila (como `itemchanged`, `rowfocuschanged`)

### SQL sin manejo de error:
- Buscar sentencias SQL embebidas que no verifican `SQLCA.SQLCode` después de ejecutarse
- Buscar `dw.Retrieve(` o `dw.Update(` sin verificar el retorno

### Cursores no cerrados:
- Buscar `DECLARE ... CURSOR` y verificar que exista `CLOSE cursor_name` correspondiente
- Reportar cursores que se abren pero no se cierran explícitamente

### Transacciones abiertas:
- Buscar `COMMIT` y `ROLLBACK` y verificar que cada path de ejecución que abre una transacción la cierre
- Buscar `SQLCA.AutoCommit = FALSE` sin `COMMIT`/`ROLLBACK` correspondiente

Formato del reporte:

```
## Problemas de SQL

### SELECT * ({cantidad})

| Objeto | Ubicación | SQL | Recomendación |
|---|---|---|---|
| d_all_products | SQL principal | SELECT * FROM ULProduct | Listar columnas explícitamente |

### SELECT sin WHERE ({cantidad})

| Objeto | Ubicación | Tabla | Filas estimadas |
|---|---|---|---|
| d_all_customers | SQL principal | ULCustomer | Desconocido — riesgo alto |

### Posibles N+1 ({cantidad})

| Objeto | Loop | SQL dentro del loop | Recomendación |
|---|---|---|---|
| w_ordenes | for li_i = 1 to ll_rows | dw_detail.Retrieve(ll_id) | Mover a un solo Retrieve con parámetro |

### SQL sin manejo de error ({cantidad})

| Objeto | Evento/Función | Sentencia | Riesgo |
|---|---|---|---|
| w_clientes | cb_save::clicked | UPDATE ULCustomer... | Alto — no verifica SQLCA.SQLCode |

### Cursores no cerrados ({cantidad})

| Objeto | Cursor | OPEN en | CLOSE encontrado |
|---|---|---|---|
| nvo_export | cur_data | of_export() | No |

### Transacciones abiertas ({cantidad})

| Objeto | AutoCommit=FALSE en | COMMIT/ROLLBACK encontrado |
|---|---|---|
| w_batch | of_process() | Solo COMMIT, falta ROLLBACK en catch |
```

---

## AN.5: Variables no usadas y malas prácticas

### Variables declaradas pero no usadas:
- Buscar en cada evento/función variables locales declaradas que no se referencian en el código posterior
- Patrones: `integer li_xxx`, `string ls_xxx`, etc. sin aparición posterior

### Variables con nombres no descriptivos:
- Detectar variables con nombres de 1-2 caracteres (ej: `i`, `x`, `s`) fuera de loops simples
- Detectar variables que no siguen la convención húngara PB (`li_`, `ls_`, `ll_`, `lb_`, etc.)

### Objetos sin evento error:
- Ventanas que no tienen evento `error` o `systemerror`
- DataWindows que no tienen evento `dberror` o `sqlerror`

### Objetos sin destructor:
- UserObjects que crean instancias (`CREATE`) pero no tienen `DESTROY` correspondiente en el destructor
- Buscar `CREATE` sin `DESTROY` pareado

### MessageBox en lugar de manejo estructurado:
- Buscar `MessageBox(` usado para mostrar errores de SQL o de proceso en lugar de un manejo centralizado
- Reportar como oportunidad de refactoring

### Hardcoded values:
- Buscar strings con nombres de tablas hardcodeados en SQL embebido
- Buscar colores hardcodeados (en lugar de usar `nvo_design_standards`)
- Buscar rutas de archivo hardcodeadas (`C:\`, `\\server\`)

Formato del reporte:

```
## Malas Prácticas

### Variables locales no usadas ({cantidad})

| Objeto | Evento/Función | Variable | Tipo |
|---|---|---|---|
| w_clientes | of_validar | ls_temp | string |

### Nomenclatura incorrecta ({cantidad})

| Objeto | Variable | Sugerencia |
|---|---|---|
| w_ordenes | x | Renombrar a li_index o similar |

### Sin manejo de errores ({cantidad})

| Objeto | Tipo faltante | Riesgo |
|---|---|---|
| w_productos | Sin evento dberror | Alto — errores de BD no controlados |

### CREATE sin DESTROY ({cantidad})

| Objeto | CREATE de | En evento | DESTROY encontrado |
|---|---|---|---|
| nvo_export | nvo_file | of_export() | No |

### Valores hardcodeados ({cantidad})

| Objeto | Ubicación | Valor | Sugerencia |
|---|---|---|---|
| w_config | of_save | "C:\\datos\\config.ini" | Parametrizar ruta |
```

---

## AN.6: Generar reporte HTML

Generar archivo `documentacion_pb/analisis_codigo.html` (o como archivo independiente `analisis_codigo.html` si no existe `documentacion_pb/`).

El reporte HTML incluye:

- **Dashboard resumen:** contadores por categoría con semáforo visual:
  - Verde (0 hallazgos)
  - Amarillo (1-5 hallazgos)
  - Rojo (6+ hallazgos)
- **Secciones colapsables** por cada tipo de análisis
- **Links** a las páginas de objetos en `documentacion_pb/objetos/` (si existen)
- **Priorización:** cada hallazgo con nivel de riesgo (Alto/Medio/Bajo)
- CSS autocontenido, sin dependencias externas

Abrir el reporte en el navegador:
```
start analisis_codigo.html
```

---

## AN.7: Resumen final

Mostrar al usuario:
- Total de archivos analizados
- Hallazgos por categoría y nivel de riesgo
- Top 5 hallazgos más críticos
- Recomendación general de calidad del código
