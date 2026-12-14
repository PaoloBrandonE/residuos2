import { Router } from 'express';
import * as reporteController from '../controllers/reporte.controller.js';
import { authenticate } from '../middleware/auth.middleware.js';

const router = Router();

// ─── Rutas de ciudadano (mis reportes) ────────────────────────────

// GET /api/mis-reportes - Listar mis propios reportes
router.get('/', authenticate, reporteController.listMisReportes);

// GET /api/mis-reportes/:id - Obtener un reporte propio
router.get('/:id', authenticate, reporteController.getMisReporte);

export default router;