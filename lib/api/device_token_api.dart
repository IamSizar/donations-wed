import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_application_1/api/auth_session.dart';
import 'package:flutter_application_1/api/links.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:flutter_application_1/localization/locale_service.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class DeviceTokenApi {
  DeviceTokenApi._();

  static StreamSubscription<String>? _tokenRefreshSub;
  static bool _started = false;

  static Future<void> start() async {
    if (_started) return;
    _started = true;
    _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen((
      token,
    ) {
      unawaited(sync(token: token));
    });
    await sync();
  }

  static Future<void> stop() async {
    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    _started = false;
  }

  static Future<void> sync({String? token, bool isActive = true}) async {
    final userId = int.tryParse(sharedPreferences.getString('id_user') ?? '');
    final phone = sharedPreferences.getString('phone_user')?.trim() ?? '';
    if (userId == null || userId <= 0 || phone.isEmpty) {
      return;
    }

    final hasSession = await ensureApiSession(
      phone: phone,
      expectedUserId: userId.toString(),
    );
    if (!hasSession) {
      return;
    }

    final resolvedToken =
        (token ?? await FirebaseMessaging.instance.getToken())?.trim() ?? '';
    if (resolvedToken.isEmpty) {
      return;
    }

    try {
      final locale = Get.locale ?? appLocale;
      final response = await http.post(
        Uri.parse(deviceTokensUrl),
        headers: withApiAuthHeaders({'Content-Type': 'application/json'}),
        body: jsonEncode(
          withApiAuthJsonBody({
            'user_id': userId,
            'device_token': resolvedToken,
            'platform': _platformLabel(),
            'locale_code': AppLocaleService.localeTag(locale),
            'content_locale': AppLocaleService.contentLocaleTag(locale),
            'is_active': isActive ? 1 : 0,
          }),
        ),
      );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        debugPrint('Device token sync failed (${response.statusCode}): ${response.body}');
      }
    } catch (e) {
      debugPrint('Device token sync error: $e');
    }
  }

  static String _platformLabel() {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isWindows) return 'windows';
    if (Platform.isLinux) return 'linux';
    return 'unknown';
  }
}
