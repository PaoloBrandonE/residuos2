# DOCUMENTO FUNCIONAL — SISTEMA DE GESTIÓN DE RESIDUOS SÓLIDOS
## Plataforma "Cusco Limpio" — UNSAAC / Municipalidad Provincial del Cusco

> **Tipo de documento:** Documento Funcional (Business Analysis)
> **Propósito:** Reconstrucción completa del funcionamiento del sistema
> **Alcance:** Análisis de roles, módulos, flujos, permisos y mapa general del sistema
> **Referencia:** Código fuente de aplicación Flutter + Backend Express + Esquema de Base de Datos

---

# 1. ROLES DEL SISTEMA

El sistema define **4 roles funcionales** que determinan qué ve y qué puede hacer cada usuario tras iniciar sesión. Cada rol tiene su propio dashboard, navegación y conjunto de módulos.

---

## 1.1 ROOT (Superadministrador)

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Administrar el sistema a nivel global: usuarios privilegiados, permisos, auditoría y configuración general. |
| **Responsabilidades** | Gestionar administradores del sistema, controlar permisos y roles, supervisar registros de auditoría, mantener la configuración global de la plataforma. |
| **Permisos** | Acceso total al panel administrativo. Visualiza: Dashboard (KPIs globales), Gestión de Usuarios (activar/desactivar/editar), Módulo de Permisos, Auditoría, Configuración Global. Navegación: Inicio, Ajustes, Perfil. |
| **Limitaciones** | No opera en terreno (no recolecta, no hace rutas). No crea reportes ciudadanos. No usa monitoreo de unidades como operador. Su rol es exclusivamente de gobierno del sistema. |

**Nota funcional:** El dashboard del Root muestra KPIs globales (usuarios, rutas activas, residuos/mes, alertas) pero su foco es la administración de privilegios. Los módulos de Permisos, Auditoría y Configuración Global aparecen marcados como "Próximamente" en la versión actual.

---

## 1.2 ADMINISTRADOR MUNICIPALIDAD

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Gestionar la operación municipal de recolección de residuos: monitoreo, reportes ciudadanos, estadísticas, rutas y flota de unidades. |
| **Responsabilidades** | Supervisar los reportes enviados por ciudadanos y cambiar su estado (Pendiente → En Proceso → Resuelto). Monitorear en tiempo real las unidades de recolección (camiones). Visualizar estadísticas de usuarios, rutas y residuos. Gestionar ciudadanos, recolectores, rutas y unidades del municipio. |
| **Permisos** | Dashboard con 4 KPIs (Usuarios, Rutas activas, Residuos/mes, Alertas hoy). Acceso a: **Reportes** (vista administrador con filtros por estado/orden/búsqueda), **Monitoreo** (lista de unidades + seguimiento en tiempo real), **Estadísticas** (usuarios, rutas, residuos), **Gestión de Ciudadanos**, **Gestión de Recolectores**, **Gestión de Rutas**, **Gestión de Unidades** (flota). Navegación: Inicio, Reportes, Monitoreo, Perfil. |
| **Limitaciones** | No crea reportes como ciudadano. No genera rutas en campo (no es recolector). No gestiona cuentas de administradores ni configuración global (eso es exclusivo del Root). Los módulos de Ciudadanos, Recolectores, Rutas y Unidades están en estado "Próximamente" en la versión actual. |

**Nota funcional:** Este es el rol más completo del sistema. Su flujo de trabajo central es **Reportes → Detalle → Cambio de estado** con confirmación visual (diálogo de confirmación con color según el estado nuevo).

---

