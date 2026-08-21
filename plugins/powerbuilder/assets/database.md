# Esquema de base de datos
Motor: SQL Anywhere 17
Base: custdb
Esquema: DBA
Actualizado: 2026-06-20

> Detalle completo con diagrama ER y relaciones en [REVERSA_CUSTDB.md](REVERSA_CUSTDB.md)

## Tablas

### DBA.ULCustomer
| Columna | Tipo | Nullable | Default | Notas |
|---------|------|----------|---------|-------|
| cust_id | INTEGER | NO | NULL | PK |
| cust_name | VARCHAR(30) | SÍ | NULL | Índice único: ULCustomerName |
| last_modified | TIMESTAMP | SÍ | CURRENT TIMESTAMP | |

### DBA.ULEmployee
| Columna | Tipo | Nullable | Default | Notas |
|---------|------|----------|---------|-------|
| emp_id | INTEGER | NO | NULL | PK |
| emp_name | VARCHAR(30) | SÍ | NULL | Índice: ULEmployeeName |

### DBA.ULProduct
| Columna | Tipo | Nullable | Default | Notas |
|---------|------|----------|---------|-------|
| prod_id | INTEGER | NO | NULL | PK |
| price | INTEGER | SÍ | NULL | |
| prod_name | VARCHAR(30) | SÍ | NULL | Índice: ULProductName |

### DBA.ULOrder
| Columna | Tipo | Nullable | Default | Notas |
|---------|------|----------|---------|-------|
| order_id | INTEGER | NO | NULL | PK |
| cust_id | INTEGER | NO | NULL | FK → ULCustomer.cust_id |
| prod_id | INTEGER | NO | NULL | FK → ULProduct.prod_id |
| emp_id | INTEGER | NO | NULL | FK → ULEmployee.emp_id |
| disc | INTEGER | SÍ | NULL | Descuento |
| quant | INTEGER | NO | NULL | Cantidad |
| notes | VARCHAR(50) | SÍ | NULL | |
| status | VARCHAR(20) | SÍ | NULL | |
| last_modified | TIMESTAMP | SÍ | CURRENT TIMESTAMP | |

### DBA.ULEmpCust
| Columna | Tipo | Nullable | Default | Notas |
|---------|------|----------|---------|-------|
| emp_id | INTEGER | NO | NULL | PK, FK → ULEmployee.emp_id |
| cust_id | INTEGER | NO | NULL | PK, FK → ULCustomer.cust_id |
| action | CHAR(1) | SÍ | NULL | |
| last_modified | TIMESTAMP | SÍ | CURRENT TIMESTAMP | |

### DBA.ULCustomerIDPool
| Columna | Tipo | Nullable | Default | Notas |
|---------|------|----------|---------|-------|
| pool_cust_id | INTEGER | NO | AUTOINCREMENT | PK |
| pool_emp_id | INTEGER | NO | NULL | FK → ULEmployee.emp_id |
| last_modified | TIMESTAMP | SÍ | CURRENT TIMESTAMP | |

### DBA.ULOrderIDPool
| Columna | Tipo | Nullable | Default | Notas |
|---------|------|----------|---------|-------|
| pool_order_id | INTEGER | NO | AUTOINCREMENT | PK |
| pool_emp_id | INTEGER | NO | NULL | FK → ULEmployee.emp_id |
| last_modified | TIMESTAMP | SÍ | CURRENT TIMESTAMP | |

### DBA.ULIdentifyEmployee_nosync
| Columna | Tipo | Nullable | Default | Notas |
|---------|------|----------|---------|-------|
| emp_id | INTEGER | NO | NULL | PK |

### DBA.app_users
| Columna | Tipo | Nullable | Default | Notas |
|---------|------|----------|---------|-------|
| user_id | INTEGER | NO | AUTOINCREMENT | PK |
| username | VARCHAR(50) | NO | | Único |
| password_hash | VARCHAR(200) | NO | | bcrypt |
| full_name | VARCHAR(100) | NO | | |
| active | INTEGER | NO | 1 | 1=activo |
| created_at | TIMESTAMP | NO | CURRENT TIMESTAMP | |

---

## Relaciones

| FK | Tabla hija | Columna hija | Tabla padre | Columna padre |
|---|---|---|---|---|
| ULEmployee | ULCustomerIDPool | pool_emp_id | ULEmployee | emp_id |
| ULCustomer | ULEmpCust | cust_id | ULCustomer | cust_id |
| ULEmployee | ULEmpCust | emp_id | ULEmployee | emp_id |
| ULCustomer | ULOrder | cust_id | ULCustomer | cust_id |
| ULEmployee | ULOrder | emp_id | ULEmployee | emp_id |
| ULProduct | ULOrder | prod_id | ULProduct | prod_id |
| ULEmployee | ULOrderIDPool | pool_emp_id | ULEmployee | emp_id |

---

## Cambios pendientes de aplicar

### Auditoría de ULCustomer
- Script: `scripts/001_crear_auditoria_ULCustomer.sql`
- Rollback: `scripts/001_rollback_auditoria_ULCustomer.sql`
- Estado: pendiente

### Tabla app_users (autenticación)
- Script: `scripts/002_crear_app_users.sql`
- Estado: pendiente
