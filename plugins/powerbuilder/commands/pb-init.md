# Skill: PowerBuilder - Init (Onboarding)

> Ejecuta el onboarding completo del proyecto: documentación técnica + documentación de BD en secuencia automática.
> Se invoca como `/pb-init`.

---

## INIT.1: Explicar el proceso

Informar al usuario:

> **Onboarding del proyecto PowerBuilder**
>
> Este flujo ejecutará automáticamente los siguientes pasos en secuencia:
>
> 1. **Documentar** — Genera documentación HTML navegable del proyecto (ventanas, DataWindows, objetos, SQL, jerarquías)
> 2. **BD** — Genera documentación de base de datos a partir del código fuente
>
> Al terminar, el proyecto estará listo para usar `/pb-codigo` (asistente de desarrollo).

Preguntar al usuario usando AskUserQuestion:
- "¿Deseas iniciar el onboarding completo?"
- Opciones:
  - "Sí, iniciar" — ejecutar la secuencia completa
  - "No, cancelar" — fin del flujo

---

## INIT.2: Ejecutar flujo Documentar

Ejecutar el flujo Documentar completo (D.1 → D.5 del skill `/pb-documentar`) con el siguiente comportamiento:

- Si ya existe `documentacion_pb/`, preguntar si sobreescribir o actualizar (mismo D.2)
- Si no existe, crear desde cero (sin preguntar — es init)
- **NO ofrecer la opción "Comentar"** en init — es un flujo automático

Al terminar el flujo Documentar, **no detenerse**: continuar automáticamente con INIT.3.

---

## INIT.3: Ejecutar flujo BD

Ejecutar el flujo BD (del skill `/pb-bd`) con el siguiente comportamiento:

- Saltear BD.1 (la documentación acaba de ser generada, no hay que verificar)
- Ir directo a BD.2 (elegir origen)
- Si el usuario ya tiene un archivo de reversa, ofrecer linkear
- Si no, generar automáticamente desde la documentación

Al terminar, continuar con INIT.4.

---

## INIT.4: Resumen de onboarding

Mostrar resumen consolidado:

```
## Onboarding completo

### Documentación generada:
- Carpeta: documentacion_pb/
- Archivos HTML: {cantidad}
- Objetos documentados: {cantidad por tipo}

### Base de datos:
- Archivo: {nombre del archivo de BD}
- Tablas detectadas: {cantidad}
- Relaciones: {cantidad}

### Proyecto listo para:
- `/pb-codigo` — Asistente de desarrollo (crear, modificar, explicar)
- `/pb-analizar` — Análisis de calidad de código
- `/pb-facelift` — Estandarización visual

### Hallazgos del análisis inicial:
- DataWindows huérfanos: {cantidad} (ver documentación)
- DW referenciados pero inexistentes: {cantidad} (ver documentación)
```
