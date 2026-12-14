import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

/// Servicio que gestiona la recepción y visualización de notificaciones push
/// tanto en foreground como en background/terminated.
class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const String channelId = 'notificaciones_generales';
  static const String channelName = 'Notificaciones Generales';
  static const String channelDescription =
      'Canal principal para notificaciones de la app';

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    if (kIsWeb) return;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    await _createNotificationChannel();
    await _requestPermission();
    _configureFcmListeners();
  }

  Future<void> _createNotificationChannel() async {
    const androidChannel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: channelDescription,
      importance: Importance.high,
      playSound: true,
      enableVibration: true,
    );

    await _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(androidChannel);
  }

  Future<void> _requestPermission() async {
    final messaging = FirebaseMessaging.instance;

    await messaging.requestPermission(
      alert: true,
      announcement: true,
      badge: true,
      carPlay: true,
      criticalAlert: true,
      provisional: false,
      sound: true,
    );

    // Android 13+ (API 33): solicitar POST_NOTIFICATIONS explícitamente
    // como safety net para fabricantes que no muestran el diálogo nativo.
    if (!kIsWeb && Platform.isAndroid) {
      final status = await Permission.notification.status;
      if (status.isDenied) {
        await Permission.notification.request();
      }
    }

    // ignore: avoid_print
    print('[FCM] Permiso de notificaciones solicitado.');
  }

  void _configureFcmListeners() {
    final messaging = FirebaseMessaging.instance;

    // Foreground: mostrar notificación local
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Tap en notificación cuando la app está en background
    FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

    // Token inicial
    messaging.getToken().then((token) {
      // ignore: avoid_print
      print('[FCM] Token: [reservado]');
    });

    // Refresco de token
    messaging.onTokenRefresh.listen((newToken) {
      // ignore: avoid_print
      print('[FCM] Token renovado: [reservado]');
    });
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    // ignore: avoid_print
    print('[FCM] onMessage (foreground): ${message.messageId}');

    final notification = message.notification;
    final data = message.data;

    final title =
        notification?.title ?? data['title'] ?? 'Nueva notificación';
    final body = notification?.body ?? data['body'] ?? '';

    await _showLocalNotification(title, body, payload: jsonEncode(data));
  }

  void _handleNotificationTap(RemoteMessage message) {
    // ignore: avoid_print
    print('[FCM] onMessageOpenedApp: ${message.messageId}');
    _onNotificationTap(
      NotificationResponse(
        notificationResponseType:
            NotificationResponseType.selectedNotification,
        payload: jsonEncode(message.data),
      ),
    );
  }

  void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    // ignore: avoid_print
    print('[LOCAL] Notificación tocada. Payload: $payload');
  }

  Future<void> _showLocalNotification(
    String title,
    String body, {
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _localNotifications.show(
      title.hashCode ^ body.hashCode,
      title,
      body,
      details,
      payload: payload,
    );
  }
}

/// Handler top-level para notificaciones en background/terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // ignore: avoid_print
  print('[FCM] Background message: ${message.messageId}');
  // Android auto-muestra la notificación porque el backend envía "notification".
}
