import 'dart:async';
import 'dart:convert';
import 'dart:developer';

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import 'package:flutter_application_1/api/auth_session.dart';
import 'package:flutter_application_1/api/links.dart';
import 'package:flutter_application_1/api/profile_api.dart';
import 'package:flutter_application_1/core/app_event_firestore.dart';
import 'package:flutter_application_1/core/app_haptics.dart';
import 'package:flutter_application_1/shared/widgets/app_feedback.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';

class LoginController extends GetxController {
  var isLoading = false.obs;
  var errorMessage = ''.obs;
  final pendingPhone = ''.obs;
  final pendingOtpMode = 'real'.obs;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _googleInitialized = false;

  final CookieJar _loginSessionJar = CookieJar();
  late final Dio _loginSessionDio;

  @override
  void onInit() {
    super.onInit();
    _loginSessionDio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
        headers: const {'Accept': 'application/json'},
        validateStatus: (code) => code != null && code < 600,
      ),
    );
    _loginSessionDio.interceptors.add(CookieManager(_loginSessionJar));
  }

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await _googleSignIn.initialize();
    _googleInitialized = true;
  }

  Future<bool> sendOtp(String phone, {bool useDemoOtp = false}) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      final normalizedPhone = _normalizePhone(phone);
      if (normalizedPhone.isEmpty) {
        errorMessage.value = 'Enter a valid phone number.'.tr;
        return false;
      }

      final response = await _loginSessionDio.post<dynamic>(
        otpRequestUrl,
        data: <String, dynamic>{
          'phone': normalizedPhone,
          'mode': useDemoOtp ? 'demo' : 'real',
        },
        options: Options(contentType: Headers.jsonContentType),
      );
      final statusCode = response.statusCode ?? 0;
      final body = _dioDataAsMap(response.data);
      final success =
          statusCode >= 200 &&
          statusCode < 300 &&
          (body?['status'] == 'success' || body?['success'] == true);

      if (!success) {
        if (statusCode == 429) {
          final retryAfter = body?['retry_after']?.toString();
          errorMessage.value = (retryAfter != null && retryAfter.isNotEmpty)
              ? 'Please wait @seconds seconds before requesting another code.'
                    .trParams({'seconds': retryAfter})
              : (body?['error']?.toString() ??
                    'Please wait before requesting another code.'.tr);
        } else {
          final parts = <String>[
            if (body?['error']?.toString().trim().isNotEmpty == true)
              body!['error'].toString().trim(),
            if (body?['details']?.toString().trim().isNotEmpty == true)
              body!['details'].toString().trim(),
          ];
          errorMessage.value = parts.isNotEmpty
              ? parts.join('\n')
              : 'Could not send the verification code. (@code)'.trParams({
                  'code': statusCode.toString(),
                });
        }
        return false;
      }

      pendingPhone.value = _displayPhone(
        body?['phone']?.toString() ?? normalizedPhone,
      );
      final responseMode = body?['mode']?.toString().trim().toLowerCase();
      pendingOtpMode.value = responseMode == 'demo' ? 'demo' : 'real';
      AppFeedback.success(
        'OTP sent'.tr,
        pendingOtpMode.value == 'demo'
            ? 'Demo OTP: @code'.trParams({
                'code': body?['demo_code']?.toString() ?? '123456',
              })
            : 'We sent a 6-digit code to @phone'.trParams({
                'phone': pendingPhone.value,
              }),
        duration: const Duration(seconds: 4),
      );
      AppHaptics.gentle();
      return true;
    } catch (e, stack) {
      log('OTP send error: $e', stackTrace: stack);
      errorMessage.value = 'An error occurred: @error'.trParams({
        'error': e.toString(),
      });
    } finally {
      isLoading.value = false;
    }
    return false;
  }

  Future<Map<String, dynamic>?> verifyOtp(String otp) async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      if (pendingPhone.value.isEmpty) {
        errorMessage.value = 'Request a new OTP first.'.tr;
        return null;
      }

      final code = otp.trim();
      if (!RegExp(r'^\d{6}$').hasMatch(code)) {
        errorMessage.value = 'Verification code must be a 6-digit number.'.tr;
        return null;
      }

      final normalizedPhone = _normalizePhone(pendingPhone.value);
      if (normalizedPhone.isEmpty) {
        errorMessage.value = 'Request a new OTP first.'.tr;
        return null;
      }

      final response = await _loginSessionDio.post<dynamic>(
        otpVerifyUrl,
        data: <String, dynamic>{'phone': normalizedPhone, 'code': code},
        options: Options(contentType: Headers.jsonContentType),
      );

      final statusCode = response.statusCode ?? 0;
      final body = _dioDataAsMap(response.data);
      final success =
          statusCode >= 200 &&
          statusCode < 300 &&
          (body?['status'] == 'success' || body?['success'] == true);
      if (!success || body == null) {
        errorMessage.value =
            body?['error']?.toString() ??
            'Could not verify the code. (@code)'.trParams({
              'code': statusCode.toString(),
            });
        return null;
      }

      pendingOtpMode.value =
          body['mode']?.toString().trim().toLowerCase() == 'demo'
          ? 'demo'
          : pendingOtpMode.value;

      final user = await _authenticatedUserFromBody(
        body,
        fallbackPhone: pendingPhone.value,
      );
      if (user == null) {
        return null;
      }

      clearPendingOtp();
      return user;
    } catch (e, stack) {
      log('OTP verification error: $e', stackTrace: stack);
      errorMessage.value = 'An error occurred: @error'.trParams({
        'error': e.toString(),
      });
    } finally {
      isLoading.value = false;
    }

    return null;
  }

  Future<bool> resendOtp() async {
    if (pendingPhone.value.isEmpty) {
      errorMessage.value = 'Enter your phone number first.'.tr;
      return false;
    }
    return sendOtp(
      pendingPhone.value,
      useDemoOtp: pendingOtpMode.value == 'demo',
    );
  }

  void clearPendingOtp() {
    pendingPhone.value = '';
    pendingOtpMode.value = 'real';
    unawaited(_loginSessionJar.deleteAll());
  }

  String _normalizePhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.isEmpty) {
      return '';
    }

    if (digits.startsWith('964') && digits.length >= 13) {
      return '+${digits.substring(0, 13)}';
    }
    if (digits.length == 11 && digits.startsWith('07')) {
      return '+964${digits.substring(1)}';
    }
    if (digits.length == 10 && digits.startsWith('7')) {
      return '+964$digits';
    }
    if (phone.trim().startsWith('+')) {
      return '+$digits';
    }

    return digits.length >= 7 ? '+$digits' : '';
  }

  String _displayPhone(String phone) {
    final normalized = _normalizePhone(phone);
    if (normalized.isNotEmpty) {
      return normalized;
    }
    return phone.trim();
  }

  String _lastDigits(String value) {
    if (value.length <= 4) {
      return value;
    }
    return value.substring(value.length - 4);
  }

  Map<String, dynamic>? _dioDataAsMap(dynamic data) {
    if (data == null) return null;
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return null;
  }

  Future<Map<String, dynamic>?> _authenticatedUserFromBody(
    Map<String, dynamic> body, {
    required String fallbackPhone,
  }) async {
    try {
      final insertedId = _extractInsertedUserId(body);
      if (insertedId == null || insertedId.isEmpty) {
        errorMessage.value =
            'Phone sign-in endpoint returned an invalid response.'.tr;
        return null;
      }

      final userData = body['user'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(body['user'] as Map<String, dynamic>)
          : body['data'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(body['data'] as Map<String, dynamic>)
          : <String, dynamic>{};

      Map<String, dynamic>? accountMap;
      final accRaw = body['account'];
      if (accRaw is Map) {
        accountMap = flattenAccountMap(Map<String, dynamic>.from(accRaw));
      }

      final rawResolvedPhone =
          pickFromAccountMap(accountMap, ['phone', 'number', 'phone_number']) ??
          userData['phone']?.toString() ??
          body['phone']?.toString() ??
          fallbackPhone;
      final resolvedPhone = _displayPhone(rawResolvedPhone);

      final resolvedName =
          pickFromAccountMap(accountMap, [
            'full_name',
            'name',
            'display_name',
          ]) ??
          () {
            final n = userData['name']?.toString().trim();
            return (n != null && n.isNotEmpty) ? n : null;
          }() ??
          'User ${_lastDigits(rawResolvedPhone.replaceAll(RegExp(r"[^\d]"), ""))}';

      final resolvedEmail =
          pickFromAccountMap(accountMap, ['email']) ??
          userData['email']?.toString();

      final user = _buildPhoneUser(
        id: userData['id']?.toString() ?? insertedId,
        phone: resolvedPhone,
        name: resolvedName,
        email: resolvedEmail,
      );

      if (accountMap != null) {
        user['account'] = accountMap;
      }

      await persistApiSessionFromResponse(body);

      // `auth/login/index.php`: has_role, role_id, returning_user
      final hasRole = body['has_role'] == true || body['has_role'] == 1;
      user['has_role'] = hasRole;
      if (body['returning_user'] != null) {
        user['returning_user'] =
            body['returning_user'] == true || body['returning_user'] == 1;
      }
      final rawRole = body['role_id'];
      if (rawRole != null && rawRole.toString().trim().isNotEmpty) {
        final rid = int.tryParse(rawRole.toString());
        if (rid != null && rid > 0) {
          user['role_id'] = rid;
        }
      }
      if (!hasRole) {
        user.remove('role_id');
      }

      await AppEventFirestore.log(
        eventType: user['returning_user'] == true ? 'login' : 'register',
        eventLabel: user['returning_user'] == true
            ? 'User logged in'
            : 'User registered',
        module: 'auth',
        action: user['returning_user'] == true ? 'login' : 'register',
        userId: int.tryParse(user['id']?.toString() ?? ''),
        roleId: user['role_id'] is int
            ? user['role_id'] as int
            : int.tryParse(user['role_id']?.toString() ?? ''),
        name: resolvedName,
        number: resolvedPhone,
        note: user['returning_user'] == true
            ? 'Phone login succeeded'
            : 'Phone registration succeeded',
        metadata: {'otp_mode': pendingOtpMode.value},
      );

      return user;
    } catch (e, stack) {
      log('Phone sign-in error: $e', stackTrace: stack);
      errorMessage.value =
          'Phone sign-in failed. Please check your internet or API endpoint.'
              .tr;
      return null;
    }
  }

  String? _extractInsertedUserId(Map<String, dynamic> decoded) {
    final dynamic data = decoded['data'];
    final dynamic user = decoded['user'];

    final candidates = <dynamic>[
      decoded['id'],
      decoded['user_id'],
      decoded['inserted_id'],
      decoded['lastInsertId'],
      decoded['last_insert_id'],
      if (data is Map<String, dynamic>) data['id'],
      if (data is Map<String, dynamic>) data['user_id'],
      if (data is Map<String, dynamic>) data['inserted_id'],
      if (user is Map<String, dynamic>) user['id'],
    ];

    for (final candidate in candidates) {
      final value = candidate?.toString().trim();
      if (value != null && value.isNotEmpty && value != 'null') {
        return value;
      }
    }

    return null;
  }

  Map<String, dynamic> _buildPhoneUser({
    required String id,
    required String phone,
    String? name,
    String? email,
  }) {
    final resolvedName = (name != null && name.trim().isNotEmpty)
        ? name.trim()
        : 'User ${_lastDigits(phone)}';

    return <String, dynamic>{
      'id': id,
      'phone': phone,
      'name': resolvedName,
      'email': email ?? '',
    };
  }

  Future<Map<String, dynamic>?> signInWithGoogle() async {
    isLoading.value = true;
    errorMessage.value = '';

    try {
      await _ensureGoogleInitialized();
      if (!_googleSignIn.supportsAuthenticate()) {
        errorMessage.value =
            'Google sign-in is not supported on this platform.'.tr;
        return null;
      }

      final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();
      final String fallbackName = googleUser.email.split('@').first;

      return <String, dynamic>{
        'id': googleUser.id,
        'email': googleUser.email,
        'name':
            (googleUser.displayName != null &&
                googleUser.displayName!.trim().isNotEmpty)
            ? googleUser.displayName!.trim()
            : fallbackName,
      };
    } on GoogleSignInException catch (e, stack) {
      log('Google sign-in error: $e', stackTrace: stack);
      errorMessage.value = switch (e.code) {
        GoogleSignInExceptionCode.canceled =>
          'Google sign-in was cancelled.'.tr,
        _ =>
          'Google sign-in failed. Please check the Google Sign-In configuration and try again.'
              .tr,
      };
    } catch (e, stack) {
      log('Unexpected Google sign-in error: $e', stackTrace: stack);
      errorMessage.value =
          'Google sign-in could not start. Please verify the platform setup.'
              .tr;
    } finally {
      isLoading.value = false;
    }

    return null;
  }
}
