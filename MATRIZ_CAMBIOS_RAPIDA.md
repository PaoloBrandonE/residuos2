# MATRIZ COMPARATIVA - SCHEMA ACTUAL vs NUEVO
## Referencia Rápida para Programadores

**Último actualizado:** 21 de julio de 2026  
**Elaborado por:** Análisis Automático  

---

## TABLA 1: CAMBIOS POR TABLA

```
┌─────────────────────┬──────────┬─────────────────────┬──────────────────────────┐
│ TABLA               │ ESTADO   │ CAMBIO              │ IMPACTO EN BACKEND       │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ roles               │ ✅ IGUAL │ Sin cambios         │ ✅ Cero impacto          │
│ zonas               │ ✅ IGUAL │ Sin cambios         │ ✅ Cero impacto          │
│ rutas               │ ✅ IGUAL │ Sin cambios         │ ✅ Cero impacto          │
│ ruta_puntos         │ ✅ IGUAL │ Sin cambios         │ ✅ Cero impacto          │
│ horarios            │ ✅ IGUAL │ Sin cambios         │ ✅ Cero impacto          │
│ refresh_tokens      │ ✅ IGUAL │ Sin cambios         │ ✅ Cero impacto          │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ usuarios            │ ❌ ELIMINAR│ Reemplazada        │ 🔴 Crítico: 5 servicios |
│                     │          │ por perfil_usuario  │    fallarán              │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ users               │ 🟡 MODIF │ Campos agregados +  │ 🔴 Crítico: rol TYPE    │
│                     │          │ eliminados          │    CHANGE string→int    │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ reportes_malos_     │ 🟡 RENOMB│ Renombrada →        │ 🔴 Crítico: cambio      │
│ trabajos → reportes │          │ reportes            │    estructura principal │
│                     │          │ Campos reorganizados│                          │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ login_audit         │ ❌ ELIMINAR│ No en nuevo schema  │ 🔴 auth.service fallará │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ unidades_recoleccion│ ❌ ELIMINAR│ No en nuevo schema  │ 🔴 unidad.service NO    │
│                     │          │                     │    funcionará            │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ ubicaciones_unidad  │ ❌ ELIMINAR│ No en nuevo schema  │ 🔴 unidad.service NO    │
│                     │          │                     │    funcionará            │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ recolecciones       │ ❌ ELIMINAR│ No en nuevo schema  │ 🔴 recoleccion.service  │
│                     │          │                     │    NO funcionará         │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ perfil_usuario (NEW)│ ✅ CREAR │ Nueva tabla         │ ✅ 3+ servicios          │
│                     │          │ reemplaza usuarios  │    dependerán de ella    │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ estados_reporte     │ ✅ CREAR │ Nueva tabla lookup  │ ✅ reporte.service la   │
│                     │          │                     │    usará para estado_id  │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ tipos_reporte       │ ✅ CREAR │ Nueva tabla lookup  │ ✅ reporte.service la   │
│                     │          │                     │    usará                 │
├─────────────────────┼──────────┼─────────────────────┼──────────────────────────┤
│ dispositivos        │ ✅ CREAR │ Nueva (Fase 2+)     │ ⏳ No usar en Fase 1    │
│ notificaciones      │ ✅ CREAR │ Nueva (Fase 2+)     │ ⏳ No usar en Fase 1    │
│ geocercas_          │ ✅ CREAR │ Nueva (Fase 2+)     │ ⏳ No usar en Fase 1    │
│ notificadas         │          │                     │                          │
│ eventos             │ ✅ CREAR │ Nueva (Fase 2+)     │ ⏳ No usar en Fase 1    │
└─────────────────────┴──────────┴─────────────────────┴──────────────────────────┘
```

---

## TABLA 2: CAMBIOS ESPECÍFICOS EN TABLA `users`

