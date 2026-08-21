# PBCLAUDESKILL — Marketplace de plugins Claude Code

Marketplace público del equipo para compartir skills de Claude Code. Hoy publica un plugin: **PowerBuilder Toolkit**.

## Instalación (para el equipo)

Dentro de Claude Code, una sola vez:

```
/plugin marketplace add aslachevsky/PBCLAUDESKILL
/plugin install powerbuilder@pbclaudeskill
```

Si el resumen de instalación dice `Run /reload-plugins to activate.`, ejecutá `/reload-plugins`.

> El repo es público: cualquiera con el link puede clonarlo, no hace falta acceso de lectura otorgado en GitHub. Igual necesitás tener `git` disponible (HTTPS o SSH) para que `marketplace add` pueda clonarlo.

## Uso

Los comandos quedan namespaceados con el nombre del plugin:

```
/powerbuilder:powerbuilder        → ayuda / índice de comandos
/powerbuilder:pb-init             → onboarding: documentar + BD
/powerbuilder:pb-documentar       → documentación técnica HTML navegable
/powerbuilder:pb-bd               → documentación de base de datos
/powerbuilder:pb-codigo           → asistente de desarrollo PB
/powerbuilder:pb-analizar         → linter / calidad de código
/powerbuilder:pb-impacto          → análisis de impacto por tabla/columna/SP
/powerbuilder:pb-facelift         → estandarización visual + mock HTML
/powerbuilder:pb-mantenedor       → generar ventana CRUD desde una tabla
/powerbuilder:pb-maestro-detalle  → cabecera + una o varias tablas de detalle
/powerbuilder:pb-carga-directa    → modelo de carga directa
```

Flujo recomendado en un proyecto nuevo: `pb-init` → `pb-codigo` → `pb-facelift` → `pb-analizar`.

## Actualizaciones

Quien mantiene el plugin:

1. Edita los `.md` en `plugins/powerbuilder/commands/`.
2. **Sube `version`** en `plugins/powerbuilder/.claude-plugin/plugin.json` *y* en el entry de `.claude-plugin/marketplace.json` (ambos deben coincidir; si no cambia la versión, el equipo no recibe la actualización).
3. Commit + push a `main`.

El equipo actualiza con:

```
/plugin marketplace update pbclaudeskill
```

## Estructura

```
PBCLAUDESKILL/
├─ .claude-plugin/marketplace.json      catálogo del marketplace
├─ .gitattributes                       preserva CRLF/ANSI de los .sru/.srw
└─ plugins/powerbuilder/
   ├─ .claude-plugin/plugin.json        manifiesto del plugin
   ├─ commands/                         los comandos pb-*
   └─ assets/                           estándares + objetos ancestro PB
```

## Convención sobre `assets/`

`assets/` es la **plantilla base**, no el estándar vivo de cada proyecto. Si el proyecto sobre el que trabajás ya tiene su propio `ESTANDARES_POWERBUILDER_2022.md` o `nvo_design_standards.sru`, esos mandan. Copiá desde `assets/` al proyecto antes de modificar — editar dentro del plugin no sirve: se sobrescribe en cada actualización.
