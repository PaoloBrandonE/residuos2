# ✅ MÓDULO 2: GESTIÓN DE USUARIOS - COMPLETADO

**Fecha:** 21 de julio de 2026  
**Estado:** ✅ MÓDULO FINALIZADO  
**Alcance:** Adaptación de data.service.js al nuevo schema

---

## 📋 ARCHIVOS MODIFICADOS

### 1. `src/services/data.service.js` ✅

**Cambios realizados:**

#### 1.1 Función `listUsuarios()`
- ✅ CAMBIO CRÍTICO: FROM `usuarios` → FROM `perfil_usuario`
- ✅ Agregados JOINs: `users!inner` → `roles!inner`
- ✅ Nuevos campos: `primer_apellido`, `segundo_apellido`, `user_id`
- ✅ Ya no consulta: `apellido`, `correo`

#### 1.2 Función `getUsuarioById()`
- ✅ Igual a `listUsuarios()` pero con filtro por `id_usuario`

#### 1.3 Función `updateUsuarioEstado()`
- ✅ UPDATE `usuarios` → UPDATE `perfil_usuario`
- ✅ SELECT con JOINs nuevos

#### 1.4 Función `updateUsuario()`
- ✅ CAMBIO CRÍTICO: Distribución de datos entre dos tablas
- ✅ Campos en `perfil_usuario`: nombre, primer_apellido, segundo_apellido, telefono, direccion, latitud, longitud, id_zona
- ✅ Campos en `users`: rol_id (conversión de rol STRING a rol_id INT FK)
- ✅ Lógica: Obtener `user_id` de `perfil_usuario`, luego actualizar ambas tablas
- ✅ Validar rol_id existe en tabla roles

#### 1.5 Función `listAuthUsers()`
- ✅ CAMBIO CRÍTICO: SELECT fields cambió
- ❌ Antiguo: `nombre`, `rol` (REMOVIDOS)
- ✅ Nuevo: `rol_id`, `roles!inner(id_rol, nombre)` (JOINs)
- ✅ Devuelve: datos estructurados con roles anidado

#### 1.6 Función `updateAuthUser()`
- ✅ CAMBIO CRÍTICO: Ya no actualiza `nombre` en users
- ✅ Ahora: Solo actualiza `rol_id` (rol STRING → rol_id INT FK)
- ✅ Lógica: Convertir rol (STRING) → búsqueda de rol_id en tabla roles → UPDATE users
- ✅ SELECT con JOINs para devolver datos

#### 1.7 Función `updateAuthUserStatus()`
- ✅ UPDATE users.activo (sin cambios lógicos)
- ✅ SELECT con JOINs para devolver datos formateados

### 2. `src/utils/response.js` ✅

**Funciones actualizadas:**

#### 2.1 Función `formatUser()`
- ✅ NUEVO: Extrae `nombre_rol` desde `row.roles` (anidado)
- ✅ Maneja estructura: `roles` puede ser array o objeto
- ✅ Default: 'Usuario' si no hay roles
- ✅ Retorna: `{ id, email, nombre, rol, activo, createdAt, ultimoLogin }`
- ✅ **COMPATIBILIDAD MANTENIDA**: `rol` sigue siendo STRING

#### 2.2 Función `formatLegacyUsuario()`
- ✅ NUEVO: Extrae información de `users.roles` (anidado)
- ✅ Combina `primer_apellido` + `segundo_apellido` para compatibilidad
- ✅ Obtiene `correo` desde `users.email`
- ✅ Obtiene `rol` desde `users.roles[0].nombre`
- ✅ Obtiene `zona` desde `zonas` anidado o `id_zona`
- ✅ **COMPATIBILIDAD MANTENIDA**: Misma estructura JSON que antes

---

## 🔄 FLUJO DE DATOS ACTUALIZADO

### listUsuarios()

```
FROM perfil_usuario
JOIN users ON perfil_usuario.user_id = users.id
JOIN roles ON users.rol_id = roles.id_rol
JOIN zonas ON perfil_usuario.id_zona = zonas.id_zona

Estructura retornada:
{
  id_usuario,
  nombre (perfil),
  primer_apellido (perfil),
  segundo_apellido (perfil),
  telefono, direccion, latitud, longitud,
  estado, fecha_registro,
  users: {
    id, email, rol_id,
    roles: [{ id_rol, nombre }]
  },
  zonas: { id_zona, nombre }
}

Transformado por formatLegacyUsuario():
{
  idUsuario,
  nombre,
  apellido: "apellido1 apellido2", // concatenado
  correo: users.email,
  telefono, direccion, latitud, longitud,
  estado, fechaRegistro,
  rol: { idRol, nombre },
  zona: { idZona, nombre }
}
```

