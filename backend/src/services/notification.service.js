import { getMessaging } from 'firebase-admin/messaging';
import { getFirebaseApp } from '../config/firebase.js';

/**
 * Servicio de notificaciones push mediante Firebase Cloud Messaging.
 *
 * Uso:
 *   import notificationService from '../services/notification.service.js';
 *
 *   await notificationService.sendPushNotification(
 *     fcmToken,
 *     "Título",
 *     "Mensaje",
 *     { tipo: "geocerca" }
 *   );
 */
class NotificationService {
  constructor() {
    this._initialized = false;
  }

  /**
   * Garantiza que Firebase Admin esté inicializado antes de enviar.
   */
  _ensureInitialized() {
    if (!this._initialized) {
      getFirebaseApp();
      this._initialized = true;
    }
  }

  /**
   * Envía una notificación push a un dispositivo específico.
   *
   * @param {string} fcmToken - Token FCM del dispositivo destino.
   * @param {string} titulo - Título de la notificación.
   * @param {string} mensaje - Cuerpo del mensaje.
   * @param {object} [data={}] - Datos adicionales (máximo 4KB, solo strings).
   * @returns {Promise<object>} Resultado del envío.
   *
   * @example
   *   await notificationService.sendPushNotification(
   *     token,
   *     "Camión recolector cercano",
   *     "El camión se encuentra cerca de tu ubicación.",
   *     { tipo: "geocerca" }
   *   );
   */
  async sendPushNotification(fcmToken, titulo, mensaje, data = {}) {
    this._ensureInitialized();

    if (!fcmToken) {
      console.warn('[notification] No se proporcionó FCM Token.');
      return { success: false, error: 'FCM_TOKEN_REQUIRED' };
    }

    const message = {
      token: fcmToken,
      notification: {
        title: titulo,
        body: mensaje,
      },
      data: this._serializeData(data),
    };

    try {
      const response = await getMessaging().send(message);
      console.log(
        `[notification] Notificación enviada correctamente a "${titulo}":`,
        response
      );
      return { success: true, messageId: response };
    } catch (error) {
      return this._handleError(error, fcmToken);
    }
  }

  /**
   * Convierte el objeto data a un formato plano de strings,
   * que es lo que FCM requiere en el campo data.
   */
  _serializeData(data) {
    const serialized = {};
    for (const [key, value] of Object.entries(data)) {
      serialized[key] = String(value);
    }
    return serialized;
  }

  /**
   * Maneja errores comunes de FCM.
   * IMPRIME el stack completo, NUNCA lo oculta.
   */
  _handleError(error, fcmToken) {
    const errorCode = error.code || 'UNKNOWN';

    console.error(`[notification] ❌ ERROR FCM COMPLETO:`);
    console.error(`[notification]   Código: ${errorCode}`);
    console.error(`[notification]   Mensaje: ${error.message}`);
    console.error(`[notification]   Stack: ${error.stack}`);
    console.error(`[notification]   Token: [reservado]`);

    switch (errorCode) {
      case 'messaging/registration-token-not-registered':
      case 'messaging/invalid-registration-token':
      case 'messaging/invalid-argument':
        return {
          success: false,
          error: errorCode,
          fcmToken,
          shouldDeactivate: true,
        };

      case 'messaging/authentication-error':
      case 'messaging/internal-error':
      case 'messaging/server-unavailable':
      case 'messaging/quota-exceeded':
        return {
          success: false,
          error: errorCode,
          fcmToken,
          shouldDeactivate: false,
        };

      default:
        return {
          success: false,
          error: errorCode,
          fcmToken,
          shouldDeactivate: false,
        };
    }
  }
}

// Singleton
const notificationService = new NotificationService();
export default notificationService;