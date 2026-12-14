import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import path from 'path';
import { fileURLToPath } from 'url';
import { config } from './config/env.js';
import { getFirebaseApp } from './config/firebase.js';
import authRoutes from './routes/auth.routes.js';
import dataRoutes from './routes/data.routes.js';
import reporteRoutes from './routes/reporte.routes.js';
import misReportesRoutes from './routes/mis-reportes.routes.js';
import unidadRoutes from './routes/unidad.routes.js';
import estadisticasRoutes from './routes/estadisticas.routes.js';
import recoleccionRoutes from './routes/recoleccion.routes.js';
import botRoutes from './routes/bot.routes.js';
import geofenceRoutes from './routes/geofence.routes.js';
import dispositivoRoutes from './routes/dispositivo.routes.js';
import recolectorRoutes from './routes/recolector.routes.js';
import notificacionRoutes from './routes/notificacion.routes.js';
import { errorHandler, notFoundHandler } from './middleware/error.middleware.js';
import { generalLimiter } from './middleware/rateLimiter.js';

// Initialize Firebase Admin on startup (fail-fast if service account is missing)
try {
  getFirebaseApp();
  console.log('[firebase] Firebase Admin listo para enviar notificaciones push.');
} catch (error) {
  console.error('[firebase] Error al inicializar Firebase:', error.message);
  process.exit(1);
}

const __dirname = path.dirname(fileURLToPath(import.meta.url));

const app = express();

app.set('trust proxy', 1);

app.use(
  helmet({
    crossOriginResourcePolicy: { policy: 'cross-origin' },
  })
);
app.use(
  cors({
    origin: config.cors.origin === '*' ? true : config.cors.origin.split(','),
    credentials: true,
  })
);
app.use(express.json({ limit: '1mb' }));
app.use(generalLimiter);

app.use('/uploads', express.static(path.join(__dirname, '../uploads')));

app.get('/health', (_req, res) => {
  res.json({
    success: true,
    data: {
      status: 'ok',
      service: 'app-residuos-backend',
      timestamp: new Date().toISOString(),
    },
  });
});

app.use('/api/auth', authRoutes);
app.use('/api/reportes', reporteRoutes);
app.use('/api/mis-reportes', misReportesRoutes);
app.use('/api/unidades', unidadRoutes);
app.use('/api/estadisticas', estadisticasRoutes);
app.use('/api/recolecciones', recoleccionRoutes);
app.use('/api/bot', botRoutes);
app.use('/api/geocercas', geofenceRoutes);
app.use('/api/dispositivos', dispositivoRoutes);
app.use('/api/recolectores', recolectorRoutes);
app.use('/api/notificaciones', notificacionRoutes);
app.use('/api', dataRoutes);

app.use(notFoundHandler);
app.use(errorHandler);

export default app;