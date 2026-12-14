import 'package:flutter/material.dart';

/// Shared state for notification preferences and in-app alert presentation.
/// FCM delivery and Android system banners are handled by FcmService.
final messengerKey = GlobalKey<ScaffoldMessengerState>();

class NotificationService {
  NotificationService._();

  static final instance = NotificationService._();

  final ValueNotifier<String?> token = ValueNotifier(null);
  bool enabled = true;
  void Function(String text)? onPush;
}
