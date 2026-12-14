import { Router } from 'express';
import * as recolectorController from '../controllers/recolector.controller.js';
import { authenticate, requireAdmin, requireRecolector } from '../middleware/auth.middleware.js';

const router = Router();

router.post('/ubicacion', authenticate, requireRecolector, recolectorController.registrarUbicacion);
router.get('/', authenticate, requireAdmin, recolectorController.listarRecolectoresConUbicacion);

export default router;
