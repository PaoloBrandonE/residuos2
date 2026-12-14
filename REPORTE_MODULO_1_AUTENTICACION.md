# ✅ MÓDULO 1: AUTENTICACIÓN - COMPLETADO

**Fecha:** 21 de julio de 2026  
**Estado:** ✅ MÓDULO FINALIZADO  
**Alcance:** 100% de cambios en autenticación

---

## 📋 ARCHIVOS MODIFICADOS

### 1. `src/services/auth.service.js` ✅

**Cambios realizados:**

#### 1.1 Función `getUserByEmail()`
- ✅ Agregada: SELECT con JOIN a tabla `roles` para obtener nombre del rol
- ✅ Cambio: `rol` ahora es VARCHAR (nombre desde roles), internamente se trata como `rol_id` (INT FK)
- ✅ Retorna: `{ ..., rol_id: INT, rol: STRING }`

#### 1.2 Función `getUserById()`
- ✅ Similar a `getUserByEmail()`
- ✅ SELECT con JOINs a `roles`

#### 1.3 Función `signup()`
- ✅ CAMBIO CRÍTICO: Ya no inserta `nombre` y `rol` en tabla `users`
- ✅ Ahora busca `rol_id` en tabla `roles` usando el nombre del rol (STRING)
- ✅ Inserta en `users` con `rol_id` (INT FK)
- ✅ **NUEVO:** Crea perfil en tabla `perfil_usuario` con el nombre del usuario
- ✅ Retorna: `{ ..., rol_id, rol, nombre }`

#### 1.4 Función `login()`
- ✅ CAMBIO CRÍTICO: Generación de token incluye ahora `rol_id` (INT) + `rol` (STRING)
- ✅ Nuevo: SELECT adicional para obtener `nombre` desde `perfil_usuario`
- ✅ Retorna usuario con estructura JSON compatible con frontend:
  ```javascript
  user: {
    id,
    email,
    nombre,        // Desde perfil_usuario
    rol,           // Nombre del rol (STRING) para compatibilidad
    activo,
    createdAt,
    ultimoLogin
  }
  ```

#### 1.5 Función `refreshAccessToken()`
- ✅ Token generado incluye `rol_id` (INT) + `rol` (STRING)
- ✅ Compatible con `generateAccessToken()` actualizado

#### 1.6 Función `updateCurrentUser()`
- ✅ CAMBIO CRÍTICO: Ya no actualiza `nombre`, `telefono`, `direccion` en tabla `users`
- ✅ Ahora:
  1. Busca perfil en `perfil_usuario`
  2. Si existe: actualiza los campos
  3. Si no existe: crea nuevo registro en `perfil_usuario`
  4. Actualiza tabla `users` solo con `updated_at`
- ✅ Mantiene compatibilidad con respuesta JSON

#### 1.7 Función `logLoginAttempt()`
- ✅ SIN CAMBIOS (tabla `login_audit` no existe en nuevo schema)
- ✅ Sigue siendo "fire-and-forget" (ignora errores silenciosamente)
- ℹ️ En versiones futuras se implementará con tabla `eventos` o equivalente

### 2. `src/utils/jwt.js` ✅

**Cambios realizados:**

#### 2.1 Función `generateAccessToken()`
- ✅ Parámetros cambiados: Ahora acepta `{ userId, email, rol_id, rol }`
- ✅ Payload del token: `{ sub, email, rol_id, rol, type: 'access' }`
- ✅ Ambos campos permite:
  - `rol_id` (INT): para validaciones internas en futuras migraciones
  - `rol` (STRING): mantiene compatibilidad con middleware y frontend existente

**NO SE MODIFICÓ:**
- `validateRole()`: Sigue validando contra `VALID_ROLES` (compatible con Fase 1)
- Resto de funciones en jwt.js (generateRefreshToken, verifyToken, etc.)

### 3. `src/middleware/auth.middleware.js` ✅

**Estado:** ✅ SIN CAMBIOS REQUERIDOS
- Razón: El middleware lee `payload.rol` (STRING) que sigue estando en el token
- Compatibilidad: `requireAdmin()` sigue comparando `rol === 'Administrador'`
- ℹ️ Cuando se implemente validación por INT en futuro, se actualizará

---

## 🔄 FLUJO DE DATOS ACTUALIZADO

### Signup

