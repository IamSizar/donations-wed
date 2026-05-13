import 'package:flutter_application_1/api/module_api.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:get/get.dart';

class SponsorshipsController extends GetxController {
  final isLoading = false.obs;
  final isCancelling = false.obs;
  final items = <Map<String, dynamic>>[].obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchSponsorships();
  }

  Future<void> fetchSponsorships() async {
    final userId = int.tryParse(sharedPreferences.getString('id_user') ?? '');
    if (userId == null || userId <= 0) {
      items.clear();
      errorMessage.value = 'Please sign in again.'.tr;
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final rows = await const ModuleApi().sponsorships(userId: userId);
      items.assignAll(rows);
    } catch (_) {
      items.clear();
      errorMessage.value = 'Unable to load sponsorships.'.tr;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> cancelSponsorship(int sponsorshipId) async {
    final userId = int.tryParse(sharedPreferences.getString('id_user') ?? '');
    if (userId == null || userId <= 0 || sponsorshipId <= 0) {
      errorMessage.value = 'Sponsorship not found.'.tr;
      return false;
    }

    isCancelling.value = true;
    try {
      await const ModuleApi().cancelSponsorship(
        sponsorshipId: sponsorshipId,
        userId: userId,
      );
      await fetchSponsorships();
      return true;
    } catch (_) {
      errorMessage.value = 'Could not cancel sponsorship.'.tr;
      return false;
    } finally {
      isCancelling.value = false;
    }
  }
}
