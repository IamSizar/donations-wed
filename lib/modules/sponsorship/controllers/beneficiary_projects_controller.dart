import 'package:flutter_application_1/api/links.dart';
import 'package:flutter_application_1/api/module_api.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:get/get.dart';

class BeneficiaryProjectsController extends GetxController {
  final projects = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchProjects();
  }

  Future<void> fetchProjects() async {
    final userId = sharedPreferences.getString('id_user') ?? '';
    if (userId.trim().isEmpty) {
      projects.clear();
      errorMessage.value = 'Please sign in again to load your projects.'.tr;
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final uri = Uri.parse(
        submitBeneficiaryProjectUrl,
      ).replace(queryParameters: {'user_id': userId});
      final rows = await const ModuleApi().getItems(uri.toString());
      projects.assignAll(rows);
    } catch (_) {
      projects.clear();
      errorMessage.value = 'Unable to load your projects.'.tr;
    } finally {
      isLoading.value = false;
    }
  }
}
