# INFORME TECNICO - FASE 3: Perfil del Rol Root

## Resumen Ejecutivo

Se implemento el Perfil del Rol Root en React + TypeScript + Vite, reutilizando el diseno y los endpoints del Perfil del Ciudadano web. Incluye: ver perfil, editar perfil, avatar (multipart), cambiar contrasena, ubicacion y logout. NO incluye exportar datos ni eliminar cuenta.

## Funcionalidades Implementadas

### 1. Ver Perfil
- Muestra los datos del usuario autenticado desde AuthContext:
  - Avatar grande (foto o inicial)
  - Nombre completo
  - Email
  - Rol (Root)
  - Telefono
  - Direccion
  - Distrito (nombreZona)
  - Ubicacion (latitud, longitud)
  - Fecha de creacion (formatoFecha)
- Boton "Refrescar" que re-consume GET /api/auth/me y actualiza el AuthContext (persistencia).

### 2. Editar Perfil
- Formulario con: nombre (obligatorio, min 2 caracteres), primer apellido, segundo apellido, telefono, direccion.
- Validaciones:
  - Nombre debe tener al menos 2 caracteres (toast amarillo si falla).
  - Cada guardado consume PATCH /api/auth/me.
  - Al exito: actualiza AuthContext via actualizarUsuario y muestra toast verde.
- Endpoint: PATCH /api/auth/me.

### 3. Avatar (Multipart)
- Selector de archivo con aceptacion de imagenes (accept="image/*").
- Validacion: el archivo debe ser imagen (toast rojo si no).
- Compresion de imagen con canvas (escala a max 1200px, PNG grande se convierte a JPEG con calidad 0.7).
- Preview local del avatar antes de subir (FileReader).
- Subida via PATCH /api/auth/me/avatar (postMultipart).
- Al exito: re-consume GET /api/auth/me, actualiza AuthContext y resetea el input.

### 4. Cambiar Contrasena
- Formulario con: contrasena actual, nueva contrasena (min 6 caracteres), confirmacion.
- Validaciones:
  - Nueva contrasena debe tener minimo 6 caracteres.
  - Nueva contrasena debe coincidir con la confirmacion.
- Endpoint: PATCH /api/users/:id/password (authService.cambiarPassword).
- Al exito: limpia los campos y muestra toast verde.

### 5. Ubicacion
- Formulario con latitud y longitud.
- Validaciones:
  - Campos no vacios.
  - Deben ser numeros validos.
  - Latitud entre -90 y 90.
  - Longitud entre -180 y 180.
- Endpoint: authService.actualizarUbicacion (PATCH /api/auth/me).
- Al exito: re-consume GET /api/auth/me, actualiza AuthContext y muestra toast verde.

### 6. Logout
- Boton "Cerrar sesion" en seccion de peligro.
- Invoca AuthContext.cerrarSesion() (POST /api/auth/logout) y navega a /login.
- Usa el mismo mecanismo de logout del Ciudadano.

## NO Implementado (segun FASE 3)
- Exportar datos
- Eliminar cuenta

## Endpoints Consumidos (existentes)

| Operacion | Endpoint |
|---|---|
| Obtener perfil | GET /api/auth/me |
| Editar perfil | PATCH /api/auth/me |
| Subir avatar | PATCH /api/auth/me/avatar (multipart) |
| Cambiar contrasena | PATCH /api/users/:id/password |
| Guardar ubicacion | PATCH /api/auth/me |
| Logout | POST /api/auth/logout |

## Archivos

| Archivo | Rol |
|---|---|
| src/pages/root/RootPerfilPage.tsx | Pagina del Perfil Root (ya implementada, reutilizando Perfil Ciudadano) |
| src/screens/perfil/perfil.css | Estilos reutilizados del Perfil Ciudadano |
| src/services/authService.ts | Servicio existente (sin modificar) |
| src/context/AuthContext.tsx | Contexto existente (sin modificar) |

## Verificaciones Realizadas

### Multipart Avatar
- Seleccion de imagen -> preview -> subida via postMultipart a PATCH /api/auth/me/avatar.
- Compresion con canvas para reducir tamano.

### Persistencia
- Al editar perfil, avatar o ubicacion, se re-consume GET /api/auth/me y se actualiza el AuthContext (actualizarUsuario).
- La sesion persiste en localStorage via authService (SESION_KEYS).

### Validaciones
- Nombre: minimo 2 caracteres.
- Contrasena: minima 6, confirmacion coincidente.
- Ubicacion: numeros validos, lat -90..90, lng -180..180.
- Avatar: debe ser imagen.

### Responsive
- Reutiliza perfil.css del Ciudadano (grid adaptativo perfil-datos-grid, perfil-acciones-grid).
- Disenado con flex/grid para adaptarse a movil y desktop.

### Build Exitoso
- tsc -b && vite build: 124 modules transformed, build exitoso (~200ms).

## Conclucion

La FASE 3 del Perfil Root esta completa: reutiliza el Perfil del Ciudadano, consume unicamente endpoints existentes, soporta multipart para avatar, persiste cambios via AuthContext, valida entradas, es responsive y el build es exitoso. No incluye exportar datos ni eliminar cuenta.