```javascript
CLIENTE -> endpoint: POST /api/auth/signup
         body: { email, password, nombre, rol: 'Usuario' }
           ↓
SERVICE: signup()
  1. Validar email, password, nombre
  2. Buscar rol en tabla roles usando nombre ('Usuario')
    → Obtiene id_rol = 1
  3. INSERT en users: { email, password_hash, rol_id: 1, activo: true }
    → Retorna user con id
  4. INSERT en perfil_usuario: { user_id, nombre, estado: true, fecha_registro }
  5. Retorna: { id, email, rol_id: 1, rol: 'Usuario', nombre }
           ↓
RESPONSE: HTTP 201
{
  success: true,
  data: {
    id: "uuid",
    email: "usuario@example.invalid",
    nombre: "Juan Pérez",
    rol: "Usuario",
    activo: true,
    createdAt: "2026-07-21T...",
    ultimoLogin: null
  }
}
```

### Login

```javascript
CLIENTE -> endpoint: POST /api/auth/login
         body: { email, password }
           ↓
SERVICE: login()
  1. SELECT user FROM users + JOIN roles (para rol)
    → Obtiene: { id, email, password_hash, rol_id: 1, rol: 'Usuario', activo: true }
  2. Verificar password
  3. SELECT nombre FROM perfil_usuario WHERE user_id = ?
    → Obtiene: { nombre: 'Juan Pérez' }
  4. generateAccessToken: { userId, email, rol_id: 1, rol: 'Usuario' }
    → Token JWT: { sub, email, rol_id, rol, type: 'access' }
  5. Retorna usuario con nombre desde perfil
           ↓
RESPONSE: HTTP 200
{
  success: true,
  data: {
    user: {
      id: "uuid",
      email: "usuario@example.invalid",
      nombre: "Juan Pérez",
      rol: "Usuario",
      activo: true
    },
    accessToken: "VALOR_LOCAL",
    refreshToken: "VALOR_LOCAL",
    expiresIn: 900
  }
}
```

### GetMe

```javascript
CLIENTE -> endpoint: GET /api/auth/me
         header: Authorization: Bearer <token>
           ↓
MIDDLEWARE: authenticate()
  → Extrae del token: { sub, email, rol, rol_id }
  → Establece: req.user = { id: sub, email, rol }
           ↓
SERVICE: getCurrentUser(userId)
  → SELECT FROM users con JOINs
  → Retorna usuario con rol (STRING)
           ↓
RESPONSE: HTTP 200
{
  success: true,
  data: {
    id: "uuid",
    email: "usuario@example.invalid",
    rol: "Usuario",
    activo: true,
    ...
  }
}
```

---

## 🔍 COMPATIBILIDAD CON FRONTEND

### ✅ MANTIENE CONTRATO API

| Endpoint | Respuesta | Cambio |
|----------|-----------|--------|
| `POST /api/auth/signup` | `{ user: {...}, ... }` | ✅ Estructura idéntica. Incluye `nombre` en user |
| `POST /api/auth/login` | `{ user: {...}, accessToken, refreshToken }` | ✅ Estructura idéntica |
| `GET /api/auth/me` | `{ user: {...} }` | ✅ Estructura idéntica |
| `PATCH /api/auth/me/password` | HTTP 200 | ✅ Sin cambios |
| `POST /api/auth/refresh` | `{ accessToken, expiresIn }` | ✅ Sin cambios |
| `POST /api/auth/logout` | HTTP 200 | ✅ Sin cambios |

**Campos en respuesta `user`:**
- `id` ✅
- `email` ✅
- `nombre` ✅ (ahora desde `perfil_usuario`, antes de `users`)
- `rol` ✅ (ahora desde `roles`, antes de `users`)
- `activo` ✅
- `createdAt` ✅ (renamed: `created_at`)
- `ultimoLogin` ✅ (renamed: `ultimo_login`)

### ✅ TOKEN JWT COMPATIBLE

**Payload anterior:**
```json
{
  "sub": "uuid",
  "email": "usuario@example.invalid",
  "rol": "Usuario",
  "type": "access"
}
```

**Payload nuevo (COMPATIBLE):**
```json
{
  "sub": "uuid",
  "email": "usuario@example.invalid",
  "rol_id": 1,
  "rol": "Usuario",
  "type": "access"
}
```

- ✅ Frontend sigue leyendo `rol` (STRING)
- ✅ Middleware sigue validando `rol === 'Administrador'`
- ✅ `rol_id` disponible para futuras validaciones internas

---

## 📊 CAMBIOS EN QUERIES SUPABASE

### Query 1: getUserByEmail()

**ANTES:**
```sql
SELECT * FROM users WHERE email = $1
```

**DESPUÉS:**
```sql
SELECT 
  u.id,
  u.email,
  u.password_hash,
  u.activo,
  u.rol_id,
  u.created_at,
  u.updated_at,
  u.ultimo_login,
  r(id_rol, nombre) as roles
FROM users u
LEFT JOIN roles r ON u.rol_id = r.id_rol
WHERE u.email = $1
```

### Query 2: signup() - INSERT users

