import { Router } from 'express';
import * as dispositivoController from '../controllers/dispositivo.controller.js';
import { authenticate } from '../middleware/auth.middleware.js';

const router = Router();

// POST /api/dispositivos/token — registra/actualiza el FCM token
// del usuario autenticado (protegido con JWT). Declarado antes de
// /:id para que Express no atrape 'token' como parámetro.
router.post('/token', authenticate, dispositivoController.registrarTokenDispositivo);

router.post('/', authenticate, dispositivoController.registrarDispositivo);
router.get('/', authenticate, dispositivoController.listDispositivos);
router.delete('/:id', authenticate, dispositivoController.eliminarDispositivo);

export default router;
