import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_application_1/api/auth_session.dart';
import 'package:flutter_application_1/api/links.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:flutter_application_1/core/app_event_firestore.dart';
import 'package:http/http.dart' as http;

class ModuleApi {
  const ModuleApi();

  Uri _buildFreshUri(String url) {
    final parsed = Uri.parse(url);
    final query = Map<String, String>.from(parsed.queryParameters);
    query['_ts'] = DateTime.now().millisecondsSinceEpoch.toString();
    return parsed.replace(queryParameters: withApiAuthQueryParameters(query));
  }

  Map<String, String> _freshHeaders([Map<String, String> extra = const {}]) {
    return withApiAuthHeaders({
      'Cache-Control': 'no-cache, no-store, must-revalidate',
      'Pragma': 'no-cache',
      'Expires': '0',
      ...extra,
    });
  }

  String _normalizedUrl(String url) {
    final parsed = Uri.parse(url);
    final path = parsed.path.endsWith('/') && parsed.path.length > 1
        ? parsed.path.substring(0, parsed.path.length - 1)
        : parsed.path;
    return path;
  }

  bool _shouldTriggerDashboardRefresh(
    String url,
    Map<String, dynamic> requestBody,
  ) {
    final path = _normalizedUrl(url);
    if (path.endsWith('/notifications') &&
        requestBody['action']?.toString().trim() == 'mark_read') {
      return false;
    }

    return path.endsWith('/beneficiary_cases') ||
        path.endsWith('/beneficiary_project_requests') ||
        path.endsWith('/sponsorships') ||
        path.endsWith('/in_kind_donations') ||
        path.endsWith('/marriage') ||
        path.endsWith('/support') ||
        path.endsWith('/volunteer_hub') ||
        path.endsWith('/marketplace');
  }

  Future<void> _trackEvent(
    String url,
    Map<String, dynamic> requestBody,
    Map<String, dynamic> responseBody,
  ) async {
    final path = _normalizedUrl(url);
    final action = requestBody['action']?.toString().trim();
    final entityId = responseBody['id'] is int
        ? responseBody['id'] as int
        : int.tryParse(responseBody['id']?.toString() ?? '');

    if (path.endsWith('/beneficiary_cases')) {
      await AppEventFirestore.log(
        eventType: 'beneficiary_case_submit',
        eventLabel: 'Beneficiary case submitted',
        module: 'beneficiary_cases',
        action: 'submit',
        entityId: entityId,
        note: requestBody['public_title']?.toString(),
        metadata: {
          'city': requestBody['city'],
          'priority_level': requestBody['priority_level'],
        },
      );
      return;
    }

    if (path.endsWith('/sponsorships')) {
      await AppEventFirestore.log(
        eventType: action == 'cancel'
            ? 'sponsorship_cancel'
            : 'sponsorship_submit',
        eventLabel: action == 'cancel'
            ? 'Sponsorship cancelled'
            : 'Sponsorship submitted',
        module: 'sponsorships',
        action: action == 'cancel' ? 'cancel' : 'submit',
        entityId: entityId,
        targetId: int.tryParse(
          requestBody['project_request_id']?.toString() ?? '',
        ),
        amount: num.tryParse(requestBody['amount']?.toString() ?? ''),
        currency: requestBody['currency']?.toString(),
        note: requestBody['sponsorship_type']?.toString(),
      );
      return;
    }

    if (path.endsWith('/in_kind_donations')) {
      await AppEventFirestore.log(
        eventType: 'in_kind_donation_submit',
        eventLabel: 'In-kind donation submitted',
        module: 'in_kind_donations',
        action: 'submit',
        entityId: entityId,
        note: requestBody['item_name']?.toString(),
        metadata: {
          'category': requestBody['category'],
          'quantity': requestBody['quantity'],
        },
      );
      return;
    }

    if (path.endsWith('/marriage')) {
      await AppEventFirestore.log(
        eventType: 'marriage_profile_submit',
        eventLabel: 'Marriage profile submitted',
        module: 'marriage',
        action: 'submit',
        entityId: entityId,
        note: requestBody['city']?.toString(),
        metadata: {'gender': requestBody['gender'], 'age': requestBody['age']},
      );
      return;
    }

    if (path.endsWith('/support')) {
      await AppEventFirestore.log(
        eventType: 'support_ticket_submit',
        eventLabel: 'Support ticket submitted',
        module: 'support',
        action: 'submit',
        entityId: entityId,
        note: requestBody['subject']?.toString(),
      );
      return;
    }

    if (path.endsWith('/volunteer_hub')) {
      await AppEventFirestore.log(
        eventType: action == 'join_mission'
            ? 'volunteer_mission_join'
            : (action == 'submit_completion'
                  ? 'volunteer_completion_submit'
                  : 'volunteer_application_submit'),
        eventLabel: action == 'join_mission'
            ? 'Volunteer mission joined'
            : (action == 'submit_completion'
                  ? 'Volunteer completion submitted'
                  : 'Volunteer application submitted'),
        module: 'volunteer_hub',
        action: action == 'join_mission'
            ? 'join_mission'
            : (action == 'submit_completion' ? 'submit_completion' : 'submit'),
        entityId: entityId,
        targetId: int.tryParse(requestBody['mission_id']?.toString() ?? ''),
        note: action == 'submit_completion'
            ? requestBody['completion_note']?.toString()
            : requestBody['full_name']?.toString(),
        metadata: {
          'city': requestBody['city'],
          'skills': requestBody['skills'],
          'hours_served': requestBody['hours_served'],
        },
      );
      return;
    }

    if (path.endsWith('/marketplace') && requestBody['product_id'] != null) {
      await AppEventFirestore.log(
        eventType: 'marketplace_order_submit',
        eventLabel: 'Marketplace order submitted',
        module: 'marketplace',
        action: 'checkout',
        entityId: entityId,
        targetId: int.tryParse(requestBody['product_id']?.toString() ?? ''),
        note: 'Marketplace order from app cart',
        metadata: {'quantity': requestBody['quantity']},
      );
      return;
    }

    if (path.endsWith('/notifications') && action == 'mark_read') {
      await AppEventFirestore.log(
        eventType: 'notification_mark_read',
        eventLabel: 'Notification marked read',
        module: 'notifications',
        action: 'mark_read',
        targetId: int.tryParse(requestBody['id']?.toString() ?? ''),
      );
    }
  }

