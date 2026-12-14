import { Router } from 'express';
import * as reporteController from '../controllers/reporte.controller.js';
import { uploadReporteFoto, handleMulterError } from '../middleware/upload.middleware.js';
import { optionalAuthenticate, authenticate, requireAdmin } from '../middleware/auth.middleware.js';

const router = Router();

// ─── Rutas públicas ───────────────────────────────────────────────
router.get('/distritos', reporteController.getDistritos);

// Reportes resueltos públicos (oculta datos personales)
router.get('/resueltos', reporteController.listReportesResueltosPublic);

// Reportes recientes de una zona (ciudadano autenticado)
// Debe declararse antes de '/:id' para que Express no atrape 'zona'
router.get('/zona/:idZona', authenticate, reporteController.listReportesPorZona);
router.get('/recientes', authenticate, reporteController.listReportesRecientes);

// ─── Rutas de ciudadano ───────────────────────────────────────────
router.post(
  '/',
  optionalAuthenticate,
  (req, res, next) => {
    uploadReporteFoto(req, res, (err) => {
      if (err) return handleMulterError(err, req, res, next);
      next();
    });
  },
  reporteController.createReporte
);

// ─── Rutas de administrador ───────────────────────────────────────
// Listar todos los reportes (con filtros) - solo admin
router.get('/', authenticate, requireAdmin, reporteController.listReportes);

// Obtener un reporte por ID - solo admin
router.get('/:id', authenticate, requireAdmin, reporteController.getReporte);

// Cambiar estado de un reporte - solo admin
router.patch('/:id/estado', authenticate, requireAdmin, reporteController.updateEstadoReporte);

export default router;