| Campo | Tipo Actual | Tipo Nuevo | Acción | Impacto |
|-------|----------|----------|--------|---------|
| `id` | uuid | uuid | ✅ Mantener | ✅ Ninguno |
| `email` | varchar | varchar | ✅ Mantener | ✅ Ninguno |
| `password_hash` | varchar | varchar | ✅ Mantener | ✅ Ninguno |
| `nombre` | varchar (EXISTS) | ❌ REMOVE | 🔴 Quitar de queries | ❌ SELECT fallará |
| `primer_apellido` | varchar (EXISTS) | ❌ REMOVE | 🔴 Quitar de queries | ❌ SELECT fallará |
| `segundo_apellido` | varchar (EXISTS) | ❌ REMOVE | 🔴 Quitar de queries | ❌ SELECT fallará |
| **`rol`** | **varchar** | **❌ REMOVE** | **🔴 CAMBIAR A rol_id** | **🔴 CRÍTICO** |
| `activo` | bool | bool | ✅ Mantener | ✅ Ninguno |
| `created_at` | timestamptz | timestamptz | ✅ Mantener | ✅ Ninguno |
| `updated_at` | timestamptz | timestamptz | ✅ Mantener | ✅ Ninguno |
| `ultimo_login` | timestamptz | timestamptz | ✅ Mantener | ✅ Ninguno |
| — | — | **`rol_id`** (NEW) | **🟢 Agregar FK** | **✅ Requiere JOIN** |

**CAMBIO CRÍTICO:** `rol` de field:

**ANTES:**
```javascript
users {
  ...,
  rol: 'Administrador'  // VARCHAR
}
// En token JWT:
payload.rol = 'Administrador'
// Comparación en código:
if (user.rol === 'Administrador')  // ✅ Funciona
```

**DESPUÉS:**
```javascript
users {
  ...,
  rol_id: 1  // INT (FK)
}
// En token JWT:
payload.rol_id = 1
// Comparación en código:
if (user.rol_id === 1)  // Debe cambiar
// O hacer JOIN en query
SELECT u.*, r.nombre as rol_nombre FROM users u JOIN roles r ON u.rol_id = r.id_rol
```

---

## TABLA 3: CAMBIOS EN TABLA `usuarios` → `perfil_usuario`

| Campo Actual | Campo Nuevo | Tabla Nueva | Cambio | Acción |
|--------------|-------------|------------|--------|--------|
| `id_usuario` | `id_usuario` | perfil_usuario | ✅ Mantener | Copia datos |
| `nombre` | `nombre` | perfil_usuario | ✅ Mantener | Migrar |
| `apellido` | ❌ REMOVE + split | — | 🔴 Dividida | Migrar a `primer_apellido` + `segundo_apellido` |
| `correo` | ❌ REMOVE | — | 🔴 Movida | Usar `users.email` |
| `telefono` | `telefono` | perfil_usuario | ✅ Mantener | Migrar |
| `direccion` | `direccion` | perfil_usuario | ✅ Mantener | Migrar |
| `latitud` | `latitud` | perfil_usuario | ✅ Mantener | Migrar |
| `longitud` | `longitud` | perfil_usuario | ✅ Mantener | Migrar |
| `id_rol` | ❌ REMOVE | — | 🔴 Movida | Usar `users.rol_id` |
| `id_zona` | `id_zona` | perfil_usuario | ✅ Mantener | Migrar |
| `estado` | `estado` | perfil_usuario | ✅ Mantener | Migrar |
| `fecha_registro` | `fecha_registro` | perfil_usuario | ✅ Mantener | Migrar |
| `auth_id` | **`user_id`** | perfil_usuario | 🟡 Renombrado | Renombrar FK |
| `password_hash` | ❌ REMOVE | — | 🔴 Movida | Usar `users.password_hash` |

