import { Router } from 'express';
import * as geofenceController from '../controllers/geofence.controller.js';
import { authenticate, requireAdmin } from '../middleware/auth.middleware.js';

const router = Router();

// Ruta administrativa para probar la evaluación sin registrar una ubicación.
router.post('/evaluar', authenticate, requireAdmin, geofenceController.evaluarGeocercas);

export default router;
