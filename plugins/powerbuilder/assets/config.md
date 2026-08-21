# Configuración — MBA Taller IA
Última actualización: 2026-06-20
Estado: En desarrollo

---

## BASE DE DATOS

### Servidor
| Campo | Valor |
|-------|-------|
| Motor | SQL Anywhere 17 |
| Host / Servidor | localhost |
| Puerto | 2638 |
| Base de datos | custdb |
| Esquema | DBA |
| Timeout conexión | 30s |
| SSL/Encrypt | No |

### Autenticación DB
| Campo | Valor |
|-------|-------|
| Usuario | dba |
| Contraseña | [ver .env → DB_CONNECTION_STRING] |
| Tipo auth | SQL Login |

---

## CADENA DE CONEXIÓN (Node.js — ODBC)

```javascript
const connectionString = process.env.DB_CONNECTION_STRING;
// Driver={SQL Anywhere 17};Server=localhost;Port=2638;UID=dba;PWD=***;DBN=custdb
```

---

## AUTENTICACIÓN

| Campo | Valor |
|-------|-------|
| Mecanismo | JWT |
| Secret | [ver .env → JWT_SECRET] |
| Expiración | 24h |
| Transporte | Cookie httpOnly (`token`) |
| Hash contraseñas | bcrypt (rounds: 12) |

---

## VARIABLES DE ENTORNO (.env)

```env
DB_CONNECTION_STRING=Driver={SQL Anywhere 17};Server=localhost;Port=2638;UID=dba;PWD=sql;DBN=custdb
JWT_SECRET=cambiar-este-secret-en-produccion-abc123
JWT_EXPIRES_IN=24h
PORT=3000
NODE_ENV=development
```

> El archivo `.env` nunca se sube al repositorio. Está en `.gitignore`.

---

## SEGURIDAD CRÍTICA

### Obligatorio antes de ir a producción
- [ ] Cambiar TODAS las contraseñas por defecto
- [ ] Usar contraseñas fuertes: mínimo 12 caracteres
- [ ] `JWT_SECRET` generado aleatoriamente (mín. 32 chars): `openssl rand -base64 32`
- [ ] HTTPS / TLS habilitado
- [ ] Archivo `.env` en `.gitignore`
- [ ] CORS configurado
- [ ] Rate limiting en endpoints de auth
- [ ] Validación de inputs en el servidor
- [ ] Errores de DB no expuestos al cliente

---

## ROLES Y PERMISOS

| Rol | Descripción | Permisos |
|-----|-------------|----------|
| ADMIN | Administrador total | Todo |

---

## SERVIDOR NODE

| Campo | Valor |
|-------|-------|
| Puerto | `process.env.PORT` (default: 3000) |
| Archivos estáticos | `/public` |
| Entry point | `server.js` |
| Inicio dev | `npm run dev` (nodemon) |
| Inicio prod | `node server.js` |
| Driver DB | `odbc` (npm) |

---

## STACK TÉCNICO

| Capa | Tecnología |
|------|-----------|
| Backend | Node.js + Express |
| Base de datos | SQL Anywhere 17 (ODBC) |
| Frontend | Vanilla HTML/CSS/JS (SPA) |
| Autenticación | JWT en cookie httpOnly |
| Multi-tenant | No |
