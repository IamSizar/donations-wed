import 'package:flutter_application_1/api/module_api.dart';
import 'package:flutter_application_1/api/links.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:get/get.dart';

class BeneficiaryCasesController extends GetxController {
  final isLoading = false.obs;
  final cases = <Map<String, dynamic>>[].obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchCases();
  }

  Future<void> fetchCases() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final rows = await const ModuleApi().beneficiaryCases();
      cases.assignAll(rows);
    } catch (_) {
      cases.clear();
      errorMessage.value =
          'Unable to load beneficiary cases from the server.'.tr;
    } finally {
      isLoading.value = false;
    }
  }
}

class MyBeneficiaryCasesController extends GetxController {
  final isLoading = false.obs;
  final cases = <Map<String, dynamic>>[].obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchCases();
  }

  Future<void> fetchCases() async {
    final userId = sharedPreferences.getString('id_user') ?? '';
    if (userId.trim().isEmpty) {
      cases.clear();
      errorMessage.value = 'Please sign in again to load your cases.'.tr;
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final uri = Uri.parse(
        beneficiaryCasesUrl,
      ).replace(queryParameters: {'user_id': userId});
      final rows = await const ModuleApi().getItems(uri.toString());
      cases.assignAll(rows);
    } catch (_) {
      cases.clear();
      errorMessage.value = 'Unable to load your beneficiary cases.'.tr;
    } finally {
      isLoading.value = false;
    }
  }
}