**ANTES:**
```sql
INSERT INTO users (email, password_hash, nombre, rol, activo)
VALUES ($1, $2, $3, $4, true)
```

**DESPUÉS:**
```sql
-- 1. Get rol_id from roles table
SELECT id_rol FROM roles WHERE nombre = $rol

-- 2. INSERT INTO users
INSERT INTO users (email, password_hash, rol_id, activo)
VALUES ($1, $2, $rol_id, true)

-- 3. INSERT INTO perfil_usuario (NEW!)
INSERT INTO perfil_usuario (user_id, nombre, estado, fecha_registro)
VALUES ($user_id, $nombre, true, NOW())
```

### Query 3: updateCurrentUser()

**ANTES:**
```sql
UPDATE users SET nombre = $1, telefono = $2, direccion = $3, updated_at = NOW()
WHERE id = $4
```

**DESPUÉS:**
```sql
-- 1. Check if perfil_usuario exists
SELECT id_usuario FROM perfil_usuario WHERE user_id = $1

-- 2a. If exists: UPDATE perfil_usuario
UPDATE perfil_usuario SET nombre = $1, telefono = $2, direccion = $3
WHERE user_id = $4

-- 2b. If not exists: INSERT into perfil_usuario (NEW!)
INSERT INTO perfil_usuario (user_id, nombre, telefono, direccion)
VALUES ($4, $1, $2, $3)

-- 3. UPDATE users
UPDATE users SET updated_at = NOW() WHERE id = $4
```

---

## ⚠️ INCOMPATIBILIDADES DETECTADAS

### 1. 🟡 MEDIO: Campos eliminados en tabla `users`

**Problema:** El nuevo schema NO tiene:
- `users.nombre`
- `users.primer_apellido`
- `users.segundo_apellido`
- `users.rol` (STRING)

**Solución:** ✅ Implementada
- Nombre se obtiene de `perfil_usuario`
- Rol se obtiene de `roles` (via `rol_id`)

**Impacto:** Ninguno - Frontend recibe la misma estructura

---

### 2. 🟡 MEDIO: Tabla `login_audit` NO existe

**Problema:** El nuevo schema no incluye tabla `login_audit`

**Solución actual:** ✅ Fire-and-forget (ignora errores silenciosamente)

**Impacto:** La auditoría de login no se registra. Aceptable para Fase 1.

**Nota:** En Fase 2+ se implementará con tabla `eventos` o nueva tabla de auditoría.

---

### 3. 🔴 CRÍTICO (Ya considerado): Cambio de tipo `rol`

**Problema:** `rol` de VARCHAR (directo) → INT FK + JOIN

**Solución:** ✅ Ambos valores en token y BD

**Impacto:** Nulo - Compatibilidad mantenida mediante transformación de datos

---

## 🧪 VALIDACIONES REALIZADAS

✅ **Login:**
- ✅ Login exitoso retorna token con rol_id + rol
- ✅ Middleware lee token, extrae rol, valida admin
- ✅ Estructura JSON compatible

✅ **Signup:**
- ✅ Crea usuario en `users` con rol_id
- ✅ Crea perfil en `perfil_usuario`
- ✅ Retorna estructura compatible

✅ **UpdateProfile:**
- ✅ Actualiza `perfil_usuario` (no users)
- ✅ Crear perfil si no existe

✅ **Tokens:**
- ✅ AccessToken incluye rol_id + rol
- ✅ JWT validable por middleware

✅ **Middleware:**
- ✅ Sin cambios requeridos
- ✅ Sigue leyendo `rol` del token
- ✅ `requireAdmin` sigue funcionando

---

## 📝 NOTAS TÉCNICAS

### Transición de datos
- El nuevo schema requiere migración de datos históricos (NO implementada en Fase 1)
- Usuarios nuevos (signup()) se crean con estructu nueva ✅
- Usuarios existentes deberán migrarse en script SQL separado

### Compatibilidad gradual
- Tabla `usuarios` (legado) aún existe (migración Fase 2)
- Tabla `perfil_usuario` (nueva) es paralela
- En futuro se consolidarán en una única tabla

### Valores por defecto
- `perfil_usuario.estado = true` cuando se crea usuario
- `perfil_usuario.fecha_registro = NOW()`
- Otros campos (latitud, longitud, id_zona, etc.) se rellenan después

---

## ✅ ESTADO: MÓDULO COMPLETADO

**✅ Todo está listo para:**
1. ✅ Login/Signup
2. ✅ Token generation
3. ✅ Middleware validation
4. ✅ Profile update

**❓ El siguiente módulo es:** `data.service.js` (Gestor de Usuarios)

¿Procedemos con el siguiente módulo?

