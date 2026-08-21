# Skill: PowerBuilder - Estandarización Visual y Migración

Skill de Claude Code para proyectos PowerBuilder 2022 en adelante. Incluye estandarización visual, documentación, análisis de código y asistente de desarrollo.

---

## Comandos disponibles

| Comando | Descripción |
|---|---|
| `/pb-facelift` | Estandarización visual completa: Windows → DataWindows CRUD → Reportes |
| `/pb-facelift estandar` | Solo ajustar estándares visuales + generar mock |
| `/pb-facelift mock` | Solo generar mock HTML con los estándares actuales |
| `/pb-documentar` | Generar documentación técnica HTML navegable del proyecto |
| `/pb-bd` | Generar o linkear documentación de base de datos |
| `/pb-codigo` | Asistente de desarrollo: crear, modificar o explicar objetos PB |
| `/pb-analizar` | Análisis de calidad de código (linter PB) |
| `/pb-impacto` | Análisis de impacto: qué objetos PB se afectan al modificar una tabla/columna/SP |
| `/pb-mantenedor` | Generar ventana CRUD (mantenedor) completa a partir de una tabla |
| `/pb-maestro-detalle` | Generar cabecera + una o varias tablas de detalle (lista → zoom) |
| `/pb-carga-directa` | Generar mantenedor sin lista previa: búsqueda por criterios y navegación registro a registro |
| `/pb-jerarquia` | Generar ventana CRUD de N niveles encadenados (A → B → C) con filtrado en cascada |
| `/pb-init` | Onboarding completo: ejecuta documentar → bd en secuencia |

### Flujo recomendado para un proyecto nuevo:

1. `/pb-init` — genera documentación + BD (o ejecutar `/pb-documentar` y `/pb-bd` por separado)
2. `/pb-codigo` — asistente de desarrollo (requiere que init/documentar+bd se hayan ejecutado)
3. `/pb-mantenedor`, `/pb-maestro-detalle`, `/pb-carga-directa` o `/pb-jerarquia` — generar los objetos CRUD a partir de las tablas
4. `/pb-facelift` — estandarización visual cuando se quiera unificar el look & feel
5. `/pb-analizar` — análisis de calidad de código en cualquier momento

---

## Archivos de referencia del plugin

Los estándares y objetos ancestro que usan estos comandos vienen incluidos en el plugin, en `${CLAUDE_PLUGIN_ROOT}/assets/`:

| Archivo | Uso |
|---|---|
| `ESTANDARES_POWERBUILDER_2022.md` | Estándares visuales vigentes (colores, tipografía, dimensiones) |
| `nvo_design_standards.sru` | NVO centralizado de estándares visuales |
| `w_std_window.srw`, `w_base.srw` | Ventanas ancestro |
| `u_cb / u_dw / u_st / u_em / u_sle / u_ddlb / u_mle .sru` | Controles ancestro |
| `REGLAS_BD.md`, `database.md`, `config.md` | Plantillas de documentación de BD y configuración |

Regla: si el proyecto actual ya tiene su propia copia de alguno de estos archivos, **usar la del proyecto**. Los de `assets/` son solo la plantilla base — cópialos al proyecto antes de modificarlos, nunca los edites dentro del plugin (se pierden al actualizar).

---

## Mostrar esta ayuda

Si el skill se invoca como `/powerbuilder` sin argumento o con un argumento no reconocido, mostrar la tabla de comandos de arriba y una breve descripción de cada uno. NO ejecutar ningún flujo.

Si se invoca con un argumento que coincida con un comando antiguo, redirigir:

| Argumento antiguo | Redirigir a |
|---|---|
| `facelift` | `/pb-facelift` |
| `estandar` | `/pb-facelift estandar` |
| `mock` | `/pb-facelift mock` |
| `documentar` | `/pb-documentar` |
| `bd` | `/pb-bd` |
| `codigo` | `/pb-codigo` |
| `analizar` | `/pb-analizar` |
| `impacto` | `/pb-impacto` |
| `mantenedor` | `/pb-mantenedor` |
| `maestro-detalle` | `/pb-maestro-detalle` |
| `carga-directa` | `/pb-carga-directa` |
| `jerarquia` | `/pb-jerarquia` |
| `init` | `/pb-init` |

Ejecutar el skill correspondiente directamente (el usuario no necesita volver a escribir el comando).
