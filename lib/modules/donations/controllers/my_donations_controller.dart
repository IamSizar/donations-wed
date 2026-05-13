import 'dart:convert';

import 'package:flutter_application_1/api/auth_session.dart';
import 'package:flutter_application_1/api/links.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:flutter_application_1/modules/donations/models/donation_history_models.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

class MyDonationsController extends GetxController {
  final isLoading = false.obs;
  final errorMessage = RxnString();
  final summary = DonationHistorySummary.empty.obs;
  final items = <DonationHistoryEntry>[].obs;

  @override
  void onInit() {
    super.onInit();
    fetchHistory();
  }

  /// POST `user_id` (preferred by API). Requires logged-in `id_user` in prefs.
  Future<void> fetchHistory() async {
    final userId = int.tryParse(sharedPreferences.getString('id_user') ?? '');
    if (userId == null || userId <= 0) {
      errorMessage.value = 'Please sign in to see your donations.'.tr;
      summary.value = DonationHistorySummary.empty;
      items.clear();
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;

    try {
      final response = await http.post(
        Uri.parse(myDonationsHistoryUrl),
        headers: withApiAuthHeaders(),
        body: {
          'user_id': '$userId',
          if (apiAuthTokenFieldValue() != null)
            'access_token': apiAuthTokenFieldValue()!,
        },
      );

      dynamic decoded;
      try {
        decoded = jsonDecode(response.body);
      } catch (_) {
        errorMessage.value = 'Invalid response from server.'.tr;
        summary.value = DonationHistorySummary.empty;
        items.clear();
        return;
      }

      if (decoded is! Map) {
        errorMessage.value = 'Invalid response from server.'.tr;
        summary.value = DonationHistorySummary.empty;
        items.clear();
        return;
      }

      final map = decoded;

      if (response.statusCode == 400) {
        errorMessage.value =
            map['error']?.toString() ?? 'Missing or invalid user.'.tr;
        summary.value = DonationHistorySummary.empty;
        items.clear();
        return;
      }

      if (map['success'] != true) {
        errorMessage.value =
            map['error']?.toString() ?? 'Could not load donations.'.tr;
        if (map['summary'] is Map) {
          summary.value = DonationHistorySummary.fromJson(
            map['summary'] as Map,
          );
        } else {
          summary.value = DonationHistorySummary.empty;
        }
        if (map['items'] is List) {
          items.assignAll(
            (map['items'] as List).whereType<Map>().map(
              (e) => DonationHistoryEntry.fromJson(e),
            ),
          );
        } else {
          items.clear();
        }
        return;
      }

      final summaryJson = map['summary'];
      if (summaryJson is Map) {
        summary.value = DonationHistorySummary.fromJson(summaryJson);
      } else {
        summary.value = DonationHistorySummary.empty;
      }

      final list = map['items'];
      if (list is List) {
        items.assignAll(
          list.whereType<Map>().map((e) => DonationHistoryEntry.fromJson(e)),
        );
      } else {
        items.clear();
      }

      errorMessage.value = null;
    } catch (_) {
      errorMessage.value =
          'Could not reach the server. Check your connection.'.tr;
      summary.value = DonationHistorySummary.empty;
      items.clear();
    } finally {
      isLoading.value = false;
    }
  }
}
