import 'package:dio/dio.dart';
import 'package:flutter_application_1/core/app_state.dart';

const String kApiAccessTokenPrefsKey = 'api_access_token';
const String kApiAccessTokenExpiryPrefsKey = 'api_access_token_expires_at';

DateTime? _storedApiAccessTokenExpiry() {
  final raw = sharedPreferences
      .getString(kApiAccessTokenExpiryPrefsKey)
      ?.trim();
  if (raw == null || raw.isEmpty) {
    return null;
  }

  final normalized = raw.contains('T') ? raw : raw.replaceFirst(' ', 'T');
  final hasExplicitZone =
      normalized.endsWith('Z') ||
      RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(normalized);
  final utcSafe = hasExplicitZone ? normalized : '${normalized}Z';
  return DateTime.tryParse(utcSafe)?.toLocal();
}

bool isApiAccessTokenExpired() {
  final expiry = _storedApiAccessTokenExpiry();
  if (expiry == null) {
    return false;
  }

  return !expiry.isAfter(DateTime.now().add(const Duration(seconds: 15)));
}

String? currentApiAccessToken() {
  final token = sharedPreferences.getString(kApiAccessTokenPrefsKey)?.trim();
  if (token == null || token.isEmpty) {
    return null;
  }
  if (isApiAccessTokenExpired()) {
    sharedPreferences.remove(kApiAccessTokenPrefsKey);
    sharedPreferences.remove(kApiAccessTokenExpiryPrefsKey);
    return null;
  }
  return token;
}

String? apiAuthTokenFieldValue() {
  final token = currentApiAccessToken();
  if (token == null || token.isEmpty) {
    return null;
  }
  return token;
}

Map<String, String> withApiAuthHeaders([Map<String, String>? base]) {
  final headers = <String, String>{...?base};
  final token = currentApiAccessToken();
  if (token != null) {
    headers['Authorization'] = 'Bearer $token';
  }
  headers.putIfAbsent('Accept', () => 'application/json');
  return headers;
}

Map<String, String> withApiAuthQueryParameters([Map<String, String>? base]) {
  final query = <String, String>{...?base};
  final token = apiAuthTokenFieldValue();
  if (token != null && token.isNotEmpty) {
    query.putIfAbsent('access_token', () => token);
  }
  return query;
}

Map<String, dynamic> withApiAuthJsonBody([Map<String, dynamic>? base]) {
  final body = <String, dynamic>{...?base};
  final token = apiAuthTokenFieldValue();
  if (token != null && token.isNotEmpty) {
    body.putIfAbsent('access_token', () => token);
  }
  return body;
}

Options withApiAuthOptions([Options? options]) {
  final headers = <String, dynamic>{...?options?.headers};
  headers.addAll(withApiAuthHeaders());
  return (options ?? Options()).copyWith(headers: headers);
}

Future<void> persistApiSessionFromResponse(Map<String, dynamic> body) async {
  final token = body['access_token']?.toString().trim().isNotEmpty == true
      ? body['access_token'].toString().trim()
      : body['session'] is Map
      ? (body['session']['access_token']?.toString().trim())
      : null;
  final expiresAt = body['expires_at']?.toString().trim().isNotEmpty == true
      ? body['expires_at'].toString().trim()
      : body['session'] is Map
      ? body['session']['expires_at']?.toString().trim()
      : null;
  if (token != null && token.isNotEmpty) {
    await sharedPreferences.setString(kApiAccessTokenPrefsKey, token);
  }
  if (expiresAt != null && expiresAt.isNotEmpty) {
    await sharedPreferences.setString(kApiAccessTokenExpiryPrefsKey, expiresAt);
  }
}

Future<void> clearApiSession() async {
  await sharedPreferences.remove(kApiAccessTokenPrefsKey);
  await sharedPreferences.remove(kApiAccessTokenExpiryPrefsKey);
}

Future<bool> ensureApiSession({
  String? phone,
  String? expectedUserId,
  bool forceRefresh = false,
}) async {
  final existing = currentApiAccessToken();
  if (!forceRefresh && existing != null && existing.isNotEmpty) {
    return true;
  }

  await clearApiSession();
  return false;
}