**IMPACTO EN QUERIES:**
```javascript
// ❌ ANTES
SELECT u.* FROM usuarios u 
WHERE u.id_rol = 1 AND u.estado = true

// ✅ DESPUÉS
SELECT pu.* FROM perfil_usuario pu
LEFT JOIN users u ON pu.user_id = u.id
LEFT JOIN roles r ON u.rol_id = r.id_rol
WHERE u.rol_id = 1 AND pu.estado = true
```

---

## TABLA 4: CAMBIOS EN TABLA `reportes_malos_trabajos` → `reportes`

| Campo Antiguo | Tipo Antiguo | Campo Nuevo | Tipo Nuevo | Cambio | Acción |
|---------------|--------------|-------------|-----------|--------|--------|
| `id_reporte` | int4 | `id_reporte` | int4 | ✅ Idéntico | Copia |
| `titulo` | varchar NULL | `titulo` | varchar NN | 🟡 NOT NULL | Ajustar INSERTs |
| `descripcion` | text NN | `descripcion` | text | ✅ Idéntico | Copia |
| **`distrito`** | **varchar NN** | **❌ REMOVE** | **—** | **🔴 CRÍTICO** | Usar `id_zona` |
| `latitud` | numeric | `latitud` | numeric | ✅ Idéntico | Copia |
| `longitud` | numeric | `longitud` | numeric | ✅ Idéntico | Copia |
| `foto_url` | text NULL | `foto_url` | text NULL | ✅ Idéntico | Copia |
| **`estado`** | **varchar NULL** | **❌ REMOVE** | **—** | **🔴 CRÍTICO** | Usar `estado_id` (INT FK) |
| `user_id` | uuid NULL | `user_id` | uuid NN | 🟡 Cambio constraint | Ajustar INSERTs |
| `created_at` | timestamptz | `created_at` | timestamptz | ✅ Idéntico | Copia |
| — | — | **`tipo_reporte_id`** (NEW) | **int4 FK** | **✅ Agregar** | Requerido en INSERT |
| — | — | **`estado_id`** (NEW) | **int4 FK** | **✅ Agregar** | JOIN con tabla lookup |
| — | — | **`id_zona`** (NEW) | **int4 FK** | **✅ Agregar** | Reemplaza `distrito` |
| — | — | **`updated_at`** (NEW) | **timestamptz** | **✅ Agregar** | Para auditoría |

**CAMBIOS DE VALIDACIÓN CRÍTICOS:**

```javascript
// ❌ ANTES - String comparison
if (reporte.estado === 'Pendiente')  
if (reporte.estado === 'En Proceso')
reporte.estado = 'Resuelto'

// ✅ DESPUÉS - Integer FK + lookup
if (reporte.estado_id === 1)  // asumir 1 = Pendiente
// O mejor: JOIN con tabla estados_reporte
const estadoId = await db.query(
  'SELECT id_estado FROM estados_reporte WHERE nombre = ?',
  ['Pendiente']
)
```

---

## TABLA 5: ENDPOINTS QUE FALLARÁN SIN CAMBIOS

| Ruta HTTP | Método | Service | Error Esperado | Fix |
|-----------|--------|---------|----------------|-----|
| `/api/usuarios` | GET | `data.service.listUsuarios()` | Table not found | Cambiar a `perfil_usuario` |
| `/api/usuarios/:id` | GET | `data.service.getUsuarioById()` | Table not found | Cambiar a `perfil_usuario` |
| `/api/usuarios/:id` | PATCH | `data.service.updateUsuario()` | UPDATE fails | Cambiar a `perfil_usuario` |
| `/api/usuarios/:id/disable` | PATCH | `data.service.updateUsuarioEstado()` | UPDATE fails | Cambiar a `perfil_usuario` |
| `/api/usuarios/:id/enable` | PATCH | `data.service.updateUsuarioEstado()` | UPDATE fails | Cambiar a `perfil_usuario` |
| `/api/users` | GET | `data.service.listAuthUsers()` | SELECT fails (nombre removed) | Add JOIN roles |
| `/api/users/:id` | PATCH | `data.service.updateAuthUser()` | UPDATE fails (rol type) | Change rol → rol_id |
| `/api/reportes` | GET | `reporte.service.listReportes()` | Table not found | Change to `reportes` |
| `/api/reportes` | POST | `reporte.service.createReporte()` | INSERT fails | Cambiar estructura |
| `/api/reportes/:id` | GET | `reporte.service.getReporteById()` | Table not found | Change to `reportes` |
| `/api/reportes/:id/estado` | PATCH | `reporte.service.updateEstadoReporte()` | UPDATE fails | estado string → int |
| `/api/unidades` | GET | `unidad.service.listUnidades()` | Table not found | Tabla eliminada |
| `/api/unidades/:id/ubicacion` | POST | `unidad.service.registrarUbicacion()` | INSERT fails | Tabla eliminada |
| `/api/recolecciones` | POST | `recoleccion.service.createRecoleccion()` | INSERT fails | Tabla eliminada |
| `/api/recolecciones` | GET | `recoleccion.service.listRecolecciones()` | Table not found | Tabla eliminada |