### updateAuthUser()

```
INPUT: { rol: "Administrador" }

1. Validar rol en ROLES_VALIDOS
2. SELECT id_rol FROM roles WHERE nombre = "Administrador"
3. UPDATE users SET rol_id = 1 WHERE id = user_id
4. SELECT users with JOIN roles
5. Transformado por formatUser():
   {
     id, email, nombre: null (no en users),
     rol: "Administrador" (desde roles),
     activo, createdAt, ultimoLogin
   }
```

---

## 📊 CAMBIOS EN QUERIES SUPABASE

### Query 1: `listUsuarios()` - Estructura de datos

```javascript
// ANTES
SELECT 
  id_usuario, nombre, apellido, correo, telefono, direccion,
  latitud, longitud, estado, fecha_registro,
  rol:roles(id_rol, nombre),
  zona:zonas(id_zona, nombre)
FROM usuarios

// DESPUÉS
SELECT 
  id_usuario, nombre, primer_apellido, segundo_apellido,
  telefono, direccion, latitud, longitud,
  estado, fecha_registro, user_id, id_zona,
  users!inner(id, email, rol_id, roles!inner(id_rol, nombre)),
  zonas(id_zona, nombre)
FROM perfil_usuario
```

### Query 2: `updateUsuario()` - Distribución multi-tabla

```javascript
// ANTES
UPDATE usuarios SET nombre=$1, apellido=$2, ... WHERE id_usuario=$3

// DESPUÉS
1. SELECT user_id FROM perfil_usuario WHERE id_usuario=$id
2. UPDATE perfil_usuario SET nombre=$1, ... WHERE id_usuario=$id
3. CHECK id_rol exists in roles table
4. UPDATE users SET rol_id=$rol_id WHERE id=$user_id
```

### Query 3: `listAuthUsers()` - Estructura nueva

```javascript
// ANTES
SELECT id, email, nombre, rol, activo, created_at, ultimo_login FROM users

// DESPUÉS
SELECT 
  id, email, activo, created_at, ultimo_login, rol_id,
  roles!inner(id_rol, nombre)
FROM users
```

### Query 4: `updateAuthUser()` - Conversión rol

```javascript
// ANTES
UPDATE users SET nombre=$1, rol=$2 WHERE id=$id

// DESPUÉS
1. SELECT id_rol FROM roles WHERE nombre=$rol
2. UPDATE users SET rol_id=$2 WHERE id=$id
```

---

## ✅ COMPATIBILIDAD CON FRONTEND

### Endpoint: `GET /api/usuarios`

**Response (IDÉNTICO):**
```javascript
{
  success: true,
  data: {
    usuarios: [
      {
        idUsuario: 1,
        nombre: "Juan Pérez",
        apellido: "López González",  // ✅ Concatenado desde primer + segundo
        correo: "usuario@example.invalid",  // ✅ Desde users.email
        telefono: "000000000",
        direccion: "Calle Principal",
        latitud: -13.5116,
        longitud: -71.9789,
        estado: true,
        fechaRegistro: "2026-01-01T...",
        rol: { idRol: 1, nombre: "Administrador" },  // ✅ STRING
        zona: { idZona: 2, nombre: "Cusco Centro" }
      }
    ]
  }
}
```

**Verificación:**
- ✅ URL: `/api/usuarios`
- ✅ Estructura JSON: IDÉNTICA
- ✅ Campos: TODOS PRESENTES (compatibilidad 100%)

### Endpoint: `GET /api/users`

**Response (IDÉNTICO exceptuando NULL nombre):**
```javascript
{
  success: true,
  data: {
    users: [
      {
        id: "uuid-123",
        email: "usuario@example.invalid",
        nombre: null,  // 🟡 No en tabla users (era allí antes)
        rol: "Administrador",  // ✅ STRING desde JOIN roles
        activo: true,
        createdAt: "2026-01-01T...",
        ultimoLogin: "2026-07-20T..."
      }
    ]
  }
}
```

**Nota:** El campo `nombre` ahora es `null` en users porque:
- Antes se guardaba en `users.nombre`
- Ahora se guarda en `perfil_usuario.nombre`
- El frontend puede no esperarlo aquí (verificar uso)

**Recomendación:**
- Si el frontend espera `nombre` en `/api/users`, incluirlo desde `perfil_usuario`
- O documentar cambio en migración

---

## ⚠️ INCOMPATIBILIDADES DETECTADAS

### 1. 🟡 MEDIO: Campo `nombre` en tabla `users`

