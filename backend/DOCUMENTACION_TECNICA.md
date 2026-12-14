# Documentación Técnica del Backend — Sistema de Gestión de Residuos UNSAAC

---

## Índice

0. [Resumen Ejecutivo Técnico](#0-resumen-ejecutivo-técnico)
1. [Resumen del Proyecto](#1-resumen-del-proyecto)
2. [Arquitectura](#2-arquitectura)
3. [Estructura de Carpetas](#3-estructura-de-carpetas)
4. [Todas las Rutas](#4-todas-las-rutas)
5. [Flujo de Autenticación](#5-flujo-de-autenticación)
6. [Base de Datos](#6-base-de-datos)
7. [Services](#7-services)
8. [Controllers](#8-controllers)
9. [Middlewares](#9-middlewares)
10. [Seguridad](#10-seguridad)
11. [Flujo Completo de una Petición](#11-flujo-completo-de-una-petición)
12. [Problemas Encontrados](#12-problemas-encontrados)
13. [Recomendaciones](#13-recomendaciones)
14. [Glosario](#14-glosario)
15. [Anexo A. Variables de Entorno](#anexo-a-variables-de-entorno)
16. [Anexo B. Dependencias del Proyecto](#anexo-b-dependencias-del-proyecto)
17. [Anexo C. Códigos HTTP utilizados](#anexo-c-códigos-http-utilizados)
18. [Anexo D. Códigos de Error](#anexo-d-códigos-de-error)
19. [Anexo E. Convenciones del Proyecto](#anexo-e-convenciones-del-proyecto)
20. [Anexo F. Resumen Arquitectónico](#anexo-f-resumen-arquitectónico)


## 0. Resumen Ejecutivo Técnico

### Métricas del Backend

| Métrica | Valor |
|---|---|
| Total de endpoints activos | 29 |
| Endpoints públicos | 7 |
| Endpoints protegidos (requieren autenticación o rol Admin) | 22 |
| Controllers | 6 |
| Services | 6 |
| Middlewares | 4 archivos con 6 funciones exportadas |
| Archivos de rutas | 6 archivos funcionales + 1 archivo muerto (`routes.txt`) |
| Utilidades (Utils) | 4 archivos |
| Archivos de configuración | 2 archivos (`env.js`, `supabase.js`) |
| Total de tablas de base de datos | 12 |
| Variables de entorno requeridas | 6 (`SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `JWT_SECRET`, `PORT`, `JWT_ACCESS_EXPIRES_IN`, `JWT_REFRESH_EXPIRES_IN`) |
| Dependencias de producción | 10 |
| Dependencias de desarrollo | 0 |
| Punto de entrada del backend | `src/index.js` |
| Arquitectura utilizada | Capas: Routes → Middleware → Controller → Service → Supabase |
| Framework HTTP | Express 4.21.x |
| Base de datos | Supabase (PostgreSQL) |

> **Nota sobre el total de endpoints**: Se contabilizan 29 endpoints funcionales. Excluye 2 rutas huérfanas (`PATCH /me` y `PATCH /me/avatar` que fallarían en runtime) y 2 rutas legadas en `backend/index.js` (archivo no ejecutado). Incluye el endpoint `/health` y las rutas públicas de reportes.

### Resumen Ejecutivo

**Complejidad del backend**: El backend presenta una complejidad media-alta, con 29 endpoints funcionales distribuidos en 6 dominios (autenticación, datos maestros, reportes ciudadanos, unidades/monitoreo, recolecciones y estadísticas). La base de datos cuenta con 12 tablas que abarcan desde autenticación hasta operaciones de recolección de residuos, con relaciones complejas entre tablas legado y modernas.

**Nivel de modularidad**: Alto. El código está organizado en capas claramente separadas: rutas, middleware, controladores, servicios, configuración y utilidades. Cada capa tiene una responsabilidad única y bien definida. Los archivos son cohesivos y con acoplamiento controlado. La modularidad permite modificar una capa sin afectar significativamente a las demás.

**Nivel de separación de responsabilidades**: Alto. La separación Controller → Service → Database es consistente en todos los módulos. Los controllers solo orquestan peticiones y respuestas. Los services contienen toda la lógica de negocio y validaciones. La capa de persistencia está encapsulada en `config/supabase.js` mediante un singleton. Sin embargo, existe una excepción notable: dos rutas huérfanas en `auth.routes.js` que referencian funciones inexistentes en el controller, lo que rompe esta separación.

**Calidad de la arquitectura**: Buena, con aspectos mejorables. La arquitectura por capas es la correcta para un proyecto de este tamaño. El manejo de errores es robusto, con un errorHandler que clasifica correctamente los errores por código y status HTTP. Las respuestas siguen un formato estandarizado (`{ success, data }` / `{ success: false, error: { code, message } }`). Puntos débiles: archivos muertos que generan confusión, código legado no migrado, y falta de documentación actualizada sobre la base de datos.

**Escalabilidad**: Media. La arquitectura es escalable horizontalmente (stateless gracias a JWT), pero existen cuellos de botella potenciales: el problema N+1 en `listUnidades()` que degradará el rendimiento con muchas unidades, el rate limiting general único de 100 req/min que no diferencia entre tipos de endpoint, y la falta de caché. Para escalar a decenas de miles de usuarios serían necesarias optimizaciones.

**Principales fortalezas**:
- Arquitectura por capas limpia y consistente.
- Autenticación JWT completa con refresh tokens, hash de contraseñas (bcrypt) y auditoría de login.
- Formato de respuesta estandarizado en toda la API.
- Manejo de errores centralizado con códigos de error específicos.
- Validaciones de negocio robustas en los services (contraseñas, coordenadas, estados de reporte, tipos de residuo).
- Documentación operativa (`README.md`) actualizada y detallada.

**Principales debilidades**:
- Presencia de código muerto y legado (`backend/index.js`, `routes.txt`, `database/README.md` con claves expuestas).
- Dos rutas huérfanas que generarán error 500 si se invocan.
- Tripe inconsistencia en la definición de roles (código, BD, validaciones).
- Dos sistemas de usuarios paralelos (`users` y `usuarios`) sin una estrategia clara de migración.
- Documentación de base de datos (`schemata.txt`) incompleta (faltan 4 tablas).
- Sin rotación de refresh tokens, lo que aumenta la ventana de exposición ante compromisos.
- JWT_SECRET con fallback hardcodeado a un valor público.

**Nivel de mantenibilidad**: Medio-alto. El código está bien estructurado y sigue convenciones consistentes (nombres descriptivos, separación de capas, manejo de errores centralizado). La mantenibilidad se ve afectada negativamente por el código muerto, los archivos legados no documentados y la falta de unificación entre los dos sistemas de usuarios. Un desarrollador nuevo puede comprender la arquitectura en pocas horas, pero necesitará tiempo adicional para entender las inconsistencias históricas del proyecto.


## 1. Resumen del Proyecto

### ¿Qué hace el backend?

El backend del **Sistema de Gestión de Residuos UNSAAC** es una API REST que proporciona servicios para la gestión integral de residuos urbanos. Sus funcionalidades principales son:

- **Autenticación y gestión de usuarios**: registro, inicio de sesión, JWT, refresh tokens, cambio de contraseña y perfil.
- **Gestión de usuarios del sistema**: CRUD de usuarios tradicionales (tabla `usuarios`) y cuentas de autenticación (tabla `users`).
- **Gestión de rutas de recolección**: consulta de rutas, puntos geográficos y horarios.
- **Monitoreo de unidades (camiones)**: registro de posición GPS en tiempo real, historial de ubicaciones.
- **Registro de recolecciones**: ingreso de residuos recolectados por tipo y peso.
- **Reportes ciudadanos**: creación y seguimiento de reportes de malos trabajos o incidentes, con carga de imágenes.
- **Estadísticas**: agregación de datos de usuarios, rutas y residuos para paneles de control.
- **Roles y permisos**: diferenciación entre administradores y usuarios estándar.

### Propósito

Servir como API central para una aplicación multiplataforma (Flutter + Web) que permite a la **Universidad Nacional de San Antonio Abad del Cusco (UNSAAC)** gestionar la recolección de residuos urbanos, monitorear flotas de camiones, recibir reportes ciudadanos y generar estadísticas operativas.

### Tecnologías

| Tecnología | Versión | Propósito |
|---|---|---|
| Node.js | >= 18.0.0 | Entorno de ejecución |
| Express | 4.21.x | Framework HTTP |
| Supabase | 2.49.x | Base de datos PostgreSQL + API REST |
| JSON Web Token | 9.0.x | Autenticación stateless |
| bcryptjs | 3.0.x | Hash de contraseñas |
| Multer | 1.4.x | Subida de archivos (imágenes) |
| Helmet | 8.0.x | Seguridad HTTP |
| express-rate-limit | 7.5.x | Rate limiting |
| CORS | 2.8.x | Control de acceso cruzado |
| dotenv | 16.4.x | Variables de entorno |

### Organización

El backend sigue una arquitectura por capas **Controller → Service → Database**:

```
Cliente (HTTP Request)
       │
       ▼
    Routes ───► Middleware ───► Controller ───► Service ───► Supabase (DB)
       │                                                     │
       ▼                                                     ▼
   Response ◄──────────────────────────────────────────── Data
```

---

## 2. Arquitectura

### Visión General

La arquitectura del backend está organizada en **6 capas principales** que separan responsabilidades de forma clara.

#### 1. Capa de Routes (Enrutamiento)

Archivos en `src/routes/`. Definen los endpoints HTTP y asocian cada uno con su respectivo controller. También aplican middleware a nivel de ruta.

Responsabilidades:
- Definir método HTTP y path.
- Vincular middlewares (autenticación, rate limiting, subida de archivos).
- Delegar la lógica al controller.

#### 2. Capa de Middleware

Archivos en `src/middleware/`. Se ejecutan antes del controller para:
- **Autenticación**: verificar JWT y extraer datos del usuario.
- **Autorización**: validar rol de administrador.
- **Rate limiting**: controlar frecuencia de peticiones.
- **Subida de archivos**: procesar imágenes con Multer.
- **Manejo de errores**: capturar y formatear errores.

#### 3. Capa de Controllers

Archivos en `src/controllers/`. Reciben la petición ya procesada por los middlewares y orquestan la lógica de negocio.

Responsabilidades:
- Extraer parámetros del request (body, params, query).
- Validar datos de entrada básicos.
- Llamar al service correspondiente.
- Formatear la respuesta usando funciones helper de `utils/response.js`.

#### 4. Capa de Services

Archivos en `src/services/`. Contienen la lógica de negocio pura.

Responsabilidades:
- Validaciones de negocio.
- Transformación de datos.
- Interacción con Supabase (lectura/escritura).
- Manejo de errores con códigos específicos.

#### 5. Capa de Configuración

Archivos en `src/config/`. Configuración centralizada del servidor y cliente de Supabase.

#### 6. Capa de Utilidades

Archivos en `src/utils/`. Funciones helper reutilizables:
- Generación y verificación de JWT.
- Hash de contraseñas con bcryptjs.
- Formateo de respuestas HTTP.
- Validaciones de datos.

### Flujo de una Petición HTTP

```
Cliente (App Flutter / Web / Postman)
       │
       │  POST /api/auth/login  { email, password }
       ▼
┌─────────────────────────────────────────────────────┐
│                    EXPRESS APP                       │
│                                                      │
│  1. Helmet (seguridad HTTP headers)                  │
│  2. CORS (control de origen cruzado)                 │
│  3. JSON Body Parser (parsea body a objeto)          │
│  4. General Rate Limiter (100 req/min)               │
│                                                      │
└─────────────────────────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────────────────┐
│                   ROUTES                             │
│  POST /api/auth/login → auth.routes.js               │
│    └── authLimiter (20 req/15min)                     │
│    └── authController.login                           │
└─────────────────────────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────────────────┐
│                 CONTROLLER                           │
│  auth.controller.login()                             │
│    1. Extrae email, password del body                │
│    2. Obtiene IP y User-Agent del request            │
│    3. Llama a authService.login()                    │
│    4. Formatea respuesta con formatUser()            │
│    5. Envía respuesta { success, data }              │
└─────────────────────────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────────────────┐
│                   SERVICE                            │
│  auth.service.login()                                │
│    1. Valida email y password                        │
│    2. Busca usuario por email en tabla users         │
│    3. Verifica si está activo                         │
│    4. Compara password con hash (bcrypt)             │
│    5. Si falla: registra intento en login_audit      │
│    6. Si ok: genera accessToken + refreshToken        │
│    7. Guarda refresh token en refresh_tokens (hashed)│
│    8. Actualiza ultimo_login en users                │
│    9. Registra intento exitoso en login_audit        │
│   10. Retorna { user, accessToken, refreshToken }    │
└─────────────────────────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────────────────┐
│                   SUPABASE (PostgreSQL)               │
│  Queries:                                            │
│    SELECT * FROM users WHERE email = ?               │
│    INSERT INTO refresh_tokens (user_id, ...)         │
│    UPDATE users SET ultimo_login = NOW()             │
│    INSERT INTO login_audit (...)                     │
└─────────────────────────────────────────────────────┘
       │
       ▼
┌─────────────────────────────────────────────────────┐
│                 RESPONSE                             │
│  HTTP 200                                            │
│  {                                                   │
│    success: true,                                    │
│    data: {                                           │
│      user: { id, email, nombre, rol, ... },          │
│      accessToken: "VALOR_LOCAL",                          │
│      refreshToken: "VALOR_LOCAL",                         │
│      expiresIn: 900                                  │
│    }                                                 │
│  }                                                   │
└─────────────────────────────────────────────────────┘
```

### Diagrama de Arquitectura General

```text
┌────────────────────────────────────────────────────────────────────┐
│                        EXPRESS APP (src/app.js)                    │
├────────────────────────────────────────────────────────────────────┤
│  Global Middleware Stack:                                          │
│  ┌─────────┐ ┌─────────┐ ┌──────────┐ ┌──────────────┐           │
│  │ Helmet  │→│  CORS   │→│  Parser  │→│ Rate Limiter │           │
│  └─────────┘ └─────────┘ └──────────┘ └──────────────┘           │
├────────────────────────────────────────────────────────────────────┤
│  Route Groups:                                                     │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │ /api/auth        → auth.routes.js     → auth.controller.js  │  │
│  │ /api/reportes    → reporte.routes.js  → reporte.controller  │  │
│  │ /api/unidades    → unidad.routes.js   → unidad.controller   │  │
│  │ /api/estadisticas→ estadisticas.routes → estadisticas.ctrl  │  │
│  │ /api/recolecciones→ recoleccion.routes → recoleccion.ctrl   │  │
│  │ /api             → data.routes.js      → data.controller.js │  │
│  └──────────────────────────────────────────────────────────────┘  │
├────────────────────────────────────────────────────────────────────┤
│  Error Handlers:                                                   │
│  ┌──────────────────────┐ ┌──────────────────────┐                │
│  │  notFoundHandler     │→│   errorHandler       │                │
│  │  (404 para rutas     │ │  (errores genéricos)  │                │
│  │   no definidas)      │ │                      │                │
│  └──────────────────────┘ └──────────────────────┘                │
└────────────────────────────────────────────────────────────────────┘
```

### Formato de Respuesta

Todas las respuestas siguen un formato estandarizado:

**Éxito:**
```json
{
  "success": true,
  "data": { ... }
}
```

**Error:**
```json
{
  "success": false,
  "error": {
    "code": "ERROR_CODE",
    "message": "Descripción del error."
  }
}
```

---

## 3. Estructura de Carpetas

```
backend/
├── index.js                       ← ❌ ARCHIVO LEGADO (NO USADO)
├── package.json                   ← Dependencias y scripts del proyecto
├── package-lock.json              ← Lockfile de npm
├── .env.example                   ← Plantilla de variables de entorno
├── .gitignore                     ← Exclusiones de Git
├── README.md                      ← Documentación operativa del backend
│
├── database/                      ← Scripts y documentación de base de datos
│   ├── schema.sql                 ← DDL completo con tablas, índices, RLS
│   ├── schemata.txt               ← Descripción de tablas y columnas
│   ├── README.md                  ← Documentación de base de datos
│   ├── migration_operaciones.sql  ← Migración: unidades, ubicaciones, recolecciones
│   └── migration_reportes.sql     ← Migración: tabla de reportes ciudadanos
│
├── scripts/
│   └── seed.js                    ← Script para crear usuario de prueba
│
├── uploads/
│   ├── .gitkeep                    ← Archivo placeholder
│   └── reportes/                  ← Almacenamiento de imágenes subidas
│
└── src/                           ← Código fuente principal
    ├── index.js                   ← Punto de entrada del servidor (ESM)
    ├── app.js                     ← Configuración y montaje de Express
    │
    ├── config/
    │   ├── env.js                 ← Configuración de variables de entorno
    │   └── supabase.js            ← Cliente singleton de Supabase
    │
    ├── controllers/
    │   ├── auth.controller.js     ← Lógica de autenticación (signup, login, refresh, etc.)
    │   ├── data.controller.js     ← CRUD de usuarios, roles, zonas, rutas
    │   ├── estadisticas.controller.js ← Estadísticas agregadas
    │   ├── recoleccion.controller.js  ← Registro de recolecciones
    │   ├── reporte.controller.js  ← Reportes ciudadanos
    │   └── unidad.controller.js   ← Unidades de recolección y monitoreo GPS
    │
    ├── middleware/
    │   ├── auth.middleware.js     ← Autenticación JWT y autorización por roles
    │   ├── error.middleware.js    ← Manejador global de errores y 404
    │   ├── rateLimiter.js         ← Limitadores de velocidad por endpoint
    │   └── upload.middleware.js   ← Configuración de Multer para imágenes
    │
    ├── routes/
    │   ├── auth.routes.js         ← Rutas de autenticación
    │   ├── data.routes.js         ← Rutas de datos maestros (usuarios, roles, zonas, rutas)
    │   ├── estadisticas.routes.js ← Rutas de estadísticas
    │   ├── recoleccion.routes.js  ← Rutas de recolecciones
    │   ├── reporte.routes.js      ← Rutas de reportes ciudadanos
    │   ├── routes.txt            ← ❌ ARCHIVO MUERTO (concatenación de rutas)
    │   └── unidad.routes.js      ← Rutas de unidades
    │
    ├── services/
    │   ├── auth.service.js        ← Lógica de negocio de autenticación
    │   ├── data.service.js        ← Lógica de negocio de datos maestros
    │   ├── estadisticas.service.js← Lógica de negocio de estadísticas
    │   ├── recoleccion.service.js ← Lógica de negocio de recolecciones
    │   ├── reporte.service.js     ← Lógica de negocio de reportes
    │   └── unidad.service.js     ← Lógica de negocio de unidades
    │
    └── utils/
        ├── jwt.js                 ← Generación, verificación y validación de JWT
        ├── password.js            ← Hash y verificación con bcryptjs
        ├── response.js            ← Formateo de respuestas HTTP y objetos
        └── reporte.validation.js  ← Validaciones específicas de reportes
```

### Descripción Detallada de Archivos

#### Raíz (`backend/`)

| Archivo | Rol |
|---|---|
| `index.js` | **Archivo legado en CommonJS**. Usa `require('dotenv').config()` y `require('express')`. Define dos endpoints directos: `GET /api/users` y `POST /api/users/disable`. No se utiliza porque `package.json` apunta a `src/index.js`. Su existencia es confusa y puede generar errores si alguien ejecuta `node index.js` pensando que ese es el entry point. |
| `package.json` | Declara el proyecto como **ES Module** (`"type": "module"`). Define scripts: `start` (`node src/index.js`), `dev` (`node --watch src/index.js`), `seed` (`node scripts/seed.js`). |
| `.env.example` | Plantilla con variables requeridas: `PORT`, `NODE_ENV`, `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `JWT_SECRET`, `JWT_ACCESS_EXPIRES_IN`, `JWT_REFRESH_EXPIRES_IN`, `CORS_ORIGIN`. |
| `README.md` | Documentación operativa con endpoints, ejemplos de uso y notas de migración. |

#### `src/config/`

| Archivo | Rol |
|---|---|
| `env.js` | Carga variables de entorno con `dotenv.config()`. Valida que existan `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY` y `JWT_SECRET` (solo emite warning si faltan, no detiene la ejecución). Exporta un objeto `config` con puerto, entorno, configuración de Supabase, JWT y CORS. |
| `supabase.js` | Implementa un **singleton** del cliente de Supabase usando `createClient()` con `@supabase/supabase-js`. Deshabilita auto-refresh de token y persistencia de sesión (no se necesita porque el backend usa su propia autenticación JWT). Usa la **service role key** para tener acceso administrativo total a la base de datos. |

#### `src/controllers/`

| Archivo | Rol |
|---|---|
| `auth.controller.js` | Maneja registro (`signup`), inicio de sesión (`login`), renovación de token (`refresh`), cierre de sesión (`logout`), perfil actual (`me`), actualización de perfil (`updateMe`) y cambio de contraseña (`changePassword`). |
| `data.controller.js` | CRUD sobre datos maestros: usuarios legado (`getUsuarios`, `getUsuario`, `updateUsuario`, `disableUsuario`, `enableUsuario`), roles, zonas, rutas con puntos y horarios, y cuentas de autenticación (`getAuthUsers`, `updateAuthUser`, `updateAuthUserStatus`). |
| `estadisticas.controller.js` | Tres endpoints que retornan estadísticas agregadas de usuarios, rutas y residuos. |
| `recoleccion.controller.js` | Creación y listado de registros de recolección de residuos. |
| `reporte.controller.js` | CRUD de reportes ciudadanos: listar, obtener por ID, crear (con foto), actualizar estado. Incluye endpoint para listar distritos válidos. |
| `unidad.controller.js` | Gestión de unidades de recolección: CRUD, activación/desactivación, registro de ubicación GPS, consulta de última ubicación e historial. |

#### `src/services/`

| Archivo | Rol |
|---|---|
| `auth.service.js` | Lógica de autenticación: validación de credenciales, hash de contraseñas, generación de tokens JWT, auditoría de intentos de login, persistencia de refresh tokens en BD. |
| `data.service.js` | Operaciones CRUD sobre tablas `usuarios`, `roles`, `zonas`, `rutas`, `ruta_puntos`, `horarios`, `users`. |
| `estadisticas.service.js` | Agregación de datos para estadísticas: cuenta usuarios por rol/zona/estado, rutas por zona, kg de residuos por tipo/mes, reportes por estado/distrito. |
| `recoleccion.service.js` | Creación y consulta de registros en tabla `recolecciones` con validación de tipo de residuo y peso. |
| `reporte.service.js` | CRUD de reportes en tabla `reportes_malos_trabajos` con validación de estados y transiciones. |
| `unidad.service.js` | CRUD de unidades en `unidades_recoleccion` y gestión de ubicaciones en `ubicaciones_unidad`. |

#### `src/middleware/`

| Archivo | Rol |
|---|---|
| `auth.middleware.js` | Tres funciones: `authenticate` (valida JWT y extrae usuario), `requireAdmin` (verifica rol Administrador), `optionalAuthenticate` (intenta autenticar sin bloquear). |
| `error.middleware.js` | Dos handlers: `notFoundHandler` (devuelve 404 para rutas no definidas), `errorHandler` (captura errores y los formatea según su código). |
| `rateLimiter.js` | Dos limitadores: `authLimiter` (20 peticiones por 15 minutos para endpoints de auth), `generalLimiter` (100 peticiones por minuto globales). |
| `upload.middleware.js` | Configura Multer con almacenamiento en `uploads/reportes/`. Filtra solo imágenes JPG, PNG, WEBP. Límite de 5 MB. Incluye `handleMulterError` para errores de subida. |

#### `src/routes/`

| Archivo | Rol |
|---|---|
| `auth.routes.js` | Define endpoints `/api/auth/*` con rate limiting y autenticación. |
| `data.routes.js` | Define endpoints de datos maestros, algunos públicos y otros protegidos con `requireAdmin`. |
| `estadisticas.routes.js` | Define endpoints de estadísticas, todos protegidos con `requireAdmin`. |
| `recoleccion.routes.js` | Define endpoints de recolecciones: POST (autenticado), GET (admin). |
| `reporte.routes.js` | Define endpoints de reportes: GET públicos, POST con autenticación opcional y subida de foto, PATCH protegido con admin. |
| `unidad.routes.js` | Define endpoints de unidades: GET con autenticación, POST/PATCH con admin. |
| `routes.txt` | **Archivo muerto**. Contiene la concatenación literal de todos los archivos de rutas en un solo documento. No es un archivo ejecutable ni de configuración. Parece ser un respaldo o exportación. |

---

## 4. Todas las Rutas

### Grupo: `/api/auth` (Autenticación)

| Método | Endpoint | Controller | Middleware | Service | Descripción | Respuesta Exitosa | Errores Posibles |
|---|---|---|---|---|---|---|---|
| POST | `/signup` | `authController.signup` | `authLimiter` | `authService.signup` | Registrar nuevo usuario | 201 `{ user }` | 400 EMAIL_EXISTS, 400 validation errors |
| POST | `/login` | `authController.login` | `authLimiter` | `authService.login` | Iniciar sesión | 200 `{ user, accessToken, refreshToken, expiresIn }` | 401 INVALID_CREDENTIALS, 403 USER_INACTIVE |
| POST | `/refresh` | `authController.refresh` | `authLimiter` | `authService.refreshAccessToken` | Renovar access token | 200 `{ accessToken, expiresIn }` | 401 TOKEN_INVALID, 403 TOKEN_EXPIRED, 401 REFRESH_FAILED |
| POST | `/logout` | `authController.logout` | `authenticate` | `authService.logout` | Cerrar sesión (revocar refresh token) | 200 mensaje | 401 token inválido |
| GET | `/me` | `authController.me` | `authenticate` | `authService.getCurrentUser` | Obtener perfil del usuario autenticado | 200 `{ user }` | 401 token inválido, 404 USER_NOT_FOUND |
| PATCH | `/me` | **❌ NO EXISTE** (`updateProfile`) | `authenticate` | — | **Ruta huérfana definida en routes pero no implementada en controller** | — | — |
| PATCH | `/me/password` | `authController.changePassword` | `authenticate` | `authService.changeCurrentUserPassword` | Cambiar contraseña | 200 mensaje | 400 INVALID_PASSWORD, 400 validation errors |
| PATCH | `/me/avatar` | **❌ NO EXISTE** (`updateAvatar`) | `authenticate` | — | **Ruta huérfana definida en routes pero no implementada en controller** | — | — |

### Grupo: `/api` (Datos Maestros)

| Método | Endpoint | Controller | Middleware | Service | Descripción | Respuesta Exitosa | Errores Posibles |
|---|---|---|---|---|---|---|---|
| GET | `/roles` | `dataController.getRoles` | — (público) | `dataService.listRoles` | Listar roles del sistema | 200 `{ roles }` | 500 |
| GET | `/zonas` | `dataController.getZonas` | — (público) | `dataService.listZonas` | Listar zonas geográficas | 200 `{ zonas }` | 500 |
| GET | `/rutas` | `dataController.getRutas` | — (público) | `dataService.listRutas` | Listar rutas de recolección | 200 `{ rutas }` | 500 |
| GET | `/rutas/:id` | `dataController.getRuta` | — (público) | `dataService.getRutaById` | Obtener detalle de ruta (puntos y horarios) | 200 ruta con puntos y horarios | 404 NOT_FOUND |
| GET | `/usuarios` | `dataController.getUsuarios` | `authenticate`, `requireAdmin` | `dataService.listUsuarios` | Listar usuarios legado | 200 `{ usuarios }` | 401, 403 |
| GET | `/usuarios/:id` | `dataController.getUsuario` | `authenticate`, `requireAdmin` | `dataService.getUsuarioById` | Obtener usuario legado por ID | 200 usuario | 401, 403, 404 |
| PATCH | `/usuarios/:id` | `dataController.updateUsuario` | `authenticate`, `requireAdmin` | `dataService.updateUsuario` | Actualizar campos editables de usuario legado | 200 usuario actualizado | 401, 403, 400 BAD_REQUEST, 404 |
| PATCH | `/usuarios/:id/disable` | `dataController.disableUsuario` | `authenticate`, `requireAdmin` | `dataService.updateUsuarioEstado` | Deshabilitar usuario legado | 200 usuario actualizado | 401, 403, 404 |
| PATCH | `/usuarios/:id/enable` | `dataController.enableUsuario` | `authenticate`, `requireAdmin` | `dataService.updateUsuarioEstado` | Habilitar usuario legado | 200 usuario actualizado | 401, 403, 404 |
| GET | `/users` | `dataController.getAuthUsers` | `authenticate`, `requireAdmin` | `dataService.listAuthUsers` | Listar cuentas de autenticación (tabla users) | 200 `{ users }` | 401, 403 |
| PATCH | `/users/:id` | `dataController.updateAuthUser` | `authenticate`, `requireAdmin` | `dataService.updateAuthUser` | Actualizar nombre/rol de cuenta de auth | 200 usuario actualizado | 401, 403, 400, 404 |
| PATCH | `/users/:id/status` | `dataController.updateAuthUserStatus` | `authenticate`, `requireAdmin` | `dataService.updateAuthUserStatus` | Activar/desactivar cuenta de auth | 200 usuario actualizado | 401, 403, 400 BAD_REQUEST, 404 |

### Grupo: `/api/reportes` (Reportes Ciudadanos)

| Método | Endpoint | Controller | Middleware | Service | Descripción | Respuesta Exitosa | Errores Posibles |
|---|---|---|---|---|---|---|---|
| GET | `/distritos` | `reporteController.getDistritos` | — (público) | — (directo) | Listar distritos válidos de Cusco | 200 `{ distritos }` | — |
| GET | `/` | `reporteController.listReportes` | — (público) | `reporteService.listReportes` | Listar reportes (filtro: estado, distrito) | 200 `{ reportes, total }` | 500 |
| GET | `/:id` | `reporteController.getReporte` | — (público) | `reporteService.getReporteById` | Obtener reporte por ID | 200 reporte | 404 NOT_FOUND |
| POST | `/` | `reporteController.createReporte` | `optionalAuthenticate`, `uploadReporteFoto`, `handleMulterError` | `reporteService.createReporte` | Crear reporte ciudadano con foto | 201 reporte | 400 validation errors |
| PATCH | `/:id/estado` | `reporteController.updateEstadoReporte` | `authenticate`, `requireAdmin` | `reporteService.updateEstadoReporte` | Actualizar estado de reporte | 200 reporte actualizado | 400, 404, 409 INVALID_TRANSITION |

### Grupo: `/api/unidades` (Unidades de Recolección)

| Método | Endpoint | Controller | Middleware | Service | Descripción | Respuesta Exitosa | Errores Posibles |
|---|---|---|---|---|---|---|---|
| GET | `/` | `unidadController.listUnidades` | `authenticate` | `unidadService.listUnidades` | Listar unidades con última ubicación | 200 `{ unidades }` | 401 |
| GET | `/:id` | `unidadController.getUnidad` | `authenticate` | `unidadService.getUnidadById` | Obtener detalle de unidad | 200 unidad | 401, 404 |
| GET | `/:id/ubicacion` | `unidadController.getUltimaUbicacion` | `authenticate` | `unidadService.getUltimaUbicacion` | Última ubicación GPS de la unidad | 200 ubicación | 401, 404 NO_LOCATION_YET |
| GET | `/:id/historial` | `unidadController.getHistorial` | `authenticate` | `unidadService.getHistorialUbicaciones` | Historial de ubicaciones (filtro: desde, hasta, limit) | 200 `{ historial, total }` | 401 |
| POST | `/:id/ubicacion` | `unidadController.registrarUbicacion` | `authenticate` | `unidadService.registrarUbicacion` | Reportar posición GPS de la unidad | 201 ubicación | 401, 400 LOCATION_REQUIRED, 400 INVALID_COORDINATES, 404 |
| POST | `/` | `unidadController.createUnidad` | `authenticate`, `requireAdmin` | `unidadService.createUnidad` | Crear nueva unidad | 201 unidad | 401, 403, 400 CODE_REQUIRED, NAME_REQUIRED |
| PATCH | `/:id` | `unidadController.updateUnidad` | `authenticate`, `requireAdmin` | `unidadService.updateUnidad` | Actualizar datos de unidad | 200 unidad | 401, 403, 400, 404 |
| PATCH | `/:id/estado` | `unidadController.updateUnidadEstado` | `authenticate`, `requireAdmin` | `unidadService.updateUnidadEstado` | Activar/desactivar unidad | 200 unidad | 401, 403, 400 BAD_REQUEST, 404 |

### Grupo: `/api/estadisticas` (Estadísticas)

| Método | Endpoint | Controller | Middleware | Service | Descripción | Respuesta Exitosa | Errores Posibles |
|---|---|---|---|---|---|---|---|
| GET | `/usuarios` | `estadisticasController.getUsuarios` | `authenticate`, `requireAdmin` | `estadisticasService.getEstadisticasUsuarios` | Estadísticas de usuarios | 200 data | 401, 403, 500 |
| GET | `/rutas` | `estadisticasController.getRutas` | `authenticate`, `requireAdmin` | `estadisticasService.getEstadisticasRutas` | Estadísticas de rutas | 200 data | 401, 403, 500 |
| GET | `/residuos` | `estadisticasController.getResiduos` | `authenticate`, `requireAdmin` | `estadisticasService.getEstadisticasResiduos` | Estadísticas de residuos (filtro: desde, hasta) | 200 data | 401, 403, 500 |

### Grupo: `/api/recolecciones` (Recolecciones)

| Método | Endpoint | Controller | Middleware | Service | Descripción | Respuesta Exitosa | Errores Posibles |
|---|---|---|---|---|---|---|---|
| POST | `/` | `recoleccionController.createRecoleccion` | `authenticate` | `recoleccionService.createRecoleccion` | Registrar recolección de residuos | 201 recolección | 401, 400 INVALID_TIPO_RESIDUO, INVALID_PESO |
| GET | `/` | `recoleccionController.listRecolecciones` | `authenticate`, `requireAdmin` | `recoleccionService.listRecolecciones` | Listar recolecciones (filtro: idRuta, idUnidad, desde, hasta) | 200 `{ recolecciones, total }` | 401, 403 |

### Rutas Adicionales

| Método | Endpoint | Middleware | Descripción |
|---|---|---|---|
| GET | `/health` | — (público) | Health check del servidor, retorna estado OK, nombre del servicio y timestamp |
| GET | `/uploads/*` | — (público) | Sirve archivos estáticos subidos (imágenes de reportes) |

### **Rutas Legadas (NO USADAS)** - Definidas en `backend/index.js`

| Método | Endpoint | Descripción |
|---|---|---|
| GET | `/api/users` | Listar usuarios legado con filtros y paginación. Código duplicado sin migrar. |
| POST | `/api/users/disable` | Deshabilitar usuario legado. Código duplicado sin migrar. |

> **⚠️ Estas rutas existen en `backend/index.js` (archivo legado en CommonJS) que NO es el entry point activo. El entry point activo es `src/index.js` (ESM). Si alguien ejecuta `node index.js` en lugar de `node src/index.js`, estas rutas estarían disponibles pero el resto del backend no.**

---

## 5. Flujo de Autenticación

### 5.1. Registro (`POST /api/auth/signup`)

```
Cliente                        Backend                        Supabase
  │                              │                              │
  │  POST /signup                │                              │
  │  { email, password,          │                              │
  │    nombre, rol }             │                              │
  │─────────────────────────────>│                              │
  │                              │  1. Validar email, password, │
  │                              │     nombre, rol              │
  │                              │  2. Buscar usuario por email │
  │                              │ ────────────────────────────>│
  │                              │  SELECT * FROM users         │
  │                              │  WHERE email = ?             │
  │                              │ <────────────────────────────│
  │                              │                              │
  │                              │  3. Si existe → EMAIL_EXISTS │
  │                              │                              │
  │                              │  4. Hash password (bcrypt)   │
  │                              │  5. Insertar en users:       │
  │                              │     email, password_hash,    │
  │                              │     nombre, rol, activo=true │
  │                              │ ────────────────────────────>│
  │                              │  INSERT INTO users (...)     │
  │                              │ <────────────────────────────│
  │                              │                              │
  │  201 { user }                │                              │
  │<─────────────────────────────│                              │
```

### 5.2. Inicio de Sesión (`POST /api/auth/login`)

```
Cliente                        Backend                        Supabase
  │                              │                              │
  │  POST /login                 │                              │
  │  { email, password }         │                              │
  │─────────────────────────────>│                              │
  │                              │  1. Validar email            │
  │                              │  2. Buscar usuario por email │
  │                              │ ────────────────────────────>│
  │                              │  SELECT * FROM users         │
  │                              │  <───────────────────────────│
  │                              │                              │
  │   Si no existe:              │                              │
  │   └─ logLoginAttempt(false)  │                              │
  │   └─ 401 INVALID_CREDENTIALS │                              │
  │                              │                              │
  │   Si !user.activo:           │                              │
  │   └─ logLoginAttempt(false)  │                              │
  │   └─ 403 USER_INACTIVE       │                              │
  │                              │                              │
  │   Si password incorrecto:    │                              │
  │   └─ verifyPassword() false  │                              │
  │   └─ logLoginAttempt(false)  │                              │
  │   └─ 401 INVALID_CREDENTIALS │                              │
  │                              │                              │
  │   ✓ Todo correcto:           │                              │
  │   1. Generate accessToken    │                              │
  │      payload: { sub, email,  │                              │
  │        rol, type: 'access' } │                              │
  │      exp: 15min (config)     │                              │
  │                              │                              │
  │   2. Generate refreshToken   │                              │
  │      payload: { sub,         │                              │
  │        type: 'refresh' }     │                              │
  │      exp: 7d (config)        │                              │
  │                              │                              │
  │   3. Hash(refreshToken)      │                              │
  │                              │                              │
  │   4. Save refresh token      │                              │
  │      ───────────────────────>│                              │
  │      INSERT INTO             │                              │
  │      refresh_tokens (...)    │                              │
  │      <───────────────────────│                              │
  │                              │                              │
  │   5. Update ultimo_login     │                              │
  │      ───────────────────────>│                              │
  │      UPDATE users SET        │                              │
  │      ultimo_login = NOW()    │                              │
  │      <───────────────────────│                              │
  │                              │                              │
  │   6. logLoginAttempt(true)   │                              │
  │      ───────────────────────>│                              │
  │      INSERT INTO             │                              │
  │      login_audit (...)       │                              │
  │      <───────────────────────│                              │
  │                              │                              │
  │  200 { user, accessToken,    │                              │
  │        refreshToken,         │                              │
  │        expiresIn: 900 }      │                              │
  │<─────────────────────────────│                              │
```

### 5.3. Generación de Tokens

#### Access Token

- **Algoritmo**: HMAC con SHA256 (HS256) usando `jsonwebtoken`.
- **Payload**:
  ```json
  {
    "sub": "uuid-del-usuario",
    "email": "usuario@example.invalid",
    "rol": "Administrador",
    "type": "access",
    "iat": 000000000,
    "exp": 000000000
  }
  ```
- **Expiración**: Configurable via `JWT_ACCESS_EXPIRES_IN` (default: `15m`).
- **Propósito**: Autenticar peticiones a endpoints protegidos. Se envía en header `Authorization: Bearer <token>`.

#### Refresh Token

- **Algoritmo**: HMAC con SHA256 (HS256).
- **Payload**:
  ```json
  {
    "sub": "uuid-del-usuario",
    "type": "refresh",
    "iat": 000000000,
    "exp": 000000000
  }
  ```
- **Expiración**: Configurable via `JWT_REFRESH_EXPIRES_IN` (default: `7d`).
- **Propósito**: Obtener nuevos access tokens sin requerir credenciales nuevamente.

### 5.4. Validación de Tokens

El middleware `authenticate` ejecuta:

1. Extrae header `Authorization`.
2. Verifica que comience con `Bearer `.
3. Extrae el token (slice después de "Bearer ").
4. Verifica con `jwt.verify(token, secret)`.
5. Confirma que `payload.type === 'access'`.
6. Si todo ok: `req.user = { id, email, rol }` y llama a `next()`.
7. Si expiró: responde 403 `TOKEN_EXPIRED`.
8. Si inválido: responde 401 `TOKEN_INVALID`.

### 5.5. Renovación de Token (`POST /api/auth/refresh`)

1. Cliente envía `refreshToken` en el body.
2. Backend verifica el JWT del refresh token.
3. Confirma que `payload.type === 'refresh'`.
4. Calcula hash del refresh token recibido.
5. Busca en `refresh_tokens` que coincida: `user_id`, `token_hash`, `revoked=false`, `expires_at > NOW()`.
6. Verifica que el usuario exista y esté activo.
7. Genera **nuevo access token**.
8. Retorna `{ accessToken, expiresIn: 900 }`.

> **Nota**: El refresh token **no se renueva** en este proceso (rotation). Esto es una decisión de diseño que afecta la seguridad (ver sección 12).

### 5.6. Cierre de Sesión (`POST /api/auth/logout`)

1. Si se envía `refreshToken` en el body: revoca ese token específico.
2. Si no: revoca **todos** los refresh tokens activos del usuario.
3. Marca `revoked = true` en la tabla `refresh_tokens`.

### 5.7. Auditoría de Login

Cada intento de inicio de sesión (exitoso o fallido) se registra en la tabla `login_audit` con:
- `email`: email intentado
- `user_id`: UUID del usuario (si se encontró)
- `ip_address`: IP del cliente
- `user_agent`: User-Agent del cliente
- `success`: boolean
- `error_message`: motivo del fallo (si aplica)

### 5.8. Almacenamiento de Tokens

| Token | Dónde se almacena (backend) | Cómo se almacena |
|---|---|---|
| Access Token | No se almacena | Stateless (solo se firma y se devuelve al cliente) |
| Refresh Token | Tabla `refresh_tokens` | Se almacena el **hash SHA256** del token, no el token en texto plano |

---

## 6. Base de Datos

### 6.1. Tablas

El sistema utiliza **12 tablas** distribuidas en dos dominios: autenticación/seguridad y operaciones.

#### Tablas de Autenticación y Seguridad

##### `users`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id` | `uuid` | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador único del usuario |
| `email` | `varchar(255)` | NOT NULL, UNIQUE, CHECK(email regex) | Correo electrónico |
| `password_hash` | `varchar(255)` | NOT NULL | Hash bcrypt de la contraseña |
| `nombre` | `varchar(255)` | NOT NULL | Nombre completo |
| `primer_apellido` | `varchar` | NULLABLE | Primer apellido |
| `segundo_apellido` | `varchar` | NULLABLE | Segundo apellido |
| `rol` | `varchar(50)` | NOT NULL, DEFAULT 'Usuario' | Rol del usuario |
| `activo` | `boolean` | NULLABLE, DEFAULT true | Estado de la cuenta |
| `created_at` | `timestamptz` | NULLABLE, DEFAULT NOW() | Fecha de creación |
| `updated_at` | `timestamptz` | NULLABLE, DEFAULT NOW() | Fecha de última actualización |
| `ultimo_login` | `timestamptz` | NULLABLE | Último inicio de sesión |

**Relaciones**: No tiene FK directas, pero es referenciada por `refresh_tokens.user_id`, `login_audit.user_id`, `reportes_malos_trabajos.user_id` y `usuarios.auth_id`.

**Índices**: `idx_users_email`, `idx_users_rol`, `idx_users_activo`

---

##### `refresh_tokens`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id` | `uuid` | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador único |
| `user_id` | `uuid` | NOT NULL, FK → users(id) ON DELETE CASCADE | Usuario propietario |
| `token_hash` | `varchar(255)` | NOT NULL, UNIQUE | Hash SHA256 del refresh token |
| `expires_at` | `timestamptz` | NOT NULL, CHECK(expires_at > NOW()) | Fecha de expiración |
| `created_at` | `timestamptz` | NULLABLE, DEFAULT NOW() | Fecha de creación |
| `revoked` | `boolean` | NULLABLE, DEFAULT false | Si fue revocado |

**Relaciones**: FK → `users(id)` con ON DELETE CASCADE.

**Índices**: `idx_refresh_tokens_user_id`, `idx_refresh_tokens_expires_at`

---

##### `login_audit`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id` | `uuid` | PRIMARY KEY, DEFAULT gen_random_uuid() | Identificador único |
| `user_id` | `uuid` | NULLABLE, FK → users(id) ON DELETE SET NULL | Usuario (si se identificó) |
| `email` | `varchar(255)` | NULLABLE | Email intentado |
| `ip_address` | `varchar(45)` | NULLABLE | Dirección IP del cliente |
| `user_agent` | `text` | NULLABLE | User-Agent del cliente |
| `success` | `boolean` | NULLABLE | Resultado del intento |
| `error_message` | `varchar(255)` | NULLABLE | Mensaje de error (si falló) |
| `created_at` | `timestamptz` | NULLABLE, DEFAULT NOW() | Fecha del intento |

**Relaciones**: FK → `users(id)` con ON DELETE SET NULL.

**Índices**: `idx_login_audit_user_id`, `idx_login_audit_created_at`

---

#### Tablas del Sistema (Legado/Operaciones)

##### `roles`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_rol` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `nombre` | `varchar(100)` | NOT NULL, UNIQUE | Nombre del rol |

**Relaciones**: Referenciada por `usuarios.id_rol`.

**Endpoints que la utilizan**: `GET /api/roles`, `GET /api/usuarios`, `GET /api/usuarios/:id`, `GET /api/estadisticas/usuarios`

---

##### `zonas`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_zona` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `nombre` | `varchar(100)` | NOT NULL, UNIQUE | Nombre de la zona |
| `descripcion` | `text` | NULLABLE | Descripción |

**Relaciones**: Referenciada por `usuarios.id_zona` y `rutas.id_zona`.

**Endpoints que la utilizan**: `GET /api/zonas`, `GET /api/usuarios`, `GET /api/usuarios/:id`, `GET /api/rutas`, `GET /api/rutas/:id`, `GET /api/estadisticas/usuarios`, `GET /api/estadisticas/rutas`

---

##### `usuarios`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_usuario` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `nombre` | `varchar(100)` | NOT NULL | Nombre |
| `apellido` | `varchar(100)` | NOT NULL | Apellido |
| `correo` | `varchar(255)` | NOT NULL, UNIQUE | Correo electrónico |
| `telefono` | `varchar(20)` | NULLABLE | Teléfono |
| `direccion` | `text` | NULLABLE | Dirección |
| `latitud` | `numeric(10,8)` | NULLABLE | Latitud |
| `longitud` | `numeric(11,8)` | NULLABLE | Longitud |
| `id_rol` | `int4` | NOT NULL, FK → roles(id_rol) ON DELETE RESTRICT | Rol asignado |
| `id_zona` | `int4` | NULLABLE, FK → zonas(id_zona) ON DELETE SET NULL | Zona asignada |
| `estado` | `boolean` | NULLABLE, DEFAULT true | Estado (activo/inactivo) |
| `fecha_registro` | `timestamp` | NULLABLE, DEFAULT CURRENT_TIMESTAMP | Fecha de registro |
| `auth_id` | `uuid` | NULLABLE, UNIQUE, FK → users(id) ON DELETE SET NULL | Referencia a cuenta de auth |
| `password_hash` | `text` | NULLABLE | Hash de contraseña (campo adicional) |

> **⚠️ NOTA**: La tabla `usuarios` tiene su propio campo `password_hash`, independiente del campo `password_hash` en `users`. Esto sugiere que originalmente los usuarios se autenticaban contra esta tabla antes de que se implementara el sistema de autenticación moderno con `users`.

**Relaciones**:
- FK `id_rol` → `roles(id_rol)` con ON DELETE RESTRICT
- FK `id_zona` → `zonas(id_zona)` con ON DELETE SET NULL
- FK `auth_id` → `users(id)` con ON DELETE SET NULL

**Índices**: `idx_usuarios_id_rol`, `idx_usuarios_id_zona`, `idx_usuarios_correo`

**Endpoints que la utilizan**: `GET /api/usuarios`, `GET /api/usuarios/:id`, `PATCH /api/usuarios/:id`, `PATCH /api/usuarios/:id/disable`, `PATCH /api/usuarios/:id/enable`, `GET /api/estadisticas/usuarios`

---

##### `rutas`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_ruta` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `nombre` | `varchar(100)` | NOT NULL | Nombre de la ruta |
| `descripcion` | `text` | NULLABLE | Descripción |
| `id_zona` | `int4` | NOT NULL, FK → zonas(id_zona) ON DELETE CASCADE | Zona geográfica |
| `estado` | `boolean` | NULLABLE, DEFAULT true | Activa/inactiva |

**Relaciones**: FK `id_zona` → `zonas(id_zona)` con ON DELETE CASCADE.

**Índices**: `idx_rutas_id_zona`

**Endpoints que la utilizan**: `GET /api/rutas`, `GET /api/rutas/:id`, `GET /api/estadisticas/rutas`, `POST /api/recolecciones`, `GET /api/recolecciones`

---

##### `ruta_puntos`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_punto` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `id_ruta` | `int4` | NOT NULL, FK → rutas(id_ruta) ON DELETE CASCADE | Ruta asociada |
| `latitud` | `numeric(10,8)` | NOT NULL | Latitud del punto |
| `longitud` | `numeric(11,8)` | NOT NULL | Longitud del punto |
| `orden_recorrido` | `int4` | NOT NULL | Orden en el recorrido |

**Restricciones**: UNIQUE(id_ruta, orden_recorrido).

**Relaciones**: FK `id_ruta` → `rutas(id_ruta)` con ON DELETE CASCADE.

**Índices**: `idx_ruta_puntos_id_ruta`

**Endpoints que la utilizan**: `GET /api/rutas/:id`, `GET /api/estadisticas/rutas`

---

##### `horarios`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_horario` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `id_ruta` | `int4` | NOT NULL, FK → rutas(id_ruta) ON DELETE CASCADE | Ruta asociada |
| `dia_semana` | `varchar(20)` | NOT NULL | Día de la semana |
| `hora_inicio` | `time` | NOT NULL | Hora de inicio |
| `hora_fin` | `time` | NOT NULL | Hora de fin |

**Relaciones**: FK `id_ruta` → `rutas(id_ruta)` con ON DELETE CASCADE.

**Índices**: `idx_horarios_id_ruta`

**Endpoints que la utilizan**: `GET /api/rutas/:id`

---

##### `reportes_malos_trabajos`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_reporte` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `titulo` | `varchar(255)` | NULLABLE | Título del reporte |
| `descripcion` | `text` | NOT NULL, CHECK(length >= 10) | Descripción del incidente |
| `distrito` | `varchar(100)` | NOT NULL, CHECK(length >= 2) | Distrito |
| `latitud` | `numeric(10,8)` | NOT NULL | Latitud |
| `longitud` | `numeric(11,8)` | NOT NULL | Longitud |
| `foto_url` | `text` | NULLABLE | URL de la foto |
| `estado` | `varchar(30)` | NULLABLE, DEFAULT 'Pendiente' | Estado del reporte |
| `user_id` | `uuid` | NULLABLE, FK → users(id) ON DELETE SET NULL | Usuario que reportó |
| `created_at` | `timestamptz` | NULLABLE, DEFAULT NOW() | Fecha de creación |

**Columnas adicionales añadidas por migración (no documentadas en schemata.txt)**:
- `updated_at` (`timestamptz`, NULLABLE)
- `resuelto_por` (`uuid`, NULLABLE, FK → users(id))

**Relaciones**: FK `user_id` → `users(id)` con ON DELETE SET NULL.

**Índices**: `idx_reportes_distrito`, `idx_reportes_estado`, `idx_reportes_created_at`

**Endpoints que la utilizan**: `GET /api/reportes`, `GET /api/reportes/:id`, `POST /api/reportes`, `PATCH /api/reportes/:id/estado`, `GET /api/estadisticas/residuos`

---

#### Tablas de Operaciones (Migraciones recientes)

> **⚠️ IMPORTANTE**: Las siguientes tablas **NO están incluidas en `schemata.txt`** pero sí son utilizadas por el código. Fueron añadidas mediante migraciones SQL en `database/migration_operaciones.sql`.

##### `unidades_recoleccion`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_unidad` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `codigo` | `varchar` | NOT NULL, UNIQUE | Código de la unidad |
| `nombre` | `varchar` | NOT NULL | Nombre descriptivo |
| `placa` | `varchar` | NULLABLE | Placa del vehículo |
| `capacidad_kg` | `numeric` | NULLABLE | Capacidad en kg |
| `color_hex` | `varchar` | NULLABLE, DEFAULT '#9333EA' | Color hexadecimal |
| `id_ruta` | `int4` | NULLABLE, FK → rutas(id_ruta) | Ruta asignada |
| `estado` | `boolean` | NULLABLE, DEFAULT true | Activa/inactiva |
| `created_at` | `timestamptz` | NULLABLE, DEFAULT NOW() | Fecha de creación |
| `updated_at` | `timestamptz` | NULLABLE, DEFAULT NOW() | Fecha de actualización |

**Endpoints que la utilizan**: Todos los de `/api/unidades`, `GET /api/recolecciones`, `POST /api/recolecciones`, `GET /api/estadisticas/rutas`

---

##### `ubicaciones_unidad`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_ubicacion` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `id_unidad` | `int4` | NOT NULL, FK → unidades_recoleccion(id_unidad) | Unidad asociada |
| `latitud` | `numeric(10,8)` | NOT NULL | Latitud |
| `longitud` | `numeric(11,8)` | NOT NULL | Longitud |
| `velocidad_kmh` | `numeric` | NULLABLE | Velocidad en km/h |
| `rumbo` | `numeric` | NULLABLE | Rumbo en grados |
| `fuente` | `varchar` | NULLABLE, DEFAULT 'gps' | Fuente de la ubicación |
| `registrado_en` | `timestamptz` | NULLABLE, DEFAULT NOW() | Momento del registro |

**Endpoints que la utilizan**: `GET /api/unidades`, `GET /api/unidades/:id`, `POST /api/unidades/:id/ubicacion`, `GET /api/unidades/:id/ubicacion`, `GET /api/unidades/:id/historial`

---

##### `recolecciones`

| Columna | Tipo | Restricciones | Descripción |
|---|---|---|---|
| `id_recoleccion` | `int4` | PRIMARY KEY, GENERATED ALWAYS AS IDENTITY | Identificador |
| `id_unidad` | `int4` | NULLABLE, FK → unidades_recoleccion(id_unidad) | Unidad que recolectó |
| `id_ruta` | `int4` | NULLABLE, FK → rutas(id_ruta) | Ruta donde se recolectó |
| `tipo_residuo` | `varchar` | NOT NULL | Tipo de residuo |
| `peso_kg` | `numeric` | NOT NULL | Peso en kg |
| `registrado_por` | `uuid` | NULLABLE, FK → users(id) | Usuario que registró |
| `fecha` | `timestamptz` | NULLABLE, DEFAULT NOW() | Fecha de la recolección |

**Endpoints que la utilizan**: `POST /api/recolecciones`, `GET /api/recolecciones`, `GET /api/estadisticas/residuos`, `GET /api/estadisticas/rutas`

---

### 6.2. Diagrama de Relaciones

```text
┌─────────────┐       ┌──────────────────┐
│    roles    │       │      zonas       │
│─────────────│       │──────────────────│
│ id_rol (PK) │<──┐   │ id_zona (PK)     │<──┐
│ nombre      │   │   │ nombre           │   │
└─────────────┘   │   │ descripcion      │   │
                  │   └──────────────────┘   │
                  │                          │
                  │   ┌──────────────────┐   │
                  │   │    usuarios      │   │
                  │   │──────────────────│   │
                  └───│ id_rol (FK)      │   │
                      │ id_zona (FK) ────┘   │
                      │ auth_id (FK) ───┐    │
                      │ id_usuario (PK) │    │
                      │ password_hash   │    │
                      └──────────────────┘    │
                                              │
┌─────────────┐       ┌──────────────────┐    │
│    users    │       │  refresh_tokens  │    │
│─────────────│       │──────────────────│    │
│ id (PK)     │<──┐   │ user_id (FK) ────┘    │
│ email       │   │   │ token_hash            │
│ password_hash│   │   │ expires_at            │
│ nombre      │   │   │ revoked               │
│ rol         │   │   └──────────────────┘     │
│ activo      │   │                            │
└─────────────┘   │   ┌──────────────────┐     │
                  │   │   login_audit    │     │
                  └───│ user_id (FK) ────┘     │
                      └──────────────────┘     │
                      ┌──────────────────┐     │
                      │reportes_malos_   │     │
                      │   trabajos       │     │
                      │──────────────────│     │
                      │ user_id (FK) ────┘     │
                      │ resuelto_por (FK)──┐   │
                      │ id_reporte (PK)    │   │
                      └──────────────────┘   │
                                              │
┌──────────────────┐                          │
│ unidades_        │    ┌──────────────────┐  │
│ recoleccion      │    │  recolecciones   │  │
│──────────────────│    │──────────────────│  │
│ id_unidad (PK)   │<───│ id_unidad (FK)   │  │
│ id_ruta (FK) ────┐   │ id_ruta (FK)     │  │
└──────────────────┘   │ registrado_por ───┘  │
                       └──────────────────┘   │
                       ┌──────────────────┐   │
┌─────────────┐        │ ubicaciones_     │   │
│    rutas    │        │    unidad        │   │
│─────────────│        │──────────────────│   │
│ id_ruta(PK) │<──┐    │ id_unidad (FK) ──┘   │
│ id_zona(FK)─┐  │    └──────────────────┘    │
└─────────────┘  │                             │
                 │   ┌──────────────────┐      │
┌─────────────┐  │   │   ruta_puntos    │      │
│  horarios   │  │   │──────────────────│      │
│─────────────│  │   │ id_ruta (FK) ────┘      │
│ id_ruta(FK) ──┘   └──────────────────┘       │
└─────────────┘                                 │
```

### 6.3. RLS Policies (Row Level Security)

Según `schemata.txt`, existen políticas RLS solo en la tabla `usuarios`:

| Policy | Command | Roles | Using/Check |
|---|---|---|---|
| Insertar propio perfil | INSERT | public | WITH CHECK: auth.uid() = auth_id |
| Actualizar propio perfil | UPDATE | public | USING: auth.uid() = auth_id |
| Ver propio perfil | SELECT | public | USING: auth.uid() = auth_id |

> **⚠️ Nota**: Estas políticas RLS parecen diseñadas para el cliente nativo de Supabase (con `auth.uid()` de Supabase Auth). Sin embargo, el backend usa `SUPABASE_SERVICE_ROLE_KEY` que **bypassea todas las políticas RLS** por tener rol `service_role`. Por lo tanto, estas políticas no tienen efecto en las operaciones realizadas a través del backend.

---

## 7. Services

### 7.1. `auth.service.js`

**Responsabilidad**: Gestionar todo el ciclo de vida de autenticación: registro, inicio de sesión, renovación de tokens, cierre de sesión, gestión de perfil y cambio de contraseña.

#### Métodos

##### `signup({ email, password, nombre, rol })`

| Aspecto | Descripción |
|---|---|
| **Parámetros** | `email` (string), `password` (string), `nombre` (string), `rol` (string, opcional, default 'Usuario') |
| **Validaciones** | Email: formato regex, no vacío. Password: min 8 chars, mayúscula, minúscula, número, especial. Nombre: 3-100 chars, solo letras y espacios. Rol: debe estar en `['Administrador', 'Usuario', 'Invitado', 'Municipalidad']` |
| **Flujo** | 1. Valida datos → 2. Busca email existente → 3. Si existe → `EMAIL_EXISTS` → 4. Hash password → 5. INSERT en `users` → 6. Retorna usuario creado |
| **Retorno** | Objeto `user` de la BD |
| **Excepciones** | `EMAIL_EXISTS` (409 si ya existe, duplicado), `validationError` (400) |

##### `login({ email, password, ipAddress, userAgent })`

| Aspecto | Descripción |
|---|---|
| **Parámetros** | `email`, `password`, `ipAddress`, `userAgent` |
| **Validaciones** | Email válido, password no vacío |
| **Flujo** | 1. Validar email → 2. Buscar usuario → 3. Si no existe → audit fallido + `INVALID_CREDENTIALS` → 4. Si !activo → audit fallido + `USER_INACTIVE` → 5. Verificar password → 6. Si incorrecta → audit fallido + `INVALID_CREDENTIALS` → 7. Generar accessToken + refreshToken → 8. Guardar refresh token (hashed) → 9. Actualizar ultimo_login → 10. Audit exitoso |
| **Retorno** | `{ user, accessToken, refreshToken }` |
| **Excepciones** | `INVALID_CREDENTIALS` (401), `USER_INACTIVE` (403), `PASSWORD_EMPTY` (400) |

##### `refreshAccessToken(refreshToken)`

| Aspecto | Descripción |
|---|---|
| **Parámetros** | `refreshToken` (string, JWT) |
| **Flujo** | 1. Verificar token JWT → 2. Confirmar type='refresh' → 3. Hash token → 4. Buscar en `refresh_tokens` (user_id, token_hash, !revoked, no expirado) → 5. Verificar usuario activo → 6. Generar nuevo accessToken |
| **Retorno** | `{ accessToken, expiresIn: 900 }` |
| **Excepciones** | `REFRESH_FAILED` (401), `TOKEN_EXPIRED` (403), `TOKEN_INVALID` (401) |

##### `logout(userId, refreshToken)`

| Aspecto | Descripción |
|---|---|
| **Parámetros** | `userId` (UUID), `refreshToken` (string, opcional) |
| **Flujo** | Si hay refreshToken: revoca ese token específico. Si no: revoca TODOS los tokens activos del usuario. |
| **Retorno** | `void` (undefined implícito) |
| **Excepciones** | No lanza errores (usa `await` sin verificar resultado) |

##### `getCurrentUser(userId)`

| Aspecto | Descripción |
|---|---|
| **Parámetros** | `userId` (UUID) |
| **Flujo** | Busca usuario por ID en `users` |
| **Retorno** | Objeto `user` de la BD |
| **Excepciones** | `USER_NOT_FOUND` (404) |

##### `updateCurrentUser(userId, datos)`

| Aspecto | Descripción |
|---|---|
| **Parámetros** | `userId` (UUID), `datos` (objeto con `nombre`, `telefono`, `direccion` opcionales) |
| **Validaciones** | Si incluye `nombre`, aplica `validation.validateName()` |
| **Flujo** | 1. Buscar usuario → 2. Si no existe → USER_NOT_FOUND → 3. Construir payload solo con campos enviados → 4. UPDATE en `users` → 5. Retorna usuario actualizado |
| **Retorno** | Objeto `user` actualizado |
| **Excepciones** | `USER_NOT_FOUND` (404) |

##### `changeCurrentUserPassword(userId, passwordActual, passwordNueva)`

| Aspecto | Descripción |
|---|---|
| **Parámetros** | `userId`, `passwordActual`, `passwordNueva` |
| **Flujo** | 1. Buscar usuario → 2. Verificar passwordActual → 3. Validar passwordNueva → 4. Hash passwordNueva → 5. UPDATE en `users` |
| **Excepciones** | `USER_NOT_FOUND` (404), `INVALID_PASSWORD` (400), validation error (400) |

##### `logLoginAttempt({ email, success, userId, ipAddress, userAgent, errorMessage })`

| Aspecto | Descripción |
|---|---|
| **Propósito** | Registrar intentos de login en tabla `login_audit` para auditoría |
| **Comportamiento** | Fire-and-forget: si falla el registro, solo logea el error en consola, no afecta el flujo principal |
| **Retorno** | `void` |

---

### 7.2. `data.service.js`

**Responsabilidad**: Operaciones CRUD sobre datos maestros del sistema legado: usuarios (tabla `usuarios`), roles, zonas, rutas con puntos y horarios, y cuentas de autenticación (tabla `users`).

#### Métodos

| Método | Parámetros | Retorno | Excepciones | Descripción |
|---|---|---|---|---|
| `listUsuarios()` | — | `Array<usuario>` con relaciones rol y zona | Error BD | SELECT con JOIN a roles y zonas, ordenado por id_usuario |
| `getUsuarioById(id)` | `id` (int) | `usuario` o `null` | Error BD | Búsqueda por PK con relaciones |
| `updateUsuarioEstado(id, estado)` | `id`, `estado` (bool) | `usuario` actualizado | Error BD | UPDATE estado, retorna registro actualizado |
| `updateUsuario(id, cambios)` | `id`, `cambios` (objeto) | `usuario` actualizado | `BAD_REQUEST` (400), `NOT_FOUND` (404) | Actualiza solo campos editables definidos en `USUARIO_EDITABLE_FIELDS` |
| `listRoles()` | — | `Array<rol>` | Error BD | SELECT * FROM roles |
| `listZonas()` | — | `Array<zona>` | Error BD | SELECT * FROM zonas |
| `listRutas()` | — | `Array<ruta>` con zona | Error BD | SELECT con JOIN a zonas |
| `getRutaById(id)` | `id` (int) | `ruta` con puntos y horarios, o `null` | Error BD | SELECT con JOIN a zonas, ruta_puntos y horarios |
| `listAuthUsers()` | — | `Array<user>` | Error BD | SELECT campos específicos de users, ordenado por created_at DESC |
| `updateAuthUser(id, cambios)` | `id` (UUID), `cambios` | `user` actualizado | `BAD_REQUEST`, `INVALID_ROL`, `NOT_FOUND` | Actualiza nombre/rol en tabla users |
| `updateAuthUserStatus(id, activo)` | `id`, `activo` (bool) | `user` actualizado | Error BD | Actualiza estado activo/inactivo |

**Campos editables de usuario legado**: `nombre`, `apellido`, `telefono`, `direccion`, `latitud`, `longitud`, `id_rol`, `id_zona`.

**Roles válidos para auth users**: `['Administrador', 'Usuario']`.

---

### 7.3. `estadisticas.service.js`

**Responsabilidad**: Generar datos agregados para paneles de control y reportes.

#### Métodos

##### `getEstadisticasUsuarios()`

Retorna estadísticas de dos fuentes:

- `usuarios` (tabla legado):
  - `total`, `activos`, `inactivos`
  - `porRol`: distribución por rol
  - `porZona`: distribución por zona
  - `registrosPorMes`: últimas 6 meses

- `users` (tabla de auth):
  - `total`, `activas`, `inactivas`
  - `porRol`: distribución por rol
  - `registrosPorMes`: últimas 6 meses

##### `getEstadisticasRutas()`

Retorna:
- `total`, `activas`, `inactivas`
- `promedioPuntosPorRuta`
- `porZona`: distribución
- `detalle`: por cada ruta: nombre, estado, zona, numPuntos, unidadesAsignadas, kgRecolectados

**Consultas a tablas**: `rutas`, `ruta_puntos`, `recolecciones`, `unidades_recoleccion`.

##### `getEstadisticasResiduos({ desde, hasta })`

Retorna:
- `totalKg`, `totalRecolecciones`
- `porTipo`: kg por tipo de residuo
- `porMes`: kg por mes (últimos 7 meses)
- `reportesCiudadanos`: total, porEstado, porDistrito

**Consultas a tablas**: `recolecciones`, `reportes_malos_trabajos`.

---

### 7.4. `recoleccion.service.js`

**Responsabilidad**: Registrar y consultar recolecciones de residuos.

#### Métodos

##### `createRecoleccion({ idUnidad, idRuta, tipoResiduo, pesoKg, registradoPor })`

| Aspecto | Descripción |
|---|---|
| **Validaciones** | `tipoResiduo` debe estar en `['Organicos', 'Plasticos', 'Papel y Carton', 'Metales', 'Vidrio', 'Otros']`. `pesoKg` debe ser número > 0. |
| **Flujo** | INSERT en `recolecciones` con `id_unidad`, `id_ruta`, `tipo_residuo`, `peso_kg`, `registrado_por` |
| **Retorno** | Registro creado |
| **Excepciones** | `INVALID_TIPO_RESIDUO` (400), `INVALID_PESO` (400) |

##### `listRecolecciones({ idRuta, idUnidad, desde, hasta })`

| Aspecto | Descripción |
|---|---|
| **Flujo** | SELECT con filtros opcionales, ordenado por fecha DESC, límite 500 registros |
| **Retorno** | Array de recolecciones |

---

### 7.5. `reporte.service.js`

**Responsabilidad**: Gestionar reportes ciudadanos de malos trabajos.

#### Métodos

##### `createReporte({ titulo, descripcion, distrito, latitud, longitud, fotoUrl, userId })`

| Aspecto | Descripción |
|---|---|
| **Validaciones** | Usa `validateReporteInput()`: descripción >= 10 chars, distrito válido (lista definida), coordenadas válidas, foto obligatoria. `titulo` es opcional. |
| **Flujo** | INSERT en `reportes_malos_trabajos` con estado inicial 'Pendiente' |
| **Retorno** | Reporte creado |
| **Excepciones** | Errores de validación (400) |

##### `listReportes({ estado, distrito })`

Filtros opcionales por estado y distrito. Ordenado por created_at DESC.

##### `getReporteById(id)`

SELECT por PK. Retorna `null` si no existe.

##### `updateEstadoReporte(id, estado, adminId)`

| Aspecto | Descripción |
|---|---|
| **Validaciones** | Estado debe ser uno de: `['Pendiente', 'En Proceso', 'Resuelto', 'Rechazado']`. Transición inválida: de 'Resuelto'/'Rechazado' a 'Pendiente' genera 409. |
| **Lógica adicional** | Si el nuevo estado es final ('Resuelto'/'Rechazado'), guarda `resuelto_por = adminId`. Si no, limpia `resuelto_por = null`. |
| **Excepciones** | `INVALID_ESTADO` (400), `NOT_FOUND` (404), `INVALID_TRANSITION` (409) |

---

### 7.6. `unidad.service.js`

**Responsabilidad**: Gestionar unidades de recolección (camiones) y su monitoreo GPS.

#### Métodos

| Método | Parámetros | Retorno | Excepciones | Descripción |
|---|---|---|---|---|
| `listUnidades()` | — | Array de unidades con última ubicación | Error BD | SELECT con JOIN a rutas, más consulta individual de última ubicación (N+1) |
| `getUnidadById(id)` | `id` (int) | Unidad con última ubicación o `null` | Error BD | SELECT con JOIN + attachUltimaUbicacion |
| `createUnidad({codigo, nombre, placa, capacidadKg, colorHex, idRuta})` | Objeto con datos | Unidad creada | `CODE_REQUIRED`, `NAME_REQUIRED` (400), `CODE_EXISTS` (400, código duplicado) | INSERT con validaciones |
| `updateUnidad(id, cambios)` | `id`, `cambios` | Unidad actualizada con ubicación | `BAD_REQUEST` (400), `NOT_FOUND` (404) | Actualiza campos editables mapeados (camelCase → snake_case) |
| `updateUnidadEstado(id, estado)` | `id`, `estado` (bool) | Unidad actualizada con ubicación | `NOT_FOUND` (404) | UPDATE estado |
| `registrarUbicacion(idUnidad, {latitud, longitud, velocidadKmh, rumbo, fuente})` | `idUnidad`, objeto | Ubicación creada | `LOCATION_REQUIRED`, `INVALID_COORDINATES` (400), `NOT_FOUND` (404) | Valida coordenadas, INSERT en `ubicaciones_unidad` |
| `getUltimaUbicacion(idUnidad)` | `id` (int) | Última ubicación o `null` | Error BD | SELECT con ORDER BY registrado_en DESC LIMIT 1 |
| `getHistorialUbicaciones(idUnidad, {desde, hasta, limit})` | `id`, filtros opcionales | Array de ubicaciones | Error BD | SELECT con filtros, límite máximo 1000 |

---

## 8. Controllers

### 8.1. `auth.controller.js`

| Método | Endpoint | Service | Parámetros del Body | Validaciones en Controller |
|---|---|---|---|---|
| `signup` | POST /signup | `authService.signup` | `email`, `password`, `nombre`, `rol` (opcional) | Ninguna (delega a service) |
| `login` | POST /login | `authService.login` | `email`, `password` | Extrae ipAddress y userAgent del request |
| `refresh` | POST /refresh | `authService.refreshAccessToken` | `refreshToken` | Ninguna |
| `logout` | POST /logout | `authService.logout` | `refreshToken` (opcional) | Usa `req.user.id` del middleware authenticate |
| `me` | GET /me | `authService.getCurrentUser` | — | Usa `req.user.id` |
| `updateMe` | PATCH /me | `authService.updateCurrentUser` | Campos a actualizar | Usa `req.user.id` |
| `changePassword` | PATCH /me/password | `authService.changeCurrentUserPassword` | `password_actual`, `password_nueva` | Usa `req.user.id` |

**Formato de respuesta exitosa**: `{ success: true, data: { ... } }` o `{ success: true, message: "..." }`.

---

### 8.2. `data.controller.js`

| Método | Endpoint | Service | Parámetros | Validaciones |
|---|---|---|---|---|
| `getUsuarios` | GET /usuarios | `dataService.listUsuarios` | — | — |
| `getUsuario` | GET /usuarios/:id | `dataService.getUsuarioById` | `id` de params | 404 si no existe |
| `disableUsuario` | PATCH /usuarios/:id/disable | `dataService.updateUsuarioEstado` | `id` de params | — |
| `enableUsuario` | PATCH /usuarios/:id/enable | `dataService.updateUsuarioEstado` | `id` de params | — |
| `updateUsuario` | PATCH /usuarios/:id | `dataService.updateUsuario` | `id`, body con campos | — |
| `getRoles` | GET /roles | `dataService.listRoles` | — | — |
| `getZonas` | GET /zonas | `dataService.listZonas` | — | — |
| `getRutas` | GET /rutas | `dataService.listRutas` | — | — |
| `getRuta` | GET /rutas/:id | `dataService.getRutaById` | `id` de params | 404 si no existe |
| `getAuthUsers` | GET /users | `dataService.listAuthUsers` | — | — |
| `updateAuthUser` | PATCH /users/:id | `dataService.updateAuthUser` | `id`, body | — |
| `updateAuthUserStatus` | PATCH /users/:id/status | `dataService.updateAuthUserStatus` | `id`, `{ activo: bool }` | Valida que `activo` sea booleano |

---

### 8.3. `estadisticas.controller.js`

| Método | Endpoint | Service | Parámetros |
|---|---|---|---|
| `getUsuarios` | GET /estadisticas/usuarios | `estadisticasService.getEstadisticasUsuarios` | — |
| `getRutas` | GET /estadisticas/rutas | `estadisticasService.getEstadisticasRutas` | — |
| `getResiduos` | GET /estadisticas/residuos | `estadisticasService.getEstadisticasResiduos` | Query: `desde`, `hasta` |

---

### 8.4. `recoleccion.controller.js`

| Método | Endpoint | Service | Parámetros |
|---|---|---|---|
| `createRecoleccion` | POST /recolecciones | `recoleccionService.createRecoleccion` | Body: `idUnidad`, `idRuta`, `tipoResiduo`, `pesoKg` |
| `listRecolecciones` | GET /recolecciones | `recoleccionService.listRecolecciones` | Query: `idRuta`, `idUnidad`, `desde`, `hasta` |

---

### 8.5. `reporte.controller.js`

| Método | Endpoint | Service | Parámetros | Validaciones |
|---|---|---|---|---|
| `getDistritos` | GET /reportes/distritos | — (directo) | — | Solo retorna lista estática |
| `createReporte` | POST /reportes | `reporteService.createReporte` | Body + file `foto` | Usa `optionalAuthenticate` + Multer |
| `listReportes` | GET /reportes | `reporteService.listReportes` | Query: `estado`, `distrito` | — |
| `getReporte` | GET /reportes/:id | `reporteService.getReporteById` | `id` de params | 404 si no existe |
| `updateEstadoReporte` | PATCH /reportes/:id/estado | `reporteService.updateEstadoReporte` | `id`, `{ estado }` | Valida campo requerido `estado` |

---

### 8.6. `unidad.controller.js`

| Método | Endpoint | Service | Parámetros | Validaciones |
|---|---|---|---|---|
| `listUnidades` | GET /unidades | `unidadService.listUnidades` | — | — |
| `getUnidad` | GET /unidades/:id | `unidadService.getUnidadById` | `id` de params | 404 si no existe |
| `createUnidad` | POST /unidades | `unidadService.createUnidad` | Body | — |
| `updateUnidad` | PATCH /unidades/:id | `unidadService.updateUnidad` | `id`, body | — |
| `updateUnidadEstado` | PATCH /unidades/:id/estado | `unidadService.updateUnidadEstado` | `id`, `{ estado: bool }` | Valida que `estado` sea booleano |
| `registrarUbicacion` | POST /unidades/:id/ubicacion | `unidadService.registrarUbicacion` | `id`, body | — |
| `getUltimaUbicacion` | GET /unidades/:id/ubicacion | `unidadService.getUltimaUbicacion` | `id` de params | 404 NO_LOCATION_YET |
| `getHistorial` | GET /unidades/:id/historial | `unidadService.getHistorialUbicaciones` | `id`, query: `desde`, `hasta`, `limit` | — |

---

## 9. Middlewares

### 9.1. `authenticate` (`auth.middleware.js`)

**Propósito**: Verificar que la petición incluya un JWT válido y extraer los datos del usuario.

**Cuándo se ejecuta**: En todas las rutas protegidas que requieren autenticación.

**Flujo**:
1. Lee header `Authorization`.
2. Si no existe o no comienza con `Bearer ` → responde 401 `TOKEN_INVALID`.
3. Extrae el token (después de "Bearer ").
4. Verifica con `jwt.verify(token, config.jwt.secret)`.
5. Si `payload.type !== 'access'` → 401 `TOKEN_INVALID`.
6. Si todo ok: establece `req.user = { id: payload.sub, email: payload.email, rol: payload.rol }` y llama a `next()`.
7. Si `TokenExpiredError` → 403 `TOKEN_EXPIRED`.
8. Otro error → 401 `TOKEN_INVALID`.

### 9.2. `requireAdmin` (`auth.middleware.js`)

**Propósito**: Restringir endpoints solo para usuarios con rol `Administrador`.

**Cuándo se ejecuta**: Después de `authenticate`, en rutas que requieren privilegios de admin.

**Flujo**:
1. Verifica `req.user.rol !== 'Administrador'`.
2. Si no es admin → 403 `FORBIDDEN`.
3. Si es admin → `next()`.

### 9.3. `optionalAuthenticate` (`auth.middleware.js`)

**Propósito**: Intentar autenticar al usuario sin bloquear la petición si falla.

**Cuándo se ejecuta**: En `POST /api/reportes` (creación de reportes ciudadanos), para permitir reportes anónimos.

**Flujo**:
1. Si no hay header o no comienza con `Bearer ` → `next()` (sin autenticar).
2. Verifica el token.
3. Si es válido y type='access' → establece `req.user`.
4. Si el token es inválido → `next()` sin hacer nada (no bloquea).

### 9.4. Error Handlers (`error.middleware.js`)

#### `notFoundHandler`

- Se ejecuta cuando ninguna ruta coincide.
- Responde siempre 404 `NOT_FOUND`.

#### `errorHandler`

- Middleware de error con 4 parámetros `(err, req, res, _next)`.
- Clasifica errores según su `code` y `statusCode`:
  - `isValidation` → 400
  - `INVALID_CREDENTIALS` → 401
  - `EMAIL_EXISTS` → 400
  - `USER_INACTIVE` → 403
  - `TOKEN_EXPIRED` → 403
  - `TOKEN_INVALID`, `REFRESH_FAILED` → 401
  - `NOT_FOUND` → 404
  - `FORBIDDEN` → 403
  - Errores con `statusCode < 500` → se respetan (ej: 409 de transición inválida)
  - **Fallback**: 500 `SERVER_ERROR`

### 9.5. Rate Limiters (`rateLimiter.js`)

| Nombre | Ventana | Máximo | Propósito |
|---|---|---|---|
| `authLimiter` | 15 minutos | 20 peticiones | Endpoints de autenticación (previene fuerza bruta) |
| `generalLimiter` | 1 minuto | 100 peticiones | Toda la API (protección general contra abuso) |

### 9.6. Upload Middleware (`upload.middleware.js`)

| Aspecto | Configuración |
|---|---|
| **Almacenamiento** | `diskStorage` en `backend/uploads/reportes/` |
| **Naming** | UUID aleatorio + extensión original |
| **MIME permitidos** | `image/jpeg`, `image/png`, `image/webp` |
| **Tamaño máximo** | 5 MB |
| **Campo esperado** | `foto` (single file) |
| **Errores** | `FILE_TOO_LARGE` (400), `INVALID_FILE_TYPE` (400) |

---

## 10. Seguridad

### 10.1. JWT (JSON Web Token)

| Aspecto | Implementación |
|---|---|
| **Algoritmo** | HS256 (HMAC con SHA-256) |
| **Secreto** | `config.jwt.secret` de variable de entorno `JWT_SECRET` |
| **Access Token** | Expiración: configurable (default 15 min). Payload: `{ sub, email, rol, type: 'access' }` |
| **Refresh Token** | Expiración: configurable (default 7 días). Payload: `{ sub, type: 'refresh' }` |
| **Almacenamiento** | Access token: stateless. Refresh token: hash SHA256 en BD |
| **Rotación** | ❌ **No se implementa rotación de refresh tokens** |

### 10.2. Hash de Contraseñas

| Aspecto | Implementación |
|---|---|
| **Algoritmo** | bcryptjs con 10 rondas de sal |
| **Dónde se almacena** | Tabla `users`, columna `password_hash` |
| **Verificación** | `bcrypt.compare(password, hash)` |

### 10.3. Roles y Permisos

| Rol | Acceso |
|---|---|
| `Administrador` | Acceso total a todas las rutas protegidas |
| `Usuario` | Autenticación básica, CRUD de recolecciones, consulta de unidades, reportes |

**Roles válidos definidos en código**: `['Administrador', 'Usuario', 'Invitado', 'Municipalidad']`.

**Roles válidos para gestión desde API**: `['Administrador', 'Usuario']`.

**Roles definidos en base de datos (tabla `roles`)**: `['Administrador', 'Recolector', 'Ciudadano']`.

> **⚠️ Inconsistencia**: Los roles en la tabla `roles` (`Administrador`, `Recolector`, `Ciudadano`) no coinciden con los roles definidos en el código (`Administrador`, `Usuario`, `Invitado`, `Municipalidad`). Además, el sistema de auth usa `users.rol` (string libre) mientras que el sistema legado usa `usuarios.id_rol → roles.id_rol`.

### 10.4. Validaciones

- **Email**: regex de formato estándar, normalizado a minúsculas.
- **Password**: mínimo 8 caracteres, al menos 1 mayúscula, 1 minúscula, 1 número, 1 especial. Verificada contra la actual antes de cambiar.
- **Nombre**: 3-100 caracteres, solo letras, espacios y guiones.
- **Rol**: debe estar en lista blanca.
- **Coordenadas**: rangos válidos (-90 a 90, -180 a 180).
- **Tipos de residuo**: lista blanca.
- **Estados de reporte**: lista blanca con validación de transiciones.

### 10.5. Manejo de Credenciales

- La **service role key** de Supabase se usa solo del lado servidor (según `.env.example`).
- El backend **no expone** las credenciales de Supabase al cliente.
- Los tokens JWT se transmiten por header `Authorization: Bearer <token>`.
- No se almacenan contraseñas en texto plano.

### 10.6. Vulnerabilidades y Malas Prácticas Identificadas

| # | Problema | Severidad | Descripción |
|---|---|---|---|
| 1 | **JWT_SECRET hardcodeado como fallback** | ALTA | En `env.js`: `secret: process.env.JWT_SECRET || 'your-super-secret-key-change-in-production'`. Si alguien despliega sin configurar `JWT_SECRET`, todos los tokens se firmarían con un secreto público. |
| 2 | **Archivo legado expone SERVICE_KEY** | ALTA | En `backend/index.js` línea 7: `const SERVICE_KEY = process.env.SUPABASE_SERVICE_KEY;` y luego `'Authorization': Bearer ${SERVICE_KEY}`. Aunque es código no usado, un análisis superficial podría exponer esta práctica insegura. |
| 3 | **Sin rotación de refresh tokens** | MEDIA | Cada vez que se renueva un access token, el refresh token original sigue siendo válido. Si un refresh token es comprometido, puede usarse indefinidamente hasta su expiración o revocación manual. |
| 4 | **logout() no verifica resultado** | MEDIA | `auth.service.logout()` ejecuta queries UPDATE sin verificar si se aplicaron correctamente. Si la BD falla silenciosamente, el token no se revoca. |
| 5 | **Problema N+1 en listUnidades()** | BAJA | `unidad.service.listUnidades()` hace una consulta por cada unidad para obtener su última ubicación (N+1). Con muchas unidades, esto podría ser ineficiente. |
| 6 | **Falta de rate limiting en rutas globales** | MEDIA | El rate limit general es de 100 req/min. No hay límites específicos para rutas críticas como `/api/usuarios`, `/api/users`, etc. |
| 7 | **Variables de entorno no validadas estrictamente** | BAJA | En `env.js`, si faltan variables críticas solo se emite un warning, no se detiene la aplicación. El servidor podría arrancar en un estado inconsistente. |
| 8 | **CORS con `origin: '*'`** | BAJA | La configuración permite `*` por defecto. Aunque es configurable via `CORS_ORIGIN`, el default permite cualquier origen. |

---

## 11. Flujo Completo de una Petición

### Ejemplo: `POST /api/auth/login`

**Paso 1: Petición HTTP**
```http
POST /api/auth/login HTTP/1.1
Host: localhost:8080
Content-Type: application/json

{
  "email": "usuario@example.invalid",
  "password": "VALOR_LOCAL"
}
```

**Paso 2: Express App** (`src/app.js`)
```text
Request ──► Helmet (seguridad HTTP headers)
          ──► CORS (validar origen)
          ──► express.json() (parsear body)
          ──► generalLimiter (100 req/min)
```

**Paso 3: Enrutamiento** (`src/routes/auth.routes.js`)
```text
Request ──► Match: POST /api/auth/login
          ──► authLimiter (20 req/15 min)
          ──► authController.login
```

**Paso 4: Controller** (`src/controllers/auth.controller.js`)
```javascript
login(req, res, next) {
  1. Extrae { email, password } del body
  2. Obtiene ipAddress y userAgent
  3. Llama authService.login({ email, password, ipAddress, userAgent })
  4. Recibe { user, accessToken, refreshToken }
  5. Formatea user con formatUser()
  6. Responde 200 { success: true, data: { user, accessToken, refreshToken, expiresIn } }
}
```

**Paso 5: Service** (`src/services/auth.service.js`)
```javascript
login({ email, password, ipAddress, userAgent }) {
  1. Valida formato del email ✓
  2. Valida que password no esté vacío ✓
  3. Busca usuario en BD: `SELECT * FROM users WHERE email = $1`
     └── No encontrado → logLoginAttempt(success=false) → 401
  4. Verifica user.activo === true
     └── Inactivo → logLoginAttempt(success=false) → 403
  5. Compara password: bcrypt.compare(password, user.password_hash)
     └── No coincide → logLoginAttempt(success=false) → 401
  6. Genera accessToken con jwt.sign({ sub, email, rol, type: 'access' }, secret, { expiresIn: '15m' })
  7. Genera refreshToken con jwt.sign({ sub, type: 'refresh' }, secret, { expiresIn: '7d' })
  8. Hash del refreshToken con SHA256
  9. Guarda en BD: INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
  10. Actualiza ultimo_login: UPDATE users SET ultimo_login = NOW()
  11. logLoginAttempt(success=true)
  12. Retorna { user, accessToken, refreshToken }
}
```

**Paso 6: Supabase** (PostgreSQL)
```sql
-- Buscar usuario
SELECT * FROM users WHERE email = 'usuario@example.invalid';

-- Guardar refresh token
INSERT INTO refresh_tokens (user_id, token_hash, expires_at)
VALUES ('uuid', 'sha256hash', '2026-07-27T22:42:00Z');

-- Actualizar último login
UPDATE users SET ultimo_login = NOW() WHERE id = 'uuid';

-- Auditoría
INSERT INTO login_audit (email, user_id, ip_address, user_agent, success)
VALUES ('usuario@example.invalid', 'uuid', '::1', 'PostmanRuntime/7.36.0', true);
```

**Paso 7: Respuesta**
```json
{
  "success": true,
  "data": {
    "user": {
      "id": "550e8400-e29b-41d4-a716-000000000",
      "email": "usuario@example.invalid",
      "nombre": "Admin UNSAAC",
      "rol": "Administrador",
      "activo": true,
      "createdAt": "2026-01-15T10:30:00.000Z",
      "ultimoLogin": "2026-07-20T22:42:00.000Z"
    },
    "accessToken": "VALOR_LOCAL",
    "refreshToken": "VALOR_LOCAL",
    "expiresIn": 900
  }
}
```

### Diagrama Completo

```text
Cliente (Flutter / Postman)
    │
    │  POST /api/auth/login
    │  Authorization: none
    │  Body: { email, password }
    ▼
┌─────────────────────────────────────────────────────────────────────┐
│  EXPRESS APP                                                        │
│  ┌──────────┐  ┌──────┐  ┌───────────────┐  ┌──────────────────┐  │
│  │  Helmet  │→ │ CORS │→│ express.json() │→ │ generalLimiter   │  │
│  └──────────┘  └──────┘  └───────────────┘  │ (100 req/min)    │  │
│                                             └──────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────────────────────────────┐
│  ROUTES: auth.routes.js                                             │
│  ┌────────────────────────────┐  ┌───────────────────────────────┐  │
│  │  authLimiter (20/15min)    │→│  authController.login()       │  │
│  └────────────────────────────┘  └───────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────────────────────────────┐
│  CONTROLLER: auth.controller.js                                     │
│                                                                     │
│  1. Extraer: email, password del body                               │
│  2. Extraer: ipAddress, userAgent del request                       │
│  3. Invocar: authService.login(...)                                 │
│  4. Formatear: formatUser(user)                                     │
│  5. Responder: JSON { success, data }                               │
└─────────────────────────────────────────────────────────────────────┘
    │
    ▼
┌──────────────────────────────────────────────────────────────────────────────────┐
│  SERVICE: auth.service.js                                                         │
│                                                                                    │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────┐    ┌─────────────────┐ │
│  │  Validar     │    │  Buscar user  │    │  Verificar   │    │   Generar       │ │
│  │  entrada     │───→│  en BD       │───→│  password    │───→│   Tokens        │ │
│  └──────────────┘    └──────────────┘    │  (bcrypt)    │    └─────────────────┘ │
│                                          └──────────────┘                        │
│                                                                                    │
│  ┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐             │
│  │  Guardar refresh│───→│  Actualizar      │───→│  Audit trail    │             │
│  │  token (hashed) │    │  ultimo_login    │    │  login_audit    │             │
│  └─────────────────┘    └──────────────────┘    └─────────────────┘             │
└──────────────────────────────────────────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────────────────────────────┐
│  SUPABASE (PostgreSQL)                                              │
│                                                                     │
│  ┌──────────────────────────────┐                                   │
│  │  users                       │  SELECT ... WHERE email = ?       │
│  │  refresh_tokens              │  INSERT INTO ...                  │
│  │  login_audit                 │  INSERT INTO ...                  │
│  └──────────────────────────────┘                                   │
└─────────────────────────────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────────────────────────────┐
│  RESPONSE (HTTP 200)                                                │
│                                                                     │
│  { "success": true, "data": { user, accessToken, refreshToken,     │
│                               expiresIn: 900 } }                    │
└─────────────────────────────────────────────────────────────────────┘
```

---

## 12. Problemas Encontrados

### 12.1. Rutas Huérfanas en `auth.routes.js`

**Problema**: Las rutas `PATCH /me` y `PATCH /me/avatar` están definidas en `auth.routes.js` (líneas 14 y 18) pero **NO EXISTEN** las funciones correspondientes en `auth.controller.js`.

```javascript
// auth.routes.js - LÍNEAS QUE FALLARÁN EN RUNTIME
router.patch('/me', authenticate, authController.updateProfile);      // ❌ updateProfile NO EXISTE
router.patch('/me/avatar', authenticate, authController.updateAvatar); // ❌ updateAvatar NO EXISTE
```

**Impacto**: Si un cliente intenta llamar a estos endpoints, el servidor lanzará un error 500 porque las funciones son `undefined`.

### 12.2. Archivo Legado `backend/index.js`

**Problema**: Existe un archivo `backend/index.js` en CommonJS que define dos endpoints (`GET /api/users` y `POST /api/users/disable`) de forma directa, sin usar la arquitectura de capas. Este archivo **no es el entry point activo** (`package.json` apunta a `src/index.js`).

**Impacto**:
- Confusión para desarrolladores nuevos.
- Código duplicado: las mismas funcionalidades existen en `data.controller.js` / `data.service.js`.
- Riesgo de que alguien ejecute `node index.js` y crea que el backend funciona (parcialmente).

### 12.3. Archivo Muerto `routes.txt`

**Problema**: `src/routes/routes.txt` contiene la concatenación literal de todos los archivos de rutas en un solo documento de texto con extensión `.txt`.

**Impacto**: No tiene ningún propósito funcional y puede confundir sobre cuál es la fuente de verdad de las rutas.

### 12.4. Inconsistencia de Roles

**Problema**: Existen **tres definiciones diferentes** de roles:

1. **Código (`jwt.js`)**: `['Administrador', 'Usuario', 'Invitado', 'Municipalidad']`
2. **Base de datos (`roles` table)**: `'Administrador'`, `'Recolector'`, `'Ciudadano'`
3. **Código (`data.service.js`)**: Solo `['Administrador', 'Usuario']` para gestión de auth users

**Impacto**: Un usuario podría tener un rol que existe en una definición pero no en otra, causando comportamientos inconsistentes.

### 12.5. Dos Sistemas de Usuarios Paralelos

**Problema**: El sistema tiene dos tablas de usuarios:

- `users`: Sistema moderno de autenticación JWT (con `password_hash`, `rol` como string)
- `usuarios`: Sistema legado (con `id_rol → roles`, `id_zona → zonas`, su propio `password_hash`, y `auth_id → users`)

**Impacto**: Duplicación de datos, mantenimiento complejo, posibilidad de inconsistencia entre ambas tablas. No está claro si ambos sistemas deben coexistir o si `usuarios` está en proceso de migración.

### 12.6. Tablas Faltantes en `schemata.txt`

**Problema**: El archivo `schemata.txt` no incluye las siguientes tablas que el código utiliza:

| Tabla | Usada por |
|---|---|
| `unidades_recoleccion` | `unidad.service.js`, `estadisticas.service.js` |
| `ubicaciones_unidad` | `unidad.service.js` |
| `recolecciones` | `recoleccion.service.js`, `estadisticas.service.js` |
| `login_audit` | `auth.service.js` |

Además, `schemata.txt` no documenta las columnas `updated_at` y `resuelto_por` en `reportes_malos_trabajos`, ni los índices definidos en `schema.sql`.

### 12.7. Sin Validación de Refresh Token Rotation

**Problema**: `auth.service.refreshAccessToken()` genera un nuevo access token pero **no invalida el refresh token usado** ni genera uno nuevo. Esto significa que:

- Un refresh token comprometido puede usarse múltiples veces.
- La función `saveRefreshToken()` solo se llama en `login()`, no en `refresh()`.

---

## 13. Recomendaciones

### Prioridad Alta

| # | Recomendación | Problema que resuelve | Beneficio Esperado |
|---|---|---|---|
| 1 | **Eliminar o implementar rutas huérfanas** en `auth.routes.js`: borrar las rutas `PATCH /me` y `PATCH /me/avatar` si no se necesitan, o implementar `updateProfile()` y `updateAvatar()` en el controller. | 12.1 - Rutas huérfanas | Evita errores 500 inesperados en producción |
| 2 | **Eliminar `backend/index.js`** (archivo legado) del repositorio. | 12.2 - Código muerto | Elimina confusión y riesgo de ejecución incorrecta |
| 3 | **Configurar JWT_SECRET obligatorio**: en `env.js`, cambiar el fallback `|| 'your-super-secret-key-change-in-production'` para que lance un error y detenga el servidor si no está configurado. | 10.6.1 - JWT hardcodeado | Previene firmar tokens con secreto público |
| 4 | **Implementar rotación de refresh tokens**: al usar `refresh()`, invalidar el refresh token anterior y generar uno nuevo, actualizando la BD. | 12.7 - Sin rotación | Limita la ventana de exposición de tokens comprometidos |

### Prioridad Media

| # | Recomendación | Problema que resuelve | Beneficio Esperado |
|---|---|---|---|
| 5 | **Unificar sistema de roles**: Definir una sola fuente de verdad para roles (idealmente en la tabla `roles` de BD) y alinear las validaciones del código con los datos reales. | 12.4 - Inconsistencia de roles | Comportamiento predecible y mantenible |
| 6 | **Actualizar `schemata.txt`**: Incluir todas las tablas faltantes (`unidades_recoleccion`, `ubicaciones_unidad`, `recolecciones`, `login_audit`) y columnas faltantes (`updated_at`, `resuelto_por`). | 12.6 - Documentación incompleta | Documentación precisa y confiable |
| 7 | **Agregar rate limiting específico** para rutas sensibles: `/api/usuarios`, `/api/users`, `/api/reportes` con límites diferentes. | 10.6.6 - Falta rate limiting | Mitiga ataques de enumeración y fuerza bruta |
| 8 | **Mejorar `logout()`**: Verificar el resultado de las queries de revocación y lanzar error si fallan. | 10.6.4 - Logout sin verificación | Garantiza que los tokens se revoquen efectivamente |

### Prioridad Baja

| # | Recomendación | Problema que resuelve | Beneficio Esperado |
|---|---|---|---|
| 9 | **Optimizar `listUnidades()`**: Reemplazar el patrón N+1 con una sola consulta que use JOIN o subquery para obtener la última ubicación. | 10.6.5 - Problema N+1 | Mejora rendimiento con muchas unidades |
| 10 | **Eliminar `routes.txt`** del repositorio. | 12.3 - Archivo muerto | Limpieza del código base |
| 11 | **Validar variables de entorno al arrancar**: Detener el servidor si faltan variables críticas en lugar de solo emitir warning. | 10.6.7 - Validación laxa | Previene estados inconsistentes |
| 12 | **Considerar migración o integración** de las tablas `usuarios` y `users`. Definir una estrategia clara: si `usuarios` es legado, documentar el plan de migración. | 12.5 - Dos sistemas de usuarios | Simplifica la arquitectura a largo plazo |

---

## 14. Glosario

| Término | Definición |
|---|---|
| **Access Token** | Token JWT de corta duración (15 min por defecto) que se envía en el header `Authorization: Bearer <token>` para autenticar peticiones a la API. |
| **bcrypt** | Algoritmo de hash de contraseñas que incorpora sal (salt) para proteger contra ataques de rainbow table. El backend usa 10 rondas de sal. |
| **Bearer Token** | Esquema de autenticación HTTP donde el token se incluye en el header `Authorization` con el prefijo `Bearer `. |
| **Controller** | Capa de la arquitectura que recibe la petición HTTP, orquesta la lógica y envía la respuesta. No contiene lógica de negocio. |
| **CORS (Cross-Origin Resource Sharing)** | Mecanismo de seguridad HTTP que permite o restringe peticiones desde dominios diferentes al del servidor. |
| **Express** | Framework web para Node.js que facilita la creación de APIs REST mediante el uso de middleware y enrutamiento. |
| **Hash** | Función unidireccional que transforma datos en una cadena de longitud fija. Se usa para almacenar contraseñas (bcrypt) y refresh tokens (SHA256). |
| **Helmet** | Middleware de Express que configura headers HTTP de seguridad (CSP, X-Frame-Options, XSS Protection, etc.). |
| **HTTP Status** | Códigos de respuesta HTTP estándar: 200 (OK), 201 (Created), 400 (Bad Request), 401 (Unauthorized), 403 (Forbidden), 404 (Not Found), 409 (Conflict), 500 (Internal Server Error). |
| **JWT (JSON Web Token)** | Estándar abierto (RFC 7519) para la transmisión segura de información entre partes como un objeto JSON firmado digitalmente. El backend usa HS256 (HMAC con SHA-256). |
| **Middleware** | Función que se ejecuta durante el ciclo de vida de una petición HTTP, antes de llegar al controlador. Puede modificar `req`, `res` o detener la petición. |
| **Multer** | Middleware de Express para manejar `multipart/form-data`, usado para la subida de archivos (fotos de reportes). |
| **N+1 Problem** | Problema de rendimiento donde se ejecuta una consulta principal + N consultas adicionales (una por cada fila). Ocurre en `listUnidades()` al obtener la última ubicación. |
| **Rate Limiting** | Técnica de control de tráfico que limita el número de peticiones que un cliente puede hacer en un período de tiempo. Previene abusos y ataques de fuerza bruta. |
| **Refresh Token** | Token JWT de larga duración (7 días por defecto) usado para obtener nuevos access tokens sin requerir credenciales. Se almacena hasheado en la base de datos. |
| **RLS (Row Level Security)** | Políticas de seguridad a nivel de fila en PostgreSQL/Supabase que restringen qué filas puede ver/modificar un usuario según su identidad. |
| **Route** | Definición de un endpoint HTTP que asocia un método (GET, POST, PATCH, DELETE) y un path con un controlador y middlewares. |
| **Service** | Capa de la arquitectura que contiene la lógica de negocio. Interactúa con la base de datos y realiza validaciones, transformaciones y cálculos. |
| **SHA256** | Función hash criptográfica de 256 bits. Se usa para hashear refresh tokens antes de almacenarlos en la base de datos. |
| **Supabase** | Plataforma backend como servicio (BaaS) que proporciona base de datos PostgreSQL, autenticación, almacenamiento y API REST. El backend la usa como base de datos principal. |
| **Token Rotation** | Práctica de seguridad donde cada vez que se usa un refresh token, se invalida el anterior y se emite uno nuevo. Actualmente **no implementada** en este backend. |

---


---

## Anexo A. Variables de Entorno

Este anexo documenta todas las variables de entorno utilizadas por el backend, obtenidas del archivo `.env.example` y del código fuente en `src/config/env.js`.

### Listado Completo

#### `PORT`

| Atributo | Valor |
|---|---|
| **Obligatoria** | No |
| **Valor por defecto** | `8080` |
| **Definida en** | `.env.example`, `env.js` (línea 14) |
| **Dónde se utiliza** | `src/index.js` (`app.listen(config.port)`), `env.js` (`config.port`) |
| **Propósito** | Define el puerto en el que el servidor Express escuchará peticiones HTTP |
| **Riesgos de configuración incorrecta** | Si no se define, el servidor usará el puerto 8080. Si el puerto está ocupado, el servidor fallará al iniciar |

#### `NODE_ENV`

| Atributo | Valor |
|---|---|
| **Obligatoria** | No |
| **Valor por defecto** | `development` |
| **Definida en** | `.env.example`, `env.js` (línea 15) |
| **Dónde se utiliza** | `src/index.js` (solo se loggea), `env.js` (`config.nodeEnv`) |
| **Propósito** | Indica el entorno de ejecución (development, production, test). Actualmente solo se usa para información, no cambia comportamiento |
| **Riesgos de configuración incorrecta** | Bajo. No afecta la funcionalidad actual, pero podría hacerlo en el futuro si se agregan validaciones de entorno |

#### `SUPABASE_URL`

| Atributo | Valor |
|---|---|
| **Obligatoria** | Sí |
| **Valor por defecto** | Ninguno |
| **Definida en** | `.env.example`, `env.js` (validada en línea 5 de required) |
| **Dónde se utiliza** | `src/config/supabase.js` (creación del cliente Supabase), `src/config/env.js` (`config.supabase.url`) |
| **Propósito** | URL del proyecto de Supabase. Es la dirección base para todas las llamadas a la API REST y al cliente de Supabase |
| **Riesgos de configuración incorrecta** | **Alto**. Sin esta variable, el cliente de Supabase no se puede inicializar y todas las operaciones de base de datos fallarán |

#### `SUPABASE_SERVICE_ROLE_KEY`

| Atributo | Valor |
|---|---|
| **Obligatoria** | Sí |
| **Valor por defecto** | Ninguno |
| **Definida en** | `.env.example`, `env.js` (validada en línea 5 de required) |
| **Dónde se utiliza** | `src/config/supabase.js` (clave de autenticación del cliente), `src/config/env.js` (`config.supabase.serviceRoleKey`) |
| **Propósito** | Clave de servicio (service_role key) de Supabase. Proporciona acceso administrativo total a la base de datos, bypassando todas las políticas RLS |
| **Riesgos de configuración incorrecta** | **Crítico**. Si se expone al cliente (frontend), cualquier persona tendría acceso administrativo total a la base de datos. Si no se configura, el backend no puede operar |

#### `JWT_SECRET`

| Atributo | Valor |
|---|---|
| **Obligatoria** | Sí |
| **Valor por defecto** | `'your-super-secret-key-change-in-production'` (fallback hardcodeado) |
| **Definida en** | `.env.example`, `env.js` (línea 21 con fallback) |
| **Dónde se utiliza** | `src/utils/jwt.js` (firma y verificación de tokens), `src/middleware/auth.middleware.js` (validación), `src/config/env.js` (`config.jwt.secret`) |
| **Propósito** | Secreto utilizado para firmar y verificar todos los tokens JWT (access y refresh). Es la base de la seguridad de la autenticación |
| **Riesgos de configuración incorrecta** | **Crítico**. Si se usa el valor por defecto en producción, cualquier persona puede firmar tokens JWT válidos y suplantar cualquier usuario. Es la vulnerabilidad más grave del backend |

#### `JWT_ACCESS_EXPIRES_IN`

| Atributo | Valor |
|---|---|
| **Obligatoria** | No |
| **Valor por defecto** | `'15m'` |
| **Definida en** | `.env.example`, `env.js` (línea 22) |
| **Dónde se utiliza** | `src/utils/jwt.js` (`generateAccessToken`), `src/config/env.js` (`config.jwt.accessExpiresIn`) |
| **Propósito** | Tiempo de expiración del access token. Formato: número + unidad (m = minutos, h = horas, d = días) |
| **Riesgos de configuración incorrecta** | **Medio**. Un valor muy alto (ej. `30d`) mantiene los tokens válidos por mucho tiempo, aumentando la ventana de exposición si un token es comprometido. Un valor muy bajo (ej. `1m`) fuerza renovaciones frecuentes |

#### `JWT_REFRESH_EXPIRES_IN`

| Atributo | Valor |
|---|---|
| **Obligatoria** | No |
| **Valor por defecto** | `'7d'` |
| **Definida en** | `.env.example`, `env.js` (línea 23) |
| **Dónde se utiliza** | `src/utils/jwt.js` (`generateRefreshToken`, `getRefreshTokenExpiry`), `src/config/env.js` (`config.jwt.refreshExpiresIn`) |
| **Propósito** | Tiempo de expiración del refresh token. Formato: número + unidad |
| **Riesgos de configuración incorrecta** | **Medio**. Un valor muy alto mantiene las sesiones activas por mucho tiempo. Un valor muy bajo fuerza al usuario a iniciar sesión frecuentemente |

#### `CORS_ORIGIN`

| Atributo | Valor |
|---|---|
| **Obligatoria** | No |
| **Valor por defecto** | `'*'` |
| **Definida en** | `.env.example`, `env.js` (línea 27) |
| **Dónde se utiliza** | `src/app.js` (configuración de CORS en línea 28-31) |
| **Propósito** | Define qué orígenes tienen permitido hacer peticiones al backend. Si es `'*'`, se permite cualquier origen. Se pueden especificar múltiples orígenes separados por coma |
| **Riesgos de configuración incorrecta** | **Medio**. Con `'*'` en producción, cualquier sitio web puede hacer peticiones a la API desde el navegador del usuario, lo que podría exponer datos si el usuario está autenticado |

### Resumen de Variables Requeridas

| Variable | ¿Obligatoria? | ¿Tiene fallback seguro? |
|---|---|---|
| `SUPABASE_URL` | Sí | No (fallaría con error) |
| `SUPABASE_SERVICE_ROLE_KEY` | Sí | No (fallaría con error) |
| `JWT_SECRET` | Sí | **No** (fallback inseguro hardcodeado) |
| `PORT` | No | Sí (8080) |
| `JWT_ACCESS_EXPIRES_IN` | No | Sí (15m) |
| `JWT_REFRESH_EXPIRES_IN` | No | Sí (7d) |
| `CORS_ORIGIN` | No | Sí (`'*'`, pero inseguro para producción) |

---

## Anexo B. Dependencias del Proyecto

Este anexo documenta todas las dependencias declaradas en `package.json`.

### Dependencias de Producción

| # | Paquete | Versión | Propósito | Archivos donde se utiliza | ¿Crítica o Auxiliar? |
|---|---|---|---|---|---|
| 1 | `@supabase/supabase-js` | ^2.49.1 | Cliente oficial de Supabase para Node.js. Permite conectarse a la base de datos PostgreSQL, ejecutar consultas y utilizar la API REST de Supabase. | `src/config/supabase.js` | **Crítica** — Sin ella no hay acceso a base de datos |
| 2 | `bcryptjs` | ^3.0.2 | Biblioteca para hash y verificación de contraseñas usando el algoritmo bcrypt con 10 rondas de sal. Implementación pura en JavaScript (sin dependencias nativas). | `src/utils/password.js` | **Crítica** — Seguridad de contraseñas |
| 3 | `cors` | ^2.8.5 | Middleware de Express para habilitar CORS (Cross-Origin Resource Sharing). Controla qué orígenes pueden acceder a la API. | `src/app.js` | **Auxiliar** — Necesaria para peticiones cross-origin |
| 4 | `dotenv` | ^16.4.7 | Carga variables de entorno desde un archivo `.env` a `process.env`. Facilita la configuración del entorno sin variables de sistema. | `src/config/env.js` | **Crítica** — Sin ella no se cargan las variables de entorno |
| 5 | `express` | ^4.21.2 | Framework web minimalista y flexible para Node.js. Proporciona sistema de routing, middleware, manejo de peticiones/respuestas HTTP. | `src/app.js`, todos los archivos de routes y controllers | **Crítica** — Framework base del backend |
| 6 | `express-rate-limit` | ^7.5.0 | Middleware para limitar la tasa de peticiones HTTP. Previene ataques de fuerza bruta y abusos. | `src/middleware/rateLimiter.js` | **Auxiliar** — Seguridad, pero no bloqueante |
| 7 | `helmet` | ^8.0.0 | Middleware de Express que configura diversos headers HTTP de seguridad (CSP, X-Frame-Options, XSS Filter, etc.) para proteger contra vulnerabilidades web comunes. | `src/app.js` | **Auxiliar** — Seguridad, capa de protección adicional |
| 8 | `jsonwebtoken` | ^9.0.2 | Implementación de JSON Web Tokens (JWT) para Node.js. Permite firmar, verificar y decodificar tokens JWT utilizando algoritmos HMAC y RSA. | `src/utils/jwt.js`, `src/middleware/auth.middleware.js` | **Crítica** — Base del sistema de autenticación |
| 9 | `multer` | ^1.4.5-lts.2 | Middleware de Express para manejar `multipart/form-data`, usado principalmente para la subida de archivos. Almacena archivos en disco. | `src/middleware/upload.middleware.js` | **Auxiliar** — Solo para subida de fotos en reportes |

### Dependencias de Desarrollo

| # | Paquete | Versión | Propósito |
|---|---|---|---|
| — | **Ninguna** | — | El proyecto no declara dependencias de desarrollo en `package.json`. No hay herramientas de testing, linting, type-checking ni compilación configuradas. |

> **Nota**: La ausencia total de dependencias de desarrollo indica que el proyecto no cuenta con configuración de pruebas automatizadas, linter (ESLint), formateador (Prettier), o verificación de tipos, lo cual es una debilidad para el mantenimiento a largo plazo.

---

## Anexo C. Códigos HTTP utilizados

Este anexo documenta todos los códigos de estado HTTP que el backend puede retornar, basados en el análisis del código fuente.

| Código | Nombre | Cuándo se utiliza | Endpoints que lo devuelven | Ejemplos |
|---|---|---|---|---|
| **200** | OK | Petición exitosa con datos en la respuesta. Es el código más común en toda la API. | Todos los endpoints GET, PATCH exitosos, POST /login, POST /refresh, POST /logout | `GET /api/roles` → `200 { success: true, data: { roles: [...] } }` |
| **201** | Created | Recurso creado exitosamente. Se usa en endpoints de creación. | `POST /api/auth/signup`, `POST /api/reportes`, `POST /api/unidades`, `POST /api/unidades/:id/ubicacion`, `POST /api/recolecciones` | `POST /api/auth/signup` → `201 { success: true, data: { user: {...} } }` |
| **400** | Bad Request | Error de validación de datos de entrada. Incluye campos inválidos, faltantes, o formatos incorrectos. | Múltiples endpoints de creación y actualización | `PATCH /api/usuarios/:id/disable` sin id válido → `400 { error: { code: 'BAD_REQUEST', message: '...' } }` |
| **401** | Unauthorized | Token JWT no proporcionado, inválido, o credenciales incorrectas. | Todos los endpoints protegidos con `authenticate`, `POST /api/auth/login` | `GET /api/usuarios` sin token → `401 { error: { code: 'TOKEN_INVALID', message: '...' } }` |
| **403** | Forbidden | Token válido pero el usuario no tiene permisos (rol incorrecto) o la cuenta está desactivada. Token expirado. | Endpoints con `requireAdmin`, `POST /api/auth/login` (usuario inactivo), endpoints protegidos (token expirado) | `GET /api/usuarios` con rol Usuario → `403 { error: { code: 'FORBIDDEN', message: '...' } }` |
| **404** | Not Found | Recurso solicitado no encontrado en la base de datos, o ruta no definida. | `GET /api/usuarios/:id`, `GET /api/rutas/:id`, `GET /api/reportes/:id`, `GET /api/unidades/:id`, y rutas inexistentes | `GET /api/usuarios/9999` → `404 { error: { code: 'NOT_FOUND', message: '...' } }` |
| **409** | Conflict | Conflicto en la operación, típicamente por una transición de estado inválida. | `PATCH /api/reportes/:id/estado` (transición inválida de Resuelto → Pendiente) | `PATCH /api/reportes/5/estado` con estado "Pendiente" cuando ya está "Resuelto" → `409` |
| **500** | Internal Server Error | Error interno del servidor no manejado específicamente. También se usa como fallback genérico del errorHandler. | Cualquier endpoint cuando ocurre un error inesperado en la base de datos o en el código | Error de conexión con Supabase → `500 { error: { code: 'SERVER_ERROR', message: '...' } }` |

### Mapa de Códigos por Tipo de Error

```text
Errores del Cliente (4xx):
├── 400 - Bad Request (validaciones, campos inválidos)
├── 401 - Unauthorized (sin token, token inválido, credenciales incorrectas)
├── 403 - Forbidden (sin permisos, cuenta inactiva, token expirado)
├── 404 - Not Found (recurso no existe, ruta no definida)
└── 409 - Conflict (transiciones de estado inválidas)

Errores del Servidor (5xx):
└── 500 - Internal Server Error (fallo inesperado)

Éxito (2xx):
├── 200 - OK (petición exitosa con datos)
└── 201 - Created (recurso creado exitosamente)
```

---

## Anexo D. Códigos de Error

Este anexo documenta todos los códigos de error personalizados definidos en el backend. Cada código representa un tipo específico de error de negocio o seguridad.

| Código | Dónde se genera | Significado | Endpoints que pueden devolverlo | Código HTTP |
|---|---|---|---|---|
| `INVALID_CREDENTIALS` | `auth.service.js` (login) | Email no encontrado o contraseña incorrecta | `POST /api/auth/login` | 401 |
| `USER_INACTIVE` | `auth.service.js` (login) | La cuenta del usuario está desactivada | `POST /api/auth/login` | 403 |
| `EMAIL_EXISTS` | `auth.service.js` (signup) | El email ya está registrado en el sistema | `POST /api/auth/signup` | 400 |
| `TOKEN_EXPIRED` | `auth.middleware.js` (authenticate), `auth.service.js` (refreshAccessToken) | El token JWT ha expirado | Todos los endpoints protegidos, `POST /api/auth/refresh` | 403 |
| `TOKEN_INVALID` | `auth.middleware.js` (authenticate), `auth.service.js` (refreshAccessToken) | El token no es válido (mal formado, tipo incorrecto, firma inválida) | Todos los endpoints protegidos, `POST /api/auth/refresh` | 401 |
| `REFRESH_FAILED` | `auth.service.js` (refreshAccessToken) | No se pudo renovar el access token (refresh token no encontrado, revocado, expirado, o usuario inactivo) | `POST /api/auth/refresh` | 401 |
| `NOT_FOUND` | Varios services y `error.middleware.js` | El recurso solicitado no existe en la base de datos | `GET/PATCH /api/usuarios/:id`, `GET /api/rutas/:id`, `GET /api/reportes/:id`, `GET/PATCH /api/unidades/:id`, etc. | 404 |
| `FORBIDDEN` | `auth.middleware.js` (requireAdmin), `error.middleware.js` | El usuario no tiene permisos para realizar la operación | Todos los endpoints con `requireAdmin` | 403 |
| `SERVER_ERROR` | `error.middleware.js` (fallback genérico) | Error interno del servidor no clasificado | Cualquier endpoint en caso de error inesperado | 500 |
| `FIELD_REQUIRED` | `reporte.controller.js`, `auth.service.js` (indirectamente) | Un campo obligatorio no fue proporcionado | `PATCH /api/reportes/:id/estado`, `POST /api/auth/signup` | 400 |
| `BAD_REQUEST` | `data.service.js`, `unidad.service.js`, `reporte.service.js` | Solicitud inválida (payload vacío, campos inválidos) | `PATCH /api/usuarios/:id`, `PATCH /api/users/:id`, `PATCH /api/unidades/:id`, `PATCH /api/unidades/:id/estado` | 400 |
| `INVALID_ESTADO` | `reporte.service.js` | El estado proporcionado no está en la lista de estados válidos | `PATCH /api/reportes/:id/estado` | 400 |
| `INVALID_TRANSITION` | `reporte.service.js` | Transición de estado no permitida (ej: de Resuelto a Pendiente) | `PATCH /api/reportes/:id/estado` | 409 |
| `INVALID_TIPO_RESIDUO` | `recoleccion.service.js` | El tipo de residuo no está en la lista de tipos válidos | `POST /api/recolecciones` | 400 |
| `INVALID_PESO` | `recoleccion.service.js` | El peso debe ser un número mayor a 0 | `POST /api/recolecciones` | 400 |
| `INVALID_ROL` | `data.service.js` | El rol proporcionado no es válido para la operación | `PATCH /api/users/:id` | 400 |
| `USER_NOT_FOUND` | `auth.service.js` | El usuario autenticado no fue encontrado en la base de datos | `GET /api/auth/me`, `PATCH /api/auth/me`, `PATCH /api/auth/me/password` | 404 |
| `INVALID_PASSWORD` | `auth.service.js` | La contraseña actual proporcionada es incorrecta | `PATCH /api/auth/me/password` | 400 |
| `PASSWORD_EMPTY` | `auth.service.js`, `utils/jwt.js` | La contraseña no puede estar vacía | `POST /api/auth/login` | 400 |
| `CODE_REQUIRED` | `unidad.service.js` | El código de la unidad es obligatorio | `POST /api/unidades` | 400 |
| `NAME_REQUIRED` | `unidad.service.js` | El nombre de la unidad es obligatorio | `POST /api/unidades` | 400 |
| `CODE_EXISTS` | `unidad.service.js` | Ya existe una unidad con ese código (unique constraint) | `POST /api/unidades` | 400 |
| `LOCATION_REQUIRED` | `unidad.service.js` | Latitud y longitud son obligatorias para registrar ubicación | `POST /api/unidades/:id/ubicacion` | 400 |
| `INVALID_COORDINATES` | `unidad.service.js`, `reporte.validation.js` | Las coordenadas geográficas están fuera de rango | `POST /api/unidades/:id/ubicacion`, `POST /api/reportes` | 400 |
| `NO_LOCATION_YET` | `unidad.controller.js` | La unidad todavía no ha reportado ninguna ubicación | `GET /api/unidades/:id/ubicacion` | 404 |
| `DESCRIPTION_REQUIRED` | `reporte.validation.js` | La descripción del incidente es obligatoria | `POST /api/reportes` | 400 |
| `DISTRICT_REQUIRED` | `reporte.validation.js` | El distrito es obligatorio | `POST /api/reportes` | 400 |
| `INVALID_DISTRICT` | `reporte.validation.js` | El distrito seleccionado no es válido | `POST /api/reportes` | 400 |
| `PHOTO_REQUIRED` | `reporte.validation.js` | La foto es obligatoria para crear un reporte | `POST /api/reportes` | 400 |
| `FILE_TOO_LARGE` | `upload.middleware.js` | La imagen supera el tamaño máximo de 5 MB | `POST /api/reportes` | 400 |
| `INVALID_FILE_TYPE` | `upload.middleware.js` | El archivo no es una imagen JPG, PNG o WEBP | `POST /api/reportes` | 400 |
| `RATE_LIMIT` | `rateLimiter.js` | Se excedió el límite de peticiones permitidas | `POST /api/auth/*` (authLimiter), todos los endpoints (generalLimiter) | 429 (no documentado explícitamente, pero es el comportamiento de express-rate-limit) |

> **Nota sobre errores de validación de JWT**: El paquete `jsonwebtoken` puede lanzar errores como `TokenExpiredError`, `JsonWebTokenError`, y `NotBeforeError`. El middleware `authenticate` captura `TokenExpiredError` específicamente para retornar 403, y cualquier otro error JWT lo trata como `TOKEN_INVALID` con 401.

---

## Anexo E. Convenciones del Proyecto

Este anexo documenta todas las convenciones de código, nomenclatura y organización identificadas en el backend.

### Convenciones de Nomenclatura

| Aspecto | Convención | Ejemplos |
|---|---|---|
| **Archivos JavaScript** | `snake_case` con palabras descriptivas | `auth.controller.js`, `data.service.js`, `error.middleware.js`, `reporte.validation.js` |
| **Nombres de funciones exportadas** | `camelCase` | `getUsuarios`, `createReporte`, `refreshAccessToken`, `logLoginAttempt` |
| **Nombres de variables en código** | `camelCase` | `accessToken`, `refreshToken`, `passwordHash`, `idUnidad`, `tipoResiduo` |
| **Nombres de constantes** | `UPPER_SNAKE_CASE` | `SUPABASE_HEADERS`, `SALT_ROUNDS`, `VALID_ROLES`, `USUARIO_SELECT`, `TIPOS_VALIDOS` |
| **Nombres de tablas en BD** | `snake_case` | `refresh_tokens`, `login_audit`, `reportes_malos_trabajos`, `unidades_recoleccion`, `ruta_puntos` |
| **Nombres de columnas en BD** | `snake_case` | `id_usuario`, `password_hash`, `ultimo_login`, `fecha_registro`, `orden_recorrido` |
| **Nombres de rutas/endpoints** | `snake_case` en plural | `/api/usuarios`, `/api/reportes`, `/api/unidades`, `/api/recolecciones`, `/api/estadisticas` |
| **Nombres de parámetros en body/query API** | `camelCase` | `idUnidad`, `tipoResiduo`, `pesoKg`, `password_actual`, `password_nueva` (excepción para contraseñas) |

### Convención de Mapeo camelCase ↔ snake_case

El backend mantiene una convención donde los parámetros de entrada/salida de la API usan `camelCase`, mientras que la base de datos usa `snake_case`. El mapeo se realiza manualmente en cada service y en las funciones de formateo de `utils/response.js`.

**Ejemplo en `unidad.service.js`:**
```javascript
const UNIDAD_EDITABLE_FIELDS = {
  nombre: 'nombre',
  placa: 'placa',
  capacidadKg: 'capacidad_kg',    // camelCase → snake_case
  colorHex: 'color_hex',          // camelCase → snake_case
  idRuta: 'id_ruta',              // camelCase → snake_case
};
```

**Ejemplo en `response.js` (formato de respuesta):**
```javascript
formatUnidad(row) {
  return {
    idUnidad: row.id_unidad,       // snake_case → camelCase
    capacidadKg: row.capacidad_kg, // snake_case → camelCase
    fechaRegistro: row.fecha,      // snake_case → camelCase
  };
}
```

### Organización de Carpetas

```
src/
├── config/        → Archivos de configuración (entorno, base de datos)
├── controllers/   → Lógica de orquestación HTTP
├── middleware/     → Funciones de middleware (autenticación, errores, subida)
├── routes/        → Definición de endpoints HTTP
├── services/      → Lógica de negocio
└── utils/         → Funciones auxiliares reutilizables
```

### Formato de Respuestas JSON

**Todas las respuestas exitosas:**
```json
{
  "success": true,
  "data": { ... }
}
```

**Todas las respuestas de error:**
```json
{
  "success": false,
  "error": {
    "code": "ERROR_CODE",
    "message": "Descripción del error para el usuario."
  }
}
```

**Respuestas de mensaje (sin datos):**
```json
{
  "success": true,
  "message": "Operación completada."
}
```

### Manejo de Errores

- Los errores de negocio se lanzan como objetos `Error` con propiedades adicionales: `code`, `statusCode`, `isValidation`.
- El `errorHandler` en `error.middleware.js` captura todos los errores y los formatea según su código.
- Errores con `isValidation = true` siempre retornan 400.
- Errores con `statusCode` propio y `code` específico se respetan (ej: 409 para transiciones inválidas).
- Solo los errores sin clasificación previa caen en 500.

### Nomenclatura de Services

- Nombre del archivo: `{dominio}.service.js`
- Función exportada: verbo en `camelCase` que describe la acción
- Prefijos comunes: `get`, `list`, `create`, `update`, `delete`, `get*ById`

**Funciones encontradas vs. convención:**
| Service | Función | Convención seguida |
|---|---|---|
| `auth.service.js` | `signup` | ✅ Verbo descriptivo |
| `auth.service.js` | `login` | ✅ Verbo descriptivo |
| `auth.service.js` | `refreshAccessToken` | ✅ Verbo + sustantivo |
| `auth.service.js` | `logLoginAttempt` | ✅ Verbo + sustantivo |
| `data.service.js` | `listUsuarios` | ✅ Prefijo list + plural |
| `data.service.js` | `getUsuarioById` | ✅ Prefijo get + ById |
| `unidad.service.js` | `registrarUbicacion` | ✅ Verbo + sustantivo |

### Nomenclatura de Controllers

- Nombre del archivo: `{dominio}.controller.js`
- Función exportada: misma convención que el service pero orientada a HTTP
- Las funciones de controller no contienen lógica de negocio, solo orquestan request/response

**Excepción detectada**: `reporte.controller.js` contiene la función `getDistritos` que retorna datos directamente sin pasar por un service (lista estática de distritos).

### Importaciones

- El proyecto usa **ES Modules** (`import`/`export`) configurado en `package.json` con `"type": "module"`.
- Las importaciones de services se hacen con `import * as serviceName from '...'`.
- Las importaciones de utils son específicas: `import { formatUser } from '...'`.

### Otros

| Convención | Descripción |
|---|---|
| **Singular para archivos de entidad** | `auth.controller.js` (no `auths.controller.js`) |
| **Plural para endpoints REST** | `/api/usuarios`, `/api/reportes` (no `/api/usuario`) |
| **Uso de `maybeSingle()`** | Para consultas que pueden devolver 0 o 1 registro (evita errores si no existe) |
| **Uso de `try/catch` con `next(err)`** | En todos los controllers para delegar errores al errorHandler |
| **Fire-and-forget para auditoría** | `logLoginAttempt()` no bloquea si falla, solo loggea en consola |
| **Singleton de Supabase** | `getSupabase()` inicializa el cliente una sola vez |
| **Archivos .js con ESM** | Todos los archivos en `src/` usan sintaxis `import/export` |

---

## Anexo F. Resumen Arquitectónico

Este anexo presenta un resumen visual y descriptivo de la arquitectura completa del backend, detallando la responsabilidad de cada capa y el flujo de datos entre ellas.

### Diagrama de Capas

```text
┌─────────────────────────────────────────────────────────────────────────────┐
│                          CLIENTE (Frontend)                                  │
│               App Flutter / Web / Postman / Curl                             │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                          Petición HTTP (JSON)
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  CAPA 1: GLOBAL MIDDLEWARE (src/app.js)                                     │
│  ┌───────────┐  ┌──────────┐  ┌────────────────┐  ┌────────────────────┐   │
│  │  Helmet   │→ │  CORS    │→ │ express.json() │→ │ generalLimiter     │   │
│  │(seguridad)│  │(orígenes)│  │ (parse body)   │  │ (100 req/min)      │   │
│  └───────────┘  └──────────┘  └────────────────┘  └────────────────────┘   │
│  Responsabilidad: Preparar la petición para ser procesada                   │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  CAPA 2: ROUTES (src/routes/)                                               │
│                                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────┐  ┌────────────┐  │
│  │ auth.routes  │  │ data.routes  │  │ reporte.routes   │  │ unidad.routes│ │
│  │ /api/auth/*  │  │ /api/*       │  │ /api/reportes/*  │  │ /api/unidades│ │
│  └──────────────┘  └──────────────┘  └──────────────────┘  └────────────┘  │
│  ┌──────────────────┐  ┌──────────────────────┐                             │
│  │estadisticas.routes│  │ recoleccion.routes   │                             │
│  │ /api/estadisticas/*│  │ /api/recolecciones/*│                             │
│  └──────────────────┘  └──────────────────────┘                             │
│                                                                              │
│  Responsabilidad: Asociar método+path con middleware y controllers           │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  CAPA 3: ROUTE-LEVEL MIDDLEWARE                                              │
│                                                                              │
│  ┌────────────────┐  ┌────────────────┐  ┌──────────────────┐              │
│  │  authenticate  │  │  requireAdmin  │  │optionalAuthenticate│             │
│  │ (valida JWT)   │  │ (valida rol)   │  │ (no bloqueante)  │              │
│  └────────────────┘  └────────────────┘  └──────────────────┘              │
│  ┌──────────────┐  ┌──────────────────┐  ┌──────────────────┐              │
│  │  authLimiter │  │ uploadReporteFoto│  │handleMulterError │              │
│  │(20 req/15min)│  │ (subida archivos)│  │ (errores Multer) │              │
│  └──────────────┘  └──────────────────┘  └──────────────────┘              │
│                                                                              │
│  Responsabilidad: Validar autenticación, permisos, límites y archivos       │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  CAPA 4: CONTROLLERS (src/controllers/)                                     │
│                                                                              │
│  ┌───────────────┐  ┌──────────────┐  ┌───────────────────┐               │
│  │auth.controller│  │data.controller│  │reporte.controller  │               │
│  └───────────────┘  └──────────────┘  └───────────────────┘               │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐         │
│  │unidad.controller │  │estadisticas.ctrl │  │recoleccion.ctrl  │         │
│  └──────────────────┘  └──────────────────┘  └──────────────────┘         │
│                                                                              │
│  Responsabilidad: Extraer datos del request, llamar al service, formatear   │
│  respuesta. NO contiene lógica de negocio.                                  │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  CAPA 5: SERVICES (src/services/)                                           │
│                                                                              │
│  ┌───────────────┐  ┌──────────────┐  ┌───────────────────┐               │
│  │ auth.service  │  │ data.service │  │ reporte.service   │               │
│  └───────────────┘  └──────────────┘  └───────────────────┘               │
│  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐         │
│  │ unidad.service   │  │estadisticas.serv │  │recoleccion.serv  │         │
│  └──────────────────┘  └──────────────────┘  └──────────────────┘         │
│                                                                              │
│  Responsabilidad: Contener TODA la lógica de negocio: validaciones,         │
│  transformaciones, cálculos, interacción con base de datos.                 │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  CAPA 6: SUPABASE (Base de Datos PostgreSQL)                                │
│                                                                              │
│  12 tablas:                                                                  │
│  ┌──────────────────────────────────────────────────────────────────────┐   │
│  │ Auth:   users, refresh_tokens, login_audit                           │   │
│  │ Datos:  roles, zonas, usuarios, rutas, ruta_puntos, horarios        │   │
│  │ Oper.:  unidades_recoleccion, ubicaciones_unidad, recolecciones      │   │
│  │ Reportes: reportes_malos_trabajos                                    │   │
│  └──────────────────────────────────────────────────────────────────────┘   │
│                                                                              │
│  Responsabilidad: Persistencia de datos, integridad referencial, índices.   │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  CAPA 7: UTILS (src/utils/)                                                 │
│                                                                              │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐  ┌────────────────┐  │
│  │   jwt.js     │  │ password.js  │  │ response.js  │  │reporte.valid.  │  │
│  │(tokens JWT)  │  │(hash bcrypt) │  │(formateo)    │  │(validaciones)  │  │
│  └──────────────┘  └──────────────┘  └──────────────┘  └────────────────┘  │
│                                                                              │
│  Responsabilidad: Proporcionar funciones helper reutilizables a todas       │
│  las capas superiores (controllers y services).                             │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│  ERROR HANDLERS (src/middleware/error.middleware.js)                        │
│                                                                              │
│  ┌──────────────────────────────┐  ┌────────────────────────────────┐      │
│  │     notFoundHandler          │  │       errorHandler             │      │
│  │  (captura rutas no definidas)│  │ (clasifica errores por código) │      │
│  └──────────────────────────────┘  └────────────────────────────────┘      │
│                                                                              │
│  Responsabilidad: Capturar errores no manejados y formatear respuesta       │
└─────────────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                          RESPUESTA HTTP                                      │
│                                                                              │
│  Éxito:  { success: true,  data: { ... } }                                  │
│  Error:  { success: false, error: { code: "...", message: "..." } }        │
│  Mensaje:{ success: true,  message: "..." }                                 │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Tabla Resumen de Capas

| Capa | Directorio | # Archivos | Responsabilidad Principal | Comunicación |
|---|---|---|---|---|
| **Routes** | `src/routes/` | 7 (6 funcionales + 1 muerto) | Definir endpoints y asociar middleware+controllers | Recibe petición → Aplica middleware → Llama controller |
| **Middleware** | `src/middleware/` | 4 archivos, 6 funciones | Autenticación, autorización, rate limiting, subida de archivos, manejo de errores | Intercepta petición antes del controller |
| **Controllers** | `src/controllers/` | 6 | Orquestar petición/respuesta, sin lógica de negocio | Recibe datos del request → Llama al service → Formatea respuesta |
| **Services** | `src/services/` | 6 | Lógica de negocio, validaciones, cálculos, persistencia | Recibe datos del controller → Interactúa con Supabase → Retorna datos |
| **Config** | `src/config/` | 2 | Configuración de entorno y cliente Supabase singleton | Provee configuración a todas las capas |
| **Utils** | `src/utils/` | 4 | Funciones helper (JWT, bcrypt, formateo, validaciones) | Importado por services y controllers |
| **Supabase** | — | 1 cliente singleton | Base de datos PostgreSQL (12 tablas) | Queries desde services |

### Flujo de Datos (Simplificado)

```text
HTTP Request
    │
    ▼
┌─────────────────────────────────────────────┐
│             1. Global Middleware             │
│   Helmet → CORS → JSON Parser → Rate Limiter│
└─────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────┐
│          2. Route Matching                   │
│   /api/auth/login → auth.routes.js          │
└─────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────┐
│        3. Route Middleware                   │
│   authLimiter → authenticate → (opcional)   │
└─────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────┐
│       4. Controller                          │
│   Extrae parámetros → llama service         │
└─────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────┐
│       5. Service                             │
│   Valida → procesa → consulta Supabase      │
└─────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────┐
│       6. Supabase (PostgreSQL)               │
│   Ejecuta query → retorna datos             │
└─────────────────────────────────────────────┘
    │
    ▼
┌─────────────────────────────────────────────┐
│       7. Controller (respuesta)              │
│   Formatea datos → envía HTTP Response      │
└─────────────────────────────────────────────┘
    │
    ▼
HTTP Response ({ success, data } / { success: false, error })
```

### Resumen de la Arquitectura

El backend implementa una **arquitectura por capas (layered architecture)** con 7 capas bien diferenciadas. Las principales características arquitectónicas son:

1. **Separación de responsabilidades**: Cada capa tiene un rol único y no mezcla responsabilidades. Los controllers no contienen lógica de negocio, los services no manejan HTTP directamente.

2. **Flujo unidireccional**: La petición fluye en una sola dirección: Global Middleware → Routes → Route Middleware → Controller → Service → Supabase. No hay llamadas hacia atrás entre capas.

3. **Inversión de dependencias mínima**: Los services importan directamente el singleton de Supabase. No se utilizan patrones de inyección de dependencias o contenedores IoC.

4. **Manejo de errores centralizado**: Todos los errores se propagan mediante `next(err)` hasta el `errorHandler`, que los clasifica y formatea.

5. **Formato de respuesta estandarizado**: Toda la API sigue el mismo formato `{ success, data }` / `{ success: false, error: { code, message } }`.

6. **Autenticación stateless**: Los access tokens JWT permiten escalar horizontalmente sin sesiones compartidas.

7. **Persistencia desacoplada**: Toda la interacción con la base de datos ocurre a través del cliente de Supabase, encapsulado en `config/supabase.js`.


