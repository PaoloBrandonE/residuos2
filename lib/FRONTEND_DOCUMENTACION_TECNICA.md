# Documentación Técnica del Frontend — App Residuos UNSAAC (Flutter)

**Propósito**: Documentación para otra IA, sin texto de relleno. Basada únicamente en código fuente.

---

## Índice

1. [Arquitectura General](#1-arquitectura-general)
2. [Estructura de Carpetas](#2-estructura-de-carpetas)
3. [Patrón Utilizado](#3-patrón-utilizado)
4. [Flujo de Navegación](#4-flujo-de-navegación)
5. [Dependencias Principales](#5-dependencias-principales)
6. [Pantallas](#6-pantallas)
7. [Modelos](#7-modelos)
8. [Servicios](#8-servicios)
9. [Providers / Controllers / Bloc / Riverpod](#9-providers--controllers--bloc--riverpod)
10. [Navegación Detallada](#10-navegación-detallada)
11. [Integración con Backend](#11-integración-con-backend)
12. [Firebase](#12-firebase)
13. [Supabase](#13-supabase)
14. [Widgets](#14-widgets)
15. [Pendientes](#15-pendientes)
16. [Problemas Arquitectónicos](#16-problemas-arquitectónicos)
17. [Inventario Final](#17-inventario-final)

---

## 1. Arquitectura General

### 1.1 Resumen

El frontend es una app Flutter **sin estado de gestión centralizado**. Usa `StatefulWidget` + `setState()` en todas las pantallas. No implementa BLoC, Provider, Riverpod, GetX, ni ningún patrón de estado reactivo.

### 1.2 Decisiones Arquitectónicas

| Decisión | Estado | Problema |
|---|---|---|
| Gestión de estado | `setState()` en StatefulWidget | Sin reactividad, sin separación de UI/estado, difícil de escalar |
| Inyección de dependencias | Instanciación directa: `AuthService()`, `ReporteService()`, etc. | Alto acoplamiento, no testeable, no intercambiable |
| Enrutamiento | `Navigator.push()` directo | Sin rutas definidas, sin deep linking, sin protección centralizada |
| Llamadas HTTP | `http` package con `ApiClient` singleton estático | Sin interceptors, sin retry, sin cancelación de requests |
| Almacenamiento local | `SharedPreferences` para token y sesión | No seguro (token en texto plano en SharedPreferences) |
| Manejo de errores | Jerarquía `AppException → AuthException, ValidationException, NetworkException` | Bien estructurado pero no se usa consistentemente |

### 1.3 Flujo de Datos

```
Screen (StatefulWidget)
  │
  ├── initState() → carga datos desde servicio
  │
  ├── Widget build()
  │     └── setState() → UI reactiva
  │
  └── servicio.call()
        │
        ├── ApiClient.get/post/patch()
        │     └── http package → Backend Express
        │
        └── SharedPreferences (sesión, token)
```

### 1.4 Roles del Sistema

| Rol en código | Helper | Acceso |
|---|---|---|
| `Administrador` | `_esAdmin` | Total: monitoreo, usuarios, estadísticas, reportes admin |
| `Municipalidad` | `_esMunicipalidad` | Monitoreo, estadísticas, reportes admin |
| `Usuario` | `_esUsuario` | Reportes ciudadanos, perfil |
| `Ciudadano` | `_esCiudadano` | Reportes ciudadanos, perfil |
| `Invitado` | (no definido en home_screen) | Login screen chips: `usuario@example.invalid / VALOR_LOCAL |

---

## 2. Estructura de Carpetas

```
lib/
├── main.dart                              ← Entry point. Inicializa Firebase + Supabase + runApp()
├── firebase_options.dart                  ← Config Firebase generada por FlutterFire CLI
├── examples_authentication.dart           ← ❌ Archivo muerto de referencia educativa (NO EJECUTABLE)
│
├── config/
│   └── api_config.dart                    ← URL base del backend (127.0.0.1:3000 / localhost:3000)
│
├── core/
│   └── exceptions.dart                    ← Jerarquía de excepciones: AppException → AuthException, ValidationException, NetworkException
│
├── models/
│   ├── user_models.dart                   ← RolModel, ZonaModel, UsuarioModel, PerfilUsuarioModel
│   └── reporte_model.dart                 ← ReporteModel (versión 1)
│
├── services/
│   ├── api_client.dart                    ← Cliente HTTP centralizado (GET, POST, PATCH, PUT, DELETE) + ApiResponse
│   ├── auth_service.dart                  ← Login, registro, perfil, cambio password, sesión (SharedPreferences)
│   ├── crypto_service.dart                ← JWT, bcrypt, hash (NO USADO desde pantallas, solo referencia)
│   ├── supabase_service.dart              ← Inicialización singleton de Supabase
│   ├── validation_service.dart            ← Validación de email y nombre
│   ├── user_management_service.dart       ← CRUD usuarios (admin): listar, obtener, actualizar, activar/desactivar
│   ├── reporte_service.dart               ← Reportes ciudadanos: CRUD + modelo inline ReporteModel (versión 2)
│   ├── unidad_service.dart                ← Unidades + Ubicaciones: CRUD + modelos inline UnidadModel, UbicacionModel
│   ├── estadisticas_service.dart          ← Estadísticas + modelos inline + obtenerResumen()
│   └── location_service.dart              ← Geolocalización: permisos, coordenadas, geocoding, distritos, Google Maps
│
├── screens/
│   ├── login_screen.dart                  ← Login + Registro (inline) + animaciones. 1843 líneas
│   ├── home_screen.dart                   ← Dashboard principal + sidebar + KPIs. 1297 líneas
│   ├── gestion_usuarios_screen.dart       ← CRUD usuarios admin (solo móvil, web bloqueado). 1294 líneas
│   ├── detalle_usuario_screen.dart        ← Detalle de usuario + activar/desactivar. 581 líneas
│   ├── reportes_screen.dart               ← Lista reportes ciudadanos (datos mock). 329 líneas
│   ├── reportes_admin_screen.dart         ← Admin: CRUD estados reportes + filtros (datos mock). 928 líneas
│   ├── mapa_screen.dart                   ← Google Maps selector de ubicación. 336 líneas
│   ├── nuevo_reporte_screen.dart          ← Formulario creación reporte con foto. 467 líneas
│   ├── perfil_screen.dart                 ← Perfil + edición + cambio password. 981 líneas
│   ├── monitoreo_screen.dart              ← Lista unidades + selector bottom sheet. 191 líneas
│   ├── seguimiento_unidad_screen.dart     ← Mapa con simulación de ruta GPS. 243 líneas
│   ├── unidad_recoleccion.dart            ← Modelo de datos + 3 unidades hardcodeadas. 72 líneas
│   ├── estadisticas_usuarios_screen.dart  ← Gráficos mock (torta, barras). 339 líneas
│   ├── estadisticas_rutas_screen.dart     ← Lista rutas + resumen mock. 188 líneas
│   ├── estadisticas_residuos_screen.dart  ← Gráficos mock (torta 3D, barras). 292 líneas
│   └── estadisticas_alertas_screen.dart   ← Alertas mock + gráficos (radar, burbuja). 322 líneas
│
├── widgets/
│   ├── custom_button.dart                 ← Botón animado con gradiente + estado carga
│   ├── custom_textfield.dart              ← TextField glassmorphism + animación foco
│   ├── common/
│   │   └── widget_segun_rol.dart          ← Widget condicional por rol (FutureBuilder + AuthService)
│   └── roles/
│       ├── widgets_admin.dart             ← Panel admin, botones, tarjetas estadísticas
│       └── widgets_usuario.dart          ← Panel usuario, botón reportar, tarjetas actividad
│
├── utils/
│   └── guardia_roles.dart                ← ❌ DUPLICADO de widgets/roles/widgets_usuario.dart (mismo código exacto)
│
└── (no assets/ directory found)
```

---

## 3. Patrón Utilizado

### 3.1 No hay patrón de arquitectura

El frontend **no implementa ningún patrón** de los siguientes:
- ❌ MVVM (no hay ViewModel)
- ❌ MVC (no hay Controller separado)
- ❌ Clean Architecture (no hay capas data/domain/presentation)
- ❌ BLoC (no hay blocs/events/states)
- ❌ Riverpod (no hay providers)
- ❌ Provider (no hay ChangeNotifier)
- ❌ GetX (no hay controllers)

### 3.2 Lo que realmente hay

```
StatefulWidget → initState() setState() → build()
       │
       │ Servicios instanciados directly: AuthService(), ReporteService(), etc.
       │
       ◆ Datos: servicios locales + SharedPreferences + ApiClient HTTP
       │
       ◆ Navegación: Navigator.push() / Navigator.pushReplacement()
```

### 3.3 Consecuencias

- Cada pantalla maneja su propio estado con `setState()`
- No hay estado compartido entre pantallas (si se necesita, se pasa por constructor)
- No hay capa de negocio separada de la UI
- No hay posibilidad de hacer pruebas unitarias de lógica sin widget tree
- El usuario se pasa manualmente: `HomeScreen(usuario: usuario)`
- No hay caché de datos más allá de SharedPreferences

---

## 4. Flujo de Navegación

```text
LoginScreen
  │
  ├── registro exitoso → HomeScreen(usuario)
  │
  ├── login exitoso → HomeScreen(usuario)
  │
  └── logout → LoginScreen

HomeScreen (dashboard)
  │
  ├── Gestión Usuarios → GestionUsuariosScreen → DetalleUsuarioScreen
  │
  ├── Monitoreo → MonitoreoScreen → SeguimientoUnidadScreen
  │
  ├── Reportes (admin) → ReportesAdminScreen → _DetalleReporteScreen
  │
  ├── Reportes (user) → ReportesScreen → MapaScreen → NuevoReporteScreen
  │
  ├── Perfil → PerfilScreen
  │
  ├── Estadísticas Usuarios → EstadisticasUsuariosScreen
  ├── Estadísticas Rutas → EstadisticasRutasScreen
  ├── Estadísticas Residuos → EstadisticasResiduosScreen
  └── Estadísticas Alertas → EstadisticasAlertasScreen
```

**Rutas**: No hay `MaterialApp.routes` configuradas. Toda la navegación es `Navigator.push()` programático.

---

## 5. Dependencias Principales

| Paquete | Versión | Propósito | Uso real |
|---|---|---|---|
| `flutter` | SDK | Framework UI | Todas las screens |
| `cupertino_icons` | ^1.0.8 | Iconos iOS | No detectado |
| `google_fonts` | ^6.2.1 | Fuente Poppins | Todas las screens |
| `shared_preferences` | ^2.3.2 | Almacenamiento local token/sesión | `auth_service.dart`, `api_client.dart` |
| `flutter_animate` | ^4.5.0 | Animaciones | No detectado directamente |
| `google_maps_flutter` | ^2.6.1 | Google Maps | `mapa_screen.dart`, `seguimiento_unidad_screen.dart` |
| `geolocator` | ^10.1.0 | GPS | `location_service.dart` |
| `geocoding` | ^2.1.1 | Geocoding reverso | `location_service.dart` |
| `permission_handler` | ^11.3.0 | Permisos ubicación | `location_service.dart` |
| `url_launcher` | ^6.2.5 | Abrir Google Maps | `location_service.dart` |
| `image_picker` | ^1.0.7 | Cámara/galería | `nuevo_reporte_screen.dart` |
| `http` | ^1.2.2 | HTTP requests | `api_client.dart` |
| `mime` | ^2.0.0 | MIME types | No detectado |
| `crypto` | ^3.0.3 | SHA256 hash | `crypto_service.dart` |
| `bcrypt` | ^1.1.3 | Hash contraseñas | `crypto_service.dart` |
| `dart_jsonwebtoken` | ^2.13.0 | JWT | `crypto_service.dart` |
| `supabase_flutter` | ^2.4.0 | Cliente Supabase | `supabase_service.dart` (solo init, nunca consultado) |
| `firebase_core` | ^3.15.2 | Firebase init | `main.dart` |
| `firebase_messaging` | ^15.2.10 | FCM tokens | `main.dart` (solo obtener token) |

---

## 6. Pantallas

### 6.1 `LoginScreen` (`login_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Login + registro inline + animaciones. 1843 líneas |
| **Widgets principales** | `CustomTextField`, `CustomButton`, `AnimatedBackground`, `_MenuInfoSheet`, `RegistroScreen` (inline) |
| **Controladores** | Ninguno (solo `TextEditingController` locales) |
| **Servicios** | `AuthService` para login, `_cargarDatos()` (email recordado) |
| **Estado actual** | **Completo** (login real contra backend) |
| **Datos hardcodeados** | 3 chips "acceso rápido": Admin/USUARIO/INVITADO con credenciales predefinidas |
| **Notas** | `RegistroScreen` definida inline (mismo archivo, ~600 líneas adicionales). Usa `typedef UserModel = PerfilUsuarioModel` |

### 6.2 `HomeScreen` (`home_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Dashboard principal con KPIs, módulos, sidebar (web) + bottom nav (móvil). 1297 líneas |
| **Widgets principales** | `AnimatedBackground`, GridView KPIs, módulos, sidebar, `_EstadisticaHome` |
| **Controladores** | Ninguno |
| **Servicios** | `EstadisticasService.obtenerResumen()` |
| **Estado actual** | **Completo** (parcialmente real, KPIs cargan desde backend) |
| **Datos hardcodeados** | Módulos definidos en `_definicionModulos` (estáticos). `_alertasHoy=0`, `_misReportes=0` (sin endpoint real) |
| **Rol** | `_esAdmin`, `_esMunicipalidad`, `_esUsuario`, `_esCiudadano`, `_puedeVerMonitoreo`, `_puedeGestionUsuarios`, `_puedeVerEstadisticas` |

### 6.3 `GestionUsuariosScreen` (`gestion_usuarios_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | CRUD usuarios con filtros (rol, estado, fecha, búsqueda). 1294 líneas |
| **Widgets principales** | `_TarjetaUsuario`, `_TarjetaUsuarioGrid`, `_BotonDeshabilitar`, `_BotonHabilitar`, `_DialogConfirmacion` |
| **Controladores** | Ninguno |
| **Servicios** | `UserManagementService.listarUsuarios()`, `.desactivarUsuario()`, `.activarUsuario()` |
| **Estado actual** | **Completo** (real contra backend) |
| **Web** | **Bloqueado**: muestra pantalla "Solo disponible en móvil" |
| **Notas** | Convierte `PerfilUsuarioModel` → `UsuarioModel` manualmente. Filtros: rol, estado, fecha, búsqueda |

### 6.4 `DetalleUsuarioScreen` (`detalle_usuario_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Detalle completo de usuario + activar/desactivar. 581 líneas |
| **Widgets principales** | `_tarjetaInfo`, `_botonAccion`, diálogos confirmación |
| **Controladores** | Ninguno |
| **Servicios** | `UserManagementService` (indirectamente via callbacks del padre) |
| **Estado actual** | **Completo** |

### 6.5 `ReportesScreen` (`reportes_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Lista de reportes ciudadanos (usuario normal). 329 líneas |
| **Widgets principales** | Lista, `_iconPlaceholder` |
| **Controladores** | Ninguno |
| **Servicios** | ❌ **NO USA `ReporteService`** |
| **Estado actual** | **Mock** - datos hardcodeados en `_reportes` |
| **Flujo** | `_crearNuevoReporte()` → `MapaScreen` → `NuevoReporteScreen` → inserta en lista local |

### 6.6 `ReportesAdminScreen` (`reportes_admin_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Admin: lista + filtros + cambio de estado. 928 líneas |
| **Widgets principales** | `_DetalleReporteScreen`, `_statChip`, dropdowns |
| **Controladores** | Ninguno |
| **Servicios** | ❌ **NO USA `ReporteService`** |
| **Estado actual** | **Mock** - 5 reportes hardcodeados |
| **Notas** | Cambio de estado cíclico: Pendiente → En Proceso → Resuelto. Solo modifica mapa local |

### 6.7 `MapaScreen` (`mapa_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Selector de ubicación en Google Maps para nuevo reporte. 336 líneas |
| **Widgets principales** | `GoogleMap`, panel información inferior |
| **Controladores** | Ninguno |
| **Servicios** | `LocationService` (GPS, geocoding, distrito) |
| **Estado actual** | **Completo** (real) |

### 6.8 `NuevoReporteScreen` (`Nuevo_reporte_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Formulario creación reporte con foto. 467 líneas |
| **Widgets principales** | Formulario, selector imagen, dropdown distritos |
| **Controladores** | Ninguno |
| **Servicios** | `ReporteService.crearReporte()`, `.obtenerDistritos()` |
| **Estado actual** | **Parcial** - envía al backend pero no sube foto real (solo envía path local) |

### 6.9 `PerfilScreen` (`perfil_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Ver/editar perfil, cambiar contraseña. 981 líneas |
| **Widgets principales** | Avatar gravatar, secciones info/permisos/ajustes, formularios edición |
| **Controladores** | Ninguno |
| **Servicios** | `AuthService.actualizarPerfil()`, `.cambiarPassword()` |
| **Estado actual** | **Completo** (real contra backend) |

### 6.10 `MonitoreoScreen` (`monitoreo_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Lista unidades + selector bottom sheet. 191 líneas |
| **Widgets principales** | BottomSheet selector, `_unidadTile` |
| **Controladores** | Ninguno |
| **Servicios** | ❌ **NO usa `UnidadService`** |
| **Estado actual** | **Mock** - usa `unidadesRecoleccion` hardcodeadas en `unidad_recoleccion.dart` |

### 6.11 `SeguimientoUnidadScreen` (`seguimiento_unidad_screen.dart`)

| Atributo | Valor |
|---|---|
| **Propósito** | Mapa con simulación de ruta GPS. 243 líneas |
| **Widgets principales** | `GoogleMap`, Polyline, Marker animado |
| **Controladores** | Ninguno |
| **Servicios** | ❌ **NO usa `UnidadService`** |
| **Estado actual** | **Mock** - simula movimiento interpolado entre puntos hardcodeados |
| **Notas** | `_puntosInterpolados` genera puntos interpolados, Timer mueve marcador cada 900ms |

### 6.12 `unidad_recoleccion.dart` (Modelo de datos)

| Atributo | Valor |
|---|---|
| **Propósito** | Modelo `UnidadRecoleccion` + 3 unidades hardcodeadas con rutas GPS |
| **Estado actual** | **Mock** - 3 unidades con waypoints fijos |

### 6.13-6.16 Estadísticas Screens

| Screen | Archivo | Estado | Backend real? |
|---|---|---|---|
| `EstadisticasUsuariosScreen` | `estadisticas_usuarios_screen.dart` | **Mock** | ❌ Datos hardcodeados, gráficos CustomPaint |
| `EstadisticasRutasScreen` | `estadisticas_rutas_screen.dart` | **Mock** | ❌ 5 rutas hardcodeadas |
| `EstadisticasResiduosScreen` | `estadisticas_residuos_screen.dart` | **Mock** | ❌ Datos hardcodeados, gráficos CustomPaint |
| `EstadisticasAlertasScreen` | `estadisticas_alertas_screen.dart` | **Mock** | ❌ 7 alertas hardcodeadas |

---

## 7. Modelos

### 7.1 `models/user_models.dart`

| Modelo | Campos | Serialización | Uso |
|---|---|---|---|
| `RolModel` | `idRol` (int), `nombre` (String) | `fromJson`/`toJson` | Gestión usuarios legado |
| `ZonaModel` | `idZona` (int), `nombre` (String) | `fromJson`/`toJson` | Gestión usuarios legado |
| `UsuarioModel` | `idUsuario`, `nombre`, `apellido`, `correo`, `telefono`, `estado`, `rol:RolModel`, `zona:ZonaModel`, `fechaRegistro:DateTime` | `fromJson`/`toJson`/`copyWith` | Gestión usuarios (tabla `usuarios`) |
| `PerfilUsuarioModel` | `id`, `nombre`, `email`, `rol`, `telefono?`, `direccion?`, `municipio?`, `activo`, `fotoUrl?`, `primerApellido?`, `segundoApellido?` | `fromJson`/`toJson`/`copyWith` | Auth (tabla `users`) |

### 7.2 `models/reporte_model.dart`

| Modelo | Campos | Serialización | Uso |
|---|---|---|---|
| `ReporteModel` | `idReporte` (int), `titulo?`, `descripcion`, `distrito`, `latitud` (double), `longitud` (double), `fotoUrl?`, `estado`, `createdAt` (DateTime) | solo `fromJson` | **NO usado**. Es el modelo original pero reportes_screen usa Map<String, dynamic> |
| `ReporteException` | `message`, `code?` | — | Excepción |

### 7.3 Modelos inline en Services

| Service | Modelo | Campos | Serialización |
|---|---|---|---|
| `reporte_service.dart` | `ReporteModel` (2° versión) | `id`, `titulo`, `descripcion`, `distrito`, `latitud`, `longitud`, `fotoUrl?`, `estado`, `userId?`, `resueltoPor?`, `createdAt`, `updatedAt?` | `fromJson` |
| `unidad_service.dart` | `UnidadModel` | `id`, `placa`, `modelo`, `capacidad` (int), `estado` (bool), `createdAt?` | `fromJson` |
| `unidad_service.dart` | `UbicacionModel` | `id`, `unidadId`, `latitud`, `longitud`, `altitud?`, `velocidad?`, `precision?`, `timestamp` | `fromJson` |
| `estadisticas_service.dart` | `EstadisticasUsuariosModel` | `totalUsuarios`, `usuariosActivos`, `usuariosInactivos`, `usuariosPorRol` (Map) | `fromJson` |
| `estadisticas_service.dart` | `EstadisticasRutasModel` | `totalRutas`, `rutasActivas`, `rutasInactivas`, `recoleccionesHoy`, `recoleccionesMes` | `fromJson` |
| `estadisticas_service.dart` | `EstadisticasResiduosModel` | `residuosPorTipo` (Map), `totalKg` (double), `promedioDiario` (double), `desde?`, `hasta?` | `fromJson` |

### 7.4 Problemas con Modelos

1. **Duplicación**: `ReporteModel` existe en 2 lugares con campos diferentes (`models/reporte_model.dart` vs `services/reporte_service.dart`)
2. **Nombres inconsistentes**: `models/reporte_model.dart` usa `idReporte`, `services/reporte_service.dart` usa `id`
3. **Sin validación**: Ningún modelo valida datos en `fromJson`
4. **Múltiples mapeos**: `auth_service._mapToUser()` y `user_management_service._mapToUser()` son casi idénticos (duplicados)
5. **Modelo faltante**: No hay modelo para la respuesta de login que incluye `accessToken`, `refreshToken`, `expiresIn`

---

## 8. Servicios

### 8.1 `api_client.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | Cliente HTTP centralizado. Singleton estático con métodos estáticos |
| **Endpoints** | NO define endpoints, solo métodos HTTP genéricos |
| **Métodos** | `get()`, `post()`, `patch()`, `put()`, `delete()` |
| **Dependencias** | `http` package, `SharedPreferences` (token) |
| **Token** | Se almacena en `SharedPreferences` clave `auth_token`. También en variable estática `_token` |
| **Respuesta** | Envuelve en `ApiResponse` (success/data o error/code/statusCode) |
| **Errores** | 401 → limpia token. 403, 404 maneja específicamente |
| **Timeout** | 30 segundos |

### 8.2 `auth_service.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | Login, registro, perfil, cambio password, sesión local |
| **Endpoints** | `POST /api/auth/signup`, `POST /api/auth/login`, `GET /api/auth/me`, `PATCH /api/users/$id`, `PATCH /api/users/$id/password`, `POST /api/auth/logout` |
| **Métodos** | `registrar()`, `login()`, `obtenerPerfil()`, `actualizarPerfil()`, `cambiarPassword()`, `logout()`, `_guardarSesion()`, `obtenerSesionActiva()`, `esUsuarioAdmin()`, `cargarEmailGuardado()`, `obtenerRecordarme()` |
| **Dependencias** | `ApiClient`, `SharedPreferences` |
| **Almacenamiento local** | 12 claves de SharedPreferences para sesión (is_logged_in, user_email, user_id, user_rol, user_nombre, etc.) |
| **Mapeo** | `_mapToUser()` con múltiples nombres alternativos de campos |

### 8.3 `user_management_service.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | CRUD de usuarios legado (admin) |
| **Endpoints** | `GET /api/usuarios`, `GET /api/usuarios/$id`, `PATCH /api/usuarios/$id`, `PATCH /api/usuarios/$id/disable`, `PATCH /api/usuarios/$id/enable` |
| **Métodos** | `listarUsuarios()`, `obtenerUsuario()`, `actualizarUsuario()`, `desactivarUsuario()`, `activarUsuario()` |
| **Dependencias** | `ApiClient` |

### 8.4 `reporte_service.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | CRUD reportes ciudadanos + modelo inline `ReporteModel` |
| **Endpoints** | `GET /api/reportes/distritos`, `GET /api/reportes`, `GET /api/reportes/$id`, `POST /api/reportes`, `PATCH /api/reportes/$id/estado` |
| **Métodos** | `obtenerDistritos()`, `listarReportes()`, `obtenerReporte()`, `crearReporte()`, `actualizarEstado()` |
| **Dependencias** | `ApiClient` |

### 8.5 `unidad_service.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | CRUD unidades + ubicaciones GPS + modelos inline |
| **Endpoints** | `GET /api/unidades`, `GET /api/unidades/$id`, `POST /api/unidades`, `PATCH /api/unidades/$id`, `PATCH /api/unidades/$id/estado`, `POST /api/unidades/$id/ubicacion`, `GET /api/unidades/$id/ubicacion`, `GET /api/unidades/$id/historial` |
| **Métodos** | `listarUnidades()`, `obtenerUnidad()`, `crearUnidad()`, `actualizarUnidad()`, `cambiarEstadoUnidad()`, `registrarUbicacion()`, `obtenerUltimaUbicacion()`, `obtenerHistorialUbicaciones()` |
| **Dependencias** | `ApiClient` |

### 8.6 `estadisticas_service.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | Obtener estadísticas + modelos inline |
| **Endpoints** | `GET /api/estadisticas/usuarios`, `GET /api/estadisticas/rutas`, `GET /api/estadisticas/residuos` |
| **Métodos** | `obtenerEstadisticasUsuarios()`, `obtenerEstadisticasRutas()`, `obtenerEstadisticasResiduos()`, `obtenerResumen()`, `registrarReporte()` |
| **Dependencias** | `ApiClient` |
| **Nota** | `obtenerResumen()` combina las 3 llamadas en paralelo. `registrarReporte()` solo hace un print |

### 8.7 `location_service.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | GPS, geocoding, distritos Cusco, abrir Google Maps |
| **Métodos** | `requestPermission()`, `getCurrentLocation()`, `getAddressFromLatLng()`, `getDistritoFromLatLng()`, `openInGoogleMaps()` |
| **Dependencias** | `geolocator`, `geocoding`, `permission_handler`, `url_launcher` |
| **Distritos conocidos** | Mapa hardcodeado de 10 distritos de Cusco |

### 8.8 `crypto_service.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | JWT, bcrypt, SHA256. **NO USADO desde ninguna pantalla** |
| **Métodos** | `hashPassword()`, `verifyPassword()`, `generateAccessToken()`, `generateRefreshToken()`, `verifyToken()`, `decodeTokenWithoutVerification()`, `getUserIdFromToken()`, `isTokenExpired()`, `hashToken()`, `getTokenExpiryInSeconds()`, `shouldRefreshToken()` |
| **⚠️ JWT_SECRET hardcodeado** | `'your-super-secret-key-change-in-production'` |
| **Estado** | **NO USADO** - Todo el auth usa `ApiClient` + backend |

### 8.9 `supabase_service.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | Inicializar Supabase singleton. **NO USADO para consultas** |
| **URL** | `https://example.invalid` |
| **Anon Key** | `VALOR_LOCAL` |
| **Métodos** | `init()`, `client` getter |
| **Estado** | Solo `init()` se llama en `main.dart`. No se usa el cliente para nada más |

### 8.10 `validation_service.dart`

| Atributo | Valor |
|---|---|
| **Responsabilidad** | Validar email y nombre |
| **Métodos** | `validateEmail()`, `validateName()` |
| **Uso** | No se usa desde ninguna screen directamente (solo referenciado en examples) |

---

## 9. Providers / Controllers / Bloc / Riverpod

**NO EXISTEN**. El frontend no tiene:
- ❌ Providers (Provider/Riverpod)
- ❌ BLoCs
- ❌ Controllers de estado
- ❌ ChangeNotifiers
- ❌ Cubits

El estado se maneja exclusivamente con `StatefulWidget.setState()`.

---

## 10. Navegación Detallada

### 10.1 Mapa de Rutas

```text
LoginScreen                           ← entry point (MaterialApp.home)
  ├── (/home) HomeScreen(usuario)
  │     ├── (/gestion-usuarios) GestionUsuariosScreen
  │     │     └── DetalleUsuarioScreen
  │     ├── (/monitoreo) MonitoreoScreen
  │     │     └── SeguimientoUnidadScreen
  │     ├── (/reportes-admin) ReportesAdminScreen
  │     │     └── _DetalleReporteScreen
  │     ├── (/reportes) ReportesScreen
  │     │     ├── MapaScreen → NuevoReporteScreen
  │     ├── (/perfil) PerfilScreen
  │     ├── (/estadisticas-usuarios) EstadisticasUsuariosScreen
  │     ├── (/estadisticas-rutas) EstadisticasRutasScreen
  │     ├── (/estadisticas-residuos) EstadisticasResiduosScreen
  │     └── (/estadisticas-alertas) EstadisticasAlertasScreen
  │
  └── LoginScreen (al cerrar sesión)
```

### 10.2 Control de Acceso por Rol

| Pantalla | Admin | Municipalidad | Usuario | Ciudadano |
|---|---|---|---|---|
| HomeScreen | ✅ | ✅ | ✅ | ✅ |
| GestionUsuariosScreen | ✅ | ❌ | ❌ | ❌ |
| MonitoreoScreen | ✅ | ✅ | ❌ | ❌ |
| ReportesAdminScreen | ✅ | ✅ | ❌ | ❌ |
| ReportesScreen | ❌ | ❌ | ✅ | ✅ |
| PerfilScreen | ✅ | ✅ | ✅ | ✅ |
| Estadísticas* | ✅ | ✅ | ❌ | ❌ |

### 10.3 Protección

- No hay `MaterialApp.routes` ni `onGenerateRoute`
- No hay guardias centralizados (solo `WidgetSegunRol` condicional)
- `GestionUsuariosScreen` bloquea web mostrando pantalla "Solo móvil"

---

## 11. Integración con Backend

### 11.1 Endpoints Utilizados por Servicio

| Endpoint | Método | Servicio | Pantalla que lo consume | Modelo | Estado |
|---|---|---|---|---|---|
| `/api/auth/signup` | POST | `auth_service` | `LoginScreen` (RegistroScreen inline) | `PerfilUsuarioModel` | ✅ Real |
| `/api/auth/login` | POST | `auth_service` | `LoginScreen` | `PerfilUsuarioModel` + accessToken | ✅ Real |
| `/api/auth/me` | GET | `auth_service` | No se usa desde UI (solo `obtenerPerfil()`) | `PerfilUsuarioModel` | ✅ Real |
| `/api/auth/logout` | POST | `auth_service` | `HomeScreen` (logout) | — | ✅ Real |
| `/api/users/$id` | PATCH | `auth_service` | `PerfilScreen` (actualizar perfil) | `PerfilUsuarioModel` | ✅ Real |
| `/api/users/$id/password` | PATCH | `auth_service` | `PerfilScreen` (cambiar password) | — | ⚠️ **Ruta incorrecta**. Backend usa `PATCH /api/auth/me/password` |
| `/api/usuarios` | GET | `user_management_service` | `GestionUsuariosScreen` | `PerfilUsuarioModel` (convertido) | ✅ Real |
| `/api/usuarios/$id` | GET | `user_management_service` | No usado desde UI | `PerfilUsuarioModel` | ✅ Real |
| `/api/usuarios/$id` | PATCH | `user_management_service` | No usado desde UI | `PerfilUsuarioModel` | ✅ Real |
| `/api/usuarios/$id/disable` | PATCH | `user_management_service` | `GestionUsuariosScreen` | `PerfilUsuarioModel` | ✅ Real |
| `/api/usuarios/$id/enable` | PATCH | `user_management_service` | `GestionUsuariosScreen` | `PerfilUsuarioModel` | ✅ Real |
| `/api/reportes/distritos` | GET | `reporte_service` | `NuevoReporteScreen` | List<String> | ✅ Real |
| `/api/reportes` | GET | `reporte_service` | ❌ **No usado** (reportes_screen usa mock) | `ReporteModel` (v2) | ❌ No consumido |
| `/api/reportes/$id` | GET | `reporte_service` | ❌ **No usado** | `ReporteModel` (v2) | ❌ No consumido |
| `/api/reportes` | POST | `reporte_service` | `NuevoReporteScreen` | `ReporteModel` (v2) | ⚠️ **Parcial** (no envía foto real, solo path) |
| `/api/reportes/$id/estado` | PATCH | `reporte_service` | ❌ **No usado** (reportes_admin_screen usa mock) | `ReporteModel` (v2) | ❌ No consumido |
| `/api/unidades` | GET | `unidad_service` | ❌ **No usado** (monitoreo usa mock) | `UnidadModel` | ❌ No consumido |
| `/api/unidades/$id` | GET | `unidad_service` | ❌ **No usado** | `UnidadModel` | ❌ No consumido |
| `/api/unidades` | POST | `unidad_service` | ❌ **No usado** | `UnidadModel` | ❌ No consumido |
| `/api/unidades/$id` | PATCH | `unidad_service` | ❌ **No usado** | `UnidadModel` | ❌ No consumido |
| `/api/unidades/$id/estado` | PATCH | `unidad_service` | ❌ **No usado** | `UnidadModel` | ❌ No consumido |
| `/api/unidades/$id/ubicacion` | POST | `unidad_service` | ❌ **No usado** | `UbicacionModel` | ❌ No consumido |
| `/api/unidades/$id/ubicacion` | GET | `unidad_service` | ❌ **No usado** | `UbicacionModel` | ❌ No consumido |
| `/api/unidades/$id/historial` | GET | `unidad_service` | ❌ **No usado** | `UbicacionModel`[] | ❌ No consumido |
| `/api/estadisticas/usuarios` | GET | `estadisticas_service` | `HomeScreen` (KPI usuarios) | `EstadisticasUsuariosModel` | ✅ Real |
| `/api/estadisticas/rutas` | GET | `estadisticas_service` | `HomeScreen` (KPI rutas) | `EstadisticasRutasModel` | ✅ Real |
| `/api/estadisticas/residuos` | GET | `estadisticas_service` | `HomeScreen` (KPI residuos) | `EstadisticasResiduosModel` | ✅ Real |

### 11.2 Endpoints NO Consumidos

| Endpoint | Servicio | ¿Por qué no se usa? |
|---|---|---|
| `GET /api/reportes` | reporte_service | ReportesScreen usa mock local |
| `GET /api/reportes/$id` | reporte_service | No hay pantalla de detalle individual |
| `PATCH /api/reportes/$id/estado` | reporte_service | ReportesAdminScreen usa mock local |
| `GET /api/unidades` | unidad_service | MonitoreoScreen usa mock hardcodeado |
| `GET /api/unidades/$id` | unidad_service | No implementado en UI |
| `POST /api/unidades` | unidad_service | No hay UI para crear unidades |
| `PATCH /api/unidades/$id` | unidad_service | No implementado en UI |
| `PATCH /api/unidades/$id/estado` | unidad_service | No implementado en UI |
| `POST /api/unidades/$id/ubicacion` | unidad_service | No hay envío GPS real |
| `GET /api/unidades/$id/ubicacion` | unidad_service | No implementado en UI |
| `GET /api/unidades/$id/historial` | unidad_service | No implementado en UI |
| `GET /api/roles` | ❌ No hay servicio | No implementado |
| `GET /api/zonas` | ❌ No hay servicio | No implementado |
| `GET /api/rutas` | ❌ No hay servicio | No implementado |
| `GET /api/rutas/:id` | ❌ No hay servicio | No implementado |
| `GET /api/recolecciones` | ❌ No hay servicio | No implementado |
| `POST /api/recolecciones` | ❌ No hay servicio | No implementado |

---

## 12. Firebase

### 12.1 ¿Qué se usa?

| Componente | Estado | Uso |
|---|---|---|
| `firebase_core` | ✅ Inicializado | `main.dart` línea 15-18 |
| `firebase_messaging` | ✅ Inicializado | Solo para obtener FCM token |
| FCM Token | ✅ Obtenido | `FirebaseMessaging.instance.getToken()` - solo se imprime en consola |
| Permisos notificación | ✅ Solicitados | `requestPermission(alert, badge, sound)` |
| **Firebase Auth** | ❌ NO usado | No se usa para autenticación |
| **Firebase Storage** | ❌ NO usado | |
| **Firebase Analytics** | ❌ NO usado | |
| **Firebase Crashlytics** | ❌ NO usado | |
| **Firestore** | ❌ NO usado | |

### 12.2 Proyecto Firebase

```
Project ID: residuos-fcmtoken-1a317
Plataformas: Android, iOS, Windows
```

**Configuración**: `firebase.json` → `lib/firebase_options.dart`

---

## 13. Supabase

### 13.1 ¿Qué se usa?

| Componente | Estado | Uso |
|---|---|---|
| Inicialización | ✅ `SupabaseService.init()` en main.dart | Cliente creado |
| **Tablas** | ❌ NO consultado | El cliente nunca ejecuta `.from()` ni `.select()` |
| **Auth** | ❌ NO usado | Backend maneja su propia auth JWT |
| **Storage** | ❌ NO usado | |
| **RPC** | ❌ NO usado | |
| **Funciones** | ❌ NO usado | |

### 13.2 URLs

```
URL:     https://example.invalid
Anon Key: VALOR_LOCAL
```

### 13.3 Conclusión

Supabase está inicializado pero **no se utiliza para nada** en el frontend. El backend Express se comunica con Supabase directamente usando Service Role Key.

---

## 14. Widgets

### 14.1 Widgets Globales

| Widget | Archivo | Propósito | Usado en |
|---|---|---|---|
| `CustomButton` | `widgets/custom_button.dart` | Botón animado con gradiente + loading | `LoginScreen` (formulario login) |
| `CustomTextField` | `widgets/custom_textfield.dart` | TextField glassmorphism con glow animado | `LoginScreen` (email, password) |
| `WidgetSegunRol` | `widgets/common/widget_segun_rol.dart` | Muestra contenido condicional según rol (FutureBuilder) | No usado desde screens (widget standalone) |
| `WidgetsAdmin` | `widgets/roles/widgets_admin.dart` | Panel admin, botones gestión, tarjetas | No usado desde screens |
| `WidgetsUsuario` | `widgets/roles/widgets_usuario.dart` | Panel usuario, botón reportar, tarjetas | `login_screen.dart`? No detectado |

### 14.2 Widgets Inline (definidos dentro de screens)

| Widget | Screen | Propósito |
|---|---|---|
| `_EstadisticaHome` | `home_screen.dart` | Modelo para KPIs del dashboard |
| `_MenuInfoSheet` | `login_screen.dart` | Bottom sheet información |
| `RegistroScreen` | `login_screen.dart` | Formulario de registro inline |
| `_DialogConfirmacion` | `gestion_usuarios_screen.dart` | Confirmación habilitar/deshabilitar |
| `_TarjetaUsuario` | `gestion_usuarios_screen.dart` | Tarjeta usuario en lista |
| `_TarjetaUsuarioGrid` | `gestion_usuarios_screen.dart` | Tarjeta usuario en grid |
| `_BotonDeshabilitar` | `gestion_usuarios_screen.dart` | Botón animado deshabilitar |
| `_BotonHabilitar` | `gestion_usuarios_screen.dart` | Botón animado habilitar |
| `_DetalleReporteScreen` | `reportes_admin_screen.dart` | Detalle reporte admin |
| `_DatoCirculo`, `_DatoBarra` | `estadisticas_usuarios_screen.dart` | Datos para gráficos |
| `_PintorTorta`, `_PintorBarras` | `estadisticas_usuarios_screen.dart` | CustomPainters gráficos |
| `_Dato`, `_PintorTorta3D`, `_PintorBarrasGradiente` | `estadisticas_residuos_screen.dart` | CustomPainters residuos |
| `_Alerta`, `_PintorRadar`, `_PintorBurbuja` | `estadisticas_alertas_screen.dart` | CustomPainters alertas |

### 14.3 `AnimatedBackground`

Referenciado en `login_screen.dart` y `home_screen.dart` pero **no está definido en ningún archivo** del proyecto. Posiblemente de una dependencia externa o archivo faltante.

---

## 15. Pendientes

### 15.1 Pantallas con Mock Data (No conectadas a backend)

| Pantalla | Datos mockeados | Servicio ignorado |
|---|---|---|
| `ReportesScreen` | 3 reportes hardcodeados | `ReporteService` no usado |
| `ReportesAdminScreen` | 5 reportes hardcodeados | `ReporteService` no usado |
| `MonitoreoScreen` | 3 unidades hardcodeadas | `UnidadService` no usado |
| `SeguimientoUnidadScreen` | Rutas simuladas (Timer + interpolación) | `UnidadService` no usado |
| `EstadisticasUsuariosScreen` | Gráficos con datos hardcodeados | `EstadisticasService` no usado |
| `EstadisticasRutasScreen` | 5 rutas hardcodeadas | `EstadisticasService` no usado |
| `EstadisticasResiduosScreen` | Gráficos con datos hardcodeados | `EstadisticasService` no usado |
| `EstadisticasAlertasScreen` | 7 alertas hardcodeadas | `EstadisticasService` no usado |

### 15.2 TODO en Código

- `unidad_recoleccion.dart` línea 28: `// TODO: reemplaza 'puntosRuta' por las coordenadas reales de cada ruta`
- `home_screen.dart` línea 196: `_irMapa() => _snack('🗺️ Mapa — Próximamente', Colors.blue)`
- `home_screen.dart` línea 199: `_irSeguimiento() => _snack('🚛 Seguimiento — Próximamente', Colors.red)`
- `home_screen.dart` línea 269: `_navegarDesdeSidebar('ajustes') => _snack('⚙️ Ajustes — Próximamente', Colors.grey)`
- `perfil_screen.dart` línea 261: `_snack('📷 Cámara — Próximamente', ...)`
- `perfil_screen.dart` línea 271: `_snack('🖼️ Galería — Próximamente', ...)`
- `perfil_screen.dart` línea 797: `_snack('🔔 Notificaciones — Próximamente', ...)`
- `perfil_screen.dart` línea 803: `_snack('🔐 Privacidad — Próximamente', ...)`

### 15.3 Funcionalidades No Implementadas

| Funcionalidad | Estado |
|---|---|
| Subida real de foto a reportes | ❌ Solo envía path local |
| Navegación con rutas (`MaterialApp.routes`) | ❌ No existe |
| Persistencia de token segura (FlutterSecureStorage) | ❌ Usa SharedPreferences |
| Refresh token automático | ❌ `CryptoService.shouldRefreshToken()` existe pero no se usa |
| Mapas en detalle de reporte | ❌ `MapaScreen` no muestra reportes existentes |
| Edición de usuarios (nombre, teléfono, etc.) | ❌ `GestionUsuariosScreen` no tiene formulario de edición |
| Creación de unidades desde UI | ❌ No hay formulario |
| Registro de recolecciones | ❌ No hay pantalla ni servicio |
| Roles/Zonas/Rutas maestros | ❌ No hay pantallas |

### 15.4 Código Comentado

- `main.dart` líneas varias (comentarios de debug sobre FCM y Supabase)
- `home_screen.dart` líneas 60-61: comentarios sobre estadísticas reales vs mock

---

## 16. Problemas Arquitectónicos

### 16.1 Sin Gestión de Estado

| Problema | Impacto |
|---|---|
| No hay estado compartido entre pantallas | Cada screen debe recibir datos por constructor (`HomeScreen(usuario)`) |
| No hay reactividad | Si un servicio modifica datos, las pantallas no se actualizan automáticamente |
| No hay separación UI/lógica | Llamadas HTTP y lógica de negocio mezcladas con widgets |
| No testeable | No se pueden probar servicios sin widget tree |

### 16.2 Duplicación de Código

| Archivo duplicado | Original | Líneas duplicadas |
|---|---|---|
| `utils/guardia_roles.dart` | `widgets/roles/widgets_usuario.dart` | **218 líneas idénticas** |
| `models/reporte_model.dart` | `services/reporte_service.dart` (modelo inline) | Modelo ReporteModel duplicado |
| `auth_service._mapToUser()` | `user_management_service._mapToUser()` | ~25 líneas casi idénticas |

### 16.3 Acoplamiento Fuerte

- Servicios instanciados directamente: `final _authService = AuthService()`
- No hay interfaces abstractas (no se puede mockear)
- `ApiClient` es estático (no se puede reemplazar para testing)

### 16.4 Inconsistencias con Backend

| Frontend llama | Backend espera | Problema |
|---|---|---|
| `PATCH /api/users/$id/password` | `PATCH /api/auth/me/password` | ❌ Ruta incorrecta |
| `POST /api/auth/signup` envía `primer_apellido`, `segundo_apellido` | Backend espera `nombre` (solo 1 campo) | ⚠️ Backend `signup()` solo usa `nombre`, no apellidos separados |
| Login espera `accessToken` en respuesta | Backend devuelve `accessToken` | ✅ Correcto |
| `auth_service.registrar()` espera `accessToken` en respuesta de signup | Backend signup **NO devuelve accessToken** (solo `user`) | ❌ `registrar()` espera token que no llega |
| `PATCH /api/usuarios/$id/disable` envía `body: {}` | Backend espera `{ id_usuario }` en params | ✅ Backend usa `req.params.id`, correcto |

### 16.5 Seguridad

| Problema | Archivo | Severidad |
|---|---|---|
| JWT_SECRET hardcodeado | `crypto_service.dart` línea 8 | 🔴 **CRÍTICO** - Mismo valor público que backend |
| Token en SharedPreferences | `api_client.dart` | 🟡 La token se guarda en texto plano |
| Contraseñas de prueba hardcodeadas | `login_screen.dart` líneas 791-814 | 🟡 `usuario@example.invalid / VALOR_LOCAL etc. |
| Supabase Anon Key expuesta | `supabase_service.dart` línea 7 | 🟢 Es pública por diseño |

### 16.6 Navegación

| Problema | Impacto |
|---|---|
| Sin rutas definidas | No hay deep linking, no hay URL schemes |
| Sin guardias centralizados | Cada pantalla implementa su propio control de acceso |
| `Navigator.push()` directo | Difícil de mockear en tests |
| Sin back button handling | No hay manejo de botón atrás del SO |

### 16.7 Otros

| Problema | Detalle |
|---|---|
| `GestionUsuariosScreen` bloquea web | Muestra pantalla "Solo móvil", no hay alternativa web |
| `AnimatedBackground` no definido | Referenciado en login y home pero no existe en el proyecto |
| `examples_authentication.dart` usa métodos inexistentes | `signup()` devuelve `Future<dynamic>` no `Future<(..., String?)>` |
| `login_screen.dart` `typedef UserModel = PerfilUsuarioModel` | Shadow del nombre `UsuarioModel` que ya existe en models |
| `mime` package en pubspec no usado | Dependencia innecesaria |
| `flutter_animate` package no usado directamente | Dependencia innecesaria |
| `cupertino_icons` package no usado | Dependencia innecesaria |

---

## 17. Inventario Final

### 17.1 Screens (16)

| # | Archivo | Clase | Líneas | Estado |
|---|---|---|---|---|
| 1 | `login_screen.dart` | `LoginScreen` + `RegistroScreen` | 1843 | Completo (real) |
| 2 | `home_screen.dart` | `HomeScreen` | 1297 | Completo (parcialmente real) |
| 3 | `gestion_usuarios_screen.dart` | `GestionUsuariosScreen` | 1294 | Completo (real) |
| 4 | `detalle_usuario_screen.dart` | `DetalleUsuarioScreen` | 581 | Completo |
| 5 | `reportes_screen.dart` | `ReportesScreen` | 329 | Mock |
| 6 | `reportes_admin_screen.dart` | `ReportesAdminScreen` + `_DetalleReporteScreen` | 928 | Mock |
| 7 | `mapa_screen.dart` | `MapaScreen` | 336 | Completo |
| 8 | `Nuevo_reporte_screen.dart` | `NuevoReporteScreen` | 467 | Parcial |
| 9 | `perfil_screen.dart` | `PerfilScreen` | 981 | Completo |
| 10 | `monitoreo_screen.dart` | `MonitoreoScreen` | 191 | Mock |
| 11 | `seguimiento_unidad_screen.dart` | `SeguimientoUnidadScreen` | 243 | Mock |
| 12 | `unidad_recoleccion.dart` | `UnidadRecoleccion` (model) | 72 | Mock |
| 13 | `estadisticas_usuarios_screen.dart` | `EstadisticasUsuariosScreen` | 339 | Mock |
| 14 | `estadisticas_rutas_screen.dart` | `EstadisticasRutasScreen` | 188 | Mock |
| 15 | `estadisticas_residuos_screen.dart` | `EstadisticasResiduosScreen` | 292 | Mock |
| 16 | `estadisticas_alertas_screen.dart` | `EstadisticasAlertasScreen` | 322 | Mock |

### 17.2 Servicios (10)

| # | Archivo | Clase/Estilo | Métodos | Estado |
|---|---|---|---|---|
| 1 | `api_client.dart` | `ApiClient` (static) | 5 HTTP + 2 token | ✅ Operativo |
| 2 | `auth_service.dart` | `AuthService` | 11 | ✅ Operativo |
| 3 | `user_management_service.dart` | `UserManagementService` | 5 | ✅ Operativo |
| 4 | `reporte_service.dart` | `ReporteService` | 5 | ✅ Operativo (parcialmente usado) |
| 5 | `unidad_service.dart` | `UnidadService` | 8 | ❌ No usado por UI |
| 6 | `estadisticas_service.dart` | `EstadisticasService` | 5 | ✅ Operativo (solo desde HomeScreen) |
| 7 | `location_service.dart` | `LocationService` | 5 | ✅ Operativo |
| 8 | `crypto_service.dart` | `CryptoService` (static) | 11 | ❌ No usado por UI |
| 9 | `supabase_service.dart` | `SupabaseService` (static) | 2 | ❌ Solo init |
| 10 | `validation_service.dart` | `ValidationService` (static) | 2 | ❌ No usado por UI |

### 17.3 Modelos (8 clases en 2 archivos + 5 inline en services)

| # | Clase | Archivo |
|---|---|---|
| 1 | `RolModel` | `models/user_models.dart` |
| 2 | `ZonaModel` | `models/user_models.dart` |
| 3 | `UsuarioModel` | `models/user_models.dart` |
| 4 | `PerfilUsuarioModel` | `models/user_models.dart` |
| 5 | `ReporteModel` (v1) | `models/reporte_model.dart` |
| 6 | `ReporteModel` (v2) | `services/reporte_service.dart` (inline) |
| 7 | `UnidadModel` | `services/unidad_service.dart` (inline) |
| 8 | `UbicacionModel` | `services/unidad_service.dart` (inline) |
| 9 | `EstadisticasUsuariosModel` | `services/estadisticas_service.dart` (inline) |
| 10 | `EstadisticasRutasModel` | `services/estadisticas_service.dart` (inline) |
| 11 | `EstadisticasResiduosModel` | `services/estadisticas_service.dart` (inline) |
| 12 | `ReporteException` | `models/reporte_model.dart` |
| 13 | `UnidadRecoleccion` | `screens/unidad_recoleccion.dart` |

### 17.4 Widgets Globales (5)

| # | Widget | Archivo |
|---|---|---|
| 1 | `CustomButton` | `widgets/custom_button.dart` |
| 2 | `CustomTextField` | `widgets/custom_textfield.dart` |
| 3 | `WidgetSegunRol` | `widgets/common/widget_segun_rol.dart` |
| 4 | `WidgetsAdmin` (static) | `widgets/roles/widgets_admin.dart` |
| 5 | `WidgetsUsuario` (static) | `widgets/roles/widgets_usuario.dart` |

### 17.5 Utilidades (1 + 1 duplicado)

| # | Archivo | Propósito |
|---|---|---|
| 1 | `utils/guardia_roles.dart` | ❌ DUPLICADO de `widgets/roles/widgets_usuario.dart` |
| 2 | `core/exceptions.dart` | Jerarquía de excepciones |

### 17.6 Configuración

| # | Archivo | Propósito |
|---|---|---|
| 1 | `config/api_config.dart` | URL base del backend |
| 2 | `firebase_options.dart` | Config Firebase (generado) |
| 3 | `firebase.json` | Config FlutterFire CLI |

### 17.7 Assets

No hay directorio `assets/`. No hay imágenes, fuentes locales ni archivos estáticos.

### 17.8 Entry Point

| Archivo | main.dart |
|---|---|
| **Inicialización** | 1. Firebase.initializeApp() 2. FirebaseMessaging.getToken() 3. SupabaseService.init() 4. SystemChrome.setPreferredOrientations() |
| **App** | `UnsaacApp` (MaterialApp, tema oscuro morado, Poppins, home: LoginScreen) |
| **Tema** | `brightness: dark`, seedColor `#6B21A8`, primary `#9333EA`, surface `#1A1A2E`, background `#0D0D1A` |

---

## Resumen de Estado General

| Dimensión | Evaluación |
|---|---|
| **Arquitectura** | ❌ Sin patrón. StatefulWidget + setState() en todas partes |
| **Estado** | ❌ No hay estado global. Datos se pasan por constructor |
| **Backend conectado** | ⚠️ Parcial. 7 endpoints reales de ~30. El resto son mocks |
| **Servicios no utilizados** | ❌ `UnidadService` (0/8 métodos usados), `reporte_service` (1/5 usado) |
| **Pantallas completas** | 6/16 (Login, Home, GestionUsuarios, DetalleUsuario, Mapa, Perfil) |
| **Pantallas mock** | 8/16 (Reportes, ReportesAdmin, Monitoreo, Seguimiento, 4 estadísticas) |
| **Pantallas parciales** | 1/16 (NuevoReporte - no sube foto real) |
| **Código duplicado** | 218 líneas idénticas (guardia_roles = widgets_usuario) |
| **Dependencias innecesarias** | `mime`, `flutter_animate`, `cupertino_icons` |
| **Testing** | ❌ Solo `test/widget_test.dart` genérico. Sin tests unitarios |
| **Seguridad** | 🔴 JWT_SECRET hardcodeado, token en SharedPreferences |
| **Escalabilidad** | ❌ Baja. Sin estado, sin DI, sin rutas, sin tests |

---

> **Documentación generada el 21 de julio de 2026**. Basada exclusivamente en código fuente Flutter (40+ archivos, ~14,000 líneas).