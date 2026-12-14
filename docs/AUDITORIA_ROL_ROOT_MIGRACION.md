# 🔍 Auditoría Técnica Completa del Rol Root
## Preparación para Migración a React + TypeScript + Vite

> **Fecha**: 2026-08-02
> **Alcance**: EXCLUSIVAMENTE Rol Root (Flutter → React)
> **Estado**: Análisis y documentación — sin modificar código, sin implementar, sin refactorizar

---

## Tabla de Contenidos
1. [Resumen Ejecutivo](#1-resumen-ejecutivo)
2. [Mapa de Navegación del Rol Root](#2-mapa-de-navegación-del-rol-root)
3. [Dashboard Root — Desglose Completo](#3-dashboard-root--desglose-completo)
4. [Módulos del Rol Root](#4-módulos-del-rol-root)
5. [Perfil Root](#5-perfil-root)
6. [Inventario de Servicios Flutter](#6-inventario-de-servicios-flutter)
7. [Inventario de Modelos Flutter](#7-inventario-de-modelos-flutter)
8. [Inventario de Endpoints Backend](#8-inventario-de-endpoints-backend)
9. [Inventario de Tablas Supabase](#9-inventario-de-tablas-supabase)
10. [Flujo Pantalla → Backend → Supabase](#10-flujo-pantalla--backend--supabase)
11. [Funcionalidades Reales vs Mock](#11-funcionalidades-reales-vs-mock)
12. [Funcionalidades Ocultas / No Accesibles](#12-funcionalidades-ocultas--no-accesibles)
13. [Código Muerto Relacionado con Root](#13-código-muerto-relacionado-con-root)
14. [Dependencias](#14-dependencias)
15. [Estado de Migración por Funcionalidad](#15-estado-de-migración-por-funcionalidad)
16. [Propuesta de Arquitectura React](#16-propuesta-de-arquitectura-react)
17. [Hoja de Ruta de Migración](#17-hoja-de-ruta-de-migración)
18. [Resultado Final: Checklist y Métricas](#18-resultado-final-checklist-y-métricas)
19. [Riesgos y Recomendaciones](#19-riesgos-y-recomendaciones)

---

## 1. Resumen Ejecutivo

| Aspecto | Estado |
|---|---|
| Autenticación Root | 🟢 **Funcional** — flujo completo JWT + Supabase |
| Dashboard Root (KPIs) | 🟡 **Parcial** — 2 KPIs reales, 1 mock (Logs) |
| Panel Root (root_screen) | 🔴 **Mock** — todos los números "TODO: CONECTAR BASE DE DATOS" |
| Gestión Municipalidades | 🔴 **Mock** — 100% en memoria, sin backend |
| Gestión Administradores | 🔴 **Mock** — 100% en memoria, sin backend |
| Perfil Root | 🟢 **Funcional** — edición real contra `/api/auth/me` |
| Cambiar contraseña | 🟢 **Funcional** |
| Avatar | 🟢 **Funcional** (multipart upload) |
| Cerrar sesión | 🟢 **Funcional** |
| Eliminar cuenta / Exportar datos | 🟡 **Backend listo, UI no la expone** |
| Web React (migración actual) | 🔴 **Root NO migrado** — solo Ciudadano existe |

**Porcentaje de avance del Rol Root (Flutter)**: ~35% real vs mock
**Porcentaje de avance del Rol Root en React**: 0%

---

## 2. Mapa de Navegación del Rol Root

```
main.dart (UnsaacApp)
    │  home: LoginScreen
    ▼
LoginScreen  (POST /api/auth/login)
    │  pushReplacement
    ▼
HomeScreen (dashboard por rol interno)
    │
    ├── [AppBar] Notificaciones → NotificacionesScreen
    ├── [AppBar] Perfil (avatar) → PerfilScreen
    ├── [AppBar] Cerrar sesión → confirmación → LoginScreen
    ├── [AppBar] Actualizar stats → _actualizarEstadisticas()
    │
    ├── [KPI] Usuarios → EstadisticasUsuariosScreen
    ├── [KPI] Rutas activas → EstadisticasRutasScreen
    ├── [KPI] Logs (4) → _mostrarLogs() [DIÁLOGO con datos mock]
    │
    ├── [Grid] Panel Root → RootScreen
    ├── [Grid] Municipalidades → GestionMunicipalidadesScreen
    ├── [Grid] Administradores → GestionAdministradoresScreen
    │
    ├── [Sidebar Web]
    │   ├── Dashboard (indice 0)
    │   ├── Mi Perfil → PerfilScreen
    │   ├── Panel Root → RootScreen
    │   ├── Municipalidades → GestionMunicipalidadesScreen
    │   ├── Administradores → GestionAdministradoresScreen
    │   ├── Rutas → GestionRutasScreen
    │   └── Unidades → GestionUnidadesScreen
    │
    └── [BottomNav Móvil]
        ├── Inicio (indice 0)
        └── Perfil → PerfilScreen

RootScreen (Panel Root)
    ├── [AppBar] Perfil → PerfilScreen
    ├── [Botón] Salir → confirmar logout → LoginScreen
    └── (contenido estático mock: 8 municipalidades, 14 admins, etc.)

PerfilScreen
    ├── Editar perfil → EditarPerfilScreen (PATCH /api/auth/me)
    ├── Cambiar foto → cámara/galería/Gravatar (PATCH /api/auth/me/avatar)
    ├── Editar ubicación → LocationViewScreen / LocationPickerScreen (PATCH /api/auth/me)
    ├── Cambiar contraseña → CambiarPasswordScreen (PATCH /api/auth/me/password)
    ├── Notificaciones → NotificacionesScreen
    └── Privacidad → PrivacidadScreen
```

**Rutas NO accesibles para Root** (aunque existan): `GestionPermisosScreen`, `MonitoreoScreen`, `SeguimientoScreen`, `ReportesAdminScreen`, `NuevoReporteScreen`, `MapaScreen`. La lógica de permisos (`_puedeGestionRoot` etc.) en `home_screen.dart` aún permite al Root llamarlos, pero el MVP eliminó los accesos desde el grid.

---

## 3. Dashboard Root — Desglose Completo

### 3.1 Widgets Principales (`home_screen.dart`)

| Widget | Función | Estado | Servicio | Endpoint | Mock/Real |
|---|---|---|---|---|---|
| `AnimatedBackground` | Fondo glassmorphism animado | 🟢 Visual | — | — | N/A |
| `_buildBanner()` | Saludo + email del usuario | 🟢 Real | — | — | Real (datos de sesión) |
| `_buildIndicadorActualizacion()` | Hora de última actualización + botón "Actualizar" | 🟢 Real | `EstadisticasService.obtenerResumen()` | `/api/estadisticas/*` | Real |
| `_buildKpisWeb/Movil()` | KPIs: Usuarios, Rutas activas, Logs | 🟡 2 reales + 1 mock | `EstadisticasService` | `/api/estadisticas/usuarios`, `/api/estadisticas/rutas` | Logs = **mock** |
| `_buildKpiCard()` | Tarjeta KPI (glass) | 🟢 | — | — | — |
| `GridView.count` (Módulos) | Grid: Panel Root, Municipalidades, Administradores | 🟢 3 módulos | — | — | Navegación real pero pantallas mock |
| `_buildModuloCard()` | Tarjeta de módulo | 🟢 | — | — | — |
| `_buildSidebar()` (Web) | Sidebar Root: 7 ítems | 🟢 | — | — | — |
| `_buildNavBar()` (Móvil) | BottomNav Root: Inicio, Perfil | 🟢 | — | — | — |
| `_buildAppBar()` | AppBar con chip ROOT, notificaciones, refresh, perfil, logout | 🟢 | — | — | — |
| `FAB` | ❌ **No existe FAB** en el dashboard Root | — | — | — | — |

### 3.2 KPIs del Dashboard Root

| KPI | Label | Valor | Origen | Servicio | Endpoint | Mock/Real |
|---|---|---|---|---|---|---|
| 1 | **Usuarios** | `_totalUsuarios` | `obtenerResumen()['totalUsuarios']` | `EstadisticasService` | `GET /api/estadisticas/usuarios` | 🟢 **Real** (Supabase) |
| 2 | **Rutas activas** | `_rutasActivas` | `obtenerResumen()['rutasActivas']` | `EstadisticasService` | `GET /api/estadisticas/rutas` | 🟢 **Real** (Supabase) |
| 3 | **Logs** | `'4'` (fijo) | `_mostrarLogs()` | — | — | 🔴 **Mock** (4 registros quemados) |

> **Nota**: la tarjeta "Residuos/mes" fue **eliminada** en el MVP. La tarjeta "Alertas hoy" fue **renombrada a "Logs"** (mismo icono/color/diseño).

### 3.3 Grid de Módulos (Estado post-MVP)

| Módulo | Ruta | Callback | Pantalla destino | Estado |
|---|---|---|---|---|
| Panel Root | `'panel_root'` | `_irPanelRoot()` | `RootScreen` | 🔴 Mock |
| Municipalidades | `'gestion_municipalidades'` | `_irGestionMunicipalidades()` | `GestionMunicipalidadesScreen` | 🔴 Mock |
| Administradores | `'gestion_administradores'` | `_irGestionAdministradores()` | `GestionAdministradoresScreen` | 🔴 Mock |

**Eliminados en MVP**: Permisos, Auditoría, Configuración, Ciudadanos, Recolectores.

### 3.4 Diálogos disponibles en Dashboard Root
- `_mostrarLogs()` → Dialog con 4 logs mock (`[10:42] Usuario Root inició sesión.` etc.)
- `_confirmarLogout()` → AlertDialog de cierre de sesión
- `_mostrarDialogoNotificacion()` → genérico reutilizado por el panel de actividad (solo roles no-Root)

---

## 4. Módulos del Rol Root

### 4.1 Panel Root (`root_screen.dart`)

| Aspecto | Detalle |
|---|---|
| **Descripción** | Pantalla privilegiada del Root con banner propio, KPIs y navegación interna |
| **Estado** | 🔴 **Mock parcial** — todos los números son ejemplos con `"TODO: CONECTAR BASE DE DATOS"` |
| **Pantallas** | Sin sub-pantallas propias (navega a Perfil y Logout) |
| **Servicios** | `AuthService` (indirecto vía RoleSyncMixin sólo para expulsión por rol), ninguno de datos |
| **Endpoints** | ❌ Ninguno |
| **Modelos** | `PerfilUsuarioModel` (sólo para el usuario de contexto) |
| **KPIs** | Municipalidades=8, Administradores=14, Ciudadanos=2530, Recolectores=42, Total reportes=187 — **TODOS MOCK** |
| **Funciones principales** | `_navegarA`, `_irPerfil`, `_confirmarLogout`, `onRolActualizado` (expulsa si deja de ser Root) |
| **Dependencias** | `RoleSyncMixin`, `LoginScreen`, `PerfilScreen`, `GestionMunicipalidadesScreen`, `GestionAdministradoresScreen` |
| **Pendientes** | Conectar KPIs a backend real |
| **Problemas** | Duplica conceptos del dashboard HomeScreen; datos 100% mock |

### 4.2 Gestión de Municipalidades (`gestion_municipalidades_screen.dart`)

| CRUD | Existe | Funciona | Endpoint |
|---|---|---|---|
| Listar | ✅ UI | 🔴 Solo lista en memoria (3 items) | ❌ Ninguno |
| Crear | ✅ UI (bottom sheet) | 🔴 Añade a lista local | ❌ Ninguno |
| Editar | ✅ UI (bottom sheet) | 🔴 Modifica objeto local | ❌ Ninguno |
| Eliminar | ❌ No implementado | — | — |
| Activar/Desactivar | ✅ Switch | 🔴 Cambia bool local | ❌ Ninguno |
| Buscar | ❌ No implementado | — | — |
| Filtros | ❌ No implementado | — | — |
| Paginación | ❌ No implementado | — | — |

- **Estado general**: 🔴 **100% MOCK** — no consume ningún servicio ni endpoint.
- **Modelo interno**: `_Municipalidad` (clase privada, no reutilizable, **no migrable directo**).
- **Pendiente**: Crear endpoint `/api/municipalidades` y tabla (no existe en el esquema actual).

### 4.3 Gestión de Administradores (`gestion_administradores_screen.dart`)

| CRUD | Existe | Funciona | Endpoint |
|---|---|---|---|
| Listar | ✅ UI | 🔴 Solo lista en memoria (3 items) | ❌ Ninguno |
| Crear | ✅ UI (bottom sheet) | 🔴 Inserta en lista local | ❌ Ninguno |
| Editar | ❌ (solo reasignar municipalidad) | 🔴 Modifica objeto local | ❌ Ninguno |
| Eliminar | ❌ No implementado | — | — |
| Activar/Desactivar | ✅ Switch | 🔴 Cambia bool local | ❌ Ninguno |
| Buscar | ✅ (por nombre/correo) | ✅ **Local sobre lista mock** | — |
| Filtros | ❌ | — | — |
| Paginación | ❌ | — | — |

- **Estado general**: 🔴 **100% MOCK**.
- **Modelo interno**: `_Administrador` (clase privada).
- **Pendiente**: Endpoint `/api/administradores` + tabla (no existe).

> ⚠️ **Importante para la migración**: el backend **no tiene** endpoints ni tablas de `municipalidades` ni `administradores`. Los únicos endpoints de gestión genéricos son `/api/usuarios` y `/api/users` (tabla `perfil_usuario` / `users`), que sirven para gestionar cualquier usuario por rol.

---

## 5. Perfil Root

| Funcionalidad | Estado | Servicio | Endpoint | Backend/Supabase |
|---|---|---|---|---|
| Ver perfil | 🟢 Real | `AuthService.obtenerPerfil()` / sesión | `GET /api/auth/me` | `users` + `perfil_usuario` + `roles` |
| Editar nombre/apellidos/teléfono/dirección | 🟢 Real | `AuthService.actualizarPerfil()` | `PATCH /api/auth/me` | `perfil_usuario` (UPDATE) + `users.updated_at` |
| Editar ubicación (mapa) | 🟢 Real | `AuthService.actualizarUbicacion()` | `PATCH /api/auth/me` | `perfil_usuario.latitud/longitud` |
| Cambiar foto (cámara/galería/Gravatar) | 🟢 Real | `AuthService.actualizarFotoPerfil()` | `PATCH /api/auth/me/avatar` (multipart) | `avatar-storage.service` → `perfil_usuario.avatar_url` |
| Cambiar contraseña | 🟢 Real | `AuthService.cambiarPassword()` | `PATCH /api/auth/me/password` | `users.password_hash` |
| Cerrar sesión | 🟢 Real | `AuthService.logout()` | `POST /api/auth/logout` | `refresh_tokens.revoked=true` + limpiar SharedPreferences |
| **Eliminar cuenta** | 🟡 Backend listo / **UI NO expone** | `AuthService.eliminarCuenta()` | `DELETE /api/auth/me` | `perfil_usuario`, `refresh_tokens`, `users` |
| **Exportar datos** | 🟡 Backend listo / **UI NO expone** | `AuthService.exportarDatos()` | `GET /api/auth/me/export` | `users`, `perfil_usuario`, `notificaciones`, `dispositivos`, `reportes` |
| Persistencia local | 🟢 | `SharedPreferences` (17 claves) | — | — |
| Sincronización de rol (polling 25s) | 🟢 | `RoleSyncMixin` → `GET /api/auth/me` | — | Detecta cambio de rol y expulsa/redibuja |

---

## 6. Inventario de Servicios Flutter

| Servicio | Usado por Root | Métodos usados por Root | Métodos NUNCA usados por Root | Dependencias |
|---|---|---|---|---|
| `AuthService` | ✅ | `login`, `logout`, `obtenerPerfil`, `actualizarPerfil`, `actualizarFotoPerfil`, `cambiarPassword`, `actualizarUbicacion`, `cargarEmailGuardado`, `obtenerRecordarme`, `obtenerSesionActiva` | `registrar`, `eliminarCuenta`, `exportarDatos`, `esUsuarioAdmin` | `ApiClient`, `api_config`, `user_models`, `SharedPreferences`, `http`, `image_utils` |
| `EstadisticasService` | ✅ | `obtenerResumen` (→ `obtenerEstadisticasUsuarios`, `obtenerEstadisticasRutas`, `obtenerEstadisticasResiduos`, `listarMisReportes`) | `obtenerEstadisticasResiduos` directo (Root ya no muestra Residuos/mes), `obtenerEstadisticasAlertas` (no usado en absoluto) | `ApiClient`, `ReporteService`, `reporte_model` |
| `UserManagementService` | ✅ (potencial) | **NO usado por Root vía HomeScreen** (las pantallas de Municipalidades/Administradores son mock). Sería usado por `GestionUsuariosScreen` (otro rol) | `listarUsuarios` (Root no lo llama), `obtenerUsuario`, `actualizarUsuario`, `desactivarUsuario`, `activarUsuario` | `ApiClient`, `user_models`, `zona_model` |
| `ApiClient` | ✅ | `get`, `post`, `patch`, `delete` | `postMultipart` (avatar usa MultipartRequest directo en AuthService) | `api_config`, `SharedPreferences`, `http` |
| `ReporteService` | ⚠️ Indirecto | `listarMisReportes` (solo dentro de `obtenerResumen`) | `crearReporte`, `listarReportes`, `listarReportesPorZona`, `actualizarEstado`, `obtenerZonas` | Mock interno |
| `NotificacionesService` | ⚠️ (perfil) | `NotificacionesScreen` (accesible desde AppBar/Perfil) | — | `ApiClient` |
| `DispositivoService` | ⚠️ (login) | `registrarToken`, `escucharRenovacionToken` (al iniciar sesión) | — | `ApiClient` |
| `SupabaseService` | ⚠️ (init) | Solo inicialización en `main()` | — | `supabase_flutter` |
| `LocationService` | ⚠️ (perfil) | `getAddressFromLatLng`, `getDistritoFromLatLng` (en EditarPerfil) | — | `geocoding` |

---

## 7. Inventario de Modelos Flutter

| Modelo | Usado por Root | Dónde se usa | ¿Sigue siendo necesario? |
|---|---|---|---|
| `PerfilUsuarioModel` | ✅ | Login, HomeScreen, RootScreen, PerfilScreen, EditarPerfilScreen, RoleSyncMixin | ✅ **Sí** |
| `UsuarioModel` | ⚠️ Potencial | `UserManagementService` (GestionUsuariosScreen — otro rol) | ✅ Sí (para futuro CRUD Root de usuarios) |
| `RolModel` | ⚠️ | Dentro de `UsuarioModel` | ✅ Sí |
| `ZonaModel` | ⚠️ | Dentro de `UsuarioModel`, `ReporteService.obtenerZonas` (mock) | ✅ Sí |
| `ReporteModel` | ⚠️ | `EstadisticasService` (parcial, sólo para `misReportes`) | ✅ Sí |
| `_Municipalidad` (privado) | ✅ | `GestionMunicipalidadesScreen` | 🔴 No — reemplazar por modelo público en React |
| `_Administrador` (privado) | ✅ | `GestionAdministradoresScreen` | 🔴 No — reemplazar por modelo público en React |

---

## 8. Inventario de Endpoints Backend

### 8.1 Endpoints que el Root consume realmente

| Método | Ruta | Controlador | Servicio Backend | Tabla Supabase | Uso Root |
|---|---|---|---|---|---|
| POST | `/api/auth/login` | `authController.login` | `authService.login` | `users`, `perfil_usuario`, `roles`, `refresh_tokens`, `login_audit` | 🟢 Login |
| GET | `/api/auth/me` | `authController.me` | `authService.getCurrentUser` | `users`, `perfil_usuario`, `roles` | 🟢 Perfil + RoleSync |
| PATCH | `/api/auth/me` | `authController.updateMe` | `authService.updateCurrentUser` | `perfil_usuario`, `users` | 🟢 Editar perfil/ubicación |
| PATCH | `/api/auth/me/password` | `authController.changePassword` | `authService.changeCurrentUserPassword` | `users` | 🟢 Cambiar contraseña |
| PATCH | `/api/auth/me/avatar` | `authController.updateAvatar` | `authService.updateAvatar` → `avatar-storage` | `perfil_usuario` (+ storage Supabase) | 🟢 Avatar |
| POST | `/api/auth/logout` | `authController.logout` | `authService.logout` | `refresh_tokens` | 🟢 Logout |
| GET | `/api/estadisticas/usuarios` | `estadisticasController.getUsuarios` | `estadisticasService.getEstadisticasUsuarios` | `perfil_usuario`, `users`, `roles`, `zonas` | 🟢 KPI Usuarios |
| GET | `/api/estadisticas/rutas` | `estadisticasController.getRutas` | `estadisticasService.getEstadisticasRutas` | `rutas`, `zonas`, `ruta_puntos` | 🟢 KPI Rutas activas |
| GET | `/api/mis-reportes/*` | reporteController | reporteService | `reportes` | ⚠️ Indirecto (vía resumen) |
| POST | `/api/dispositivos/*` | dispositivoController | dispositivoService | `dispositivos` | ⚠️ Registro FCM al login |

### 8.2 Endpoints disponibles (para Admin/Root) que el Root **NO usa desde su dashboard**

| Método | Ruta | Servicio | Tabla | Estado |
|---|---|---|---|---|
| GET | `/api/usuarios` | `dataController.getUsuarios` → `data.service.listUsuarios` | `perfil_usuario` + `users` + `roles` + `zonas` | Código listo, **Root no lo llama** |
| GET | `/api/usuarios/:id` | `dataService.getUsuarioById` | `perfil_usuario` | Ídem |
| PATCH | `/api/usuarios/:id` | `dataService.updateUsuario` | `perfil_usuario` | Ídem |
| PATCH | `/api/usuarios/:id/disable` · `/enable` | `dataService.updateUsuarioEstado` | `perfil_usuario` | Ídem |
| GET/PATCH | `/api/users` `/api/users/:id` `/api/users/:id/status` | `dataService.listAuthUsers` / `updateAuthUser` / `updateAuthUserStatus` | `users` + `roles` + `perfil_usuario` | Ídem (gestiona roles e inactivar) |
| GET | `/api/estadisticas/residuos` | `estadisticasService.getEstadisticasResiduos` | `reportes`, `tipos_reporte`, `estados_reporte`, `zonas` | Ídem (quedó sin UI tras MVP) |
| GET | `/api/estadisticas/alertas` | `estadisticasService.getEstadisticasAlertas` | `notificaciones` | Ídem |
| DELETE | `/api/auth/me` | `authService.deleteAccount` | `perfil_usuario`, `refresh_tokens`, `users` | Existe pero **UI no lo expone** |
| GET | `/api/auth/me/export` | `authService.exportUserData` | `users`, `perfil_usuario`, `notificaciones`, `dispositivos`, `reportes` | Existe pero **UI no lo expone** |

> 🔴 **No existen** endpoints de `municipalidades` ni `administradores` en el backend.

### 8.3 Middleware de Autorización

| Middleware | Lógica | Relevancia Root |
|---|---|---|
| `authenticate` | Valida JWT Bearer, extrae `id/email/rol/rolId` | ✅ Root pasa |
| `requireAdmin` | Permite `['Root', 'Administrador Municipalidad']` | ✅ Root pasa a `/api/usuarios`, `/api/users`, `/api/estadisticas/*` |
| `requireRecolector` | Solo `Recolector` | ❌ No aplica a Root |
| `optionalAuthenticate` | No bloquea | ❌ No aplica |

---

## 9. Inventario de Tablas Supabase

### 9.1 Tablas que el Rol Root consume (vía backend)

| Tabla | Uso Root | Columnas relevantes |
|---|---|---|
| `users` | Login, perfil, logout, stats | `id`, `email`, `password_hash`, `rol_id`, `activo`, `ultimo_login` |
| `roles` | Login (JOIN nombre rol), stats | `id_rol`, `nombre` |
| `perfil_usuario` | Login, perfil, editar, avatar, stats | `id_usuario`, `nombre`, `primer_apellido`, `segundo_apellido`, `telefono`, `direccion`, `latitud`, `longitud`, `id_zona`, `estado`, `user_id`, `avatar_url` |
| `zonas` | Stats usuarios (JOIN) | `id_zona`, `nombre` |
| `rutas` | KPI Rutas activas | `id_ruta`, `nombre`, `estado`, `id_zona` |
| `ruta_puntos` | Stats rutas (count) | `id_punto`, `id_ruta` |
| `reportes` | Stats residuos (indirecto) & export | `id_reporte`, `user_id`, `created_at`, `tipo_reporte_id`, `estado_id`, `id_zona` |
| `tipos_reporte` | Stats residuos (JOIN) | `id_tipo`, `nombre` |
| `estados_reporte` | Stats residuos (JOIN) | `id_estado`, `nombre` |
| `notificaciones` | Export datos / stats alertas | `id_notificacion`, `user_id`, `tipo`, `leida`, `created_at` |
| `dispositivos` | Export datos | `id_dispositivo`, `user_id`, `fcm_token`, `plataforma` |
| `refresh_tokens` | Login/logout/refresh | `id`, `user_id`, `token_hash`, `expires_at`, `revoked` |
| `login_audit` | Auditoría de login (backend) | `user_id`, `email`, `ip_address`, `success` |

### 9.2 Tablas relevantes que el Root NO usa
- `usuarios` (legacy), `horarios`, `geocercas_*`, `ubicaciones_recolector`, `eventos`, `reportes_malos_trabajos`, `ruta_puntos` (solo conteo).

> ⚠️ **Tablas faltantes para el MVP Root**: `municipalidades` y `administradores` (no existen en el esquema).

---

## 10. Flujo Pantalla → Backend → Supabase

### 10.1 Login Root
```
LoginScreen → AuthService.login()
  → POST /api/auth/login  (ApiClient → ApiConfig.baseUrl + /api/auth/login)
  → authController.login → authService.login()
  → SELECT users (JOIN roles, perfil_usuario) en Supabase
  → Valida bcrypt, genera JWT access + refresh, inserta refresh_tokens, login_audit
  → Respuesta JSON: { user: {id, email, nombre, rol, rol_id, activo, avatar_url, id_zona}, accessToken }
  → PerfilUsuarioModel.fromJson() → guarda sesión en SharedPreferences
```

### 10.2 KPI Usuarios y Rutas
```
HomeScreen._actualizarEstadisticas()
  → EstadisticasService.obtenerResumen()
    → GET /api/estadisticas/usuarios
      → estadisticasController.getUsuarios → estadisticasService.getEstadisticasUsuarios
      → Supabase: perfil_usuario (estado, fecha_registro, users.roles.nombre, zonas.nombre)
      → { usuarios: { total, activos, inactivos, porRol[], porZona[], registrosPorMes[] } }
    → GET /api/estadisticas/rutas
      → Supabase: rutas (id_ruta, estado, zonas.nombre, ruta_puntos)
      → { total, activas, inactivas, promedioPuntosPorRuta, porZona[], detalle[] }
    → GET /api/estadisticas/residuos
      → Supabase: reportes (created_at, tipo.nombre, estado.nombre, zona.nombre)
      → { totalKg:0, porTipo[], porMes[], reportesCiudadanos{} }  ← totalKg SIEMPRE 0 (no se pesa)
    → GET /api/mis-reportes (mock en ReporteService → NO REAL)
  → Mapa resumen → setState()
```

> ⚠️ **Hallazgo**: `obtenerResumen()` calcula `totalUsuarios` y `rutasActivas` reales, pero el KPI "Logs" usa el valor fijo `'4'`. El `alertasHoy` se fija artificialmente a `0` y `reciclajeHoyKg` a `0`.

### 10.3 Perfil
```
PerfilScreen → EditarPerfilScreen → AuthService.actualizarPerfil()
  → PATCH /api/auth/me (Json + Authorization Bearer)
  → authController.updateMe → authService.updateCurrentUser
  → Supabase: UPDATE perfil_usuario (nombre, primer_apellido, segundo_apellido, telefono, direccion, latitud, longitud) + UPDATE users (updated_at)
  → Respuesta JSON → PerfilUsuarioModel → SharedPreferences
```

### 10.4 Avatar
```
PerfilScreen._subirFoto → _tomarFoto/_elegirDeGaleria → AuthService.actualizarFotoPerfil(File)
  → PATCH /api/auth/me/avatar (Multipart, campo "avatar")
  → authController.updateAvatar → authService.updateAvatar → avatar-storage.service
  → Supabase Storage + UPDATE perfil_usuario.avatar_url
  → Respuesta: { avatarUrl }
  → Guarda fotoUrl en SharedPreferences
```

### 10.5 Municipalidades y Administradores (mock)
```
HomeScreen [Grid] → GestionMunicipalidadesScreen / GestionAdministradoresScreen
  → ✖️ NO llama servicios ni endpoints
  → Solo muta List internas en memoria (_Municipalidad[] / _Administrador[])
  → Sin persistencia (se pierde al cerrar app)
```

---

## 11. Funcionalidades Reales vs Mock

| Funcionalidad | Real | Mock | Evidencia |
|---|---|---|---|
| Login/Logout/Refresh | ✅ | | `AuthService`, `/api/auth/*` |
| KPI Usuarios | ✅ | | `estadisticas.service.js` consulta Supabase |
| KPI Rutas activas | ✅ | | Ídem |
| KPI Logs (4) | | ✅ | `_mostrarLogs()` con strings fijos |
| Panel Root (números) | | ✅ | `root_screen.dart` líneas 83-87 con "TODO: CONECTAR BASE DE DATOS" |
| Gestión Municipalidades (CRUD) | | ✅ | Lista en memoria de 3 items |
| Gestión Administradores (CRUD) | | ✅ | Lista en memoria de 3 items |
| Editar perfil | ✅ | | `PATCH /api/auth/me` |
| Cambiar contraseña | ✅ | | `PATCH /api/auth/me/password` |
| Avatar | ✅ | | `PATCH /api/auth/me/avatar` |
| Ubicación | ✅ | | `PATCH /api/auth/me` |
| Eliminar cuenta | ✅ backend | ✅ método Flutter | Pero **UI no lo expone** |
| Exportar datos | ✅ backend | ✅ método Flutter | Pero **UI no lo expone** |
| Notificaciones (AppBar) | ✅ | | `NotificacionesScreen` + servicio |
| FCM token registro | ✅ | | `DispositivoService.registrarToken` (login) |
| `UserManagementService` (listar/activar/desactivar) | ✅ backend | — | Pero **Root no lo llama** desde su dashboard |

---

## 12. Funcionalidades Ocultas / No Accesibles

| Funcionalidad | Ubicación | Por qué está oculta |
|---|---|---|
| `GestionPermisosScreen` | `lib/screens/gestion_permisos_screen.dart` | El módulo "Permisos" fue eliminado del grid Root en el MVP. La pantalla existe y tiene datos mock (`'nombre': 'Root', 'permisos': ['Todos los permisos']`). El callback `_irGestionPermisos()` sigue en `home_screen.dart` pero ya no hay tarjeta Root que lo invoque. |
| `_irSeguimiento()` | `home_screen.dart` | Método privado nunca referenciado → analizado como unused_element |
| `_irEstadisticasAlertas` | `home_screen.dart` | Solo lo usa Admin Municipal; Root usa `_mostrarLogs` |
| `_itemReporteZona` | `home_screen.dart` | Widget privado de "Actividad reciente" que quedó sin uso tras MVP (solo roles no-Root ven el panel, y el panel no usa este widget) |
| `AuthService.eliminarCuenta()` / `exportarDatos()` | `auth_service.dart` | Métodos implementados y con backend listo, pero ninguna pantalla del Root ofrece el botón |
| `WidgetSegunRol` | `lib/widgets/common/widget_segun_rol.dart` | Widget genérico por rol; no se referencia desde pantallas del Root |
| `GET /api/estadisticas/alertas` | Backend | Endpoint listo; Root ya no muestra "Alertas hoy" (renombrado a Logs) |
| `GET /api/estadisticas/residuos` | Backend | Endpoint listo; Root ya no muestra "Residuos/mes" (eliminado) |

---

## 13. Código Muerto Relacionado con Root

> Detectado vía `flutter analyze` + inspección manual. Solo se listan los ítems vinculados al flujo Root.

| Ítem | Archivo | Detalle |
|---|---|---|
| `_reciclajeHoy` | `home_screen.dart:102` | Variable nunca usada (`unused_field`) |
| `_reportesZona` | `home_screen.dart:107` | Lista nunca usada tras MVP (`unused_field`) |
| `_cargandoReportesZona` | `home_screen.dart:108` | Flag nunca usado (`unused_field`) |
| `_puedeGestionCiudadanos` | `home_screen.dart:128` | Getter no referenciado (`unused_element`) |
| `_puedeGestionRecolectores` | `home_screen.dart:129` | Ídem |
| `_puedeVerRutas` | `home_screen.dart:130` | Ídem |
| `_puedeVerMapa` | `home_screen.dart:132` | Ídem |
| `_puedeVerPrivacidad` | `home_screen.dart:133` | Ídem |
| `_puedeVerPermisos` | `home_screen.dart:134` | Ídem |
| `_fotoPerfilUrl` | `home_screen.dart:145` | Getter no usado (`unused_element`) |
| `_irSeguimiento()` | `home_screen.dart:332` | Método no referenciado (`unused_element`) |
| `_itemReporteZona` | `home_screen.dart:~1894` | Widget no referenciado (`unused_element`) |
| `_tiposReporte`/modelos mock | `ReporteService` | Servicio 100% mock; solo `listarMisReportes` se usa dentro de `obtenerResumen` del Root |
| `_Municipalidad` / `_Administrador` | Pantallas de gestión | Clases internas de pantallas 100% mock (no reutilizables) |

---

## 14. Dependencias

### 14.1 Dependencias Flutter que usa el Rol Root

| Paquete | Uso Root |
|---|---|
| `google_fonts` | Tipografía Poppins en todas las pantallas |
| `shared_preferences` | Sesión persistente (17 claves) y token |
| `http` / `http_parser` | ApiClient + multipart avatar |
| `image_picker` | Avatar (cámara/galería) |
| `google_maps_flutter` | Ubicación en Perfil/EditarPerfil |
| `geocoding` / `geolocator` | Address/distrito lookup |
| `supabase_flutter` | Solo init en main (la lógica real está en backend Node) |
| `firebase_core` / `firebase_messaging` | Inicialización + FCM token (login) |
| `crypto` / `bcrypt` / `dart_jsonwebtoken` | Criptografía local (respaldo) |
| `flutter_animate` | Animaciones complementarias |
| `path_provider` / `image` / `mime` | Soporte de imágenes |

### 14.2 Dependencias backend usadas por el Root
| Paquete | Uso |
|---|---|
| `express`, `cors`, `helmet` | Framework + seguridad |
| `@supabase/supabase-js` | Acceso a Supabase |
| `jsonwebtoken` | JWT access/refresh |
| `bcryptjs` | Hash de contraseñas |
| `multer` | Upload avatar |
| `firebase-admin` | Notificaciones push (FCM) |

---

## 15. Estado de Migración por Funcionalidad

| Funcionalidad | 🟢/🟡/🔴 | Explicación |
|---|---|---|
| **Login Root** | 🟢 | Backend estable, flujo claro, JWT + Supabase. Migrar tal cual. |
| **KPI Usuarios** | 🟢 | Endpoint real, JSON claro. Migrar con `root.service.ts` + hook `useRootStats`. |
| **KPI Rutas activas** | 🟢 | Ídem. |
| **KPI Logs (mock)** | 🟡 | Solo 4 strings quemados. Migrar como constante, o mejor definir contrato para cuando haya endpoint. |
| **Perfil Root (ver/editar)** | 🟢 | Endpoints reales existentes. Migrar formulario + archivo multipart. |
| **Cambiar contraseña** | 🟢 | Endpoint real. Migrar directo. |
| **Avatar** | 🟢 | Endpoint multipart real. Migrar con `<input type="file">`. |
| **Eliminar cuenta / Exportar** | 🟡 | Backend listo. Migrar como funcionalidad extra con botones (hoy ocultos). |
| **Gestión Municipalidades** | 🔴 | 100% mock sin backend ni tabla. **No vale la pena migrar como está**; requiere crear endpoint + tabla |
| **Gestión Administradores** | 🔴 | Ídem. |
| **Panel Root (root_screen)** | 🔴 | KPIs mock duplicados. **No migrar**; sustituir por el Dashboard Root real dentro de React (solo KPIs con dato real). |
| **Notificaciones / FCM** | 🟡 | Compartido con otros roles; migrar después (depende de scope web). |

---

## 16. Propuesta de Arquitectura React

```
app-residuos-web/src/
├── pages/
│   ├── RootDashboard/          # 🔴 PENDIENTE DE CREAR
│   │   ├── RootDashboard.tsx
│   │   ├── RootDashboard.css
│   ├── Municipalities/         # 🔴 PENDIENTE (requiere backend nuevo)
│   ├── Administrators/         # 🔴 PENDIENTE (requiere backend nuevo)
│   └── Profile/                # 🟢 Reutilizar PerfilCiudadano como base → PerfilRoot.tsx
│
├── components/
│   ├── root/
│   │   ├── RootSidebar.tsx
│   │   ├── RootHeader.tsx
│   │   ├── RootStats.tsx
│   │   ├── KPICard.tsx
│   │   ├── LogsCard.tsx
│   │   ├── MunicipalityTable.tsx
│   │   └── AdministratorTable.tsx
│   └── common/                 # Ya existen (AnimatedBackground, CustomTextField, CustomButton, SidebarLayout)
│
├── services/
│   ├── rootService.ts          # 🔴 Crear: KPIs (usuarios, rutas, logs) vía /api/estadisticas/*
│   ├── municipalityService.ts  # 🔴 Crear (cuando exista endpoint)
│   ├── administratorService.ts # 🔴 Crear (cuando exista endpoint)
│   ├── authService.ts          # 🟢 Ya existe (reutilizar)
│   └── profileService.ts       # 🟢 Derivar de authService
│
├── models/
│   ├── userModels.ts           # 🟢 Ya existe
│   ├── rootModels.ts           # 🔴 Crear: RootStats, LogEntry, Municipality, Administrator
│
├── hooks/
│   ├── useRootStats.ts         # 🔴 Crear
│   ├── useAuth.ts              # 🟢 Ya existe (AuthContext)
│
├── context/
│   └── AuthContext.tsx         # 🟢 Ya existe — extender para distinguir rol Root
│
└── layouts/
    └── RootLayout.tsx          # 🔴 Crear (sidebar + header versión Root)
```

**Arquitectura recomendada**: Feature-based + Services/API separados + React Router (ya en uso) + Context API para auth (ya en uso). Seguir el mismo patrón de `DashboardCiudadano`/`SidebarLayout` para consistencia.

---

## 17. Hoja de Ruta de Migración

| # | Paso | Prioridad | Dependencias | Detalle |
|---|---|---|---|---|
| 1 | **Migrar Login/Registro (Root)** | P0 | AuthContext ya existe | Asegurar que el login redirija por rol (Root → `/root`) |
| 2 | **Crear `RootLayout` (Sidebar+Header)** | P0 | — | Reutilizar `SidebarLayout` añadiendo variante Root |
| 3 | **Migrar KPI Usuarios + Rutas** | P0 | Endpoints `/api/estadisticas/*` (existen) | `rootService.ts` + `useRootStats` + `KPICard` |
| 4 | **Migrar Logs (mock)** | P1 | — | Constante `LOGS_MOCK` con 4 registros; dejar intercambiable |
| 5 | **Migrar Perfil Root** | P1 | authService existente | Reutilizar PerfilCiudadano como plantilla |
| 6 | **Migrar Avatar / ChangePassword** | P1 | Endpoints multipart existentes | Formularios web equivalentes |
| 7 | **Reutilizar endpoints `/api/usuarios` / `/api/users`** | P2 | Backend ya listo | Solo si se quiere un CRUD real de usuarios Root; hoy el dashboard no lo usa |
| 8 | **Crear backend `municipalidades`** | P2 | Tabla + rutas + controlador + servicio | **Bloqueante** para migrar Municipalidades |
| 9 | **Crear backend `administradores`** | P2 | Ídem | **Bloqueante** para migrar Administradores |
| 10 | **Migrar Municipalidades/Administradores** | P3 | Pasos 8-9 | Solo después de tener API real |
| 11 | **Migrar Eliminar cuenta / Exportar** | P3 | Endpoints existen | Botones en Perfil |
| 12 | **Migrar Notificaciones/FCM** | P4 | Compartido | Depende de alcance global web |

**Qué eliminar del Flutter**: `root_screen.dart` (mock duplicado), clases privadas `_Municipalidad`/`_Administrador`, panel "Actividad reciente" (ya excluido en MVP Root), código muerto listado en §13.
**Qué mantener**: Backend completo (`auth`, `data`, `estadisticas`, middleware), tablas Supabase existentes, `AuthService`/`ApiClient` como referencia para los servicios React.

---

## 18. Resultado Final: Checklist y Métricas

### Checklist de migración del Rol Root

- [ ] Login Root (redirección por rol)
- [ ] RootLayout (Sidebar + Header)
- [ ] KPI Usuarios (real)
- [ ] KPI Rutas activas (real)
- [ ] KPI Logs (mock)
- [ ] Grid de módulos (3 tarjetas)
- [ ] Perfil Root (ver/editar)
- [ ] Avatar
- [ ] Cambiar contraseña
- [ ] Cerrar sesión
- [ ] Eliminar cuenta (opcional, backend listo)
- [ ] Exportar datos (opcional, backend listo)
- [ ] (Bloqueante) Backend + tabla `municipalidades`
- [ ] (Bloqueante) Backend + tabla `administradores`
- [ ] Pantalla Municipalidades (CRUD)
- [ ] Pantalla Administradores (CRUD)
- [ ] Notificaciones (según alcance)

### Métricas

| Métrica | Valor |
|---|---|
| Pantallas del flujo Root | 10 (HomeScreen, RootScreen, GestionMunicipalidades, GestionAdministradores, Perfil, EditarPerfil, CambiarPassword, LocationView, LocationPicker, Notificaciones) |
| Servicios implicados | 8 |
| Modelos implicados | 6 (3 públicos + 2 privados + ReporteModel) |
| Endpoints consumidos por Root | 10 reales |
| Endpoints disponibles no usados | 11 |
| Tablas Supabase consumidas | 13 |
| Funcionalidades reales | 9 |
| Funcionalidades mock | 5 (Panel Root, Municipalidades, Administradores, Logs, reportes internos) |
| Funcionalidades ocultas | 9 |
| Código muerto detectado | 13 ítems |
| Avance del Rol Root en Flutter | ~35% |
| Avance del Rol Root en React | 0% |

---

## 19. Riesgos y Recomendaciones

### Riesgos
1. **Municipalidades/Administradores sin backend ni tabla** → migrar primero requiere crear API (riesgo de alcance).
2. **Doble panel de datos mock** (`home_screen` KPIs reales vs `root_screen` KPIs mock) → confusión al migrar; NO replicar `root_screen`.
3. **`EstadisticasService.obtenerResumen` depende de `ReporteService.listarMisReportes` que es mock** → los KPIs "Usuarios" y "Rutas" son reales, pero si ese método falla el `catch` devuelve todo en 0.
4. **`totalKg` en residuos es siempre 0** en backend (no se registra peso) → si se migra "Residuos/mes" en el futuro, requerirá modelo de datos nuevo.
5. **`Estado` de RLS**: las policy de `usuarios` permiten solo ver/editar el propio perfil; los queries del backend usan `service_role` (admin), por lo que el Root puede leer todo vía Express. En React mantener el mismo patrón (backend como única puerta a Supabase).

### Recomendaciones
1. **No migrar `RootScreen`** — sustituirlo por el dashboard Root dentro del layout React con KPIs reales.
2. **Crear contratos TypeScript** para `RootStats` y `LogEntry` antes de tocar UI.
3. **Priorizar**: Login → Layout → KPIs → Perfil → (después) Municipalidades/Administradores cuando exista backend.
4. **Reutilizar** los componentes comunes ya migrados (`AnimatedBackground`, `CustomButton`, `CustomTextField`, `SidebarLayout`).
5. **Establecer una decisión** sobre el CRUD de usuarios Root vía `/api/usuarios` y `/api/users` (el backend ya lo soporta) para no reinventarlo.
6. **Documentar y limpiar** el código muerto §13 al momento de migrar para no arrastrarlo a React.

---

*Fin del informe de auditoría del Rol Root. Documento generado sin modificar código ni implementar funcionalidades.*