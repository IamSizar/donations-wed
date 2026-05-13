import 'package:flutter_application_1/api/module_api.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:get/get.dart';

class RoleDashboardController extends GetxController {
  RoleDashboardController({ModuleApi? api}) : _api = api ?? const ModuleApi();

  static const String homeUpdateId = 'dashboard_home';

  final ModuleApi _api;

  final isLoading = false.obs;
  final errorMessage = RxnString();
  final roleKey = 'guest'.obs;
  final summary = <String, dynamic>{}.obs;

  int get userId =>
      int.tryParse(sharedPreferences.getString('id_user') ?? '') ?? 0;

  String get roleId => sharedPreferences.getString('role_id') ?? '';

  @override
  void onInit() {
    super.onInit();
    fetchSummary();
  }

  void _notifyHome() => update([homeUpdateId]);

  Future<void> fetchSummary() async {
    if (userId <= 0) {
      summary.assignAll(const <String, dynamic>{});
      roleKey.value = 'guest';
      errorMessage.value = 'Please sign in again.';
      _notifyHome();
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    _notifyHome();
    try {
      final response = await _api.dashboardSummary(userId: userId);
      roleKey.value = (response['role_key'] ?? 'guest').toString();
      final nextSummary = response['summary'];
      summary.assignAll(
        nextSummary is Map
            ? Map<String, dynamic>.from(nextSummary)
            : const <String, dynamic>{},
      );
      summary.refresh();
      _notifyHome();
    } catch (e) {
      errorMessage.value = e.toString();
      _notifyHome();
    } finally {
      isLoading.value = false;
      _notifyHome();
    }
  }
}