## 1.3 RECOLECTOR (Operador de Ruta)

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Ejecutar rutas de recolección en campo y compartir su ubicación GPS en tiempo real para el monitoreo municipal. |
| **Responsabilidades** | Iniciar una ruta de recolección. Compartir su posición GPS con el backend en intervalos configurables (10s / 30s / 1 min). Detener el envío de ubicación al terminar la ruta. Mantener su perfil personal. |
| **Permisos** | Dashboard operativo simplificado con 2 acciones: **Iniciar ruta** y **Finalizar ruta**. Navegación: Inicio, Ruta, Perfil. Puede acceder a configuración de dispositivo (registro de token FCM para notificaciones push). |
| **Limitaciones** | **No ve KPIs** estadísticos en su dashboard (a diferencia de Root/Admin). No ve reportes ciudadanos. No ve estadísticas. No accede al panel administrativo. La pantalla "Finalizar ruta" está marcada como "Próximamente" (placeholder). |

**Nota funcional — Flujo de ubicación en tiempo real:**
1. El recolector pulsa **Iniciar ruta**.
2. El sistema verifica permisos de GPS y servicios de ubicación.
3. Obtiene la posición inicial y la envía inmediatamente al backend (`POST /api/recolectores/ubicacion`).
4. Inicia un **Timer periódico** que envía la posición según el intervalo elegido.
5. El envío incluye **throttling inteligente**: no envía si han pasado menos de 5 segundos, no envía si la distancia recorrida es menor a 10 metros (a menos que pasen 30 segundos como heartbeat).
6. Al pulsar **Detener** o salir de la pantalla, se cancela el Timer y se detiene el envío.

---

## 1.4 CIUDADANO

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Participar en la gestión de residuos reportando puntos críticos de acumulación y dando seguimiento a sus reportes. |
| **Responsabilidades** | Crear reportes de problemas (con foto, ubicación y distrito). Consultar el estado de sus reportes (Pendiente / En Proceso / Resuelto / Rechazado). Mantener su perfil personal. Configurar sus preferencias de notificación. |
| **Permisos** | Dashboard ciudadano: KPI "Mis Reportes" (cantidad real desde backend) + módulos **Nuevo reporte**, **Mis reportes**, **Horarios de recolección** (próximamente), **Perfil**. Navegación: Inicio, Reportes, Perfil. Registro de cuenta con rol Ciudadano únicamente. |
| **Limitaciones** | No ve estadísticas municipales. No accede al monitoreo. No gestiona usuarios. Solo puede crear reportes con su propia cuenta (el backend filtra por usuario autenticado). No puede cambiar el estado de un reporte (solo el administrador lo hace). |

**Nota funcional — Flujo de registro del ciudadano:**
1. El ciudadano se registra con: nombre, primer apellido, segundo apellido, dirección (seleccionada en mapa), distrito (obligatorio, 6 zonas: Cusco, Santiago, Wanchaq, San Sebastián, San Jerónimo, Saylla), correo, contraseña, confirmación.
2. Debe aceptar los Términos y Condiciones.
3. El rol asignado es siempre **Ciudadano** (el registro no ofrece otros roles).
4. Al registrarse, se guarda la sesión y se navega al dashboard.

---

# 2. MÓDULOS DEL SISTEMA

---

## 2.1 MÓDULO DE AUTENTICACIÓN

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Controlar el acceso al sistema mediante credenciales (correo + contraseña) y registro de nuevos ciudadanos. |
| **Funcionalidades** | Login con validación de usuario/contraseña. Recordar email ("Recordarme"). Registro de nuevos usuarios (rol Ciudadano). Recuperación de contraseña (aviso informativo: "Se enviará un correo de recuperación"). Cierre de sesión con confirmación. Sesión persistente localmente. |
| **Pantallas** | LoginScreen (con panel informativo web), RegistroScreen (formulario completo), menú hamburguesa con secciones "Sobre Nosotros", "Ayuda", "Historia de la Municipalidad". |
| **Quién puede acceder** | Público (sin autenticación). Es la puerta de entrada a todo el sistema. |

**Flujo de Login:**
1. Usuario ingresa correo y contraseña.
2. El backend (`POST /api/auth/login`) valida y devuelve `accessToken` + datos del usuario.
3. El token se guarda localmente y se usa para todas las peticiones autenticadas.
4. Tras login exitoso, el usuario es dirigido al dashboard según su rol.

