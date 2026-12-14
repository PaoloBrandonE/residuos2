import { Router } from 'express';
import * as botController from '../controllers/bot.controller.js';

const router = Router();

// Consulta pública para el asistente conversacional.
router.get('/horarios', botController.getHorarios);

export default router;
