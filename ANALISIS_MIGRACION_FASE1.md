# ANÁLISIS DE MIGRACIÓN - FASE 1
## Adaptación del Backend al Nuevo Schema de Base de Datos

**Fecha:** 21 de julio de 2026  
**Estado:** EN ANÁLISIS (Esperando aprobación)  
**Alcance:** Solo FASE 1 - Migración de estructura de BD

---

## 1. MATRIZ DE CAMBIOS: TABLAS ANTIGUAS vs NUEVAS

### 1.1 Tablas SIN CAMBIOS (Compatible)

| Tabla | Edad | Estado | Nota |
|-------|------|--------|------|
| `roles` | Establrecida | ✅ Idéntica | Sin cambios en estructura |
| `zonas` | Establrecida | ✅ Idéntica | Sin cambios en estructura |
| `rutas` | Establrecida | ✅ Idéntica | Sin cambios en estructura |
| `ruta_puntos` | Establrecida | ✅ Idéntica | Sin cambios en estructura |
| `horarios` | Establrecida | ✅ Idéntica | Sin cambios en estructura |
| `refresh_tokens` | Nueva (2026) | ✅ Idéntica | Sin cambios en estructura |

---

### 1.2 TABLA ELIMINADA: `usuarios`

| Columna | Tipo | Acción | Impacto en código |
|---------|------|--------|-------------------|
| `id_usuario` | int4 | ❌ ELIMINADA | Migrara a `perfil_usuario.id_usuario` |
| `nombre` | varchar | ❌ ELIMINADA | Nombre se guarda en `perfil_usuario.nombre` |
| `apellido` | varchar | ❌ ELIMINADA | Se divide en `primer_apellido` + `segundo_apellido` en `perfil_usuario` |
| `correo` | varchar | ❌ ELIMINADA | Movido a `users.email` (tabla de auth) |
| `telefono` | varchar | ❌ ELIMINADA | Movido a `perfil_usuario.telefono` |
| `direccion` | text | ❌ ELIMINADA | Movido a `perfil_usuario.direccion` |
| `latitud` | numeric | ❌ ELIMINADA | Movido a `perfil_usuario.latitud` |
| `longitud` | numeric | ❌ ELIMINADA | Movido a `perfil_usuario.longitud` |
| `id_rol` | int4 | ❌ ELIMINADA | Rol ahora en `users.rol_id` |
| `id_zona` | int4 | ❌ ELIMINADA | Movido a `perfil_usuario.id_zona` |
| `estado` | bool | ❌ ELIMINADA | Movido a `perfil_usuario.estado` |
| `fecha_registro` | timestamp | ❌ ELIMINADA | Movido a `perfil_usuario.fecha_registro` |
| `auth_id` | uuid | ❌ ELIMINADA | Reemplazado por `perfil_usuario.user_id` |
| `password_hash` | text | ❌ ELIMINADA | Movido a `users.password_hash` |

**Análisis:**
- La tabla `usuarios` desaparece completamente
- Sus datos se dividen entre `users` (autenticación) y `perfil_usuario` (perfil)
- Esta es una **reestructuración mayor**

---

### 1.3 TABLA NUEVA: `perfil_usuario`

| Columna | Tipo | FK | Nota |
|---------|------|----|----|
| `id_usuario` | int4 | PK | Identificador único del perfil |
| `nombre` | varchar | — | Nombre completo del usuario |
| `telefono` | varchar | — | Teléfono (nullable) |
| `direccion` | text | — | Dirección (nullable) |
| `latitud` | numeric | — | GPS (nullable) |
| `longitud` | numeric | — | GPS (nullable) |
| `id_zona` | int4 | FK → zonas | Zona asignada |
| `estado` | bool | — | Activo/inactivo |
| `fecha_registro` | timestamp | — | Fecha de creación |
| `user_id` | uuid | FK → users | **RELACIÓN CLAVE** |
| `primer_apellido` | varchar | — | Primer apellido (nullable) |
| `segundo_apellido` | varchar | — | Segundo apellido (nullable) |