---

## 2.2 MÓDULO DE DASHBOARD (HOME POR ROL)

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Mostrar un resumen personalizado según el rol del usuario conectado. |
| **Funcionalidades** | Banner de bienvenida con nombre y correo. KPI dinámicos según rol (lista de KPIs en la tabla siguiente). Cuadrícula de módulos accesibles (cada tarjeta es un acceso directo). Panel "Actividad reciente" con los últimos reportes de la zona del usuario (para Admin/Ciudadano). Indicador de última actualización de datos. Sidebar de navegación (web) y barra de navegación inferior (móvil) con opciones según rol. |
| **Pantallas** | HomeScreen (versión web con sidebar y versión móvil con bottom nav). |
| **Quién puede acceder** | Todos los roles autenticados (el contenido varía por rol). |

### KPIs por rol

| Rol | KPIs visibles |
|-----|---------------|
| Root / Adm. Municipalidad | Usuarios totales · Rutas activas · Residuos/mes (toneladas) · Alertas hoy |
| Recolector | (ninguno — solo acciones de ruta) |
| Ciudadano | Mis Reportes (con estado del último reporte) |

### Módulos visibles por rol (dashboard)

| Rol | Tarjetas de módulo |
|-----|--------------------|
| Root | Administradores (Gestión) · Permisos · Auditoría · Configuración + acceso destacado a Gestión de Usuarios |
| Adm. Municipalidad | Reportes · Ciudadanos · Recolectores · Rutas · Monitoreo · Estadísticas · Unidades |
| Recolector | Iniciar ruta · Finalizar ruta |
| Ciudadano | Nuevo reporte · Mis reportes · Horarios · Perfil |

---

## 2.3 MÓDULO DE GESTIÓN DE USUARIOS (Administración)

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Administrar los usuarios del sistema: listar, visualizar detalle, editar y activar/desactivar cuentas. |
| **Funcionalidades** | Listar todos los usuarios (con rol y zona). Ver detalle completo de un usuario. Editar datos del usuario. Activar / desactivar una cuenta (cambio de estado). |
| **Pantallas** | GestionUsuariosScreen, DetalleUsuarioScreen. |
| **Quién puede acceder** | **Exclusivo del rol Root.** El acceso se valida en backend (`requireAdmin`) y en frontend (si otro rol intenta acceder, se muestra "🔒 No tienes permiso para esta sección"). |
| **Endpoints backend** | `GET /api/usuarios` · `GET /api/usuarios/:id` · `PATCH /api/usuarios/:id` · `PATCH /api/usuarios/:id/disable` · `PATCH /api/usuarios/:id/enable` |

---

## 2.4 MÓDULO DE REPORTES CIUDADANOS

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Gestionar el ciclo de vida de los reportes de puntos críticos de acumulación de residuos, desde la creación por el ciudadano hasta su resolución por el administrador. |
| **Funcionalidades** | **Ciudadano:** Crear reporte con título, descripción, foto (cámara/galería con compresión), ubicación en mapa y distrito. Listar "Mis Reportes" con filtro por estado. Ver estado del reporte con color (Pendiente = ámbar, En Proceso = celeste, Resuelto = verde, Rechazado = rojo). **Administrador:** Listar todos los reportes con filtros por estado, orden (Más Recientes, Más Antiguos, Pendientes Primero) y búsqueda por título/descripción. Cambiar el estado de un reporte (Pendiente → En Proceso → Resuelto). Ver detalle completo del reporte. |
| **Pantallas** | NuevoReporteScreen (con selector de mapa y opciones de foto), ReportesScreen (Mis Reportes), ReportesAdminScreen (con filtros y detalle). |
| **Quién puede acceder** | **Ciudadano:** crea y ve sus propios reportes. **Administrador Municipalidad:** ve y gestiona todos los reportes. **Recolector y Root:** no tienen este módulo en su dashboard. |
| **Endpoints backend** | `POST /api/reportes` (crear con foto multipart) · `GET /api/mis-reportes` (mis reportes) · `GET /api/reportes/zona/:idZona` (reportes de una zona) · `GET /api/reportes` (admin, listar) · `GET /api/reportes/:id` (admin, detalle) · `PATCH /api/reportes/:id/estado` (admin, cambiar estado) |