---

## TABLA 6: SERVICIOS A MODIFICAR (Orden de prioridad)

```
1. ALTÍSIMA PRIORIDAD (Bloquean al 100% de funcionalidad)
   ├─ auth.service.js ..................... 🔴 rol: STRING → INT
   ├─ data.service.js ..................... 🔴 usuarios → perfil_usuario
   └─ reporte.service.js .................. 🔴 Tabla renombrada + estructura

2. ALTA PRIORIDAD (Bloquean endpoints)
   ├─ auth.controller.js .................. 🟡 Adaptar respuestas
   ├─ data.controller.js .................. 🟡 Adaptar respuestas
   ├─ reporte.controller.js ............... 🟡 Adaptar respuestas
   └─ estadisticas.service.js ............. 🟡 Queries dependen de usuarios

3. SOPORTE (Dejar inutilizados)
   ├─ unidad.service.js ................... ❌ Tablas no existen
   └─ recoleccion.service.js .............. ❌ Tabla no existe

```

---

## TABLA 7: TESTS A REALIZAR POR ENDPOINT

| Endpoint | Test | Expected | Fix |
|----------|------|----------|-----|
| `POST /api/auth/login` | Login admin, verificar rol en token | `"rol_id": 1` | Cambiar assertion |
| `GET /api/usuarios` | Listar usuarios, verificar fields | Debe retornar con `nombre`, `id_zona` | Cambiar query |
| `GET /api/auth/me` | Obtener perfil, verificar campos | Debe incluir nombre/apellidos | Cambiar respuesta (JOIN) |
| `PATCH /api/reportes/:id/estado` | Cambiar estado Pendiente→Resuelto | Success 200 | Cambiar a estado_id |
| `POST /api/reportes` | Crear reporte, verificar distrito | Debe aceptar `id_zona` | Cambiar estructura |
| `GET /api/reportes` | Filtrar por estado, error | "Invalid filter" o similar | Fix en query |

---

## CONCLUSIÓN VISUAL

```
┌────────────────────────────────────────────────────────────┐
│                     IMPACTO RESUMIDO                       │
├────────────────────────────────────────────────────────────┤
│ 🔴 CRÍTICO: 3 servicios completamente reescritos          │
│ 🔴 CRÍTICO: 1 cambio de tipo de dato (STRING → INT)       │
│ 🔴 CRÍTICO: 1 tabla renombrada + reestructurada           │
│ 🟡 ALTO: 4 tablas eliminadas del scope                    │
│ 🟡 ALTO: 4 servicios dependientes de tablas que no        │
│          existen en nuevo schema                          │
│ ✅ BAJO: 6 tablas sin cambios                             │
│ ✅ BAJO: Endpoints no cambian (URLs iguales)              │
└────────────────────────────────────────────────────────────┘

⚠️ SIN ESTOS CAMBIOS, ~70% DE LA API FALLARÁ
```