**Impacto:**
- Reemplaza funcionalidad de `usuarios` tabla
- Establece relación 1:1 con `users`
- Rol se gestiona desde `users` tabla

---

### 1.4 TABLA MODIFICADA: `users`

| Columna | Antiguo | Nuevo | Cambio | Acción Backend |
|---------|---------|-------|--------|----------------|
| `id` | uuid | uuid | ✅ Sin cambio | — |
| `email` | varchar | varchar | ✅ Sin cambio | — |
| `password_hash` | varchar | varchar | ✅ Sin cambio | — |
| `nombre` | varchar | ❌ ELIMINADO | ✅ Columna REMOVIDA | Actualizar queries SELECT |
| `primer_apellido` | varchar | ❌ ELIMINADO | ✅ Columna REMOVIDA | Actualizar queries SELECT |
| `segundo_apellido` | varchar | ❌ ELIMINADO | ✅ Columna REMOVIDA | Actualizar queries SELECT |
| `rol` | varchar | ❌ ELIMINADO | ✅ Columna REMOVIDA | Cambiar a `rol_id` (FK) |
| `activo` | bool | bool | ✅ Sin cambio | — |
| `created_at` | timestamptz | timestamptz | ✅ Sin cambio | — |
| `updated_at` | timestamptz | timestamptz | ✅ Sin cambio | — |
| `ultimo_login` | timestamptz | timestamptz | ✅ Sin cambio | — |
| — | — | **rol_id** (NEW) | ✅ Columna AGREGADA | FK → roles(id_rol) |

**Cambios de campo:**
- ❌ EL CAMPO `rol` cambia de VARCHAR a INT4 FK
- ✅ Se agrega columna `rol_id` (Foreign Key a roles)
- ❌ Se eliminan `nombre`, `primer_apellido`, `segundo_apellido`

**Impacto en código:**
- `users.rol` (STRING) → `users.rol_id` (INT FK) + `roles.nombre` (JOIN)
- Todas las validaciones de rol que hacen `users.rol === 'Administrador'` fallarán
- Todos los SELECT de `users` que incluyen nombre deben removerse
- Las respuestas JSON que incluyen nombre/rol deben hacer JOIN a `roles` para obtener nombre

---

### 1.5 TABLA MODIFICADA: `reportes_malos_trabajos` → `reportes`

**Renominación:** `reportes_malos_trabajos` → `reportes`  
**Nueva estructura:**

| Columna | Antiguo | Nuevo | Cambio | Acción |
|---------|---------|-------|--------|--------|
| `id_reporte` | int4 | int4 | ✅ Sin cambio | — |
| `titulo` | varchar NULLABLE | varchar (NO NULL) | 🟡 CAMBIO: Pasa a NO NULL | Actualar queries INSERT/UPDATE |
| `descripcion` | text NOT NULL | text | ✅ Sin cambio | — |
| `distrito` | varchar NOT NULL | ❌ ELIMINADO | ❌ Columna REMOVIDA | Usar `id_zona` en su lugar |
| `latitud` | numeric | numeric | ✅ Sin cambio | — |
| `longitud` | numeric | numeric | ✅ Sin cambio | — |
| `foto_url` | text NULLABLE | text NULLABLE | ✅ Sin cambio | — |
| `estado` | varchar NULLABLE | ❌ ELIMINADO | ❌ Columna REMOVIDA | Usar `estado_id` (FK) |
| `user_id` | uuid NULLABLE | uuid N | OT NULL | 🟡 CAMBIO: Pasa a NOT NULL |  Actualizar queries |
| `created_at` | timestamptz | timestamptz | ✅ Sin cambio | — |
| — | — | **tipo_reporte_id** (NEW) | ✅ AGREGADA | FK → tipos_reporte(id_tipo) |
| — | — | **estado_id** (NEW) | ✅ AGREGADA | FK → estados_reporte(id_estado) |
| — | — | **id_zona** (NEW) | ✅ AGREGADA | FK → zonas(id_zona) |
| — | — | **updated_at** (NEW) | ✅ AGREGADA | Para auditoria |