### Ciclo de vida del reporte

```
Usuario crea reporte (foto + ubicación + distrito)
        │
        ▼
   [Pendiente]  ←─ estado inicial (ámbar)
        │
        ▼
   [En Proceso] ←─ administrador asigna/avanza (celeste)
        │
        ▼
   [Resuelto]   ←─ administrador confirma (verde)
        │
        └── (alternativa) [Rechazado] (rojo)
```

**Regla funcional:** El administrador solo puede avanzar el estado de forma secuencial (no puede saltar de Pendiente a Resuelto directamente). El sistema muestra un diálogo de confirmación antes de cada cambio.

---

## 2.5 MÓDULO DE MONITOREO DE UNIDADES (Tiempo Real)

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Visualizar en tiempo real la ubicación de las unidades de recolección (camiones) y su recorrido. |
| **Funcionalidades** | Listar todas las unidades con su estado (En ruta / Sin ubicación). Selector de unidad (bottom sheet). Seguimiento en mapa con marcador de posición. Indicador "En vivo" si la ubicación se actualizó hace menos de 3 minutos. Centrado automático de cámara con botón para re-centrar. |
| **Pantallas** | MonitoreoScreen (lista de unidades), SeguimientoUnidadScreen (mapa con seguimiento en tiempo real). |
| **Quién puede acceder** | **Administrador Municipalidad** (desde su dashboard). El backend permite lectura a cualquier usuario autenticado (`GET /api/unidades`), pero la navegación frontal está restringida al administrador. |
| **Endpoints backend** | `GET /api/unidades` · `GET /api/unidades/:id` · `GET /api/unidades/:id/ubicacion` (última posición) · `GET /api/unidades/:id/historial` (historial con filtros desde/hasta/limit) · `POST /api/unidades/:id/ubicacion` (reportar posición) |

### Arquitectura de tiempo real (espectador)

```
Recolector (conductor)                 Admin (espectador)
       │                                      │
       │ POST /api/recolectores/ubicacion     │
       ▼                                      │
Backend → ubicaciones_recolector              │
       │                                      │
       └──────── Supabase Realtime ──────────►│
                                              ▼
                                    SeguimientoUnidadScreen
                                    (mapa con marcador en vivo)
```

---

## 2.6 MÓDULO DE ESTADÍSTICAS

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Proveer datos agregados del sistema para la toma de decisiones municipal. |
| **Funcionalidades** | **Estadísticas de Usuarios:** total, activos, inactivos, distribución por rol. **Estadísticas de Rutas:** total, activas, inactivas, recolecciones de hoy y del mes. **Estadísticas de Residuos:** total en kg, promedio diario, desglose por tipo de residuo, con filtros de fecha (desde/hasta). **Estadísticas de Alertas:** alertas del día (dato actualmente en 0 por falta de endpoint específico). |
| **Pantallas** | EstadisticasUsuariosScreen, EstadisticasRutasScreen, EstadisticasResiduosScreen, EstadisticasAlertasScreen. Los KPIs del dashboard de Admin/Ciudadano enlazan directamente a estas pantallas. |
| **Quién puede acceder** | **Administrador Municipalidad y Root** (permiso `_puedeVerEstadisticas`). El ciudadano no las ve. |
| **Endpoints backend** | `GET /api/estadisticas/usuarios` · `GET /api/estadisticas/rutas` · `GET /api/estadisticas/residuos?desde=&hasta=` |

### Resumen del dashboard (composición)