  dynamic _decodeJson(http.Response response) {
    try {
      return jsonDecode(response.body);
    } catch (_) {
      final body = response.body.trim();
      final looksLikeHtml =
          body.startsWith('<!DOCTYPE html') ||
          body.startsWith('<html') ||
          body.startsWith('<br') ||
          body.contains('<b>Fatal error</b>') ||
          body.contains('Warning</b>');
      if (looksLikeHtml) {
        throw Exception(
          'The server returned an invalid response. Please refresh or contact support.',
        );
      }
      throw Exception('Invalid response from server.');
    }
  }

  Future<List<Map<String, dynamic>>> getItems(String url) async {
    final uri = _buildFreshUri(url);
    final response = await http.get(uri, headers: _freshHeaders());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Request failed (${response.statusCode})');
    }
    final decoded = _decodeJson(response);
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw Exception(
        decoded is Map
            ? decoded['error']?.toString() ?? 'Request failed'
            : 'Request failed',
      );
    }
    final items = decoded['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  Future<Map<String, dynamic>> getObject(String url) async {
    final uri = _buildFreshUri(url);
    final response = await http.get(uri, headers: _freshHeaders());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Request failed (${response.statusCode})');
    }
    final decoded = _decodeJson(response);
    if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
      throw Exception(
        decoded is Map
            ? decoded['error']?.toString() ?? 'Request failed'
            : 'Request failed',
      );
    }
    return decoded;
  }

  Future<Map<String, dynamic>> postJson(
    String url,
    Map<String, dynamic> body,
  ) async {
    final enrichedBody = withApiAuthJsonBody(body);
    final response = await http.post(
      Uri.parse(url),
      headers: withApiAuthHeaders(const {'Content-Type': 'application/json'}),
      body: jsonEncode(enrichedBody),
    );
    final decoded = _decodeJson(response);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Request failed');
    }
    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        decoded['success'] != true) {
      throw Exception(decoded['error']?.toString() ?? 'Request failed');
    }
    await _trackEvent(url, enrichedBody, decoded);
    if (_shouldTriggerDashboardRefresh(url, enrichedBody)) {
      triggerDashboardRefresh();
    }
    return decoded;
  }

  Future<List<Map<String, dynamic>>> marketplaceProducts() =>
      getItems(marketplaceProductsUrl);

  Future<List<Map<String, dynamic>>> communityDirectory() =>
      getItems(communityDirectoryUrl);

  Future<List<Map<String, dynamic>>> volunteerMissions() =>
      getItems(volunteerMissionsUrl);

  Future<Map<String, dynamic>> volunteerDashboard(int userId) {
    final uri = Uri.parse(
      volunteerMissionsUrl,
    ).replace(queryParameters: {'user_id': '$userId'});
    return getObject(uri.toString());
  }

  Future<Map<String, dynamic>> joinVolunteerMission({
    required int userId,
    required int missionId,
  }) {
    return postJson(volunteerMissionsUrl, {
      'action': 'join_mission',
      'user_id': userId,
      'mission_id': missionId,
    });
  }

  Future<Map<String, dynamic>> submitVolunteerMissionCompletion({
    required int userId,
    required int missionId,
    required double hoursServed,
    required String completionNote,
  }) {
    return postJson(volunteerMissionsUrl, {
      'action': 'submit_completion',
      'user_id': userId,
      'mission_id': missionId,
      'hours_served': hoursServed,
      'completion_note': completionNote,
    });
  }

  Future<Map<String, dynamic>> submitVolunteerApplication({
    required int userId,
    required String fullName,
    required String phone,
    required String city,
    required String skills,
    required String skillTags,
    required String availability,
    String? experience,
    String? otherSkill,
    String? cvLink,
    String? cvFilePath,
    String? cvFileName,
  }) async {
    final formData = FormData.fromMap({
      ...withApiAuthJsonBody({
        'user_id': userId,
        'full_name': fullName,
        'phone': phone,
        'city': city,
        'skills': skills,
        'skill_tags': skillTags,
        'availability': availability,
        if ((experience ?? '').trim().isNotEmpty) 'experience': experience,
        if ((otherSkill ?? '').trim().isNotEmpty) 'other_skill': otherSkill,
        if ((cvLink ?? '').trim().isNotEmpty) 'cv_link': cvLink,
      }),
      if ((cvFilePath ?? '').trim().isNotEmpty)
        'cv_file': await MultipartFile.fromFile(
          cvFilePath!,
          filename: (cvFileName ?? '').trim().isNotEmpty ? cvFileName : null,
        ),
    });

    final dio = Dio(
      BaseOptions(
        headers: withApiAuthHeaders(),
        validateStatus: (status) => status != null && status < 600,
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
      ),
    );
    final response = await dio.post<dynamic>(
      volunteerMissionsUrl,
      data: formData,
      options: withApiAuthOptions(),
    );
    final decoded = response.data is Map<String, dynamic>
        ? response.data as Map<String, dynamic>
        : response.data is Map
        ? Map<String, dynamic>.from(response.data as Map)
        : null;
    if ((response.statusCode ?? 500) < 200 ||
        (response.statusCode ?? 500) >= 300 ||
        decoded == null ||
        decoded['success'] != true) {
      throw Exception(decoded?['error']?.toString() ?? 'Request failed');
    }
    await _trackEvent(volunteerMissionsUrl, {
      'action': 'apply',
      'user_id': userId,
      'full_name': fullName,
      'phone': phone,
      'city': city,
      'skills': skills,
      'skill_tags': skillTags,
      'availability': availability,
      'experience': experience,
      'other_skill': otherSkill,
      'cv_link': cvLink,
      if ((cvFilePath ?? '').trim().isNotEmpty) 'cv_file_name': cvFileName,
    }, decoded);
    triggerDashboardRefresh();
    return decoded;
  }

  Future<List<Map<String, dynamic>>> partners() => getItems(partnersUrl);

  Future<List<Map<String, dynamic>>> mediaPosts() => getItems(mediaPostsUrl);

  Future<List<Map<String, dynamic>>> beneficiaryCases() =>
      getItems(beneficiaryCasesUrl);

  Future<Map<String, dynamic>> dashboardSummary({required int userId}) {
    final uri = Uri.parse(
      dashboardSummaryUrl,
    ).replace(queryParameters: {'user_id': '$userId'});
    return getObject(uri.toString());
  }

  Future<Map<String, dynamic>> roleHistory({required int userId}) {
    final uri = Uri.parse(
      roleHistoryUrl,
    ).replace(queryParameters: {'user_id': '$userId'});
    return getObject(uri.toString());
  }

  Future<List<Map<String, dynamic>>> sponsorships({int? userId}) {
    if (userId == null || userId <= 0) {
      return getItems(sponsorshipsUrl);
    }
    final uri = Uri.parse(
      sponsorshipsUrl,
    ).replace(queryParameters: {'user_id': '$userId'});
    return getItems(uri.toString());
  }

  Future<Map<String, dynamic>> cancelSponsorship({
    required int sponsorshipId,
    required int userId,
  }) {
    return postJson(sponsorshipsUrl, {
      'action': 'cancel',
      'id': sponsorshipId,
      'user_id': userId,
    });
  }

  Future<List<Map<String, dynamic>>> marriageProfiles() =>
      getItems(marriageProfilesUrl);

  Future<Map<String, dynamic>> reports() => getObject(reportsUrl);
}
