import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

const String humanitarianAndroidChannelId = 'humanitarian_high_importance';

class PushNotificationService {
  PushNotificationService._();

  static const AndroidNotificationChannel _androidHeadsUpChannel =
      AndroidNotificationChannel(
        humanitarianAndroidChannelId,
        'Humanitarian alerts',
        description: 'Important app updates, donations, approvals, and alerts.',
        importance: Importance.max,
        playSound: true,
      );

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static bool _initialized = false;

  static Future<void> initialize({
    required void Function(Map<String, dynamic> data) onNotificationTap,
  }) async {
    if (_initialized) {
      return;
    }

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@drawable/ic_notification'),
      iOS: DarwinInitializationSettings(),
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = _decodePayload(response.payload);
        if (payload != null) {
          onNotificationTap(payload);
        }
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(_androidHeadsUpChannel);

    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

    FirebaseMessaging.onMessage.listen((message) {
      unawaited(showForegroundNotification(message));
    });

    _initialized = true;
  }

  static Future<void> showForegroundNotification(RemoteMessage message) async {
    if (kIsWeb || !Platform.isAndroid) {
      return;
    }

    final title =
        message.notification?.title?.trim() ??
        message.data['title']?.toString().trim() ??
        '';
    final body =
        message.notification?.body?.trim() ??
        message.data['body']?.toString().trim() ??
        '';

    if (title.isEmpty && body.isEmpty) {
      return;
    }

    await _localNotifications.show(
      _notificationId(message),
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _androidHeadsUpChannel.id,
          _androidHeadsUpChannel.name,
          channelDescription: _androidHeadsUpChannel.description,
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          icon: '@drawable/ic_notification',
          ticker: 'Humanitarian alert',
          visibility: NotificationVisibility.public,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(_normalizePayload(message.data)),
    );
  }

  static int _notificationId(RemoteMessage message) {
    final rawId =
        message.messageId?.hashCode ??
        Object.hash(
          message.sentTime?.millisecondsSinceEpoch ?? 0,
          message.data['type'],
          message.notification?.title,
          message.notification?.body,
        );
    return rawId & 0x7fffffff;
  }

  static Map<String, dynamic> _normalizePayload(Map<String, dynamic> data) {
    return data.map(
      (key, value) => MapEntry(key, value == null ? '' : value.toString()),
    );
  }

  static Map<String, dynamic>? _decodePayload(String? payload) {
    final raw = payload?.trim() ?? '';
    if (raw.isEmpty) {
      return null;
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) {
        return null;
      }
      return decoded.map((key, value) => MapEntry(key.toString(), value));
    } catch (_) {
      return null;
    }
  }
}