El dashboard combina en paralelo:
1. Estadísticas de usuarios (total) → KPI "Usuarios"
2. Estadísticas de rutas (activas) → KPI "Rutas activas"
3. Estadísticas de residuos del mes (kg/1000 = toneladas) → KPI "Residuos/mes"
4. Mis reportes (contador) → KPI "Mis Reportes" (solo ciudadano)
5. Alertas hoy → valor fijo 0 (no hay endpoint)

---

## 2.7 MÓDULO DE PERFIL DE USUARIO

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Permitir al usuario autenticado ver y actualizar su información personal. |
| **Funcionalidades** | Ver nombre completo, teléfono, dirección, ubicación (lat/lng), rol con color e ícono distintivo. Avatar generado con las iniciales (ui-avatars.com) con color según rol. Editar perfil (nombre, apellidos, teléfono, dirección). Cambiar contraseña (requiere contraseña actual). Actualizar foto de perfil (cámara/galería, subida al backend). Actualizar ubicación de vivienda (selector de mapa). Ver y exportar datos personales. Eliminar cuenta. Acceso a pantalla de privacidad. |
| **Pantallas** | PerfilScreen, EditarPerfilScreen, CambiarPasswordScreen, VistaDeUbicaciónScreen, PrivacidadScreen. |
| **Quién puede acceder** | **Todos los roles autenticados** (navegación común desde dashboard y barras de navegación). |
| **Endpoints backend** | `GET /api/auth/me` · `PATCH /api/auth/me` (actualizar perfil) · `PATCH /api/auth/me/avatar` (multipart) · `PATCH /api/users/:id/password` (cambiar contraseña) · `DELETE /api/auth/me` (eliminar cuenta) · `GET /api/auth/me/export` (exportar datos) |

### Colores y atributos por rol

| Rol | Color perfil | Ícono |
|-----|-------------|-------|
| Root | Púrpura (0xFF9333EA) | Escudo de administrador |
| Adm. Municipalidad | Celeste (0xFF0EA5E9) | Edificio municipal |
| Recolector | Verde (0xFF10B981) | Camión |
| Ciudadano | Verde claro (0xFF4ADE80) | Ciudad |

---

## 2.8 MÓDULO DE NOTIFICACIONES

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Mostrar las notificaciones del usuario autenticado y permitir marcarlas como leídas. |
| **Funcionalidades** | Listar notificaciones con paginación (límite/offset). Mostrar contador de no leídas. Marcar una notificación como leída (al tocarla). Marcar todas como leídas. Mostrar tiempo relativo ("Ahora", "Hace X min/h/d"). |
| **Pantallas** | NotificacionesScreen. |
| **Quién puede acceder** | **Todos los roles autenticados.** |
| **Endpoints backend** | `GET /api/notificaciones?limit=&offset=` · `PATCH /api/notificaciones/:id/leida` · `PATCH /api/notificaciones/leidas` (todas) |

---

## 2.9 MÓDULO DE AJUSTES (Preferencias)

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Configurar preferencias locales de la aplicación. |
| **Funcionalidades** | Notificaciones push (activar/desactivar). Notificaciones por email. Sonido. Tamaño de texto (escala). Idioma (Español, Quechua, English). Cerrar sesión con confirmación. |
| **Pantallas** | AjustesScreen. |
| **Quién puede acceder** | **Todos los roles autenticados.** Las preferencias se guardan localmente en el dispositivo (SharedPreferences → localStorage en web). |

---

## 2.10 MÓDULO DE RUTAS DEL RECOLECTOR (Ubicación en tiempo real)

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Permitir que el recolector comparta su ubicación GPS en tiempo real durante su ruta operativa. |
| **Funcionalidades** | Mapa con la ubicación actual del recolector. Selector de intervalo de envío (10 segundos, 30 segundos, 1 minuto). Botón Iniciar Ruta → se activa "Compartiendo ubicación..." → botón Detener. Envío inmediato al iniciar y luego periódico según intervalo. Manejo de errores de GPS (desactivado, permiso denegado, permiso denegado para siempre). |
| **Pantallas** | IniciarRutaScreen, CompartirUbicacionScreen, RutaAsignadaScreen. FinalizarRutaScreen (placeholder "Próximamente"). |
| **Quién puede acceder** | **Exclusivo del rol Recolector** (validado con `_esRecolector`). Si otro rol intenta acceder, se muestra mensaje de sin permiso. |
| **Endpoints backend** | `POST /api/recolectores/ubicacion` (exige rol recolector: `requireRecolector`). |

