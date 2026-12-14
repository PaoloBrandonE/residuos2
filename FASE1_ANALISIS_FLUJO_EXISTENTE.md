# FASE 1: ANÁLISIS DEL FLUJO EXISTENTE
## Migración del Rol Administrador Municipalidad (`id_rol = 2`)
### Sistema de Gestión de Residuos Sólidos — "Cusco Limpio"

**Institución:** Universidad Nacional de San Antonio Abad del Cusco (UNSAAC)
**Proyecto:** Plataforma digital para la gestión inteligente de residuos sólidos
**Rol analizado:** Administrador Municipalidad (`id_rol = 2`)
**Etapa del proceso:** Fase 1 — Análisis del flujo existente (pre-migración)
**Fecha:** 2 de agosto de 2026
**Autor:** Arquitecto de Software / Ingeniero de Sistemas

---

## ÍNDICE

1. [Objetivo del análisis](#1-objetivo-del-análisis)
2. [Descripción de la arquitectura anterior](#2-descripción-de-la-arquitectura-anterior)
3. [Flujo de navegación existente](#3-flujo-de-navegación-existente)
4. [Pantallas involucradas](#4-pantallas-involucradas)
5. [Servicios utilizados](#5-servicios-utilizados)
6. [Dependencias entre frontend, backend y base de datos](#6-dependencias-entre-frontend-backend-y-base-de-datos)
7. [Problemas encontrados en el flujo antiguo](#7-problemas-encontrados-en-el-flujo-antiguo)
8. [Riesgos identificados](#8-riesgos-identificados)
9. [Conclusiones del análisis](#9-conclusiones-del-análisis)

---

## 1. OBJETIVO DEL ANÁLISIS

El presente documento constituye la **Fase 1 del proceso de migración** del flujo correspondiente al rol **Administrador Municipalidad** (`id_rol = 2`) dentro del sistema de gestión de residuos sólidos "Cusco Limpio". El propósito fundamental de esta fase es **documentar y comprender el estado actual del flujo** antes de proceder con su rediseño e implementación.

Los objetivos específicos del análisis son:

| # | Objetivo | Descripción |
|---|----------|-------------|
| 1 | **Caracterizar la arquitectura anterior** | Describir la estructura de capas, componentes y tecnologías empleadas en la versión previa a la migración. |
| 2 | **Mapear el flujo de navegación** | Documentar el recorrido completo que realiza el usuario con rol Administrador Municipalidad desde el inicio de sesión hasta cada módulo administrativo. |
| 3 | **Identificar las pantallas involucradas** | Enumerar y describir las interfaces de usuario que intervienen en el flujo del rol. |
| 4 | **Inventariar los servicios y dependencias** | Documentar los servicios de frontend y backend, así como las tablas de base de datos que sustentan el flujo. |
| 5 | **Detectar problemas y limitaciones** | Identificar deficiencias funcionales, técnicas y arquitectónicas del flujo existente. |
| 6 | **Evaluar riesgos de la migración** | Determinar los riesgos potenciales que podrían afectar la continuidad operativa durante y después de la migración. |
| 7 | **Establecer la línea base para la migración** | Proveer un diagnóstico objetivo que sirva de insumo para las fases subsiguientes (diseño, implementación y pruebas). |

El análisis se fundamenta en la revisión exhaustiva del código fuente (frontend Flutter, backend Express), el esquema de base de datos (PostgreSQL/Supabase) y la documentación técnica existente del proyecto.

---

## 2. DESCRIPCIÓN DE LA ARQUITECTURA ANTERIOR

### 2.1 Vista general de la arquitectura

La arquitectura del sistema en su estado anterior presentaba una **estructura monolítica de tres capas** sin separación estricta de responsabilidades:

```
┌─────────────────────────────────────────────────────────────────┐
│                        FRONTEND (Flutter)                        │
│                                                                  │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │              CAPA DE PRESENTACIÓN                        │   │
│   │         screens/ (Login, Home, Reportes, etc.)           │   │
│   └───────────────────────┬─────────────────────────────────┘   │
│                           │ Consumo directo                     │
│                           ▼                                     │
│   ┌─────────────────────────────────────────────────────────┐   │
│   │                 CAPA DE SERVICIOS                         │   │
│   │   AuthService · UserManagementService · ReporteService   │   │
│   │   EstadisticasService · ApiClient                        │   │
│   └───────────────────────┬─────────────────────────────────┘   │
│                           │ HTTP/JSON                           │
└───────────────────────────┼─────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│                     BACKEND (Node.js/Express)                    │
│                                                                  │
│   Routes → Controllers → Services → Supabase client             │
│                                                                  │
│   auth.service.js · data.service.js · reporte.service.js        │
│   estadisticas.service.js · unidad.service.js                   │
│   recoleccion.service.js                                        │
└───────────────────────────┼─────────────────────────────────────┘
                            │ SQL queries
                            ▼
┌─────────────────────────────────────────────────────────────────┐
│               BASE DE DATOS (PostgreSQL / Supabase)              │
│                                                                  │
│   users · usuarios · roles · zonas · rutas ·                     │
│   reportes_malos_trabajos · unidades_recoleccion ·               │
│   ubicaciones_unidad · recolecciones · refresh_tokens           │
└─────────────────────────────────────────────────────────────────┘
```

### 2.2 Características arquitectónicas del flujo anterior

| Característica | Descripción | Implicancia |
|----------------|-------------|-------------|
| **Esquema de usuario duplicado** | Existían dos tablas con datos de usuario: `users` (autenticación) y `usuarios` (perfil), con campos redundantes (`nombre`, `apellido`, `rol`) | Riesgo de inconsistencia de datos entre ambas tablas |
| **Validación de rol por cadena de texto** | El rol se almacenaba y validaba como `STRING` (ej. `'Administrador'`) mediante comparaciones directas en el backend (`rol === 'Administrador'`) | Dependencia frágil: cualquier variación de formato rompe la validación |
| **Tabla de reportes desnormalizada** | `reportes_malos_trabajos` almacenaba `distrito` (texto) y `estado` (texto) en lugar de claves foráneas | Dificultad de normalización, consultas no eficientes y validaciones de estado frágiles |
| **Dashboard único para todos los roles** | `HomeScreen` concentraba toda la lógica de presentación y navegación de todos los roles mediante condiciones `if` | Archivo de más de 2,000 líneas, alta complejidad ciclomática, difícil mantenimiento |
| **Navegación directa sin centralizar** | Uso de `Navigator.push` con `MaterialPageRoute` directo, sin sistema de rutas nominales | Duplicación de lógica de navegación y dificultad de extensión |
| **Servicios de monitoreo sobre tablas eliminadas** | `unidad.service.js` y `recoleccion.service.js` consultaban tablas (`unidades_recoleccion`, `recolecciones`) que no existían o generaban dependencias frágiles | Servicios inutilizables en el nuevo esquema |
| **Manejo de estados con `setState`** | Todas las pantallas usaban `StatefulWidget` + `setState()` | Apropiado para el alcance MVP, sin necesidad de Provider/BLoC |

### 2.3 Estructura de datos anterior

```
TABLA: users (autenticación)
├── id (uuid) PK
├── email (varchar)
├── password_hash (varchar)
├── nombre (varchar)         ← REDUNDANTE con tabala usuarios
├── primer_apellido (varchar) ← REDUNDANTE
├── segundo_apellido (varchar) ← REDUNDANTE
├── rol (varchar)            ← Validación por STRING
├── activo (bool)
├── created_at (timestamptz)
└── updated_at (timestamptz)

TABLA: usuarios (perfil — separada pero redundante)
├── id_usuario (int4) PK
├── nombre (varchar)
├── apellido (varchar)
├── correo (varchar)
├── telefono (varchar)
├── direccion (text)
├── latitud (numeric)
├── longitud (numeric)
├── id_rol (int4) FK
├── id_zona (int4) FK
├── estado (bool)
├── fecha_registro (timestamp)
├── auth_id (uuid)
└── password_hash (text)

TABLA: reportes_malos_trabajos
├── id_reporte (int4) PK
├── titulo (varchar NULLABLE)
├── descripcion (text NOT NULL)
├── distrito (varchar)        ← Texto libre, no FK
├── latitud (numeric)
├── longitud (numeric)
├── foto_url (text NULLABLE)
├── estado (varchar)          ← Texto libre, no FK
├── user_id (uuid NULLABLE)
└── created_at (timestamptz)
```

### 2.4 Tecnologías de la arquitectura anterior

| Capa | Tecnología | Versión aproximada |
|------|------------|--------------------|
| Frontend | Flutter / Dart | Flutter SDK (multiplataforma) |
| Frontend | Paquete `http` | Cliente HTTP para peticiones REST |
| Frontend | `shared_preferences` | Persistencia local de sesión y preferencias |
| Frontend | `google_fonts` | Tipografía Poppins |
| Frontend | `google_maps_flutter` | Selector y visualización de mapas |
| Backend | Node.js / Express | Framework HTTP |
| Backend | JWT (`jsonwebtoken`) | Generación/verificación de tokens |
| Backend | `bcrypt` / utilidades de password | Hash de contraseñas |
| Backend | Multer | Subida de archivos (avatar, fotos de reportes) |
| Base de datos | PostgreSQL | Motor relacional |
| Base de datos | Supabase | Plataforma de backend como servicio (BaaS) |
| Notificaciones | Firebase Cloud Messaging | Token de dispositivo (registro inicial) |

---

## 3. FLUJO DE NAVEGACIÓN EXISTENTE

### 3.1 Diagrama del flujo de navegación actual

```
                        ┌─────────────────────┐
                        │    LoginScreen      │
                        │  (acceso público)   │
                        │  POST /api/auth/login│
                        └──────────┬──────────┘
                                   │ credenciales válidas
                                   ▼
                        ┌─────────────────────┐
                        │     HomeScreen      │
                        │  Dashboard único    │
                        │  para todos los roles│
                        └──────────┬──────────┘
                                   │
              ┌────────────────────┼────────────────────┐
              │                    │                    │
              ▼                    ▼                    ▼
    ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
    │   Reportes       │  │   Monitoreo      │  │  Estadísticas    │
    │  ReportesScreen  │  │  MonitoreoScreen │  │  (varios screens)│
    │  (genérico)      │  │  (lista de       │  │  (genéricos por  │
    │                  │  │   unidades)      │  │   tipo)          │
    └──────────────────┘  └──────────────────┘  └──────────────────┘

              ┌────────────────────┼────────────────────┐
              │                    │                    │
              ▼                    ▼                    ▼
    ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
    │ Gestión de       │  │ Perfil           │  │ Notificaciones   │
    │ Usuarios         │  │ PerfilScreen     │  │ Notificaciones-  │
    │ (genérico,       │  │ (editar datos,   │  │ Screen           │
    │  sin filtrar por │  │  avatar,         │  │                  │
    │  rol)            │  │  contraseña)     │  │                  │
    └──────────────────┘  └──────────────────┘  └──────────────────┘
```

### 3.2 Caracterización del flujo

El flujo de navegación existente presentaba las siguientes particularidades:

1. **Punto de entrada único:** Todo usuario autenticado ingresaba al `HomeScreen`, un dashboard genérico que intentaba cubrir las necesidades de los cuatro roles (Root, Administrador Municipalidad, Recolector y Ciudadano) mediante condiciones condicionales.

2. **Despacho por condiciones:** La visibilidad de cada módulo se controlaba mediante getters booleanos en el `HomeScreen`:

```dart
// Ejemplo de la lógica de permisos existente
bool get _puedeGestionRoot => _esRoot;
bool get _puedeGestionAdmin => _esRoot || _esAdministradorMunicipal;
bool get _puedeVerMonitoreo => _esAdministradorMunicipal || _esRoot;
bool get _puedeVerReportesAdmin => _esAdministradorMunicipal || _esRoot;
bool get _puedeVerEstadisticas => _esAdministradorMunicipal || _esRoot;
```

3. **Navegación directa:** No existía un enrutador nominal centralizado. Cada módulo llamaba directamente a `Navigator.push(context, MaterialPageRoute(builder: (_) => Pantalla()))`.

4. **Rol sin dashboard dedicado:** El Administrador Municipalidad no disponía de una pantalla de resumen (dashboard) propia; sus KPIs se mostraban dentro del `HomeScreen` genérico.

5. **Panel de actividad compartido:** El panel "Actividad reciente" usaba una mezcla de datos reales (reportes de zona) y eventos hardcodeados (rutas completadas, puntos saturados, camiones asignados), indistinto del rol autenticado.

### 3.3 Secuencia de navegación del Administrador Municipalidad

| Paso | Acción | Pantalla | Descripción |
|------|--------|----------|-------------|
| 1 | Iniciar sesión | `LoginScreen` | Ingreso de credenciales, validación con `AuthService.login()` |
| 2 | Despacho al dashboard | `HomeScreen` | El sistema identifica el rol `Administrador Municipalidad` y muestra los KPIs de usuarios, rutas activas, residuos/mes y alertas hoy |
| 3 | Acceder a reportes | `ReportesScreen` | Vista de reportes con capacidad limitada de filtrado |
| 4 | Acceder a monitoreo | `MonitoreoScreen` | Lista de unidades de recolección (basada en datos que podían ser simulados o dependientes de tablas inexistentes) |
| 5 | Acceder a estadísticas | `Estadisticas*Screen` | Vistas estadísticas genéricas (usuarios, rutas, residuos, alertas) |
| 6 | Gestionar usuarios | `GestionUsuariosScreen` | Listado de todos los usuarios sin filtro previo por rol |
| 7 | Gestionar perfil | `PerfilScreen` | Edición de datos personales, avatar y contraseña |
| 8 | Cerrar sesión | `LoginScreen` | `AuthService.logout()` elimina tokens y datos de sesión |

---

## 4. PANTALLAS INVOLUCRADAS

### 4.1 Inventario de pantallas del flujo actual

| Pantalla | Ruta del archivo | Rol funcional en el flujo | Estado de conexión al backend |
|----------|------------------|---------------------------|-------------------------------|
| `LoginScreen` | `lib/screens/login_screen.dart` | Autenticación y registro | ✅ Conectada (AuthService) |
| `HomeScreen` | `lib/screens/home_screen.dart` | Dashboard central y despacho por rol | 🟡 Parcial (KPIs reales, actividad reciente mock) |
| `ReportesScreen` | `lib/screens/reportes_screen.dart` | Consulta de reportes del usuario | 🟡 Parcial (algunos módulos simulados) |
| `ReportesAdminScreen` | `lib/screens/reportes_admin_screen.dart` | Gestión administrativa de reportes | 🟡 Parcial (filtros cliente, datos simulados) |
| `MonitoreoScreen` | `lib/screens/monitoreo_screen.dart` | Visualización de unidades/recolectores | ✅ Conectada (RecolectorMonitorService) |
| `GestionCiudadanosScreen` | `lib/screens/gestion_ciudadanos_screen.dart` | Gestión de usuarios rol Ciudadano | ✅ Conectada (UserManagementService) |
| `GestionRecolectoresScreen` | `lib/screens/gestion_recolectores_screen.dart` | Gestión de usuarios rol Recolector | 🟡 Parcial (asignación de unidad mock) |
| `GestionRutasScreen` | `lib/screens/gestion_rutas_screen.dart` | Gestión de rutas de recolección | 🔴 Sin conectar (datos hardcodeados) |
| `GestionUnidadesScreen` | `lib/screens/gestion_unidades_screen.dart` | Gestión de flota de unidades | 🟡 Parcial |
| `EstadisticasUsuariosScreen` | `lib/screens/estadisticas_usuarios_screen.dart` | Estadísticas de usuarios | ✅ Conectada |
| `EstadisticasRutasScreen` | `lib/screens/estadisticas_rutas_screen.dart` | Estadísticas de rutas | ✅ Conectada |
| `EstadisticasResiduosScreen` | `lib/screens/estadisticas_residuos_screen.dart` | Estadísticas de residuos | ✅ Conectada |
| `EstadisticasAlertasScreen` | `lib/screens/estadisticas_alertas_screen.dart` | Estadísticas de alertas | ✅ Conectada |
| `PerfilScreen` | `lib/screens/perfil_screen.dart` | Gestión del perfil personal | ✅ Conectada (AuthService) |
| `NotificacionesScreen` | `lib/screens/notificaciones_screen.dart` | Centro de notificaciones | 🟡 Parcial |
| `SeguimientoScreen` | `lib/screens/seguimiento_screen.dart` | Historial de rutas y eventos | 🟡 Parcial |

**Leyenda:** ✅ Conectada al backend real · 🟡 Parcialmente conectada (mezcla datos reales y mock) · 🔴 Sin conectar (solo datos de ejemplo)

### 4.2 Análisis de las pantallas principales

#### 4.2.1 `LoginScreen`

Es la puerta de entrada al sistema. Carece de distinción por rol en su interfaz; después de validar credenciales, delega al `HomeScreen` la decisión de qué contenido mostrar según el rol del usuario autenticado.

#### 4.2.2 `HomeScreen`

Es la pantalla más compleja del sistema con **más de 2,000 líneas de código**. Concentra:

- La lógica de permisos por rol (getters booleanos).
- Los KPIs dinámicos del dashboard.
- La cuadrícula de módulos visibles.
- El panel de actividad reciente.
- La barra de navegación inferior (móvil) y el sidebar (web).
- El fondo animado (`AnimatedBackground`).
- Los diálogos modales de notificación.

Esta concentración de responsabilidades constituye una **violación del principio de responsabilidad única (SRP)** y dificulta su mantenimiento.

#### 4.2.3 `ReportesScreen` / `ReportesAdminScreen`

La gestión de reportes presentaba una dicotomía importante: existían dos pantallas (una para ciudadano, otra para administrador), pero la lógica de filtrado y estado dependía de `ReporteService` que en muchos métodos aún retornaba **datos simulados** mediante `Future.delayed()`.

#### 4.2.4 `MonitoreoScreen`

Dependía de servicios que modelaban la última ubicación de los recolectores. En la versión anterior, el monitoreo de unidades dependía de las tablas `unidades_recoleccion` y `ubicaciones_unidad`, que **no formaban parte del esquema definitivo** del proyecto.

#### 4.2.5 `GestionRutasScreen`

Operaba exclusivamente con una lista hardcodeada de 4 rutas de ejemplo (San Sebastián, Wanchaq, Santiago, Cusco Centro) sin conexión alguna al backend. Esta pantalla no reflejaba la realidad operativa del municipio.

---

## 5. SERVICIOS UTILIZADOS

### 5.1 Servicios del frontend (Flutter)

| Servicio | Archivo | Métodos principales | Uso en el flujo del Administrador |
|----------|---------|--------------------|-----------------------------------|
| `AuthService` | `lib/services/auth_service.dart` | `login()`, `registrar()`, `logout()`, `obtenerSesionActiva()`, `obtenerPerfil()`, `actualizarPerfil()`, `cambiarPassword()`, `actualizarFotoPerfil()`, `exportarDatos()`, `eliminarCuenta()` | Autenticación, persistencia de sesión, gestión de perfil |
| `ApiClient` | `lib/services/api_client.dart` | `get()`, `post()`, `patch()`, `put()`, `delete()`, `postMultipart()`, `setToken()`, `clearToken()`, `getToken()` | Cliente HTTP centralizado con inyección de JWT |
| `UserManagementService` | `lib/services/user_management_service.dart` | `listarUsuarios()`, `obtenerUsuario()`, `actualizarUsuario()`, `activarUsuario()`, `desactivarUsuario()` | Listado y gestión de usuarios (ciudadanos/recolectores) |
| `ReporteService` | `lib/services/reporte_service.dart` | `obtenerZonas()`, `crearReporte()`, `listarReportes()`, `listarMisReportes()`, `listarReportesPorZona()` | Gestión de reportes (parcialmente con datos simulados) |
| `EstadisticasService` | `lib/services/estadisticas_service.dart` | `obtenerResumen()`, `obtenerEstadisticasUsuarios()`, `obtenerEstadisticasRutas()`, `obtenerEstadisticasResiduos()` | KPIs del dashboard y estadísticas municipales |
| `RecolectorMonitorService` | `lib/services/recolector_monitor_service.dart` | `listar()` | Monitoreo de la última ubicación de los recolectores |
| `DispositivoService` | `lib/services/dispositivo_service.dart` | `registrarToken()`, `escucharRenovacionToken()` | Registro del token FCM del dispositivo tras el login |
| `NotificacionesService` | `lib/services/notificaciones_service.dart` | Consulta de notificaciones | Centro de notificaciones |
| `SupabaseService` | `lib/services/supabase_service.dart` | `init()` | Inicialización de la conexión a Supabase |
| `LocationService` | `lib/services/location_service.dart` | Obtención de ubicación GPS | Registro y selección de ubicación |

### 5.2 Servicios del backend (Express)

| Servicio | Archivo | Dependencias de tablas | Estado |
|----------|---------|----------------------|--------|
| `auth.service.js` | `backend/src/services/auth.service.js` | `users`, `refresh_tokens`, `roles`, `perfil_usuario` (en migración) | 🟡 En proceso de adaptación |
| `data.service.js` | `backend/src/services/data.service.js` | `usuarios` (legado) → `perfil_usuario` + `users` + `roles` + `zonas` | 🟡 En proceso de adaptación |
| `reporte.service.js` | `backend/src/services/reporte.service.js` | `reportes_malos_trabajos` → `reportes` + `estados_reporte` + `tipos_reporte` | 🟡 En proceso de adaptación |
| `estadisticas.service.js` | `backend/src/services/estadisticas.service.js` | `usuarios`, `unidades_recoleccion`, `recolecciones` (legado) | 🔴 Requiere reescritura |
| `unidad.service.js` | `backend/src/services/unidad.service.js` | `unidades_recoleccion`, `ubicaciones_unidad` (eliminadas) | 🔴 Inutilizable |
| `recoleccion.service.js` | `backend/src/services/recoleccion.service.js` | `recolecciones` (eliminada) | 🔴 Inutilizable |
| `recolector.service.js` | `backend/src/services/recolector.service.js` | `users`, `perfil_usuario`, `ubicaciones_recolector` | ✅ Estable |
| `dispositivo.service.js` | `backend/src/services/dispositivo.service.js` | `dispositivos` (FCM) | ✅ Estable |
| `notificacion.service.js` | `backend/src/services/notificacion.service.js` | `notificaciones` | ✅ Estable |
| `geofence.service.js` | `backend/src/services/geofence.service.js` | `geocercas_notificadas` | ✅ Estable (no implementado) |

### 5.3 Controllers involucrados

| Controller | Rutas que expone |
|------------|------------------|
| `auth.controller.js` | `POST /api/auth/signup`, `POST /api/auth/login`, `POST /api/auth/refresh`, `POST /api/auth/logout`, `GET /api/auth/me` |
| `data.controller.js` | `GET /api/roles`, `GET /api/zonas`, `GET /api/rutas`, `GET /api/usuarios`, `PATCH /api/usuarios/:id/disable`, `PATCH /api/usuarios/:id/enable` |
| `reporte.controller.js` | `GET /api/reportes`, `GET /api/reportes/:id`, `POST /api/reportes`, `PATCH /api/reportes/:id/estado` |
| `estadisticas.controller.js` | `GET /api/estadisticas/usuarios`, `GET /api/estadisticas/rutas`, `GET /api/estadisticas/residuos` |
| `recolector.controller.js` | `GET /api/recolectores`, `POST /api/recolectores/ubicacion` |
| `unidad.controller.js` | `GET /api/unidades`, `POST /api/unidades`, `PATCH /api/unidades/:id`, `POST /api/unidades/:id/ubicacion` |
| `recoleccion.controller.js` | `POST /api/recolecciones`, `GET /api/recolecciones` |

---

## 6. DEPENDENCIAS ENTRE FRONTEND, BACKEND Y BASE DE DATOS

### 6.1 Mapa de dependencias del flujo del Administrador Municipalidad

```
┌─────────────────────────── FRONTEND (Flutter) ───────────────────────────┐
│                                                                          │
│   LoginScreen ──────→ AuthService ──────→ POST /api/auth/login          │
│                          │                                              │
│                          ▼                                              │
│   HomeScreen ────────→ EstadisticasService ──→ GET /api/estadisticas/*  │
│       │                     │                                            │
│       │                     ▼                                            │
│       │             Futures en paralelo (Future.wait)                     │
│       │                                                                  │
│       ▼                                                                  │
│   GestionCiudadanos ──→ UserManagementService ──→ GET /api/usuarios      │
│   GestionRecolectores──→ UserManagementService ──→ PATCH /api/usuarios/:id│
│                                                                            │
│   ReportesAdmin ──────→ ReporteService ──────────→ GET /api/reportes      │
│                           │                        PATCH /api/reportes/.. │
│                           ▼                                              │
│   MonitoreoScreen ────→ RecolectorMonitorService ──→ GET /api/recolectores│
│                                                                            │
│   Estadisticas* ──────→ EstadisticasService ────────→ GET /api/estadisticas/*
└───────────────────────────┬──────────────────────────────────────────────┘
                            │ HTTP/JSON con Authorization: Bearer <JWT>
                            ▼
┌─────────────────────────── BACKEND (Express) ────────────────────────────┐
│                                                                          │
│   Routes → auth.middleware.js (authenticate, requireAdmin)              │
│              │                                                           │
│              ▼                                                           │
│   Controllers → Services → Supabase client (queries SQL)                │
│                                                                          │
│   auth.service.js ────────→ users, refresh_tokens, roles, perfil_usuario│
│   data.service.js ────────→ usuarios / perfil_usuario, users, roles, zonas│
│   reporte.service.js ─────→ reportes_malos_trabajos / reportes           │
│   estadisticas.service.js → usuarios, unidades_recoleccion, recolecciones│
│   recolector.service.js ──→ users, perfil_usuario, ubicaciones_recolector│
└───────────────────────────┬──────────────────────────────────────────────┘
                            │ SQL
                            ▼
┌─────────────────────────── BASE DE DATOS (PostgreSQL/Supabase) ──────────┐
│                                                                          │
│   users · refresh_tokens · roles · usuarios · perfil_usuario · zonas ·  │
│   rutas · ruta_puntos · horarios · reportes_malos_trabajos ·             │
│   estados_reporte · tipos_reporte · dispositivos · notificaciones ·      │
│   geocercas_notificadas · eventos · unidades_recoleccion ·               │
│   ubicaciones_unidad · recolecciones                                     │
└──────────────────────────────────────────────────────────────────────────┘
```

### 6.2 Tabla de dependencias críticas

| Dependencia | Frontend (Servicio) | Backend (Controller/Servicio) | Base de datos (Tabla) | Estado |
|-------------|--------------------|-------------------------------|-----------------------|--------|
| Autenticación | `AuthService` | `auth.controller.js` / `auth.service.js` | `users`, `refresh_tokens`, `roles` | 🟡 Parcial |
| Gestión de usuarios | `UserManagementService` | `data.controller.js` / `data.service.js` | `usuarios` (legado) → `perfil_usuario` | 🔴 Crítica |
| Reportes | `ReporteService` | `reporte.controller.js` / `reporte.service.js` | `reportes_malos_trabajos` → `reportes` | 🔴 Crítica |
| Estadísticas | `EstadisticasService` | `estadisticas.controller.js` / `estadisticas.service.js` | `usuarios`, `unidades_recoleccion`, `recolecciones` | 🔴 Crítica |
| Monitoreo | `RecolectorMonitorService` | `recolector.controller.js` / `recolector.service.js` | `users`, `perfil_usuario`, `ubicaciones_recolector` | ✅ Estable |
| Rutas | (sin servicio dedicado) | `data.controller.js` | `rutas` | 🟡 Parcial |
| Unidades | `UnidadService` | `unidad.controller.js` / `unidad.service.js` | `unidades_recoleccion`, `ubicaciones_unidad` | 🔴 Inutilizable |
| Recolecciones | (sin consumo activo) | `recoleccion.controller.js` / `recoleccion.service.js` | `recolecciones` | 🔴 Inutilizable |

### 6.3 Dependencia de autenticación JWT

Todas las peticiones protegidas dependen del mecanismo JWT implementado en:

```
ApiClient (frontend)
    │
    ├── Generación del header: Authorization: Bearer <token>
    │
    ▼
middleware/auth.middleware.js (backend)
    ├── authenticate → verifica firma y expiración del token
    └── requireAdmin → valida payload.rol === 'Administrador'
    │
    ▼
Controllers protegidos → Services → Supabase
```

**Dependencia crítica:** El middleware `requireAdmin()` compara `payload.rol` como STRING. Si el formato del rol cambia o se migra a `rol_id` (INT) sin actualizar el middleware, **todas las rutas protegidas dejarán de autorizar al Administrador Municipalidad**.

---

## 7. PROBLEMAS ENCONTRADOS EN EL FLUJO ANTIGUO

### 7.1 Problemas arquitectónicos

| # | Problema | Severidad | Impacto |
|---|----------|-----------|---------|
| 1 | **Esquema de usuario duplicado** (`users` vs `usuarios`) | 🔴 Crítico | Inconsistencia de datos: un cambio de nombre en `users` no se refleja en `usuarios`, y viceversa |
| 2 | **Validación de rol por STRING** | 🔴 Crítico | Comparaciones frágiles: `rol === 'Administrador'` puede fallar por espacios, mayúsculas o sinónimos |
| 3 | **Dashboard único monolítico** (`HomeScreen` > 2,000 líneas) | 🟡 Alto | Violación del SRP; dificultad de mantenimiento, pruebas y extensión |
| 4 | **Navegación sin centralizar** | 🟡 Alto | Duplicación de lógica de navegación; sin rutas nominales; sin deep-linking |
| 5 | **Servicios dependientes de tablas eliminadas** (`unidad.service.js`, `recoleccion.service.js`) | 🔴 Crítico | Endpoints que retornan errores 500 o datos vacíos |
| 6 | **Tabla de reportes desnormalizada** (`distrito`, `estado` como texto) | 🟡 Medio | Consultas ineficientes; validaciones de estado frágiles; sin integridad referencial |
| 7 | **Filtrado por rol en el cliente** | 🟡 Medio | `GET /api/usuarios` transfiere toda la tabla; el cliente filtra por `rol.nombre`; ineficiente para grandes volúmenes |

### 7.2 Problemas funcionales

| # | Problema | Pantalla afectada | Descripción |
|---|----------|-------------------|-------------|
| 1 | **Datos simulados (mocks) en módulos operativos** | `GestionRutasScreen`, `ReporteService`, `HomeScreen` (actividad reciente) | El administrador visualiza información ficticia que no corresponde a la realidad municipal |
| 2 | **Contadores del dashboard sin conexión** | `AdminMunicipalScreen` (en construcción) | `_totalCiudadanos`, `_totalRecolectores`, `_reportesPendientes` marcados con `TODO: CONECTAR BASE DE DATOS` |
| 3 | **Asignación de unidad a recolectores sin persistencia** | `GestionRecolectoresScreen` | `_unidadesAsignadas` se almacena solo en memoria local |
| 4 | **Monitoreo sin historial** | `MonitoreoScreen` | Solo se muestra la última ubicación; no se conserva historial de posiciones GPS |
| 5 | **Reportes sin conexión real en creación** | `ReporteService.crearReporte()` | Retorna un reporte simulado sin insertar en la base de datos |
| 6 | **Panel de actividad con eventos hardcodeados** | `HomeScreen` | "Ruta completada", "Punto saturado", "Camión asignado" son datos fijos, no consultados al backend |

### 7.3 Problemas técnicos detectados en el código

| # | Problema | Archivo | Descripción |
|---|----------|---------|-------------|
| 1 | **Marcadores de conflicto de Git sin resolver** | `lib/screens/home_screen.dart` (líneas 1519–1542) | Bloques `<<<<<<< HEAD` / `=======` / `>>>>>>> origin/migracion_dev` que impiden la compilación |
| 2 | **Marcadores de conflicto de Git sin resolver** | `lib/services/estadisticas_service.dart` (múltiples secciones) | Conflictos en modelos estadísticos y en la clase de servicio |
| 3 | **Marcadores de conflicto de Git sin resolver** | `lib/config/api_config.dart` (líneas 13–17) | Divergencia en la URL base para Android (IP local distinta entre ramas) |
| 4 | **Múltiples nombres de campo JSON** | `lib/models/user_models.dart` | `PerfilUsuarioModel.fromJson` debe manejar variantes (`nombre`/`name`, `rol`/`rol_id`, `latitud`/`latitude`) |
| 5 | **Retorno heterogéneo del backend** | `backend/src/utils/response.js` | `formatUser()` y `formatLegacyUsuario()` deben transformar estructuras anidadas para mantener compatibilidad |

### 7.4 Problemas de rendimiento

| # | Problema | Impacto |
|---|----------|---------|
| 1 | Carga secuencial de estadísticas | El dashboard podía tardar si las 3-4 llamadas estadísticas se ejecutaban de una en una |
| 2 | Transferencia innecesaria de toda la tabla `usuarios` | El filtrado por rol se hace en el cliente, consumiendo ancho de banda y memoria |
| 3 | Subconsultas sin JOIN optimizados | El esquema desnormalizado generaba consultas más costosas |

---

## 8. RIESGOS IDENTIFICADOS

### 8.1 Matriz de riesgos

| # | Riesgo | Probabilidad | Impacto | Nivel | Mitigación |
|---|--------|--------------|---------|-------|------------|
| 1 | **Pérdida de compatibilidad de contrato API** al cambiar la estructura de `users` y `usuarios` | Alta | Alto | 🔴 Crítico | Implementar transformadores (`formatUser()`, `formatLegacyUsuario()`) que preserven el formato JSON esperado por el frontend |
| 2 | **Fallos de autorización** al migrar el rol de STRING a INT (`rol_id`) sin actualizar el middleware | Alta | Alto | 🔴 Crítico | Mantener ambos campos en el token JWT (`rol` STRING + `rol_id` INT) durante la transición |
| 3 | **Pérdida de datos** en la reestructuración de `usuarios` → `users` + `perfil_usuario` | Media | Alto | 🔴 Crítico | Crear scripts de migración SQL con backup previo y validación de integridad |
| 4 | **Errores de compilación** por conflictos de Git sin resolver | Alta | Alto | 🔴 Crítico | Resolver los 3 conflictos pendientes (`home_screen.dart`, `estadisticas_service.dart`, `api_config.dart`) antes de continuar |
| 5 | **Servicios de monitoreo inutilizables** (unidades, recolecciones) | Alta | Medio | 🟡 Alto | Desactivar o eliminar los servicios obsoletos; reemplazar por `recolector.service.js` |
| 6 | **Deuda técnica acumulada** por mocks en rutas, unidades y reportes | Media | Medio | 🟡 Alto | Priorizar la conexión de los mocks al backend real |
| 7 | **Inconsistencia de datos** entre `users` y `usuarios` durante la transición | Media | Medio | 🟡 Medio | Usar triggers o jobs de sincronización durante el período de convivencia |
| 8 | **Rendimiento degradado** al transferir toda la tabla de usuarios al cliente | Media | Bajo | 🟡 Medio | Implementar filtrado por query param en el backend (`?rol=Ciudadano`) |
| 9 | **Bloqueo operativo** del Administrador Municipalidad si los módulos de reportes y rutas no se conectan | Media | Medio | 🟡 Medio | Planificar la migración por módulos con validación temprana |
| 10 | **Fuga de información** por endpoints públicos de reportes | Baja | Medio | 🟡 Medio | Reforzar autenticación en `GET /api/reportes` según políticas de privacidad |

### 8.2 Riesgo de no migrar

Si no se realiza la migración, el sistema permanecerá con:

- Validación de roles frágil basada en texto.
- Duplicación de datos de usuario.
- Módulos de monitoreo y unidades inutilizables.
- Mocks que no reflejan la operación real municipal.
- Conflictos de Git que impiden compilar el frontend.

Estos elementos comprometen la **confiabilidad, mantenibilidad y escalabilidad** del sistema.

---

## 9. CONCLUSIONES DEL ANÁLISIS

1. **El flujo existente del Administrador Municipalidad no posee una arquitectura dedicada.** El rol comparte el `HomeScreen` monolítico con los demás roles, lo que genera alta complejidad y acoplamiento. Se requiere un dashboard dedicado que concentre los KPIs y accesos directos propios del rol.

2. **El esquema de base de datos anterior presenta redundancia crítica.** La coexistencia de `users` y `usuarios` con campos duplicados (`nombre`, `apellido`, `rol`) constituye una fuente de inconsistencias que debe resolverse mediante la normalización en `users` + `perfil_usuario` con rol como clave foránea (`rol_id`).

3. **La validación de roles por STRING es un riesgo de seguridad y estabilidad.** Comparaciones directas como `rol === 'Administrador'` son frágiles y difíciles de mantener. La migración a `rol_id` (INT FK) con compatibilidad dual en el token JWT es la solución más adecuada.

4. **La tabla de reportes desnormalizada (`reportes_malos_trabajos`) impide la correcta gestión del ciclo de vida de los reportes.** La migración a `reportes` con `estado_id` y `tipo_reporte_id` como claves foráneas normalizadas es indispensable.

5. **Existen conflictos de Git sin resolver que bloquean la compilación del frontend.** Los marcadores `<<<<<<< HEAD` / `=======` / `>>>>>>> origin/migracion_dev` en `home_screen.dart`, `estadisticas_service.dart` y `api_config.dart` deben resolverse como **requisito previo obligatorio** antes de cualquier desarrollo adicional.

6. **La presencia de datos simulados en módulos operativos críticos constituye una deuda técnica que distorsiona la operación municipal.** Los módulos de rutas, unidades, reportes y actividad reciente deben conectarse al backend real para que el Administrador Municipalidad tome decisiones basadas en datos verídicos.

7. **Los servicios de unidades y recolecciones son inutilizables** porque dependen de tablas que no forman parte del esquema definitivo. Su reemplazo debe realizarse mediante `recolector.service.js` y nuevas tablas de ubicaciones.

8. **La dependencia entre frontend y backend es intensa pero bien delimitada.** El mecanismo JWT (`ApiClient` → `auth.middleware.js`) es el punto de acoplamiento más crítico; su evolución debe preservar la compatibilidad durante la transición.

9. **El análisis confirma la necesidad de una migración por fases.** La estrategia recomendada es: (1) resolver conflictos Git, (2) migrar autenticación, (3) migrar gestión de usuarios, (4) migrar reportes/estadísticas, (5) conectar mocks pendientes, y (6) validar integralmente el flujo del Administrador Municipalidad.

10. **La arquitectura por capas del frontend (screens → services → ApiClient → backend) es la base correcta para la migración.** Con el mantenimiento del `ApiClient` como punto único de acceso HTTP y la incorporación del `AdminMunicipalScreen` como dashboard dedicado, el flujo del rol podrá evolucionar de forma ordenada y escalable.

---

## APÉNDICE A: GLOSARIO

| Término | Definición |
|---------|------------|
| **JWT** | JSON Web Token: estándar abierto para transmitir información de autenticación entre partes de forma segura |
| **API REST** | Estilo de arquitectura para sistemas distribuidos basado en HTTP y representación de recursos |
| **Mock** | Datos o componentes simulados que emulan el comportamiento de un sistema real para propósitos de prueba |
| **Optimistic UI** | Técnica que actualiza la interfaz de usuario de forma optimista antes de la confirmación del servidor |
| **SRP** | Principio de Responsabilidad Única (Single Responsibility Principle): cada clase o módulo debe tener una única responsabilidad |
| **FK (Foreign Key)** | Clave foránea: campo que establece una relación referencial entre dos tablas |
| **CRC (Cross-Reference)** | Referencias cruzadas entre componentes |
| **MVP** | Producto Mínimo Viable (Minimum Viable Product) |
| **Backlog** | Lista priorizada de funcionalidades pendientes o mejoras futuras |

---

## APÉNDICE B: DOCUMENTOS DE REFERENCIA

| Documento | Descripción |
|-----------|-------------|
| `ANALISIS_MIGRACION_FASE1.md` | Análisis detallado de impacto de la migración del backend al nuevo esquema de BD |
| `PROJECT_STATE.md` | Estado vivo del proyecto, arquitectura y decisiones |
| `DOCUMENTO_FUNCIONAL_SISTEMA.md` | Documento funcional completo del sistema (roles, módulos, flujos) |
| `REPORTE_MODULO_1_AUTENTICACION.md` | Reporte de migración del módulo de autenticación |
| `REPORTE_MODULO_2_USUARIOS.md` | Reporte de migración del módulo de gestión de usuarios |
| `backend/DOCUMENTACION_TECNICA.md` | Documentación técnica del backend |
| `lib/FRONTEND_DOCUMENTACION_TECNICA.md` | Documentación técnica del frontend |
| `database/schema.sql` | Esquema de base de datos (nuevo) |
| `database/migration_operaciones.sql` | Migraciones SQL de operaciones |
| `database/migration_reportes.sql` | Migraciones SQL de reportes |

---

*Fin de la Fase 1: Análisis del Flujo Existente.*

**Elaborado por:** Arquitecto de Software / Ingeniero de Sistemas
**Proyecto:** Cusco Limpio — UNSAAC
**Documento:** FASE1_ANALISIS_FLUJO_EXISTENTE.md