**Cambios significativos:**
- Tabla renombrada de `reportes_malos_trabajos` a `reportes`
- Columna `distrito` → `id_zona` (estructura normalizada)
- Columna `estado` (string) → `estado_id` (FK a tabla `estados_reporte`)
- Nuevas FK: `tipo_reporte_id`, `estado_id`, `id_zona`
- `titulo` pasa a NOT NULL
- `user_id` pasa a NOT NULL

**Impacto en código CRÍTICO:**
- ❌ Todas las queries SELECT deben cambiar de tabla
- ❌ Todas las validaciones de estado cambian de comparación STRING a INT
- ❌ El campo `distrito` desaparece, debe usarse `id_zona`
- ✅ Deben hacerse JOINs a `tipos_reporte`, `estados_reporte`, `zonas`

---

### 1.6 TABLAS NUEVAS (Fase 1 - Solo estrutura, NO implementar funcionalidad)

#### `estados_reporte`

| Columna | Tipo | Nota |
|---------|------|------|
| `id_estado` | int4 | PK |
| `nombre` | varchar | UNIQUE (ej: 'Pendiente', 'En Proceso', 'Resuelto', 'Rechazado') |

**Backend:** Solo leer valores. No modificar esta tabla en Fase 1.

---

#### `tipos_reporte`

| Columna | Tipo | Nota |
|---------|------|------|
| `id_tipo` | int4 | PK |
| `nombre` | varchar | UNIQUE (ej: 'Mal trabajo', 'Incidente', 'Sugerencia') |

**Backend:** Solo leer valores. No modificar esta tabla en Fase 1.

---

#### `dispositivos`

| Columna | Tipo | Nota |
|---------|------|------|
| `id_dispositivo` | int4 | PK |
| `user_id` | uuid | FK → users |
| `fcm_token` | text | UNIQUE, FCM token |
| `plataforma` | varchar | 'Android', 'iOS', 'Web' |
| `modelo` | varchar | Nullable |
| `version_app` | varchar | Nullable |
| `activo` | bool | Nullable |
| `ultima_conexion` | timestamptz | Nullable |
| `created_at` | timestamptz | Nullable |

**Fase 1:** Excluyente. No implementar en esta fase.

---

#### `notificaciones`

| Columna | Tipo | Nota |
|---------|------|------|
| `id_notificacion` | int8 | PK |
| `user_id` | uuid | FK → users |
| `titulo` | varchar | |
| `mensaje` | text | |
| `tipo` | varchar | |
| `canal` | varchar | 'FCM', 'SMS', 'EMAIL' |
| `estado` | varchar | Nullable |
| `leida` | bool | Nullable |
| `created_at` | timestamptz | Nullable |
| `enviada_at` | timestamptz | Nullable |

**Fase 1:** No implementar en esta fase (es para n8n + FCM).

---

#### `geocercas_notificadas`

| Columna | Tipo | Nota |
|---------|------|------|
| `id` | int8 | PK |
| `user_id` | uuid | FK → users |
| `id_ruta` | int4 | FK → rutas, Nullable |
| `fecha` | date | |
| `created_at` | timestamptz | Nullable |

**Fase 1:** No implementar en esta fase.

---

#### `eventos`

| Columna | Tipo | Nota |
|---------|------|------|
| `id_evento` | int8 | PK |
| `tipo` | varchar | Tipo de evento |
| `payload` | jsonb | Datos del evento |
| `procesado` | bool | Nullable |
| `created_at` | timestamptz | Nullable |

**Fase 1:** No implementar en esta fase (es para arquitectura de eventos).

---

### 1.7 TABLAS ELIMINADAS DEL SCOPE ACTUAL

Las siguientes tablas que existían en el schema anterior **NO APARECEN** en el nuevo schema:

