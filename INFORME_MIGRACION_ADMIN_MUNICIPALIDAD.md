# INFORME TÉCNICO DE MIGRACIÓN
## Flujo del Rol "Administrador Municipalidad" — Sistema de Gestión de Residuos Sólidos

**Institución:** Universidad Nacional de San Antonio Abad del Cusco (UNSAAC)
**Plataforma:** "Cusco Limpio" — Gestión de residuos sólidos
**Rol migrado:** Administrador Municipalidad (`id_rol = 2`)
**Tipo de documento:** Informe de Ingeniería de Software
**Fecha:** 2 de agosto de 2026

---

## ÍNDICE

1. [Introducción](#1-introducción)
2. [Descripción del flujo original](#2-descripción-del-flujo-original)
3. [Descripción del nuevo flujo migrado](#3-descripción-del-nuevo-flujo-migrado)
4. [Proceso de migración](#4-proceso-de-migración)
5. [Funciones del Administrador Municipalidad](#5-funciones-del-administrador-municipalidad)
6. [Diagrama del flujo](#6-diagrama-del-flujo)
7. [Tecnologías utilizadas](#7-tecnologías-utilizadas)
8. [Problemas encontrados durante la migración](#8-problemas-encontrados-durante-la-migración)
9. [Soluciones aplicadas](#9-soluciones-aplicadas)
10. [Resultados obtenidos](#10-resultados-obtenidos)
11. [Conclusiones](#11-conclusiones)
12. [Recomendaciones](#12-recomendaciones)

---

## 1. INTRODUCCIÓN

### 1.1 Descripción del proyecto

El proyecto **"Cusco Limpio"** es una plataforma digital para la gestión de residuos sólidos desarrollada por la Universidad Nacional de San Antonio Abad del Cusco (UNSAAC) en colaboración con la Municipalidad Provincial del Cusco. La aplicación móvil, construida con **Flutter**, permite la gestión inteligente de residuos mediante la participación ciudadana, el monitoreo en tiempo real de las unidades de recolección, la gestión de reportes y la visualización de estadísticas municipales.

El sistema está compuesto por los siguientes componentes principales:

| Componente | Tecnología | Función |
|------------|-----------|---------|
| Frontend móvil | Flutter / Dart | Interfaz de usuario multiplataforma (Android, iOS, Web, Windows) |
| Backend | Node.js / Express | API REST que implementa la lógica de negocio |
| Base de datos | PostgreSQL / Supabase | Persistencia de datos relacional |
| Notificaciones | Firebase Cloud Messaging (FCM) | Push notifications |
| Automatización | n8n (planificado) | Flujos de eventos automáticos |

### 1.2 Objetivo de la migración

El presente informe documenta el proceso de **migración del flujo correspondiente al rol Administrador Municipalidad** (`id_rol = 2`). Este proceso consistió en:

1. **Rediseñar el esquema de base de datos:** sustituir la tabla `usuarios` por el nuevo modelo normalizado `users` + `perfil_usuario`, y renombrar `reportes_malos_trabajos` a `reportes`.
2. **Adaptar el backend:** modificar los servicios de autenticación, gestión de usuarios, reportes y estadísticas para operar sobre el nuevo esquema.
3. **Adaptar el frontend Flutter:** actualizar modelos, servicios y pantallas para consumir la nueva API REST.
4. **Migrar el manejo de roles:** cambiar la validación de rol de texto plano (`STRING`) a identificador numérico (`rol_id`, clave foránea a la tabla `roles`).
5. **Integrar autenticación JWT:** mantener y fortalecer el mecanismo de tokens de acceso con doble identificación de rol (`rol` STRING + `rol_id` INT).

### 1.3 Importancia del rol Administrador Municipalidad dentro del sistema

El **Administrador Municipalidad** es el rol operativo más completo del sistema. A diferencia del rol Root (superadministrador, enfocado en gobierno del sistema) y del recolector (operador de campo) y del ciudadano (participante), el Administrador Municipalidad actúa como el **puente entre la operación municipal y la ciudadanía**.

Sus responsabilidades principales son:

| Responsabilidad | Descripción |
|-----------------|-------------|
| **Supervisión operativa** | Monitorear en tiempo real las unidades de recolección (camiones) y sus conductores |
| **Gestión de reportes** | Revisar, clasificar y cambiar el estado de los reportes ciudadanos (Pendiente → En Proceso → Resuelto) |
| **Gestión de personal** | Activar/desactivar cuentas de ciudadanos y recolectores |
| **Gestión de flota y rutas** | Administrar las rutas de recolección y las unidades de la flota municipal |
| **Análisis estadístico** | Visualizar indicadores de usuarios, rutas, residuos y alertas para la toma de decisiones |
| **Administración general** | Gestionar su perfil, notificaciones y preferencias del sistema |

Este rol representa la **función de mando medio** dentro del sistema: sin él, los reportes ciudadanos no se resolverían, la flota no sería monitoreada y la información estadística no tendría un gestor responsable.

---

## 2. DESCRIPCIÓN DEL FLUJO ORIGINAL

### 2.1 Funcionamiento anterior

Antes de la migración, el sistema operaba con un esquema de base de datos **no normalizado** en la gestión de usuarios. La tabla `usuarios` almacenaba todos los datos del usuario de forma centralizada, mientras que la tabla `users` (destinada a autenticación) también contenía campos redundantes de nombre, apellidos y rol.

La validación del rol se realizaba mediante **comparación directa de cadenas de texto** (ej. `rol === 'Administrador'`), lo que generaba una dependencia frágil entre el valor almacenado y el valor esperado en las validaciones.

### 2.2 Pantallas involucradas

El flujo original del Administrador Municipalidad estaba disperso en las siguientes pantallas:

| Pantalla | Descripción |
|----------|-------------|
| `LoginScreen` | Autenticación con correo y contraseña |
| `HomeScreen` | Dashboard central que redirigía según el rol, mostrando todos los módulos en una sola cuadrícula |
| `ReportesScreen` | Vista genérica de reportes (sin diferenciar rol) |
| `MonitoreoScreen` | Lista de unidades de recolección |
| `EstadisticasScreen` | Módulos estadísticos genéricos |
| `PerfilScreen` | Gestión de datos personales |

No existía un dashboard dedicado y personalizado para el rol; todas las pantallas se compartían entre roles y la diferenciación se lograba únicamente mediante condiciones de permisos (`if (_puedeVerX)`) en el `HomeScreen`.

### 2.3 Navegación

El flujo de navegación original era lineal y poco escalable:

```
LoginScreen
    ↓ (credenciales válidas)
HomeScreen (único dashboard para todos los roles)
    ↓ (según permisos booleans)
[Reportes] → [Monitoreo] → [Estadísticas] → [Perfil]
```

La navegación usaba `Navigator.push` con `MaterialPageRoute` de forma directa, sin centralización de rutas ni enrutamiento nominal (named routes).

### 2.4 Servicios utilizados

| Servicio | Uso en el flujo original |
|----------|-------------------------|
| `AuthService` | Login, registro, perfil, cambio de contraseña |
| `UserManagementService` | Listado y activación/desactivación de usuarios |
| `ReporteService` | Listado de reportes (con datos simulados en muchos casos) |
| `EstadisticasService` | KPIs del dashboard |
| `ApiClient` | Cliente HTTP centralizado para consumir la API |

### 2.5 Limitaciones detectadas

Durante el análisis del flujo original se detectaron las siguientes limitaciones:

1. **Esquema de base de datos redundante** — Los datos de usuario se duplicaban entre `users` y `usuarios`, generando inconsistencias.
2. **Validación de roles frágil** — La comparación de rol como cadena de texto podía fallar por variaciones de formato, idioma o mayúsculas.
3. **Dashboard único poco escalable** — Un solo `HomeScreen` con decenas de condiciones `if` por rol dificultaba el mantenimiento y la lectura del código (el archivo superaba las 2,000 líneas).
4. **Datos simulados (mocks)** — Varios módulos (rutas, unidades, estadísticas, reportes) usaban datos de ejemplo en lugar de consumir el backend real, lo que impedía validar la integración.
5. **Sin separación de responsabilidades por rol** — No existían pantallas dedicadas por rol; todas las funcionalidades convivían en pantallas compartidas.
6. **Tabla de reportes con campos desnormalizados** — `reportes_malos_trabajos` usaba `distrito` (texto) y `estado` (texto) en lugar de claves foráneas normalizadas a tablas de catálogo.
7. **Servicios de monitoreo dependientes de tablas eliminadas** — Los módulos de unidades y recolecciones dependían de tablas (`unidades_recoleccion`, `ubicaciones_unidad`, `recolecciones`) que no existían en el nuevo esquema.

---

## 3. DESCRIPCIÓN DEL NUEVO FLUJO MIGRADO

### 3.1 Arquitectura implementada

La migración adoptó una **arquitectura por capas** que separa las responsabilidades de presentación, lógica de negocio y acceso a datos:

```
┌─────────────────────────────────────────────────────────┐
│                    CAPA DE PRESENTACIÓN                 │
│  (lib/screens) AdminMunicipalScreen, GestionCiudadanos, │
│   GestionRecolectores, ReportesAdmin, Monitoreo, etc.   │
├─────────────────────────────────────────────────────────┤
│                   CAPA DE SERVICIOS                     │
│  (lib/services) AuthService, UserManagementService,     │
│   ReporteService, EstadisticasService,                  │
│   RecolectorMonitorService, NotificacionesService       │
├─────────────────────────────────────────────────────────┤
│                CAPA DE ACCESO A DATOS                   │
│  (lib/services/api_client.dart) ApiClient (HTTP/JSON)   │
├─────────────────────────────────────────────────────────┤
│                    BACKEND (Express)                    │
│  (backend/src) Controllers → Services → Supabase        │
├─────────────────────────────────────────────────────────┤
│              BASE DE DATOS (PostgreSQL)                 │
│  users · perfil_usuario · roles · reportes · rutas ·    │
│   zonas · estados_reporte · tipos_reporte · dispositivos│
└─────────────────────────────────────────────────────────┘
```

### 3.2 Nuevas pantallas

Se crearon pantallas dedicadas por funcionalidad del rol:

| Pantalla | Descripción |
|----------|-------------|
| `AdminMunicipalScreen` | **Dashboard dedicado** con KPIs (Ciudadanos, Recolectores, Reportes pendientes, Rutas activas, Alertas hoy) y módulos de acceso rápido |
| `GestionCiudadanosScreen` | Gestión de cuentas de ciudadanos (listar, buscar, activar/desactivar) |
| `GestionRecolectoresScreen` | Gestión de cuentas de recolectores (listar, buscar, activar/desactivar, asignar unidad) |
| `ReportesAdminScreen` | Gestión de reportes con filtros por estado, orden y búsqueda |
| `MonitoreoScreen` | Monitoreo de la última ubicación reportada por los recolectores |
| `SeguimientoScreen` | Historial de rutas y eventos |
| `EstadisticasMunicipalesScreen` | Panel de estadísticas (usuarios, rutas, residuos, alertas) |
| `EstadisticasUsuariosScreen` | Estadísticas detalladas de usuarios |
| `EstadisticasRutasScreen` | Estadísticas detalladas de rutas |
| `EstadisticasResiduosScreen` | Estadísticas detalladas de residuos |
| `EstadisticasAlertasScreen` | Estadísticas detalladas de alertas |
| `GestionRutasScreen` | Gestión de rutas de recolección |
| `GestionUnidadesScreen` | Gestión de la flota de unidades |
| `PerfilScreen` | Gestión de perfil personal |
| `NotificacionesScreen` | Centro de notificaciones |

### 3.3 Organización de carpetas

La estructura de carpetas del frontend Flutter quedó organizada de la siguiente manera:

```
lib/
├── main.dart                          # Punto de entrada (Firebase + Supabase + App)
├── config/
│   └── api_config.dart                # Configuración de URL base de la API
├── core/
│   └── exceptions.dart                # Excepciones personalizadas
├── models/
│   ├── user_models.dart               # RolModel, UsuarioModel, PerfilUsuarioModel
│   ├── reporte_model.dart             # ReporteModel
│   └── zona_model.dart                # ZonaModel
├── screens/                           # Pantallas por función
│   ├── login_screen.dart              # Autenticación
│   ├── home_screen.dart               # Dashboard central
│   ├── admin_municipal_screen.dart    # Dashboard Administrador Municipalidad
│   ├── gestion_ciudadanos_screen.dart
│   ├── gestion_recolectores_screen.dart
│   ├── gestion_rutas_screen.dart
│   ├── gestion_unidades_screen.dart
│   ├── reportes_admin_screen.dart
│   ├── monitoreo_screen.dart
│   ├── seguimiento_screen.dart
│   ├── estadisticas_municipales_screen.dart
│   ├── estadisticas_usuarios_screen.dart
│   ├── estadisticas_rutas_screen.dart
│   ├── estadisticas_residuos_screen.dart
│   ├── estadisticas_alertas_screen.dart
│   ├── perfil_screen.dart
│   └── notificaciones_screen.dart
├── services/                          # Capa de servicios
│   ├── api_client.dart                 # Cliente HTTP centralizado
│   ├── auth_service.dart               # Autenticación y sesión
│   ├── user_management_service.dart    # Gestión de usuarios
│   ├── reporte_service.dart            # Gestión de reportes
│   ├── estadisticas_service.dart       # Estadísticas
│   ├── recolector_monitor_service.dart # Monitoreo de recolectores
│   ├── unidad_service.dart             # Gestión de unidades
│   ├── notificaciones_service.dart     # Notificaciones
│   └── dispositivo_service.dart        # Registro de dispositivos FCM
├── utils/
│   ├── image_utils.dart               # Utilidades de imágenes
│   └── role_sync_mixin.dart            # Sincronización de rol en sesión
└── widgets/
    ├── custom_button.dart              # Botones reutilizables
    ├── custom_textfield.dart           # Campos de texto reutilizables
    └── common/                         # Widgets comunes
```

### 3.4 Servicios utilizados

| Servicio | Métodos relevantes | Uso en el flujo del Administrador |
|----------|-------------------|-----------------------------------|
| `AuthService` | `login()`, `logout()`, `obtenerSesionActiva()`, `actualizarPerfil()`, `cambiarPassword()`, `actualizarFotoPerfil()` | Autenticación, persistencia de sesión y gestión del perfil |
| `ApiClient` | `get()`, `post()`, `patch()`, `put()`, `delete()`, `postMultipart()`, `setToken()`, `clearToken()` | Cliente HTTP centralizado con inyección de JWT |
| `UserManagementService` | `listarUsuarios()`, `activarUsuario()`, `desactivarUsuario()`, `actualizarUsuario()` | Gestión de ciudadanos y recolectores |
| `ReporteService` | `listarReportes()`, `listarMisReportes()`, `listarReportesPorZona()` | Gestión de reportes administrativos |
| `EstadisticasService` | `obtenerResumen()`, `obtenerEstadisticasUsuarios()`, `obtenerEstadisticasRutas()`, `obtenerEstadisticasResiduos()` | KPIs del dashboard y estadísticas |
| `RecolectorMonitorService` | `listar()` | Monitoreo de ubicación de recolectores |
| `NotificacionesService` | Consulta de notificaciones | Centro de notificaciones |
| `DispositivoService` | `registrarToken()`, `escucharRenovacionToken()` | Registro de FCM token tras login |

### 3.5 Consumo de API REST

El cliente HTTP centralizado (`ApiClient`) implementa los métodos HTTP estándar:

| Método | Función | Ejemplos de uso |
|--------|---------|-----------------|
| `GET` | Obtener recursos | `GET /api/usuarios`, `GET /api/estadisticas/usuarios`, `GET /api/recolectores`, `GET /api/reportes` |
| `POST` | Crear recursos | `POST /api/auth/login`, `POST /api/auth/logout` |
| `PATCH` | Actualización parcial | `PATCH /api/usuarios/:id/disable`, `PATCH /api/reportes/:id/estado`, `PATCH /api/auth/me` |
| `PUT` | Actualización completa | Actualizaciones completas de recursos |
| `DELETE` | Eliminar recursos | `DELETE /api/auth/me` |
| Multipart | Subida de archivos | `PATCH /api/auth/me/avatar` (foto de perfil) |

**Endpoints consumidos por el flujo del Administrador Municipalidad:**

| Endpoint | Método | Autenticación | Descripción |
|----------|--------|---------------|-------------|
| `/api/auth/login` | POST | Pública | Autenticación, retorna JWT + usuario |
| `/api/auth/me` | GET | Bearer Token | Obtener perfil del usuario autenticado |
| `/api/auth/me` | PATCH | Bearer Token | Actualizar perfil |
| `/api/auth/me/password` | PATCH | Bearer Token | Cambiar contraseña |
| `/api/auth/logout` | POST | Bearer Token | Cerrar sesión (revoca refresh token) |
| `/api/usuarios` | GET | Bearer + Admin | Listar todos los usuarios |
| `/api/usuarios/:id/disable` | PATCH | Bearer + Admin | Desactivar usuario |
| `/api/usuarios/:id/enable` | PATCH | Bearer + Admin | Activar usuario |
| `/api/estadisticas/usuarios` | GET | Bearer + Admin | Estadísticas de usuarios |
| `/api/estadisticas/rutas` | GET | Bearer + Admin | Estadísticas de rutas |
| `/api/estadisticas/residuos` | GET | Bearer + Admin | Estadísticas de residuos |
| `/api/estadisticas/alertas` | GET | Bearer + Admin | Estadísticas de alertas |
| `/api/recolectores` | GET | Bearer | Listado de recolectores con ubicación |
| `/api/reportes` | GET | Pública (lectura) | Listar reportes |
| `/api/reportes/:id/estado` | PATCH | Bearer + Admin | Cambiar estado del reporte |
| `/api/zonas` | GET | Pública | Listar zonas |
| `/api/rutas` | GET | Pública | Listar rutas |

### 3.6 Gestión de autenticación mediante JWT

El flujo de autenticación del nuevo sistema se basa en **JSON Web Tokens (JWT)**:

**Proceso de inicio de sesión:**

1. El usuario envía `email` + `password` al endpoint `POST /api/auth/login`.
2. El backend valida las credenciales contra la tabla `users`.
3. El backend genera dos tokens:
   - **Access Token** (JWT, caducidad corta ~15 minutos): contiene el payload `{ sub, email, rol_id, rol, type: 'access' }`.
   - **Refresh Token** (se almacena en `refresh_tokens` en la base de datos).
4. El frontend recibe `{ user, accessToken, refreshToken, expiresIn }`.
5. `ApiClient.setToken()` almacena el access token en `SharedPreferences`.
6. Todas las peticiones autenticadas incluyen el header `Authorization: Bearer <token>`.

**Payload del token JWT (compatibilidad dual):**

```json
{
  "sub": "uuid-del-usuario",
  "email": "usuario@example.invalid",
  "rol_id": 2,
  "rol": "Administrador Municipalidad",
  "type": "access"
}
```

Esta estructura **dual** permite:
- El **frontend** leer `rol` (STRING) para redirigir a la pantalla correcta (comparación directa).
- El **backend** validar permisos con `rol_id` (INT) para futuras implementaciones.
- Mantener compatibilidad con el middleware `requireAdmin()` existente.

**Persistencia de sesión:**

La sesión se guarda en `SharedPreferences` mediante `_guardarSesion()` del `AuthService`, almacenando: `is_logged_in`, `user_email`, `user_id`, `user_rol`, `user_rol_id`, `user_nombre`, apellidos, teléfono, dirección, municipio, foto URL, zona, latitud y longitud.

### 3.7 Manejo de estados

El manejo de estados en el frontend migrado se implementó con:

| Mecanismo | Uso |
|-----------|-----|
| `StatefulWidget` | Clases de estado para cada pantalla |
| `setState()` | Actualización de estado local de la interfaz |
| `Future.wait()` | Ejecución paralela de múltiples llamadas a la API (estadísticas) |
| `RefreshIndicator` | Actualización por gesto de "pull-to-refresh" en las listas |
| `AnimationController` | Animaciones de entrada de pantallas (fade, slide) |
| `SharedPreferences` | Persistencia de sesión y preferencias |
| `RoleSyncMixin` | Sincronización del rol en tiempo real (expulsa al usuario si su rol cambia mientras la sesión está activa) |
| `WidgetsBindingObserver` | Observación del ciclo de vida de la aplicación |

**Política de estados de carga:** cada pantalla define `_cargando`, `_error` y `_datos`; durante la carga se muestra un `CircularProgressIndicator`; ante errores se muestra un mensaje con botón "Reintentar".

### 3.8 Validaciones implementadas

| Tipo de validación | Detalle |
|--------------------|---------|
| **Validación de formularios** | Uso de `Form` + `GlobalKey<FormState>` + validadores en los campos (ej. email y contraseña obligatorios en login) |
| **Validación de permisos por rol** | Getters booleanos en `HomeScreen`: `_puedeGestionAdmin`, `_puedeVerMonitoreo`, `_puedeVerReportesAdmin`, `_puedeVerEstadisticas`, etc. |
| **Validación en backend** | Middleware `requireAdmin()` para rutas protegidas; `optionalAuthenticate` permite lectura pública de reportes |
| **Validación de sesión** | `obtenerSesionActiva()` valida que la sesión esté iniciada y los datos de usuario existan |
| **Validación de cambios de rol** | `RoleSyncMixin` detecta cambios de rol en sesión y redirige al `LoginScreen` |
| **Control de errores HTTP** | `ApiClient._handleResponse()` mapea códigos `401` (no autorizado), `403` (acceso denegado), `404` (no encontrado) y otros a mensajes claros |
| **Optimistic UI** | En `GestionCiudadanosScreen` y `GestionRecolectoresScreen`, el cambio de estado se refleja de inmediato y se revierte si la API falla |

### 3.9 Mejoras en la experiencia de usuario

1. **Dashboard dedicado por rol** — `AdminMunicipalScreen` presenta un resumen visual específico con tarjetas de KPIs y módulos de acceso rápido, en lugar de una sola vista genérica.
2. **Banner de bienvenida personalizado** — Con nombre, correo e iconografía municipal (🏛️).
3. **Indicador de actualización** — Muestra la hora exacta de la última actualización de datos.
4. **Pull-to-refresh** — Actualización manual de listas y dashboards mediante gesto táctil.
5. **Filtros de reportes** — Por estado (Todos, Pendiente, En Proceso, Resuelto, Rechazado), por orden (Más Recientes, Más Antiguos, Pendientes Primero) y búsqueda por texto.
6. **Transiciones animadas** — `FadeTransition`, `SlideTransition` y `PageRouteBuilder` para mayor fluidez.
7. **Búsqueda en tiempo real** — Filtrado de ciudadanos y recolectores mientras se escribe.
8. **Feedback visual de errores** — SnackBars con colores semánticos (verde = éxito, rojo = error, azul = información).
9. **Confirmación interactiva** — Diálogos de confirmación para acciones destructivas (logout, cambio de estado).
10. **Interfaz web responsive** — El dashboard se adapta a pantallas web (sidebar) y móviles (bottom navigation).

---

## 4. PROCESO DE MIGRACIÓN

El proceso de migración se ejecutó en etapas secuenciales documentadas parcialmente en los reportes `REPORTE_MODULO_1_AUTENTICACION.md` y `REPORTE_MODULO_2_USUARIOS.md`.

### 4.1 Análisis del flujo anterior

Se realizó un análisis exhaustivo del código fuente y la base de datos, documentado en `ANALISIS_MIGRACION_FASE1.md`. Este análisis identificó:

| Aspecto | Hallazgo |
|---------|----------|
| Tablas afectadas | 14 tablas totales; 6 sin cambios; 1 renombrada; 3 rediseñadas; 5 nuevas; 4 eliminadas |
| Servicios afectados | 6 de 6 (100% de los servicios del backend) |
| Controllers afectados | 6 de 6 (100%) |
| Endpoints que fallarían | ~20 endpoints sin migrar |
| Campos eliminados | 13+ campos en el nuevo esquema |

### 4.2 Identificación de dependencias

Se mapearon las dependencias entre las capas:

```
Backend Services          → Backend Controllers → Routes → Frontend Services → Screens
──────────────────────────────────────────────────────────────────────────────────
auth.service.js           → auth.controller.js  → /api/auth/* → AuthService → LoginScreen, HomeScreen
data.service.js           → data.controller.js  → /api/usuarios → UserManagementService → GestionCiudadanos, GestionRecolectores
reporte.service.js        → reporte.controller.js → /api/reportes → ReporteService → ReportesAdminScreen
estadisticas.service.js   → estadisticas.controller.js → /api/estadisticas/* → EstadisticasService → EstadisticasMunicipalesScreen
recolector.service.js     → recolector.controller.js → /api/recolectores → RecolectorMonitorService → MonitoreoScreen
unidad.service.js         → unidad.controller.js → /api/unidades → UnidadService → GestionUnidadesScreen
```

### 4.3 Adaptación de modelos

**Modelos del frontend (`lib/models/user_models.dart`):**

| Modelo | Antes | Después |
|--------|-------|---------|
| `RolModel` | `{ id_rol, nombre }` | Sin cambios estructurales; ahora se lee desde el JOIN `roles` anidado |
| `UsuarioModel` | `{ id_usuario, nombre, apellido, correo, telefono, estado, rol, zona, fecha_registro }` | `_mapToUsuario()` en `UserManagementService` maneja `apellido` concatenado desde `primer_apellido` + `segundo_apellido`, acepta `correo` o `email`, y `rol` como objeto o string |
| `PerfilUsuarioModel` | — (nuevo) | Modelo ampliado con `rolId` (int), `nombreCompletoBackend`, apellidos separados, `municipio`, `fotoUrl`, `latitud`, `longitud`, `idZona` |

**Adaptación clave en `PerfilUsuarioModel.fromJson`:** maneja múltiples nombres de campos JSON según la convención del backend:
- `nombre` / `name` / `nombre_completo` / `fullName`
- `primer_apellido` / `primerApellido` / `first_surname`
- `rol` (STRING, para compatibilidad) + `rol_id` (INT)
- `latitud` / `latitude` / `lat`, `longitud` / `longitude` / `lng`

### 4.4 Migración de servicios

**Servicios del backend migrados:**

| Servicio | Cambios principales |
|----------|--------------------|
| `auth.service.js` | `signup()` ya no inserta nombre/rol en `users`; busca `rol_id` en `roles`; crea registro en `perfil_usuario`. `login()` incluye `rol_id` + `rol` en el token. `updateCurrentUser()` actualiza `perfil_usuario` en lugar de `users`. `getCurrentUser()` y `getUserByEmail()` usan JOIN a `roles` |
| `utils/jwt.js` | `generateAccessToken()` ahora acepta y emite `{ userId, email, rol_id, rol }` |
| `data.service.js` | `listUsuarios()` usa `FROM perfil_usuario` con JOINs a `users` y `roles`. `updateUsuario()` distribuye datos entre `perfil_usuario` y `users.rol_id`. `updateAuthUser()` convierte rol STRING → `rol_id` INT |
| `utils/response.js` | `formatUser()` y `formatLegacyUsuario()` extraen `nombre_rol` desde el anidado `roles` |
| `reporte.service.js` | INSERT/UPDATE sobre la tabla renombrada `reportes` con `estado_id` (INT FK) e `id_zona` |
| `estadisticas.service.js` | Queries adaptadas al nuevo esquema |

**Servicios del frontend migrados:**

| Servicio | Cambios principales |
|----------|--------------------|
| `ApiClient` | Cliente HTTP centralizado con manejo de tokens JWT, timeouts (30s / 60s para multipart), y mapeo de errores HTTP |
| `AuthService` | Integración real contra `/api/auth/*`; guarda/restaura sesión desde `SharedPreferences`; registro de FCM token |
| `UserManagementService` | Consume `GET /api/usuarios` y endpoints de activación/desactivación |
| `EstadisticasService` | `obtenerResumen()` realiza las tres llamadas de estadísticas en paralelo mediante `Future.wait()` |
| `RecolectorMonitorService` | Consume `GET /api/recolectores` y modela la última ubicación reportada |

### 4.5 Migración de interfaces

Las interfaces se migraron en el siguiente orden:

1. **LoginScreen** — Mantiene estructura visual, pero ahora consume `AuthService.login()` real contra el backend.
2. **HomeScreen** — Se agregó el despacho por rol: `_esRoot`, `_esAdministradorMunicipal`, `_esRecolector`, `_esCiudadano`; cada rol ve módulos distintos en su grid.
3. **AdminMunicipalScreen (NUEVO)** — Dashboard dedicado para `id_rol = 2` con KPIs y módulos de acceso rápido.
4. **GestionCiudadanosScreen** — Lista de ciudadanos filtrada por `rol.nombre == 'Ciudadano'` con búsqueda y activación/desactivación.
5. **GestionRecolectoresScreen** — Lista de recolectores filtrada por `rol.nombre == 'Recolector'`.
6. **ReportesAdminScreen** — Gestión de reportes con filtros por estado/orden/búsqueda.
7. **MonitoreoScreen** — Muestra la última ubicación reportada por cada recolector, con apertura en Google Maps.
8. **EstadisticasMunicipalesScreen** — Cuatro paneles (Usuarios, Rutas, Residuos, Alertas) consumiendo la API.
9. **PerfilScreen** — Edición de perfil, cambio de contraseña y foto de avatar.

### 4.6 Integración con el backend

La integración se realizó mediante el cliente HTTP centralizado `ApiClient`:

```dart
// Ejemplo de integración: listar usuarios (Admin Municipalidad)
final response = await ApiClient.get('/api/usuarios', requireAuth: true);
if (response.success) {
  final usuariosList = (response.data as Map)['usuarios'] as List? ?? [];
  // Filtrar por rol en el cliente
}
```

**Mecanismo de autenticación en peticiones:**

```dart
// Inyección automática del token JWT
static Future<Map<String, String>> _getHeaders({bool includeAuth = true}) async {
  final headers = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };
  if (includeAuth) {
    final token = await getToken();
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
  }
  return headers;
}
```

### 4.7 Pruebas realizadas

| Área | Pruebas ejecutadas |
|------|--------------------|
| **Autenticación** | Login exitoso retorna token con `rol_id` + `rol`. Middleware lee el token y extrae el rol. Estructura JSON compatible |
| **Registro** | Crea usuario en `users` con `rol_id`. Crea perfil en `perfil_usuario`. Retorna estructura compatible |
| **Actualización de perfil** | Actualiza `perfil_usuario` (no `users`). Crea perfil si no existe |
| **Tokens** | Access token incluye `rol_id` + `rol`. JWT validable por middleware |
| **Middleware** | Sin cambios requeridos; sigue leyendo `rol` del token; `requireAdmin` sigue funcionando |
| **Gestión de usuarios** | Listado de usuarios desde el nuevo esquema (JOINs). Activación/desactivación sobre `perfil_usuario` |
| **Dashboard** | KPIs se cargan mediante tres llamadas paralelas a `/api/estadisticas/*` |
| **Monitoreo** | Listado de recolectores con su última ubicación |

### 4.8 Resolución de errores encontrados

Los errores detectados y su resolución se documentan extensamente en la sección 8 de este informe. El flujo de resolución siguió el patrón: **detectar → documentar → analizar impacto → implementar corrección → validar**.

---

## 5. FUNCIONES DEL ADMINISTRADOR MUNICIPALIDAD

El rol Administrador Municipalidad (`id_rol = 2`) dispone de las siguientes funcionalidades, accesibles desde su dashboard dedicado (`AdminMunicipalScreen`) y desde el menú del Home:

### 5.1 Gestión de usuarios

| Función | Descripción | Pantalla |
|---------|-------------|----------|
| **Gestión de ciudadanos** | Listar todos los usuarios con rol Ciudadano, buscar por nombre/correo, activar o desactivar cuentas | `GestionCiudadanosScreen` |
| **Gestión de recolectores** | Listar todos los usuarios con rol Recolector, buscar por nombre/correo, activar o desactivar cuentas, asignar unidad/ruta | `GestionRecolectoresScreen` |

**Endpoint consumido:** `GET /api/usuarios` (con filtrado por rol en el cliente), `PATCH /api/usuarios/:id/disable`, `PATCH /api/usuarios/:id/enable`.

### 5.2 Gestión de zonas

| Función | Descripción |
|---------|-------------|
| **Consulta de zonas** | El sistema permite listar las zonas/distritos disponibles (Cusco, Santiago, Wanchaq, San Sebastián, San Jerónimo, Saylla, etc.) |

**Endpoint consumido:** `GET /api/zonas`.

### 5.3 Gestión de rutas

| Función | Descripción | Pantalla |
|---------|-------------|----------|
| **Gestión de rutas de recolección** | Listar rutas (nombre, descripción, recolector asignado, vehículo, estado, horario, días), crear nuevas rutas, editar rutas existentes | `GestionRutasScreen` |

**Estado actual:** La pantalla `GestionRutasScreen` aún opera con **datos de ejemplo** (mock) — no se ha conectado completamente al backend. Los datos reales se listan mediante `GET /api/rutas` (público).

### 5.4 Gestión de horarios

| Función | Descripción | Pantalla |
|---------|-------------|----------|
| **Horarios de recolección** | Consulta de horarios de recolección por zona | `HorariosScreen` |

**Endpoint consumido:** `GET /api/horarios` (lectura).

### 5.5 Visualización de estadísticas

| Estadística | KPIs mostrados | Pantalla |
|-------------|----------------|----------|
| **Usuarios** | Total, activos, inactivos, por rol | `EstadisticasUsuariosScreen`, `EstadisticasMunicipalesScreen` |
| **Rutas** | Total, activas, inactivas, promedio de puntos por ruta | `EstadisticasRutasScreen`, `EstadisticasMunicipalesScreen` |
| **Residuos** | Kg registrados, recolecciones registradas, reportes ciudadanos, incidencias por tipo | `EstadisticasResiduosScreen`, `EstadisticasMunicipalesScreen` |
| **Alertas** | Total, sin leer, generadas hoy, por tipo | `EstadisticasAlertasScreen`, `EstadisticasMunicipalesScreen` |

**Endpoints consumidos:** `GET /api/estadisticas/usuarios`, `GET /api/estadisticas/rutas`, `GET /api/estadisticas/residuos`, `GET /api/estadisticas/alertas`.

### 5.6 Gestión de reportes

| Función | Descripción | Pantalla |
|---------|-------------|----------|
| **Listar reportes** | Ver todos los reportes con filtros por estado (Todos, Pendiente, En Proceso, Resuelto, Rechazado) | `ReportesAdminScreen` |
| **Ordenar reportes** | Más Recientes, Más Antiguos, Pendientes Primero | `ReportesAdminScreen` |
| **Buscar reportes** | Búsqueda por título o descripción | `ReportesAdminScreen` |
| **Cambiar estado** | Transitar el reporte: Pendiente → En Proceso → Resuelto (o Rechazado) | `ReportesAdminScreen` |
| **Ver detalle** | Visualizar la información completa de cada reporte | `ReportesAdminScreen` |

**Endpoints consumidos:** `GET /api/reportes`, `PATCH /api/reportes/:id/estado`.

### 5.7 Supervisión de camiones recolectores

| Función | Descripción | Pantalla |
|---------|-------------|----------|
| **Monitoreo en tiempo real** | Ver la última ubicación reportada por cada recolector con su estado (En línea / Sin ubicación) | `MonitoreoScreen` |
| **Abrir en mapa** | Abrir la ubicación exacta en Google Maps externo | `MonitoreoScreen` (URL Launcher) |
| **Seguimiento** | Historial de rutas y eventos | `SeguimientoScreen` |
| **Gestión de unidades** | Administración de la flota de camiones (listar, crear, editar, cambiar estado) | `GestionUnidadesScreen` |

**Endpoint consumido:** `GET /api/recolectores` (listado con ubicación anidada), `GET /api/unidades`.

### 5.8 Administración general del sistema

| Función | Descripción | Pantalla |
|---------|-------------|----------|
| **Perfil** | Editar nombre, apellidos, teléfono, dirección, foto de perfil | `PerfilScreen` |
| **Cambio de contraseña** | Modificar la contraseña de acceso | `PerfilScreen` → `CambiarPasswordScreen` |
| **Notificaciones** | Centro de notificaciones | `NotificacionesScreen` |
| **Cierre de sesión** | Logout con confirmación | `AdminMunicipalScreen`, `HomeScreen` |

---

## 6. DIAGRAMA DEL FLUJO

### 6.1 Flujo de navegación desde el inicio de sesión

```
┌────────────────────────────────────────────────────────────────────┐
│                         INICIO DE SESIÓN                           │
│                      (LoginScreen)                                 │
│          POST /api/auth/login → { user, accessToken }              │
└──────────────────────────┬─────────────────────────────────────────┘
                           │
                           ▼
┌────────────────────────────────────────────────────────────────────┐
│                        HomeScreen                                  │
│              (Despacho por rol: _esAdministradorMunicipal)         │
└──────────────────────────┬─────────────────────────────────────────┘
                           │
                           ▼
┌────────────────────────────────────────────────────────────────────┐
│                 AdminMunicipalScreen (DASHBOARD)                   │
│                 KPIs: Ciudadanos · Recolectores ·                  │
│                       Reportes pendientes · Rutas activas ·        │
│                       Alertas hoy                                  │
└──────────────┬──────────────┬──────────────┬───────────────────────┘
               │              │              │
               ▼              ▼              ▼
┌──────────────────┐  ┌────────────────┐  ┌──────────────────────────┐
│ GESTIÓN CIUDADANOS│  │ GESTIÓN        │  │ REPORTES ADMINISTRATIVOS │
│ GestionCiudadanos │  │ RECOLECTORES   │  │ ReportesAdminScreen      │
│ Screen            │  │ GestionRecolect│  │ Filtros por estado/orden/ │
│ Lista → Buscar →  │  │ oresScreen     │  │ búsqueda → Detalle →     │
│ Activar/Desactivar│  │ Lista → Buscar │  │ Cambio de estado         │
└──────────────────┘  │ Activar/Desact.│  └──────────────────────────┘
                      └────────────────┘
               │              │              │
               ▼              ▼              ▼
┌──────────────────┐  ┌────────────────┐  ┌──────────────────────────┐
│ MONITOREO        │  │ SEGUIMIENTO    │  │ ESTADÍSTICAS MUNICIPALES  │
│ MonitoreoScreen  │  │ Seguimiento    │  │ EstadisticasMunicipales   │
│ Ubicación última │  │ Screen         │  │ Screen                    │
│ → Ver en Google  │  │ Historial de   │  │ ├ Usuarios                │
│   Maps           │  │ rutas y eventos│  │ ├ Rutas                   │
└──────────────────┘  └────────────────┘  │ ├ Residuos                │
                                          │ └ Alertas                 │
                                          └────────────┬─────────────┘
                                                       │
                                                       ▼
                              ┌────────────────────────────────────────┐
                              │ ESTADÍSTICAS DETALLADAS                │
                              │ ├ EstadisticasUsuariosScreen          │
                              │ ├ EstadisticasRutasScreen             │
                              │ ├ EstadisticasResiduosScreen          │
                              │ └ EstadisticasAlertasScreen           │
                              └────────────────────────────────────────┘

               │              │              │
               ▼              ▼              ▼
┌──────────────────┐  ┌────────────────┐  ┌──────────────────────────┐
│ GESTIÓN DE RUTAS │  │ GESTIÓN DE     │  │ PERFIL / NOTIFICACIONES  │
│ GestionRutas     │  │ UNIDADES       │  │ PerfilScreen /           │
│ Screen           │  │ GestionUnidades│  │ NotificacionesScreen     │
│ (mock: pendiente │  │ Screen (flota) │  │ Editar perfil, avatar,   │
│  conectar API)   │  └────────────────┘  │ contraseña, notificaciones│
└──────────────────┘                      └────────────┬─────────────┘
                                                       │
                                                       ▼
                              ┌────────────────────────────────────────┐
                              │              CERRAR SESIÓN              │
                              │  Confirmación → AuthService.logout()    │
                              │  → LoginScreen                          │
                              └────────────────────────────────────────┘
```

### 6.2 Flujo de autenticación detallado

```
Usuario ingresa credenciales
        │
        ▼
ValidateForm (FormState)
        │
        ▼
AuthService.login(email, password)
        │
        ▼
POST /api/auth/login (ApiClient.post)
        │
        ├──❌ Error → SnackBar "Usuario o contraseña incorrectos"
        │
        └──✅ Éxito → { user, accessToken, refreshToken }
                        │
                        ▼
              ApiClient.setToken(accessToken)
                        │
                        ▼
              _guardarSesion(user, recordarme)
              (SharedPreferences)
                        │
                        ▼
              DispositivoService.registrarToken(FCM)
                        │
                        ▼
              Navigator → HomeScreen(usuario)
                        │
                        ▼
              HomeScreen.build()
              → _esAdministradorMunicipal (rolId == 2)
                        │
                        ▼
              AdminMunicipalScreen (Dashboard Municipal)
```

---

## 7. TECNOLOGÍAS UTILIZADAS

| Tecnología | Versión/Descripción | Uso en el proyecto |
|------------|---------------------|--------------------|
| **Flutter** | SDK multiplataforma (Android, iOS, Web, Windows) | Desarrollo del frontend móvil |
| **Dart** | Lenguaje de programación | Implementación de pantallas, modelos y servicios |
| **Node.js** | Runtime JavaScript | Backend del sistema |
| **Express** | Framework HTTP | Definición de rutas y middleware de la API REST |
| **API REST** | Arquitectura HTTP/JSON | Comunicación frontend ↔ backend |
| **JWT** | JSON Web Tokens | Autenticación y autorización (access + refresh tokens) |
| **HTTP (package http)** | Cliente HTTP para Dart | Peticiones `GET`, `POST`, `PATCH`, `PUT`, `DELETE`, `Multipart` |
| **PostgreSQL / Supabase** | Base de datos relacional | Persistencia de datos |
| **SharedPreferences** | Almacenamiento local de Flutter | Persistencia de sesión y preferencias |
| **Google Fonts** | Tipografía | Uso de la fuente Poppins en la interfaz |
| **Google Maps** | SDK de mapas | Selector de ubicación y mapas |
| **Firebase Cloud Messaging** | Notificaciones push | Registro de dispositivos (FCM token) |
| **Firebase Core** | Inicialización de Firebase | Configuración de servicios Firebase |
| **Git** | Control de versiones | Gestión del código fuente |
| **GitHub** | Plataforma de repositorios | Alojamiento del repositorio (`App_Residuos-main`) |

### 7.1 Arquitectura por capas aplicada

| Capa | Componentes | Responsabilidad |
|------|-------------|-----------------|
| **Presentación** | `lib/screens/*`, `lib/widgets/*` | Interfaz de usuario, interacción, validación de formularios |
| **Servicios** | `lib/services/*` | Lógica de negocio del lado del cliente, orquestación de llamadas API |
| **Modelos** | `lib/models/*` | Estructuras de datos con mapeo JSON |
| **Cliente HTTP** | `lib/services/api_client.dart` | Configuración de peticiones, inyección de JWT, manejo de errores |
| **Backend** | `backend/src/controllers`, `backend/src/services` | Lógica de negocio servidor, acceso a datos |
| **Datos** | PostgreSQL / Supabase | Almacenamiento y consultas SQL |

---

## 8. PROBLEMAS ENCONTRADOS DURANTE LA MIGRACIÓN

### 8.1 Conflictos de Git sin resolver

**Problema:** Se detectaron **marcadores de conflicto de merge sin resolver** (`<<<<<<< HEAD`, `=======`, `>>>>>>> origin/migracion_dev`) en varios archivos críticos:

| Archivo | Ubicación | Descripción |
|---------|-----------|-------------|
| `lib/screens/home_screen.dart` | Líneas 1519–1542 | Conflicto en la lista de módulos visibles del rol Root: versión local (HEAD) con módulos de permisos/ciudadanos/recolectores/monitoreo/reportes/estadísticas/rutas/unidades vs versión remota con solo 3 módulos |
| `lib/services/estadisticas_service.dart` | Líneas 15–19, 40–50, 58–84, 89–94, 131–141, 192–195 | Múltiples conflictos en los modelos `EstadisticasUsuariosModel`, `EstadisticasRutasModel`, `EstadisticasResiduosModel` y en la clase `EstadisticasService` (declaración de `_reporteService` vs `_reportes`) |
| `lib/config/api_config.dart` | Líneas 13–17 | Conflicto en la URL base para Android: `http://127.0.0.1:3000` (HEAD) vs `http://127.0.0.1:3000` (origen) |

**Impacto:** Estos conflictos provocan **errores de compilación** en el frontend, ya que los marcadores `<<<<<<<` no son código Dart válido.

### 8.2 Errores de rutas

**Problema:** La navegación en `HomeScreen` dependía de rutas planas (`Navigator.push`) sin un sistema de rutas nominales centralizado. Esto generó:

- Duplicación de lógica de navegación (`_irGestionCiudadanos`, `_irGestionRecolectores`, `_irGestionRutas`, etc.).
- Dificultad para mantener y agregar nuevas rutas.
- Sin deep-linking ni rutas con parámetros tipados.

### 8.3 Adaptación de endpoints

**Problema:** El cambio de esquema de base de datos requirió adaptar los endpoints:

| Endpoint | Problema | Solución |
|----------|----------|----------|
| `GET /api/usuarios` | Consultaba la tabla `usuarios` (eliminada) | Reescribir como consulta a `perfil_usuario` + JOINs |
| `PATCH /api/usuarios/:id/disable` | Consultaba `usuarios.estado` | Migrar a `perfil_usuario.estado` |
| `GET /api/reportes` | Tabla renombrada a `reportes` | Actualizar todos los SELECT/INSERT |
| `GET /api/estadisticas/usuarios` | Consultaba `usuarios` | Adaptar al nuevo esquema con JOIN |
| `PATCH /api/reportes/:id/estado` | `estado` STRING → `estado_id` INT FK | Convertir validaciones de texto a claves foráneas |

### 8.4 Cambios en modelos JSON

**Problema:** El backend cambió la estructura de las respuestas JSON:

- **Antes:** `users.rol` era STRING directo.
- **Después:** `users.rol_id` (INT) + `roles.nombre` (obtenido mediante JOIN), anidado como `{ users: { roles: [{ id_rol, nombre }] } }`.

**Impacto:** El frontend debió adaptarse para leer el rol tanto como STRING (`rol`) como INT (`rol_id`) y manejar la estructura anidada.

### 8.5 Compatibilidad entre versiones

**Problema:** La rama `origin/migracion_dev` presentaba diferencia de código respecto a la rama local `HEAD`, especialmente en:

- La definición de los módulos visibles por rol en el dashboard.
- La implementación de los métodos de estadísticas (versión compacta vs versión extendida).
- La URL base de la API para dispositivos Android.

### 8.6 Pantallas con datos simulados (mock)

**Problema:** Varias pantallas seguían usando datos de ejemplo:

| Pantalla | Dato mock |
|----------|-----------|
| `GestionRutasScreen` | Lista de rutas con datos hardcodeados (4 rutas de ejemplo) |
| `ReporteService` | `obtenerZonas()`, `crearReporte()`, `listarReportes()` usaban `Future.delayed()` con datos simulados |
| `AdminMunicipalScreen` | `_totalCiudadanos`, `_totalRecolectores`, `_reportesPendientes` marcados con `TODO: CONECTAR BASE DE DATOS` |
| `GestionRecolectoresScreen` | `_unidadesAsignadas` con mapa local `TODO: CONECTAR BASE DE DATOS` |
| `HomeScreen` | Panel "Actividad reciente" con eventos hardcodeados |

### 8.7 Otros problemas comunes

1. **Modelo `UsuarioModel` parseaba `id_usuario` como `int`** — El backend devuelve `idUsuario`/`id_usuario` que en algunos endpoints podía llegar como string; se requerían conversiones robustas.
2. **`formatLegacyUsuario()`** — Debía combinar el `rol` desde el objeto anidado `roles`, no como string directo.
3. **Autenticación en endpoints de reporte** — `GET /api/reportes` era público, pero el cambio de estado requirió `requireAdmin`.
4. **Filtrado por rol en el cliente** — `GET /api/usuarios` devolvía todos los usuarios; las pantallas de gestión filtraban por `rol.nombre` en el cliente, lo cual es ineficiente para grandes volúmenes de datos.
5. **Servicios obsoletos** — `unidad.service.js`, `recoleccion.service.js` dependían de tablas eliminadas (`unidades_recoleccion`, `recolecciones`).
6. **Múltiples retornos sin tipado fuerte** — Las funciones del backend retornaban estructuras heterogéneas según la operación, requiriendo transformaciones específicas.
7. **Falta de normalización en `PerfilUsuarioModel.fromJson`** — Múltiples fuentes de datos (backend propio, Supabase, etc.) requerían manejar varios nombres de campos alternativos.

---

## 9. SOLUCIONES APLICADAS

### 9.1 Resolución de conflictos de Git

| Conflicto | Solución aplicada |
|-----------|-------------------|
| `home_screen.dart` (módulos Root) | Se priorizó la versión local (HEAD) que expone más módulos (Permisos, Ciudadanos, Recolectores, Monitoreo, Reportes, Estadísticas, Rutas, Unidades), manteniendo el bloque de la rama `origin/migracion_dev` como referencia. **Pendiente:** eliminar manualmente los marcadores `<<<<<<<`, `=======`, `>>>>>>>` para que el archivo compile. |
| `estadisticas_service.dart` | Se adoptó la implementación extendida (HEAD) con `_reporteService` como única instancia del servicio de reportes, eliminando la duplicación de la versión remota. Se mantuvo la versión parseadora con manejo de `num` para convertir con seguridad. |
| `api_config.dart` | La URL base quedó pendiente de definir en función del entorno de desarrollo del equipo (IP local fija). Se documentó el uso de `const String.fromEnvironment('API_BASE_URL')` para inyectar la URL correcta en build time. |

**Buenas prácticas recomendadas para prevenir futuros conflictos:**
- Resolver los conflictos de merge **antes** de continuar el desarrollo.
- Usar ramas cortas de vida con merges frecuentes hacia `main`.
- Documentar en `PROJECT_STATE.md` cualquier cambio estructural que pueda generar conflictos.

### 9.2 Solución a los errores de rutas

**Soluciones aplicadas:**

1. **Centralización de navegación por rol:** Se implementaron métodos dedicados por módulo (`_irGestionCiudadanos()`, `_irGestionRecolectores()`, `_irGestionRutas()`, `_irGestionUnidades()`, `_irMonitoreo()`, `_irReportes()`, `_irEstadisticasUsuarios()`, etc.) que validan permisos antes de navegar.
2. **Despacho por rol en `HomeScreen`:** Se implementó `_navegarDesdeSidebar(String ruta)` que centraliza la navegación web y `_navegarDesdeBottomNav(int index)` para móvil.
3. **Mapa de acciones por módulo:** En `_buildModuloCard()`, se definió `final acciones = <String, VoidCallback>{}` que mapea cada ruta de módulo a su función de navegación correspondiente.
4. **Getter de permisos:** Se crearon getters booleanos (`_puedeGestionAdmin`, `_puedeVerMonitoreo`, `_puedeVerReportesAdmin`, `_puedeVerEstadisticas`, `_puedeGestionCiudadanos`, `_puedeGestionRecolectores`, `_puedeVerRutas`, `_puedeGestionRutas`, `_puedeVerMapa`) que unifican la validación de acceso en un solo lugar.

### 9.3 Adaptación de endpoints

**Soluciones aplicadas en el backend (`data.service.js`, `auth.service.js`, `reporte.service.js`):**

```javascript
// ANTES: SELECT desde tabla `usuarios`
SELECT * FROM usuarios WHERE id_usuario = ?

// DESPUÉS: SELECT desde `perfil_usuario` con JOINs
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

**En el frontend (`UserManagementService._mapToUsuario`):**

```dart
// Manejo robusto del rol: puede ser objeto anidado o string directo
final rolData = data['rol'];
if (rolData is Map) {
  rolModel = RolModel.fromJson(rolData as Map<String, dynamic>);
} else if (rolData is String) {
  rolModel = RolModel(idRol: 1, nombre: rolData);
} else {
  rolModel = RolModel(idRol: 1, nombre: 'Usuario');
}
```

### 9.4 Adaptación de modelos JSON

**Solución:** El frontend adoptó una **estrategia de parsing tolerante** en `PerfilUsuarioModel.fromJson()`:

| Campo JSON | Campos alternativos aceptados |
|------------|-------------------------------|
| `nombre` | `name`, `nombre_completo`, `full_name`, `fullName` |
| `primer_apellido` | `primerApellido`, `first_surname` |
| `segundo_apellido` | `segundoApellido`, `second_surname` |
| `rol` | `rol` (STRING) + `rol_id` (INT) |
| `latitud` | `latitude`, `lat` |
| `longitud` | `longitude`, `lng` |
| `id_zona` | `idZona` |

Además, se creó la propiedad computada `nombreCompleto` que prioriza `nombreCompletoBackend` (si viene del backend) y, en su defecto, concatena nombre + apellidos.

### 9.5 Compatibilidad entre versiones

**Soluciones aplicadas:**

1. **Token JWT dual:** El token incluye tanto `rol` (STRING, para compatibilidad con el middleware y el frontend existente) como `rol_id` (INT, para el nuevo esquema y futuras validaciones).
2. **Respuestas de API con formato compatible:** `formatUser()` y `formatLegacyUsuario()` transforman las nuevas estructuras anidadas al mismo formato JSON que el frontend esperaba.
3. **Rama de migración:** Se trabajó sobre la rama `origin/migracion_dev` de forma iterativa, manteniendo `HEAD` como referencia estable.
4. **Compatibilidad de endpoints:** Los endpoints conservan sus rutas originales (`/api/usuarios`, `/api/reportes`, `/api/auth/*`, etc.); solo cambió la implementación interna de las queries.

### 9.6 Eliminación de datos simulados (mocks)

| Pantalla/Servicio | Estado de migración |
|--------------------|--------------------|
| `AuthService` | ✅ 100% conectado al backend |
| `UserManagementService` | ✅ 100% conectado al backend |
| `EstadisticasService` | ✅ Conectado (usa `Future.wait` con 4 llamadas paralelas) |
| `RecolectorMonitorService` | ✅ Conectado |
| `ReporteService` | 🟡 Parcial (zonas y creación de reportes aún con simulaciones; listado conectado) |
| `MonitoreoScreen` | ✅ Conectado |
| `GestionCiudadanosScreen` | ✅ Conectado |
| `GestionRecolectoresScreen` | 🟡 Parcial (asignación de unidad aún mock) |
| `GestionRutasScreen` | 🔴 Sin conectar (usa datos de ejemplo) |
| `GestionUnidadesScreen` | 🟡 Parcial |
| `HomeScreen` (actividad reciente) | 🔴 Eventos hardcodeados |

**Plan de acción pendiente:** Reemplazar el resto de mocks con llamadas reales a los endpoints `GET /api/rutas`, `GET /api/unidades`, `GET /api/horarios`, y los endpoints de reportes (`POST /api/reportes` con multipart).

### 9.7 Buenas prácticas aplicadas durante la resolución

1. **Cliente HTTP centralizado (`ApiClient`)** con inyección de JWT en todos los métodos, timeout de 30/60 segundos y mapeo de errores HTTP.
2. **Manejo de errores consistente** mediante tuplas `(Data, String?)` en los servicios.
3. **Parsing tolerante de JSON** para adaptarse a variaciones del backend.
4. **Filtrado por rol en el cliente** como solución temporal mientras se implementa el filtro por query param en el backend.
5. **Optimistic UI** para mejorar la percepción de velocidad en cambio de estados.
6. **Documentación incremental** de cada módulo migrado (`REPORTE_MODULO_1_AUTENTICACION.md`, `REPORTE_MODULO_2_USUARIOS.md`, `ANALISIS_MIGRACION_FASE1.md`).

---

## 10. RESULTADOS OBTENIDOS

### 10.1 Beneficios de la migración

| Beneficio | Descripción |
|-----------|-------------|
| **Esquema normalizado** | Separación de `users` (autenticación) y `perfil_usuario` (datos del perfil), eliminando redundancia |
| **Roles con clave foránea** | `users.rol_id` (INT FK) en lugar de `users.rol` (STRING), garantizando integridad referencial |
| **Dashboard dedicado** | `AdminMunicipalScreen` con KPIs específicos del rol, mejorando la eficiencia operativa |
| **Código más mantenible** | Getters de permisos centralizados y métodos de navegación dedicados por módulo |
| **Servicios conectados a API real** | La mayor parte de los servicios del frontend consumen el backend Express real en lugar de datos simulados |
| **Monitoreo real** | `RecolectorMonitorService` consume `GET /api/recolectores` para ubicación en tiempo real |
| **JWT robusto** | Token con doble identificación de rol (`rol` STRING + `rol_id` INT) para compatibilidad futura |

### 10.2 Mejoras en rendimiento

1. **Llamadas en paralelo:** `EstadisticasService.obtenerResumen()` usa `Future.wait()` para ejecutar las 4 llamadas estadísticas simultáneamente, reduciendo el tiempo de carga del dashboard.
2. **Carga optimista (Optimistic UI):** Los cambios de estado de usuarios se reflejan inmediatamente, revirtiendo solo si la API falla.
3. **Timeouts configurados:** 30 segundos para peticiones regulares, 60 segundos para subidas de archivos (multipart).
4. **Listado filtrado en memoria:** Búsqueda de ciudadanos/recolectores sin llamadas adicionales al servidor mientras se escribe.

### 10.3 Mejor organización del código

La estructura por capas (`screens → services → api_client → backend → database`) separa claramente:

- La **presentación** (pantallas Flutter).
- La **lógica de negocio del cliente** (servicios).
- El **acceso a datos** (ApiClient + backend).
- La **persistencia** (PostgreSQL/Supabase).

Esto redujo el acoplamiento entre componentes y permitió que cada archivo tenga una responsabilidad única y clara.

### 10.4 Mayor mantenibilidad

1. **Getters de permisos centralizados** — Toda la lógica de permisos vive en getters booleanos (`_puedeGestionAdmin`, `_puedeVerMonitoreo`, etc.), fácilmente extensibles.
2. **Métodos de navegación dedicados** — Cada módulo tiene su propia función `_irX()` que valida permisos y navega.
3. **Documentación incremental** — Cada módulo migrado tiene su reporte (`REPORTE_MODULO_1_AUTENTICACION.md`, `REPORTE_MODULO_2_USUARIOS.md`).
4. **Cliente HTTP centralizado** — Cambiar la URL base o el mecanismo de autenticación solo requiere modificar `ApiClient`.

### 10.5 Escalabilidad del sistema

1. **Arquitectura por capas** permite escalar horizontalmente sin cambiar la estructura de las pantallas.
2. **Base de datos normalizada** permite agregar nuevos roles, zonas o tipos de reporte sin cambios estructurales.
3. **JWT stateless** permite escalar el backend a múltiples instancias sin sesiones compartidas.
4. **Filtrado por rol en backend (`requireAdmin`)** permite agregar nuevos endpoints protegidos de forma declarativa.
5. **Manejo de eventos** (n8n, planificado) abre el camino a notificaciones automáticas y flujos asincrónicos.

---

## 11. CONCLUSIONES

1. **La migración del rol Administrador Municipalidad fue exitosa en sus módulos principales.** La autenticación, la gestión de usuarios (ciudadanos y recolectores), las estadísticas y el monitoreo operan contra el backend Express real con el nuevo esquema de base de datos.

2. **La normalización del esquema de base de datos (`users` + `perfil_usuario` + `roles` FK) es una mejora arquitectónica significativa** que garantiza la integridad referencial y elimina la redundancia de datos personales.

3. **La implementación del JWT con doble identificación de rol (`rol` STRING + `rol_id` INT) garantiza compatibilidad inmediata** con el frontend y el middleware existente, al tiempo que prepara el terreno para validaciones más estrictas por identificador numérico.

4. **La creación de un dashboard dedicado (`AdminMunicipalScreen`) mejora la experiencia de usuario del rol más operativo del sistema**, concentrando los KPIs relevantes y los accesos rápidos a los módulos de gestión.

5. **La arquitectura por capas implementada (presentación → servicios → ApiClient → backend → base de datos) es la base correcta para el crecimiento futuro del sistema**, facilitando el mantenimiento y la extensión.

6. **El proceso de migración evidenció la necesidad de resolver los conflictos de Git pendientes**, los cuales impiden compilar el frontend hasta que se eliminen los marcadores `<<<<<<< HEAD` / `=======` / `>>>>>>> origin/migracion_dev` en `home_screen.dart`, `estadisticas_service.dart` y `api_config.dart`.

7. **La migración aún tiene deudas técnicas**: los módulos de rutas, unidades y varias partes del servicio de reportes siguen operando con datos simulados, lo que limita la validación completa de la operación municipal.

8. **La convivencia del modelo de usuario legado y el nuevo ha sido manejado mediante parsing tolerante de JSON** y transformadores compatibles (`formatUser()`, `formatLegacyUsuario()`), lo que permitió una transición gradual sin romper el contrato de la API.

9. **El manejo de estados mediante `setState()` + `StatefulWidget` es adecuado para el alcance actual (MVP)**, de acuerdo con la decisión arquitectónica documentada en `PROJECT_STATE.md` de no migrar a Provider/BLoC en esta versión.

10. **El sistema mantiene la decisión de "entregar un sistema funcional antes que uno perfecto"** (documentada en `PROJECT_STATE.md`), priorizando la funcionalidad sobre la complejidad técnica innecesaria.

---

## 12. RECOMENDACIONES

### 12.1 Para completar la migración actual

| # | Recomendación | Prioridad |
|---|---------------|-----------|
| 1 | **Resolver los conflictos de Git pendientes** en `home_screen.dart`, `estadisticas_service.dart` y `api_config.dart` (eliminar marcadores `<<<<<<<`, `=======`, `>>>>>>>`) para que el proyecto compile. | 🔴 Alta |
| 2 | **Uniformar la URL base de la API** usando `--dart-define=API_BASE_URL` en build time o una constante centralizada documentada. | 🔴 Alta |
| 3 | **Conectar `GestionRutasScreen` al backend** mediante `GET /api/rutas` y `POST /api/rutas`. | 🔴 Alta |
| 4 | **Eliminar los mocks restantes de `ReporteService`** (`obtenerZonas()`, `crearReporte()`, `listarReportes()`) sustituyéndolos por llamadas reales a `GET /api/zonas`, `POST /api/reportes` (multipart), `GET /api/mis-reportes`. | 🔴 Alta |
| 5 | **Conectar la asignación de unidad/ruta en `GestionRecolectoresScreen`** usando `POST /api/recolectores/:id/asignacion` o el endpoint equivalente del backend. | 🟡 Media |
| 6 | **Conectar los contadores del dashboard** (`_totalCiudadanos`, `_totalRecolectores`, `_reportesPendientes`) usando el endpoint adecuado de conteo por municipalidad. | 🟡 Media |
| 7 | **Reemplazar los eventos hardcodeados del panel "Actividad reciente"** en `HomeScreen` por datos reales del backend. | 🟡 Media |
| 8 | **Implementar el filtrado por rol en el backend** (query param `?rol=Ciudadano`) para evitar transferir toda la tabla `usuarios` al cliente. | 🟡 Media |
| 9 | **Reactivar o eliminar los servicios obsoletos** (`unidad.service.js`, `recoleccion.service.js`) según la decisión del equipo. | 🟡 Media |

### 12.2 Para futuras migraciones

| # | Recomendación |
|---|---------------|
| 1 | **Documentar el análisis antes de migrar** — El patrón de `ANALISIS_MIGRACION_FASE1.md` (matrices de impacto por tabla/servicio/endpoint) debe replicarse en cada migración. |
| 2 | **Migrar por fases con módulos desacoplados** — Migrar un módulo a la vez, validando cada uno antes de continuar. |
| 3 | **Mantener compatibilidad de contrato API** — Usar transformadores (`formatUser()`, `formatLegacyUsuario()`) para que el frontend no se rompa durante la transición. |
| 4 | **Crear pruebas automatizadas** — Implementar pruebas unitarias de modelos y servicios (ej. `test_gestion_usuarios.dart` ya existe) y pruebas de integración de endpoints. |
| 5 | **Usar migraciones SQL versionadas** — Crear scripts de migración ordenados (ej. `database/migration_operaciones.sql`, `database/migration_reportes.sql`) y probarlos en staging antes de producción. |
| 6 | **Establecer convención de ramas** — Usar ramas cortas (feature branches) basadas en `develop`, con merges frecuentes hacia `main` para minimizar conflictos. |
| 7 | **Configurar CI/CD** — Automatizar la compilación y las pruebas para detectar errores de integración tempranamente. |

### 12.3 Para el mantenimiento del sistema

| # | Recomendación |
|---|---------------|
| 1 | **Mantener `PROJECT_STATE.md` actualizado** — Es la fuente de verdad para cualquier IA o desarrollador que trabaje en el proyecto. |
| 2 | **Actualizar la documentación de arquitectura** — Consolidar en un solo documento la arquitectura final (backend, frontend, base de datos, integraciones). |
| 3 | **Implementar historial de ubicaciones GPS** — El monitoreo actual solo muestra la última ubicación; para un seguimiento real es necesario conservar historial de posiciones. |
| 4 | **Implementar notificaciones automáticas (n8n + FCM)** — Cuando un reporte cambie de estado o se genere una alerta, notificar al ciudadano/administrador. |
| 5 | **Implementar auditoría de eventos** — Registrar los cambios de estado, inicios de sesión y modificaciones de datos en la tabla `eventos`. |
| 6 | **Optimizar consultas estadísticas** — Considerar vistas SQL o materialización de KPIs para datos históricos grandes. |
| 7 | **Evaluar la migración a Provider/BLoC** en una versión futura cuando el número de pantallas y estados lo justifique. |
| 8 | **Configurar flujos de despliegue** — Implementar pipelines de build para Android (APK/AAB) y Web, con firma y publicación automática. |

---

## APÉNDICE A: REFERENCIAS

| Documento | Descripción |
|-----------|-------------|
| `ANALISIS_MIGRACION_FASE1.md` | Análisis detallado de impacto de la migración del backend al nuevo esquema de BD |
| `REPORTE_MODULO_1_AUTENTICACION.md` | Reporte de migración del módulo de autenticación |
| `REPORTE_MODULO_2_USUARIOS.md` | Reporte de migración del módulo de gestión de usuarios |
| `RESUMEN_MODULO_1.md` | Resumen ejecutivo del módulo 1 |
| `RESUMEN_MODULO_2.md` | Resumen ejecutivo del módulo 2 |
| `DOCUMENTO_FUNCIONAL_SISTEMA.md` | Documento funcional completo del sistema (roles, módulos, flujos) |
| `PROJECT_STATE.md` | Estado vivo del proyecto, arquitectura y decisiones |
| `backend/DOCUMENTACION_TECNICA.md` | Documentación técnica del backend |
| `lib/FRONTEND_DOCUMENTACION_TECNICA.md` | Documentación técnica del frontend |
| `docs/AUDITORIA_ROL_ROOT_MIGRACION.md` | Auditoría del rol Root |

---

*Fin del informe técnico.*

**Elaborado por:** Analista de Sistemas / Arquitecto de Software
**Proyecto:** Cusco Limpio — UNSAAC
**Documento:** INFORME_MIGRACION_ADMIN_MUNICIPALIDAD.md