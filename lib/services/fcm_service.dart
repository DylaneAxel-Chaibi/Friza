import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'backend_service.dart';
import 'notification_service.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class FcmService {
  FcmService._();

  static final instance = FcmService._();

  static const _channel = AndroidNotificationChannel(
    'friza_notifications',
    'Friza notifications',
    description: 'Messages, offers, and account activity',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      );
      await _local.initialize(settings);
      final android = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.createNotificationChannel(_channel);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await android?.requestNotificationsPermission();

      final token = await messaging.getToken();
      NotificationService.instance.token.value = token;
      if (token != null) unawaited(BackendService.instance.updateFcmToken(token));

      messaging.onTokenRefresh.listen((nextToken) {
        NotificationService.instance.token.value = nextToken;
        unawaited(BackendService.instance.updateFcmToken(nextToken));
      });
      FirebaseMessaging.onMessage.listen(_showForegroundNotification);
      _initialized = true;
    } catch (e) {
      debugPrint('FCM initialization failed: $e');
    }
  }

  Future<void> syncToken() async {
    if (!_initialized) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      NotificationService.instance.token.value = token;
      await BackendService.instance.updateFcmToken(token);
    } catch (e) {
      debugPrint('FCM token sync failed: $e');
    }
  }

  void _showForegroundNotification(RemoteMessage message) {
    final currentUserId =
        BackendService.instance.client?.auth.currentUser?.id;
    if (currentUserId == null) return;
    final recipientId = message.data['recipient_id']?.toString();
    if (recipientId != null && recipientId != currentUserId) return;

    final service = NotificationService.instance;
    if (!service.enabled) return;
    final title = message.notification?.title ??
        (message.data['title'] as String?) ??
        'Friza';
    final body = message.notification?.body ??
        (message.data['body'] as String?) ??
        '';
    final displayText = body.isEmpty ? title : '$title - $body';

    unawaited(_local.show(
      message.hashCode,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'friza_notifications',
          'Friza notifications',
          channelDescription: 'Messages, offers, and account activity',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    ));

    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(displayText),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E1E1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    service.onPush?.call(displayText);
  }
}