| Tabla | Antigua ubicación | Estado | Backend usa? | Acción |
|-------|-------------------|--------|------------|--------|
| `login_audit` | schema.sql (línea 45) | ❌ ELIMINADA | ✅ Sí, en `auth.service.js` | **QUITAR referencias** |
| `unidades_recoleccion` | migration_operaciones.sql | ❌ ELIMINADA | ✅ Sí, en `unidad.service.js` | **QUITAR módulo unidades** |
| `ubicaciones_unidad` | migration_operaciones.sql | ❌ ELIMINADA | ✅ Sí | **QUITAR GPS** |
| `recolecciones` | migration_operaciones.sql | ❌ ELIMINADA | ✅ Sí, en `recoleccion.service.js` | **QUITAR módulo recolecciones** |

---

## 2. ANÁLISIS DE CAMBIOS POR SERVICIO/CONTROLLER

### 2.1 `auth.service.js` - IMPACTO: 🔴 ALTO

| Método | Cambio | Detalle |
|--------|--------|---------|
| `signup()` | 🔴 Posiblemente incompatible | Verifica email en `users` ✅ Sigue igual. Pero ya no guarda nombre/apellidos en `users` — estos van a `perfil_usuario` |
| `login()` | 🔴 REQUIERE CAMBIO | `paylaod.rol` era `users.rol` (STRING). Ahora debe ser `users.rol_id` (INT) + JOIN con `roles` |
| `refreshAccessToken()` | 🔴 REQUIERE CAMBIO | El token contiene `rol: STRING`. Debe cambiar a `rol_id: INT` y el frontend debe saber interpretar |
| `logout()` | ✅ SIN CAMBIO | Revoca refresh_tokens, tabla sin cambios |
| `getCurrentUser()` | 🔴 REQUIERE CAMBIO | SELECT de `users` ya no incluye nombre, debe fazer JOIN con `perfil_usuario` |
| `updateCurrentUser()` | 🔴 REQUIERE CAMBIO | Los campos `nombre`, `telefono`, `direccion`, etc. ahora van a `perfil_usuario`, no a `users` |
| `changeCurrentUserPassword()` | ✅ SIN CAMBIO | Columna `password_hash` sigue existiendo |
| `logLoginAttempt()` | 🔴 QUITAR | Tabla `login_audit` no existe en nuevo schema |

---

### 2.2 `data.service.js` - IMPACTO: 🔴 CRÍTICO

| Método | Cambio | Detalle |
|--------|--------|---------|
| `listUsuarios()` | 🔴 REQUIERE REESCRITURA | SELECT de `usuarios` → SELECT de `perfil_usuario` + JOIN `users` + JOIN `roles` |
| `getUsuarioById()` | 🔴 REQUIERE REESCRITURA | SELECT de `usuarios` → SELECT de `perfil_usuario` + JOINs |
| `updateUsuarioEstado()` | 🔴 REQUIERE REESCRITURA | UPDATE `usuarios` → UPDATE `perfil_usuario` |
| `updateUsuario()` | 🔴 REQUIERE REESCRITURA | UPDATE `usuarios` → UPDATE `perfil_usuario` + posiblemente UPDATE `users.rol_id` |
| `listRoles()` | ✅ SIN CAMBIO | Tabla `roles` igual |
| `listZonas()` | ✅ SIN CAMBIO | Tabla `zonas` igual |
| `listRutas()` | ✅ SIN CAMBIO | Tabla `rutas` igual |
| `getRutaById()` | ✅ SIN CAMBIO | Tabla `rutas` igual |
| `listAuthUsers()` | 🔴 REQUIERE CAMBIO | SELECT de `users` ya no tiene `nombre`, agregado `rol_id` + JOIN `roles` |
| `updateAuthUser()` | 🔴 REQUIERE CAMBIO | Cambiar validación de `rol` (STRING) a `rol_id` (INT) |
| `updateAuthUserStatus()` | ✅ SIN CAMBIO | Columna `activo` sigue igual |

---

### 2.3 `reporte.service.js` - IMPACTO: 🔴 CRÍTICO

