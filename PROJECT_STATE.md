# PROJECT_STATE.md
> Estado vivo del proyecto App Residuos UNSAAC.
> Actualizar únicamente cuando existan cambios importantes.
> Este archivo resume el estado actual para cualquier IA o desarrollador.

---

# Estado General

Proyecto: Sistema de Gestión de Residuos UNSAAC

Estado aproximado:

Backend      ██████████ 95%
Frontend     ████████░░ 80%
Base Datos   ██████████ 95%
Firebase     ████████░░ 80%
n8n          ██░░░░░░░░ 20%
GPS          ░░░░░░░░░░ 0%
Documentación█████████░ 90%

Objetivo actual:
Conectar completamente Frontend ↔ Backend y luego implementar notificaciones automáticas.

---

# Arquitectura

Flutter
    │
    ▼
Express API
    │
    ▼
Supabase (PostgreSQL)
    │
    ├── Eventos
    │
    ▼
n8n
    │
    ├── Firebase Cloud Messaging
    ├── Telegram
    └── Gemini (futuro)

---

# Tecnologías

Frontend
- Flutter
- Dart
- Google Maps
- Firebase Messaging

Backend
- Node.js
- Express
- JWT
- Multer

Base de datos
- PostgreSQL
- Supabase

Automatización
- n8n

Notificaciones
- Firebase Cloud Messaging

---

# Base de Datos

Tablas principales

Autenticación
- users
- refresh_tokens
- roles

Usuarios
- perfil_usuario
- zonas

Rutas
- rutas
- ruta_puntos
- horarios

Reportes
- reportes
- estados_reporte
- tipos_reporte

Notificaciones
- dispositivos
- notificaciones
- geocercas_notificadas
- eventos

Estado:
Congelada para versión 1.

No agregar nuevas tablas salvo que sean indispensables.

---

# Backend

Estado

Autenticación
✅ Completo

Usuarios
✅ Completo

Roles
✅ Completo

Zonas
✅ Completo

Reportes
✅ CRUD principal

Horarios
✅ Consulta

Rutas
✅ Consulta

Pendiente

- GPS
- Eventos
- Dispositivos FCM
- Notificaciones

---

# Frontend

Pantallas funcionales

✅ Login
✅ Home
✅ Perfil
✅ Gestión Usuarios
✅ Detalle Usuario
✅ Mapa

Pantallas parcialmente funcionales

🟡 Nuevo Reporte

Pantallas Mock

- Reportes Usuario
- Reportes Admin
- Monitoreo
- Seguimiento
- Estadísticas

Arquitectura

- StatefulWidget
- setState()
- ApiClient
- SharedPreferences

No migrar a Provider/BLoC en esta versión.

---

# Integración Backend ↔ Frontend

Conectado

✅ Login
✅ Registro
✅ Perfil
✅ Usuarios
✅ Crear Reporte
✅ Listar Reportes
✅ Roles
✅ Zonas

Pendiente conectar

- Reportes Admin
- Cambiar estado reporte
- Horarios
- Rutas

Pendiente crear

- GPS
- Eventos
- Dispositivos
- Notificaciones

---

# Firebase

Estado

✅ Proyecto creado

✅ Integrado

✅ Token FCM

Pendiente

- Guardar token en dispositivos
- Enviar push desde n8n

---

# n8n

Objetivo

Backend

↓

Evento

↓

n8n

↓

FCM

↓

Android

↓

Telegram

Estado

Solo arquitectura definida.

Sin workflows finales.

---

# Decisiones Arquitectónicas

Mantener

✔ Flutter simple (setState)

✔ Express

✔ PostgreSQL

✔ Supabase

✔ JWT

✔ n8n

✔ Arquitectura basada en eventos

No implementar ahora

✘ Microservicios

✘ CQRS

✘ Event Sourcing

✘ Redis

✘ RabbitMQ

✘ Kubernetes

✘ Provider/BLoC

Todo eso queda para una versión futura.

---

# Prioridad Actual

1. Eliminar todos los mocks del frontend.

2. Conectar todas las pantallas al backend.

3. Implementar GPS.

4. Crear eventos.

5. Integrar n8n.

6. Integrar FCM.

7. Documentación final.

---

# Backlog

Versión 2

- Historial GPS
- Auditoría
- Logs
- Vistas SQL
- Triggers
- Procedimientos
- Dashboard avanzado
- Optimización
- Tests
- CI/CD

---

# Convenciones

No modificar la arquitectura sin necesidad.

La prioridad siempre es entregar un sistema funcional antes que uno perfecto.

Cuando exista una mejora que no sea crítica, moverla al backlog.

---

Última actualización:
2026-07-21

# CHANGELOG

## 2026-07-21

- Se rediseñó completamente la base de datos.
- Se agregaron tablas:
  - dispositivos
  - notificaciones
  - eventos
  - geocercas_notificadas
- Se eliminó logs_sistema para versión 1.
- Se definió la arquitectura Backend → Eventos → n8n → FCM.
- Se congeló la base de datos para el MVP.