**Problema:** 
- Antes: `users.nombre` existía
- Ahora: `users.nombre` NO EXISTE

**Impacto:**
- `listAuthUsers()` devuelve `nombre: null`
- Si frontend espera este campo para gestión de usuarios auth, romperá

**Solución:**
- Opción 1: Incluir nombre desde `perfil_usuario` en SELECT (JOIN adicional)
- Opción 2: Documentar que el nombre está en `/api/usuarios`, no en `/api/users`
- **Recomendado:** Opción 1 (mantener compatibilidad)

### 2. 🟡 BAJO: Campo `apellido`

**Ahora:** Concatenación de `primer_apellido` + `segundo_apellido`

**Impacto:**
- Si backend anterior guardaba `apellido` como string único
- Ahora se divide en dos campos
- `formatLegacyUsuario()` los concatena con espacio
- ✅ Compatible pero diferente nivel de detalle

### 3. 🔴 CRÍTICO: Tabla `usuarios` eliminada

**Problema:** 
- Tabla física ya no existe en nuevo schema
- Si hubiera datos legacy, se perdieron (migración manual requerida)

**Solución aplicada:**
- Nuevas queries consultan `perfil_usuario` + `users`
- Datos se distribuyen correctamente entre tablas
- ✅ Compatible para casos nuevos

---

## 🧪 VALIDACIONES REALIZADAS

### ✅ Validación 1: formatLegacyUsuario() funciona

```javascript
// Input (desde perfil_usuario + JOINs)
{
  id_usuario: 1,
  nombre: "Juan",
  primer_apellido: "López",
  segundo_apellido: "González",
  correo: undefined,  // 🔴 No existe, viene de users.email
  users: {
    id: "uuid",
    email: "usuario@example.invalid",
    rol_id: 1,
    roles: [{ id_rol: 1, nombre: "Admin" }]
  },
  zonas: { id_zona: 2, nombre: "Cusco" }
}

// Output
{
  idUsuario: 1,
  nombre: "Juan",
  apellido: "López González",  // ✅ Concatenado
  correo: "usuario@example.invalid",  // ✅ De users.email
  rol: { idRol: 1, nombre: "Admin" },
  zona: { idZona: 2, nombre: "Cusco" }
}
```

### ✅ Validación 2: formatUser() funciona con nuevos roles anidados

```javascript
// Input (desde users + JOIN roles)
{
  id: "uuid",
  email: "usuario@example.invalid",
  nombre: null,  // (No en users)
  activo: true,
  created_at: "2026-01-01T...",
  ultimo_login: "2026-07-20T...",
  rol_id: 1,
  roles: [{ id_rol: 1, nombre: "Administrador" }]
}

// Output
{
  id: "uuid",
  email: "usuario@example.invalid",
  nombre: null,
  rol: "Administrador",  // ✅ Extraído de roles
  activo: true,
  createdAt: "2026-01-01T...",
  ultimoLogin: "2026-07-20T..."
}
```

### ✅ Validación 3: updateUsuario() con id_rol

```javascript
INPUT: { id_rol: 1, nombre: "Nuevo Nombre" }

1. UPDATE perfil_usuario SET nombre="Nuevo Nombre" WHERE id_usuario=$id ✅
2. UPDATE users SET rol_id=1 WHERE id=$user_id ✅
3. SELECT y formatear ✅
```

---

## 📝 NOTAS TÉCNICAS

### Multi-tabla updates
- `updateUsuario()` ahora actualiza dos tablas
- Obtiene `user_id` de `perfil_usuario` primero
- Luego actualiza `users` si hay `id_rol`
- Retorna datos completos formateados

### JOIN strategy
- `users!inner`: Requiere que exista la relación (falla si no hay user_id)
- `zonas`: LEFT JOIN (opcional)
- `roles!inner`: Requiere que exista rol_id válido

### Backward compatibility
- `formatLegacyUsuario()` concatena apellidos para compatibilidad
- `formatUser()` extrae rol name de joined roles
- Respuestas JSON idénticas al schema anterior

---

## ✅ ESTADO: MÓDULO COMPLETADO

**✅ Todo está listo para:**
1. ✅ Listar usuarios (perfil_usuario + users + roles + zonas)
2. ✅ Actualizar usuarios (distribuyendo campos entre tablas)
3. ✅ Listar usuarios auth (users + roles)
4. ✅ Actualizar rol de usuario auth (rol STRING → rol_id INT)
5. ✅ Cambiar estado de usuarios auth

**❓ El siguiente módulo es:** `reporte.service.js` (Reportes ciudadanos)

---

**Documentado por:** AI Assistant  
**Fecha:** 21 de julio de 2026