| Método | Cambio | Detalle |
|--------|--------|---------|
| `createReporte()` | 🔴 REQUIERE REESCRITURA | INSERT en `reportes` (renombrado), `titulo` ahora NOT NULL, agregar `tipo_reporte_id` + `estado_id` + `id_zona` |
| `listReportes()` | 🔴 REQUIERE REESCRITURA | SELECT de `reportes_malos_trabajos` → SELECT de `reportes`, cambiar filtro de `distrito` a `id_zona`, estado de STRING a INT |
| `getReporteById()` | 🔴 REQUIERE REESCRITURA | Tabla renombrada, FK diferentes |
| `updateEstadoReporte()` | 🔴 REQUIERE REESCRITURA | `estado` de STRING a INT (estado_id), cambiar validación de transiciones |

**Críticas validaciones de estado que se rompen:**
- Actual: `estado === 'Pendiente'` 
- Futura: `estado_id === 1` (asumiendo 1 = Pendiente)

---

### 2.4 `unidad.service.js` - IMPACTO: 🔴 ELIMINADO EN FASE 1

**TODAS las tablas utilizadas desaparecen:**
- `unidades_recoleccion` ❌ NO EXISTE
- `ubicaciones_unidad` ❌ NO EXISTE

**Acción:**
- ❌ DEJAR INUTILIZADO el módulo completo
- O eliminar código (pero puede romper importes)

---

### 2.5 `recoleccion.service.js` - IMPACTO: 🔴 ELIMINADO EN FASE 1

**Tabla `recolecciones` NO EXISTE en nuevo schema**

**Acción:**
- ❌ DEJAR INUTILIZADO el módulo completo

---

### 2.6 `estadisticas.service.js` - IMPACTO: 🔴 MUY ALTO

| Método | Cambio | Detalle |
|--------|--------|---------|
| `getEstadisticasUsuarios()` | 🔴 REQUIERE REESCRITURA | SELECT de `usuarios` + `users` → SELECT de `perfil_usuario` + `users` |
| `getEstadisticasRutas()` | 🟡 MEDIUM IMPACT | Usa `unidades_recoleccion` y `recolecciones` que NO existen |
| `getEstadisticasResiduos()` | 🟡 MEDIUM IMPACT | Usa `recolecciones` que NO existe |

---

## 3. MATRIZ DE FUNCIONES AFECTADAS POR MÓDULO

### 3.1 Controllers Afectados

| Controller | Método | Impacto | Estado |
|-----------|--------|--------|--------|
| `auth.controller.js` | `signup` | 🟡 Bajo | Revisar respuesta |
| `auth.controller.js` | `login` | 🔴 Alto | Revisar rol en token |
| `auth.controller.js` | `updateMe` | 🔴 Alto | Cambio estructura datos |
| `data.controller.js` | `getUsuarios` | 🔴 Alto | Nueva estructura |
| `data.controller.js` | `getAuthUsers` | 🔴 Medio | SELECT cambia |
| `data.controller.js` | `updateAuthUser` | 🔴 Medio | rol STRING → INT |
| `reporte.controller.js` | `createReporte` | 🔴 Alto | Estructura cambia mucho |
| `reporte.controller.js` | `updateEstadoReporte` | 🔴 Alto | estado STRING → INT |
| `unidad.controller.js` | TODOS | 🔴 Crítico | Tablas no existen |
| `recoleccion.controller.js` | TODOS | 🔴 Crítico | Tabla no existe |
| `estadisticas.controller.js` | Algunos | 🟡 Medio | Depende de otros services |

---

### 3.2 Routes Afectadas

Todas las rutas permanecen iguales, pero los endpoints pueden retornar errores:

| Ruta | Status | Razón |
|------|--------|-------|
| `GET /api/usuarios` | 🔴 FALLARÁ | Tabla `usuarios` no existe |
| `GET /api/usuarios/:id` | 🔴 FALLARÁ | Tabla no existe |
| `PATCH /api/usuarios/:id` | 🔴 FALLARÁ | Tabla no existe |
| `PATCH /api/usuarios/:id/disable` | 🔴 FALLARÁ | Tabla no existe |
| `PATCH /api/usuarios/:id/enable` | 🔴 FALLARÁ | Tabla no existe |
| `GET /api/reportes` | 🔴 FALLARÁ | Tabla renombrada + estructura |
| `GET /api/reportes/:id` | 🔴 FALLARÁ | Tabla renombrada |
| `POST /api/reportes` | 🔴 FALLARÁ | CREATE INSERT statement |
| `PATCH /api/reportes/:id/estado` | 🔴 FALLARÁ | estado STRING → INT |
| `GET /api/unidades` | 🔴 FALLARÁ | Tabla no existe |
| `POST /api/unidades/:id/ubicacion` | 🔴 FALLARÁ | Tabla no existe |
| `POST /api/recolecciones` | 🔴 FALLARÁ | Tabla no existe |
| `GET /api/recolecciones` | 🔴 FALLARÁ | Tabla no existe |