---

## 2.11 MÓDULO DE DISPOSITIVOS Y NOTIFICACIONES PUSH (FCM)

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Registrar el dispositivo del usuario para recibir notificaciones push a través de Firebase Cloud Messaging (FCM). |
| **Funcionalidades** | Obtener el token FCM del dispositivo. Registrar/actualizar el token en el backend con plataforma (android/ios/web), modelo y versión de la app. Escuchar renovación de token y re-registrarlo automáticamente. Errores NO interrumpen el flujo (solo se registran en consola). |
| **Pantallas** | Sin pantalla propia — se ejecuta en segundo plano tras el login. |
| **Quién puede acceder** | **Todos los roles autenticados** (se ejecuta automáticamente al iniciar sesión). |
| **Endpoints backend** | `POST /api/dispositivos/token` |

---

## 2.12 MÓDULO DE DATOS MAESTROS (Catálogos)

| Atributo | Descripción |
|----------|-------------|
| **Objetivo** | Proveer catálogos de datos base del sistema: roles, zonas/distritos y rutas de recolección. |
| **Funcionalidades** | Consultar roles disponibles. Consultar zonas/distritos (6 zonas: Cusco, Santiago, Wanchaq, San Sebastián, San Jerónimo, Saylla). Consultar rutas y detalle de ruta. Los ciudadanos consultan distritos para el registro de cuenta. |
| **Pantallas** | Sin pantalla propia — consumido por otros módulos (Registro, Nuevo Reporte). |
| **Quién puede acceder** | **Público** (rutas de datos sin autenticación) y **autenticados** (según endpoint). |
| **Endpoints backend** | `GET /api/roles` · `GET /api/zonas` · `GET /api/rutas` · `GET /api/rutas/:id` |

---

# 3. MAPA GENERAL DEL SISTEMA

## 3.1 Matriz de acceso por rol

| Módulo / Pantalla | Root | Adm. Municipalidad | Recolector | Ciudadano |
|--------------------|:----:|:------------------:|:----------:|:---------:|
| Login / Registro | ✅ | ✅ | ✅ | ✅ |
| Dashboard (Home) | ✅ | ✅ | ✅ | ✅ |
| Gestión de Usuarios | ✅ | ❌ | ❌ | ❌ |
| Monitoreo de Unidades | ❌ | ✅ | ❌ | ❌ |
| Seguimiento en tiempo real | ❌ | ✅ | ❌ | ❌ |
| Reportes (vista ciudadano) | ❌ | ❌ | ❌ | ✅ |
| Nuevo Reporte | ❌ | ❌ | ❌ | ✅ |
| Reportes (vista admin) | ❌ | ✅ | ❌ | ❌ |
| Estadísticas (usuarios/rutas/residuos) | ✅ | ✅ | ❌ | ❌ |
| Perfil / Editar perfil | ✅ | ✅ | ✅ | ✅ |
| Notificaciones | ✅ | ✅ | ✅ | ✅ |
| Ajustes | ✅ | ✅ | ✅ | ✅ |
| Iniciar ruta (compartir GPS) | ❌ | ❌ | ✅ | ❌ |
| Finalizar ruta | ❌ | ❌ | ✅* | ❌ |
| Registrar dispositivo (FCM) | ✅ (auto) | ✅ (auto) | ✅ (auto) | ✅ (auto) |

> *Finalizar ruta es un placeholder "Próximamente" en la versión actual.

## 3.2 Mapa de navegación

