# Estándares Visuales PowerBuilder 2022

**Guía Técnica de Implementación**
Versión 2.0 - Junio 2026

---

## Tabla de Contenidos

1. [Introducción](#1-introducción)
2. [Estructura del Proyecto](#2-estructura-del-proyecto)
3. [Paleta de Colores](#3-paleta-de-colores)
4. [Tipografía Estándar](#4-tipografía-estándar)
5. [Dimensiones de Controles](#5-dimensiones-de-controles)
6. [Implementación Paso a Paso](#6-implementación-paso-a-paso)
7. [Ejemplos Prácticos](#7-ejemplos-prácticos)
8. [Fórmulas de Conversión](#8-fórmulas-de-conversión)

---

## 1. Introducción

Este documento describe la estrategia de estandarización visual para todos los sistemas PowerBuilder 2022 de tu organización. El objetivo es garantizar que las 200-500 pantallas y reportes mantengan una apariencia consistente, profesional y fácil de usar.

Los estándares incluyen:

- Paleta de colores unificada (14 colores)
- Tipografía consistente (fuentes, tamaños, pesos)
- Dimensiones estándar para campos, botones y espaciado
- Posicionamiento consistente de logos y elementos

---

## 2. Estructura del Proyecto

### 2.1 Componentes Principales

| Componente | Descripción | Archivo |
|---|---|---|
| NVO Estándares | Objeto que centraliza colores, fuentes, tamaños | `nvo_design_standards.sru` |
| Ventana Base | Ventana ancestro que heredan todos los formularios | `w_std_window.srw` |
| Ancestro Button | CommandButton con estilos primary/secondary/success/danger/warning/cancel | `u_cb.sru` |
| Ancestro DataWindow | DataWindow con estilos de header y colores estándar | `u_dw.sru` |
| Ancestro StaticText | Etiquetas con estilos title/header/subtitle/base/small | `u_st.sru` |
| Ancestro EditMask | EditMask con tamaños y validación visual | `u_em.sru` |
| Ancestro SingleLineEdit | SingleLineEdit con tamaños y validación visual | `u_sle.sru` |
| Ancestro DropDownListBox | DropDownListBox con estilos estándar | `u_ddlb.sru` |
| Ancestro MultiLineEdit | MultiLineEdit con estilos estándar | `u_mle.sru` |
| Ejemplo completo | Ventana de ejemplo con todos los controles | `w_ejemplo_cliente.srw` |

---

## 3. Paleta de Colores

Todos los colores están centralizados en el objeto `nvo_design_standards`. Utiliza estos códigos RGB para mantener consistencia:

### 3.1 Colores de acción

| Nombre | Código RGB | Hex | Long PB | Uso |
|---|---|---|---|---|
| Primary | `RGB(25, 103, 171)` | `#1967AB` | `11233049` | Botones principales, fondos de header |
| Secondary | `RGB(108, 117, 125)` | `#6C757D` | `8222060` | Elementos secundarios |
| Success | `RGB(40, 167, 69)` | `#28A745` | `4564776` | Confirmación, guardar |
| Warning | `RGB(255, 193, 7)` | `#FFC107` | `508415` | Advertencias |
| Danger | `RGB(220, 53, 69)` | `#DC3545` | `4535772` | Errores, eliminar |
| Info | `RGB(23, 162, 184)` | `#17A2B8` | `12100119` | Información |

### 3.2 Colores de interfaz

| Nombre | Código RGB | Hex | Long PB | Uso |
|---|---|---|---|---|
| Light | `RGB(248, 249, 250)` | `#F8F9FA` | `16447992` | Fondo botón cancel, fondos claros |
| Dark | `RGB(33, 37, 41)` | `#212529` | `2696481` | Fondo oscuro |
| Border | `RGB(206, 212, 218)` | `#CED4DA` | `14341326` | Bordes de controles |
| Background | `RGB(255, 255, 255)` | `#FFFFFF` | `16777215` | Fondo de ventanas y campos |
| Disabled | `RGB(200, 200, 200)` | `#C8C8C8` | `13158600` | Controles deshabilitados |
| Protected | `RGB(255, 243, 205)` | `#FFF3CD` | `13431551` | Fondo de campos protegidos, calculados o taborder=0 en DW |
| Hover | `RGB(10, 78, 145)` | `#0A4E91` | `9522698` | Hover de botones |

### 3.3 Colores de texto

| Nombre | Código RGB | Hex | Long PB | Uso |
|---|---|---|---|---|
| Text Primary | `RGB(33, 37, 41)` | `#212529` | `2696481` | Texto principal oscuro |
| Text Secondary | `RGB(108, 117, 125)` | `#6C757D` | `8222060` | Texto secundario gris |

### 3.4 Fórmula de conversión RGB a Long PB

```
Long = R + (G × 256) + (B × 65536)
```

Ejemplo: `RGB(25, 103, 171)` → `25 + (103 × 256) + (171 × 65536)` = `11233049`

### 3.5 Valor especial

| Valor | Long PB | Uso |
|---|---|---|
| Transparente | `67108864` | No usar en StaticText — usar `il_color_background` (16777215) |

---

## 4. Tipografía Estándar

### 4.1 Fuentes

- **Fuente Principal:** Segoe UI
- **Fuente Monoespaciada:** Consolas (para código/datos)

### 4.2 Tamaños de Fuente

| Elemento | Tamaño | TextSize PB |
|---|---|---|
| Base | 10pt | `-10` |
| Pequeño | 9pt | `-9` |
| Grande | 12pt | `-12` |
| Títulos | 14pt | `-14` |
| Encabezados | 11pt | `-11` |

### 4.3 Fórmula TextSize

En archivos exportados PB (.srw/.sru), TextSize es simplemente el negativo del tamaño en puntos:

```
TextSize = -(tamaño_en_puntos)
```

Ejemplo: 10pt → `-10`, 14pt → `-14`

---

## 5. Dimensiones de Controles

> **Nota:** Todas las dimensiones en este documento están en **PowerBuilder Units (PBU)**, que es la unidad nativa de PB. 1 PBU NO es igual a 1 píxel. La relación depende de la resolución y DPI del sistema. Las propiedades Width, Height, X, Y en archivos .srw/.sru siempre usan PBU.

### 5.1 Campos de Entrada (SingleLineEdit, EditMask, DropDownListBox)

| Propiedad | Valor PBU | Variable NVO |
|---|---|---|
| Altura | 88 | `ii_field_height` |
| Ancho pequeño | 400 | `ii_field_width_small` |
| Ancho medio | 720 | `ii_field_width_medium` |
| Ancho grande | 1200 | `ii_field_width_large` |
| Ancho extra grande | 2000 | `ii_field_width_xlarge` |

### 5.1b Campo Multilinea (MultiLineEdit)

| Propiedad | Valor PBU | Variable NVO |
|---|---|---|
| Altura | 320 | `ii_field_height_tall` |
| Ancho | 2000 | `ii_field_width_xlarge` |

### 5.2 Botones

| Propiedad | Valor PBU | Variable NVO |
|---|---|---|
| Altura | 112 | `ii_button_height` |
| Ancho pequeño | 240 | `ii_button_width_small` |
| Ancho normal | 400 | `ii_button_width_normal` |
| Ancho grande | 600 | `ii_button_width_large` |

### 5.3 Espaciado

| Propiedad | Valor PBU | Variable NVO |
|---|---|---|
| Margen estándar | 40 | `ii_margin` |
| Margen grande | 80 | `ii_margin_large` |
| Padding interno | 20 | `ii_padding` |
| Espaciado entre elementos | 60 | `ii_spacing` |
| Ancho de bordes | 4 | `ii_border_width` |

### 5.3b Etiquetas (StaticText)

| Propiedad | Valor PBU | Notas |
|---|---|---|
| Altura por defecto | 76 | Más baja que campos editables para alineación visual |
| Ancho por defecto | 800 | Ajustable según contenido |
| BackColor | 16777215 | Mismo fondo de la ventana (`il_color_background`) |

### 5.3c DataWindow (contenedor)

| Propiedad | Valor PBU | Notas |
|---|---|---|
| Ancho por defecto | 2000 | Ajustable según diseño |
| Altura por defecto | 1200 | Ajustable según diseño |

### 5.4 Posicionamiento de Ventana

| Propiedad | Valor PBU | Variable NVO |
|---|---|---|
| Ancho mínimo ventana | 2400 | `ii_window_min_width` |
| Alto mínimo ventana | 1600 | `ii_window_min_height` |
| Ancho logo | 600 | `ii_logo_width` |
| Alto logo | 200 | `ii_logo_height` |
| Posición X logo | 40 | `ii_logo_position_x` |
| Posición Y logo | 40 | `ii_logo_position_y` |

### 5.5 3DLook (aspecto tridimensional)

| Propiedad | Valor | Variable NVO |
|---|---|---|
| 3DLook activo | Sí | `ib_3dlook` |

El aspecto 3D se implementa **únicamente en design-time** (propiedades del bloque `type` en el archivo exportado):

Se aplica a través de la propiedad `BorderStyle`. Cuando 3DLook está activo, usar `BorderStyle=StyleLowered!` (borde 3D hundido). Cuando está inactivo, usar `BorderStyle=StyleBox!` (borde plano). Aplica a:
- `SingleLineEdit` / `u_sle`
- `EditMask` / `u_em`
- `MultiLineEdit` / `u_mle`

**NO aplica a:**
- `DropDownListBox` — no tiene propiedad `BorderStyle` en PB
- `DataWindow` — no tiene `Border3D` ni `BackColor` como propiedades de design-time ni de runtime en el contenedor `.srw`. El aspecto visual del DataWindow se controla dentro del `.srd`
- `StaticText`, `GroupBox`, `Picture`, `Line`, `Rectangle`, `Oval` — controles de solo visualización

---

## 6. Implementación Paso a Paso

### 6.1 Paso 1: Importar los Archivos

Importar en una PBL del proyecto:

1. `nvo_design_standards.sru` - Objeto de estándares
2. `w_std_window.srw` - Ventana base
3. `u_cb.sru` - Ancestro CommandButton
4. `u_dw.sru` - Ancestro DataWindow
5. `u_st.sru` - Ancestro StaticText
6. `u_em.sru` - Ancestro EditMask
7. `u_sle.sru` - Ancestro SingleLineEdit
8. `u_ddlb.sru` - Ancestro DropDownListBox
9. `u_mle.sru` - Ancestro MultiLineEdit

### 6.2 Paso 2: Heredar de w_std_window

En cada ventana de formulario, establecer la herencia de `w_std_window`:

```powerscript
global type w_mi_ventana from w_std_window
  int Width=3200
  int Height=2400
end type
```

Al heredar de `w_std_window`, el evento `open` automáticamente ejecuta `of_init()` que aplica los estilos de ventana.

### 6.3 Paso 3: Usar ancestros para controles

Declarar los controles usando los ancestros en lugar de controles nativos:

```powerscript
type cb_guardar from u_cb within w_mi_ventana
end type
type sle_nombre from u_sle within w_mi_ventana
end type
type st_titulo from u_st within w_mi_ventana
end type
```

### 6.4 Paso 4: Evento Open (opcional)

El evento Open puede usarse para operaciones limitadas. **La mayoría de propiedades visuales (fuentes, colores, bordes) solo se pueden definir en design-time** (bloque `type` del archivo exportado), NO en runtime.

Las funciones `of_apply_standard_*` solo pueden modificar `Height` y `Width`:

```powerscript
event open;call super::open;
of_apply_standard_button_style(cb_guardar, "primary")
of_apply_standard_field_style(sle_nombre, "large")
of_center_window()
end event
```

> **Nota:** Los colores (`BackColor`, `TextColor`), fuentes (`FaceName`, `TextSize`, `Weight`) y bordes (`BorderStyle`) se definen en las propiedades de design-time de cada control, ya sea en el ancestro (ej: `u_cb.sru` bloque `type`) o directamente en el `.srw` de la ventana.

---

## 7. Ejemplos Prácticos

### 7.1 Crear un Formulario Estándar

Incluido: `w_ejemplo_cliente.srw`

- Ventana hereda de `w_std_window`
- Controles declarados como `u_cb`, `u_sle`, `u_st` (ancestros)
- Evento Open aplica estilos con `of_apply_standard_*`
- Resultado: ventana con look consistente

### 7.2 Estilos de Botones disponibles

| Estilo | BackColor | TextColor | Uso |
|---|---|---|---|
| `"primary"` | Primary (azul) | Blanco | Acción principal |
| `"secondary"` | Secondary (gris) | Blanco | Acción secundaria |
| `"success"` | Success (verde) | Blanco | Confirmar, exportar |
| `"danger"` | Danger (rojo) | Blanco | Eliminar, error |
| `"warning"` | Warning (amarillo) | Text Primary | Advertencia |
| `"cancel"` | Light (gris claro) | Text Primary | Cancelar |

### 7.3 Estilos de Labels disponibles

| Estilo | Tamaño | Peso | Color |
|---|---|---|---|
| `"title"` | 14pt | Bold | Primary |
| `"header"` | 11pt | Bold | Text Primary |
| `"subtitle"` | 10pt | Normal | Text Secondary |
| `"base"` | 10pt | Normal | Text Primary |
| `"small"` | 9pt | Normal | Text Secondary |

### 7.4 Ventajas de este Enfoque

- **Cambios centralizados:** Modifica colores una sola vez en `nvo_design_standards`
- **Consistencia:** Todas las ventanas se ven iguales
- **Mantenimiento:** Fácil de mantener y actualizar
- **Productividad:** Ahorra tiempo en 200-500 pantallas

---

## 8. Fórmulas de Conversión

### 8.1 RGB a Long PB

```
Long = R + (G × 256) + (B × 65536)
```

### 8.2 Long PB a RGB

```
B = Long / 65536  (parte entera)
G = (Long - B × 65536) / 256  (parte entera)
R = Long - B × 65536 - G × 256
```

### 8.3 Puntos a TextSize PB

```
TextSize = -(puntos)
```

### 8.4 PBU (nota informativa)

PowerBuilder Units dependen de la resolución del sistema. En general a 96 DPI:
- 1 PBU horizontal ≈ 1/32 del ancho promedio de un carácter
- 1 PBU vertical ≈ 1/32 de la altura de un carácter
- Aproximadamente: 4 PBU ≈ 1 píxel (varía por sistema)

Las dimensiones en este documento están calibradas para resolución estándar de 96 DPI.

---

---

## 9. Formato de Archivos PB Exportados

### 9.1 Requisitos de formato

| Requisito | Valor | Notas |
|---|---|---|
| Terminaciones de línea | CRLF (`\r\n`) | LF solo causa error `C0113` al importar |
| Codificación | ANSI (Windows-1252) | UTF-8 causa caracteres garbled |
| BOM | Ninguno | BOM impide reconocer `$PBExportHeader$` |
| Header | `$PBExportHeader$nombre.srx` | NO usar formato `libraryname.pbl.objectname` |

### 9.2 Reglas de código en type variables

- Solo valores literales en inicialización de variables de instancia
- NO usar `RGB()` ni otras funciones — precalcular como `long`
- Evitar bloques de comentarios decorativos entre declaraciones

### 9.3 Propiedades runtime vs design-time

La mayoría de propiedades visuales de controles PB **solo se definen en design-time** (bloque `type ... end type`). Intentar modificarlas en runtime causa error `C0019: Incompatible property`.

**Design-time (bloque type):** `FaceName`, `TextSize`, `Weight`, `BackColor`, `TextColor`, `BorderStyle`, `Height`, `Width`

**Runtime (código):** Solo `Height`, `Width`, `window.BackColor`, y `datawindow.Object.DataWindow.*`

*Versión 2.1 - Junio 2026*