---

## 4. RESUMEN EJECUTIVO DE CAMBIOS

### 4.1 Estadísticas de Impacto

| Métrica | Cantidad | Impactados |
|---------|----------|-----------|
| **Tablas totales (nuevo schema)** | 14 | — |
| Tablas sin cambios | 6 | ✅ Seguras |
| Tablas renombradas | 1 | 🟡 `reportes_malos_trabajos` → `reportes` |
| Tablas rediseñadas | 3 | 🔴 `users`, `usuarios`→`perfil_usuario`, `reportes` |
| Tablas nuevas (excluyentes Fase 1) | 5 | ⏳ `dispositivos`, `notificaciones`, `geocercas_notificadas`, `eventos`, más `estados_reporte`, `tipos_reporte` |
| Tablas eliminadas | 4 | ❌ `usuarios`, `login_audit`, `unidades_recoleccion`, `ubicaciones_unidad`, `recolecciones` |
| **Services afectados** | 6 de 6 | 100% |
| **Controllers afectados** | 6 de 6 | 100% |
| **Endpoints que fallarán** | ~20 | ⚠️ Sin cambios |
| **Campos renombrados** | 3+ | `reportes_malos_trabajos` → `reportes`, `estado` → `estado_id`, `distrito` → `id_zona` |
| **Campos eliminados** | 13+ | Separación `usuarios` → `users` + `perfil_usuario` |

---

### 4.2 Orden Sugerido de Migración

1. **auth.service.js** — Cambiar rol de STRING a INT
2. **data.service.js** — Migrar queries de `usuarios` a `perfil_usuario`
3. **reporte.service.js** — Cambiar tabla, estado, zona
4. **estadisticas.service.js** — Actualizar queries
5. **Controllers relacionados** — Ajustar respuestas
6. **Módulos innecesarios** — Dejar inutilizados (`unidades`, `recolecciones`)

---

## 5. LISTA DE CAMBIOS ESPECÍFICOS POR ARCHIVO

### 5.1 Backend Services

**✅ REQUIEREN ADAPTACIÓN:**
- [ ] `src/services/auth.service.js`
- [ ] `src/services/data.service.js`
- [ ] `src/services/reporte.service.js`
- [ ] `src/services/estadisticas.service.js`

**⏳ NECESITAN DESACTIVACIÓN / NO HACER NADA:**
- [ ] `src/services/unidad.service.js` — Tablas no existen (dejar error o eliminar)
- [ ] `src/services/recoleccion.service.js` — Tabla no existe (dejar error o eliminar)

### 5.2 Backend Controllers

**✅ REQUIEREN ADAPTACIÓN:**
- [ ] `src/controllers/auth.controller.js` — Ajustar respuestas
- [ ] `src/controllers/data.controller.js` — Cambiar lógica
- [ ] `src/controllers/reporte.controller.js` — Cambiar lógica
- [ ] `src/controllers/estadisticas.controller.js` — Actualizar queries

**⏳ NECESITAN DESACTIVACIÓN:**
- [ ] `src/controllers/unidad.controller.js` — Dejar o eliminar
- [ ] `src/controllers/recoleccion.controller.js` — Dejar o eliminar

### 5.3 Utils y Config

**✅ POSIBLES CAMBIOS:**
- [ ] `src/utils/reporte.validation.js` — Cambiar validaciones de distrito/estado

---

## 6. LISTA DE QUERIES SQL QUE SE ROMPERÁN

### 6.1 En `data.service.js`

