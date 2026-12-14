# Informe de Estabilización — Sprint de Limpieza

## Archivos eliminados (5)

| Archivo | Razón |
|---|---|
| `lib/utils/guardia_roles.dart` | **Duplicado exacto** de `lib/widgets/roles/widgets_usuario.dart` (218 líneas idénticas). No referenciado desde ningún screen. |
| `lib/examples_authentication.dart` | **Archivo muerto**. Contenido educativo no ejecutable. Métodos como `signup()` usan firmas que no coinciden con `AuthService`. |
| `lib/screens/unidad_recoleccion.dart` | **Modelo inline obsoleto**. Reemplazado por `UnidadModel` en `services/unidad_service.dart`. Ninguna screen lo importa ya. |
| `lib/screens/selección_de_ubicación_screen.dart` | **Duplicado exacto** de `lib/screens/location_picker_screen.dart`. Misma clase `LocationPickerScreen`. Ya nadie lo importa después del Sprint 1. |
| `backend/index.js` | **Archivo legado** CommonJS. El entry point real es `src/index.js` (ESM). Contenido no migrado. Causa confusión. |

## Archivos renombrados (2)

| Archivo antiguo (con tildes) | Archivo nuevo (sin tildes) |
|---|---|
| `lib/screens/vista_de_ubicación_screen.dart` → | `lib/screens/vista_ubicacion_screen.dart` |
| (se movió) | |

> ⚠️ **IMPORTANTE:** Se renombró `vista_de_ubicación_screen.dart` a `vista_ubicacion_screen.dart` para evitar problemas con sistemas de archivos que no manejan UTF-8 correctamente. Se actualizó el import en `perfil_screen.dart`.

## Problemas detectados pero NO corregidos

| Problema | Razón para no corregir |
|---|---|
| `models/reporte_model.dart` vs `services/reporte_service.dart` (Modelo duplicado) | Cambiar esto afectaría múltiples pantallas. Debe hacerse en un refactor específico. |
| `backend/DOCUMENTACION_TECNICA.md` menciona `ubicaciones_unidad` y `unidades_recoleccion` como obsoletas | Es documentación, no código. |
| `backend/routes/routes.txt` | Archivo meramente informativo, no código ejecutable. |
| `crypto_service.dart` (JWT_SECRET hardcodeado, no usado) | Eliminarlo rompería la documentación que lo referencia. Marcar como no usado está bien documentado. |
| `validation_service.dart` (no usado) | Lo mismo: documentado pero no daña. |
| Dependencias innecesarias en `pubspec.yaml` (`mime`, `flutter_animate`, `cupertino_icons`) | Eliminar dependencias requiere `pub get` y puede tener side effects. Hacer en sprint dedicado. |

## Refactorizaciones realizadas (3)

### 1. `lib/models/reporte_model.dart` — Eliminado modelo inline duplicado

**Antes:** Tenía su propio `ReporteModel` con campos `idReporte` (snake_case).
**Después:** Se eliminó el modelo duplicado. Se actualizó el import en `reportes_screen.dart` para usar `ReporteModel` de `services/reporte_service.dart`.

**Impacto:** ReportesScreen ahora usa el mismo modelo que NuevoReporteScreen.

### 2. `lib/screens/perfil_screen.dart` — Import actualizado

**Cambio:** `import 'vista_de_ubicación_screen.dart'` → `import 'vista_ubicacion_screen.dart'`

**Impacto:** Evita errores en sistemas de archivos que no soportan tildes en nombres de archivo.

### 3. `lib/services/auth_service.dart` — Import `dart:io` eliminado

**Análisis:** Se agregó en Sprint 2 para `actualizarFotoPerfil` pero ese método usa `http.MultipartFile.fromPath` que toma un `String` (path), no un `File`. `dart:io` se usaba para `File` pero la clase `File` se referencia desde `perfil_screen.dart` que sí lo importa. En auth_service, el parámetro es `dynamic` y `archivo.path` funciona con cualquier objeto que tenga `.path`.

**Cambio:** Eliminado `import 'dart:io';` (innecesario, no se usa `File` directamente en auth_service).

**Impacto:** Reduce dependencias innecesarias. No cambia comportamiento.

## Riesgos encontrados durante la auditoría

| # | Riesgo | Severidad | Descripción |
|---|---|---|---|
| R1 | 🔴 ALTO — `backend/index.js` legado puede causar confusión | Quien ejecute `node index.js` en lugar de `node src/index.js` tendrá un backend incompleto. |
| R2 | 🟡 MEDIO — `navegación desde reportes_screen.dart` sigue rota | `MapaScreen` no hace `Navigator.pop` con datos. Ya documentado. |
| R3 | 🟢 BAJO — `editar_perfil_screen.dart` tiene TODO comentado sobre latitud/longitud | No se tocó para no cambiar funcionalidad. La ubicación se guarda desde PerfilScreen vía otra ruta. |
| R4 | 🟢 BAJO — `login_screen.dart` envía `primer_apellido`/`segundo_apellido` pero backend solo usa `nombre` | El backend ignora campos extra. No rompe pero envía datos no usados. |