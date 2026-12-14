import { Router } from 'express';
import * as notificacionController from '../controllers/notificacion.controller.js';
import { authenticate } from '../middleware/auth.middleware.js';

const router = Router();

// Todas las rutas requieren autenticación

// POST /api/notificaciones/test — envía una notificación push de prueba
// al dispositivo activo del usuario autenticado mediante Firebase Admin.
router.post('/test', authenticate, notificacionController.enviarNotificacionPrueba);

router.get('/', authenticate, notificacionController.listNotificaciones);
router.patch('/leidas', authenticate, notificacionController.marcarTodasLeidas);
router.patch('/:id/leida', authenticate, notificacionController.marcarLeida);

export default router;