```
                    ┌─────────────────────────┐
                    │  LOGIN / REGISTRO       │
                    │  (público)              │
                    └───────────┬─────────────┘
                                │ autenticación exitosa
                                ▼
                    ┌─────────────────────────┐
                    │  DASHBOARD (por rol)    │
                    └───────────┬─────────────┘
        ┌───────────────┬───────┴───────┬───────────────┐
        ▼               ▼               ▼               ▼
   ┌─────────┐   ┌────────────┐   ┌──────────┐   ┌────────────┐
   │  ROOT   │   │ADM. MUNIC. │   │RECOLECTOR│   │ CIUDADANO  │
   └────┬────┘   └─────┬──────┘   └────┬─────┘   └─────┬──────┘
        │              │                │               │
        ├─ Gestión     ├─ Reportes      ├─ Iniciar      ├─ Nuevo
        │  Usuarios    │  Admin         │  Ruta GPS     │  Reporte
        ├─ Permisos    ├─ Monitoreo     ├─ Finalizar    ├─ Mis
        │  *           │  Unidades      │  Ruta *       │  Reportes
        ├─ Auditoría * ├─ Estadísticas  ├─ Perfil       ├─ Horarios *
        ├─ Config. *    ├─ Ciud. *       │              ├─ Perfil
        ├─ Perfil       ├─ Recol. *      │              │
        ├─ Ajustes      ├─ Rutas *       │              │
        │               ├─ Unidades *    │              │
        │               ├─ Perfil        │              │
        │               ├─ Ajustes       │              │
        └───────────────┴────────────────┴──────────────┴─────────┘
               * = "Próximamente" en versión actual
```

## 3.3 Arquitectura de integración

```
┌─────────────────────────────────────────────────────────────────┐
│                    FRONTEND (Flutter / Web React)                │
├─────────────────────────────────────────────────────────────────┤
│  Pantallas → Servicios → ApiClient → HTTP (axios/http)          │
│  Sesión: SharedPreferences / localStorage                        │
│  FCM: FirebaseMessaging (token push)                            │
│  Tiempo real: Supabase Realtime (suscripción a ubicaciones)      │
└─────────────────────────┬───────────────────────────────────────┘
                          │ HTTPS / JSON
                          ▼
┌─────────────────────────────────────────────────────────────────┐
│                    BACKEND (Node.js / Express)                   │
├─────────────────────────────────────────────────────────────────┤
│  Routes → Controllers → Services → Supabase (PostgreSQL + RLS)  │
│  Middleware: JWT (auth), rate limiting, uploads (multer)         │
│  Firebase Admin (notificaciones push)                            │
└─────────────────────────┬───────────────────────────────────────┘
                          │ SQL / Realtime
                          ▼
┌─────────────────────────────────────────────────────────────────┐
│                    BASE DE DATOS (Supabase)                      │
├─────────────────────────────────────────────────────────────────┤
│  users (auth) · roles · zonas · usuarios (legacy)                │
│  reportes_malos_trabajos · rutas · ruta_puntos · horarios        │
│  refresh_tokens · dispositivos · notificaciones                  │
│  ubicaciones_recolector (realtime)                               │
└─────────────────────────────────────────────────────────────────┘
```

---

## 3.4 Entidades de datos principales

| Entidad | Propósito | Relaciones clave |
|---------|-----------|------------------|
| `users` | Cuenta de autenticación (uuid, email, password_hash, rol, activo) | → `refresh_tokens`, `reportes_malos_trabajos`, `dispositivos` |
| `roles` | Catálogo de roles (Root, Administrador Municipalidad, Recolector, Ciudadano) | → `usuarios` |
| `zonas` | Distritos de Cusco (6 zonas) | → `usuarios`, `rutas`, `reportes` |
| `usuarios` | Perfil extendido del usuario (tabla legacy) | → `roles`, `zonas` |
| `reportes_malos_trabajos` | Reportes ciudadanos con foto, ubicación, estado | → `users` (creador) |
| `rutas` | Rutas de recolección por zona | → `zonas`, `ruta_puntos`, `horarios` |
| `ruta_puntos` | Puntos del recorrido de una ruta (lat/lng + orden) | → `rutas` |
| `horarios` | Horario de recolección por día y ruta | → `rutas` |
| `refresh_tokens` | Tokens de sesión para renovación JWT | → `users` |
| `ubicaciones_recolector` | Posición GPS en tiempo real del recolector (tabla realtime) | → `users` (conductor) |