```javascript
// ❌ ROMPE - Tabla `usuarios` no existe
SELECT * FROM usuarios WHERE id_usuario = ?

// ✅ NUEVA QUERY
SELECT 
  pu.id_usuario, pu.nombre, pu.primer_apellido, pu.segundo_apellido,
  pu.telefono, pu.direccion, pu.latitud, pu.longitud,
  pu.id_zona, pu.estado, pu.fecha_registro,
  r.id_rol, r.nombre as rol_nombre
FROM perfil_usuario pu
LEFT JOIN users u ON pu.user_id = u.id
LEFT JOIN roles r ON u.rol_id = r.id_rol
WHERE pu.id_usuario = ?
```

### 6.2 En `reporte.service.js`

```javascript
// ❌ ROMPE - Tabla renombrada + estructura
INSERT INTO reportes_malos_trabajos (titulo, descripcion, distrito, ...)

// ✅ NUEVA QUERY
INSERT INTO reportes (titulo, descripcion, id_zona, estado_id, tipo_reporte_id, user_id, ...)
VALUES (?, ?, ?, ?, ?, ?, ...)

// ❌ ROMPE - estado es STRING
WHERE estado = 'Pendiente'

// ✅ NUEVA QUERY
WHERE estado_id = (SELECT id_estado FROM estados_reporte WHERE nombre = 'Pendiente')
```

--- 

## 7. COMPATIBILIDAD CON FRONTEND

| Funcionalidad | Endpoint | Status | Cambio API? |
|---------------|----------|--------|-----------|
| Login | `POST /api/auth/login` | 🟡 Parcial | Rol en token cambia de STRING a INT |
| Gestión Usuarios | `GET /api/usuarios` | 🔴 FALLARÁ | Nueva estructura |
| Reportes | `GET /api/reportes` | 🔴 FALLARÁ | Tabla/campos renombrados |
| Recolecciones | `POST /api/recolecciones` | 🔴 FALLARÁ | Tabla eliminada |
| Unidades | `GET /api/unidades` | 🔴 FALLARÁ | Tabla eliminada |

**IMPORTANTE:** El frontend DEBE actualizarse para mantener compatibilidad.

---

## 8. RECOMENDACIONES PRE-MIGRACIÓN

### 8.1 ✅ QUÉ HACER PRIMERO

1. **Crear tabla `perfil_usuario`** con datos migrados de `usuarios`
2. **Actualizar tabla `users`** con `rol_id` en lugar de `rol`
3. **Renombrar tabla** `reportes_malos_trabajos` → `reportes`
4. **Crear tablas lookup** `estados_reporte`, `tipos_reporte`
5. **Hacer backup** de base de datos antes de cambios

### 8.2 ❌ NO HACER EN FASE 1

- No implementar dispositivos / FCM
- No implementar notificaciones
- No implementar geocercas
- No implementar eventos
- No modificar autenticación JWT

### 8.3 ⚠️ TESTING CRÍTICO

Después de cada cambio:
- Probar login (rol en token)
- Probar gestión usuarios (nuevas queries)
- Probar reportes (tabla / estado)
- Verificar que endpoints retornen 200, no 500

---

## CONCLUSIÓN

**Impacto Total: CRÍTICO**

- 🔴 4 servicios completamente reescritos (auth, data, reporte, estadísticas)
- 🔴 Eliminación de 4 tablas principales
- 🔴 Renombrado de tabla principal
- 🔴 Cambio de tipos de datos en campos críticos (rol STRING → INT)
- ⏳ 5 módulos nuevos pero **NO** implementables en Fase 1

**Las operaciones existentes NO funcionarán sin cambios.**

---

## PRÓXIMOS PASOS

**Una vez aprobado este análisis, procederé con:**

1. ✅ Fase 1.1: Actualizar `auth.service.js`
2. ✅ Fase 1.2: Actualizar `data.service.js`
3. ✅ Fase 1.3: Actualizar `reporte.service.js`
4. ✅ Fase 1.4: Actualizar controllers
5. ✅ Fase 1.5: Validar endpoints

**Esperando tu aprobación para continuar.**

