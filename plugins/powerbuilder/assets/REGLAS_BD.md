# Reglas de trabajo sobre la base de datos

Estas reglas aplican para cualquier cambio solicitado sobre la base `custdb`.

## 0. Motor de base de datos

Estamos utilizando SQL Anywhere 17.

Los scripts SQL deben generarse con sintaxis compatible con SQL Anywhere 17.

## 1. Mantener la reversa actualizada

Cualquier cambio de estructura debe reflejarse tambien en `REVERSA_CUSTDB.md`.

Esto incluye, como minimo:

- Creacion, modificacion o eliminacion de tablas.
- Creacion, modificacion o eliminacion de columnas.
- Cambios en tipos de datos, nulabilidad o valores por defecto.
- Cambios en claves primarias, claves foraneas, indices o constraints.
- Creacion, modificacion o eliminacion de triggers.
- Creacion, modificacion o eliminacion de tablas de auditoria.

## 2. Generar scripts, no aplicar cambios directos

Cuando se solicite un cambio en la base de datos, se deben generar los scripts SQL necesarios.

No se deben aplicar cambios directamente sobre la base, salvo que se indique explicitamente lo contrario.

## 3. Nomenclatura de triggers

Los triggers deben nombrarse con el siguiente formato:

```text
tr + primera letra de la accion + _ + nombre_de_la_tabla
```

Ejemplos:

- Insert sobre `ULOrder`: `tri_ULOrder`
- Update sobre `ULOrder`: `tru_ULOrder`
- Delete sobre `ULOrder`: `trd_ULOrder`

## 4. Nomenclatura de tablas de auditoria

Las tablas de auditoria deben nombrarse con el siguiente formato:

```text
audit_ + nombre_de_la_tabla
```

Ejemplos:

- Auditoria de `ULOrder`: `audit_ULOrder`
- Auditoria de `ULCustomer`: `audit_ULCustomer`

## 5. Cambios sobre tablas con auditoria

Si se solicita modificar una tabla y esa tabla tiene objetos de auditoria asociados, se debe emitir un warning antes de generar la solucion.

Ademas del script de cambio de la tabla principal, se deben generar los scripts necesarios para ajustar los objetos de auditoria relacionados.

Esto incluye, como minimo:

- Cambios en la tabla `audit_ + nombre_de_la_tabla`.
- Cambios en triggers de auditoria `tri_`, `tru_` y `trd_`.
- Scripts de rollback de los cambios sobre la tabla principal y los objetos de auditoria.
- Actualizacion de `REVERSA_CUSTDB.md` con el cambio propuesto o aplicado, segun corresponda.