---

## 3.5 Flujos transversales

### Flujo de sesión (todos los roles)
```
Login → token JWT → guardar sesión local → navegar al dashboard según rol
   → cada petición autenticada envía `Authorization: Bearer <token>`
   → logout → llamar POST /api/auth/logout → limpiar sesión local → LoginScreen
```

### Flujo de reporte ciudadano → resolución
```
Ciudadano crea reporte (foto comprimida ≤500KB, ubicación, distrito)
   → aparece en "Mis Reportes" con estado [Pendiente]
   → Administrador lo ve en "Reportes Ciudadanos"
   → Administrador cambia estado: Pendiente → En Proceso → Resuelto (con confirmación)
   → Ciudadano ve el estado actualizado en su lista
```

### Flujo de monitoreo en tiempo real
```
Recolector inicia ruta → envía posición GPS → POST /api/recolectores/ubicacion
   → backend actualiza ubicaciones_recolector
   → Supabase Realtime notifica al espectador (Admin)
   → Admin ve marcador moviéndose en el mapa
```

---

# 4. ESTADO ACTUAL DEL SISTEMA

## 4.1 Funcionalidades operativas (implementadas en la versión actual)

| Funcionalidad | Estado |
|---------------|--------|
| Login / Registro / Logout / Sesión persistente | ✅ Operativo |
| Dashboard con KPIs reales (usuarios, rutas, residuos, mis reportes) | ✅ Operativo |
| Gestión de Usuarios (listar, detalle, editar, activar/desactivar) | ✅ Operativo (Root) |
| Reportes ciudadanos (crear con foto, listar, filtrar) | ✅ Operativo |
| Reportes admin (filtros, búsqueda, cambio de estado) | ✅ Operativo |
| Monitoreo de unidades (lista + seguimiento en tiempo real) | ✅ Operativo (admin) |
| Compartir ubicación del recolector (intervalos + throttle) | ✅ Operativo |
| Perfil (ver/editar, avatar, cambiar contraseña, borrar cuenta) | ✅ Operativo |
| Notificaciones (listar, marcar leídas) | ✅ Operativo |
| Preferencias de la app (push, email, sonido, idioma) | ✅ Operativo |
| Registro de dispositivo FCM (push) | ✅ Operativo (automático) |
| Estados coloreados de reportes (Pendiente/En Proceso/Resuelto/Rechazado) | ✅ Operativo |

## 4.2 Funcionalidades pendientes ("Próximamente")

| Módulo | Estado |
|--------|--------|
| Gestión de Permisos (Root) | ⏳ Placeholder |
| Auditoría del sistema (Root) | ⏳ Placeholder |
| Configuración global (Root) | ⏳ Placeholder |
| Gestión de Ciudadanos (Admin) | ⏳ Placeholder |
| Gestión de Recolectores (Admin) | ⏳ Placeholder |
| Gestión de Rutas (Admin) | ⏳ Placeholder |
| Gestión de Unidades / Flota (Admin) | ⏳ Placeholder |
| Horarios de recolección (Ciudadano) | ⏳ Placeholder |
| Finalizar ruta (Recolector) | ⏳ Placeholder |
| Estadísticas de Alertas (dato real) | ⏳ Valor fijo 0 (sin endpoint) |
| Reciclaje de hoy (KPI) | ⏳ Valor fijo 0 (sin datos en API) |
| Cámara en web | ⏳ Depende de soporte browser (en Flutter usaba image_picker) |

---

*Documento generado a partir del análisis funcional del código fuente (Flutter), del backend (Express) y del esquema de base de datos (Supabase).*