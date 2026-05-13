import 'package:flutter_application_1/core/app_state.dart';
import 'package:flutter_application_1/routes/app_routes.dart';
import 'package:get/get.dart';

/// After sign-in, go home if a role was already chosen; otherwise pick a role once.
void goToPostLoginDestination() {
  final roleId = sharedPreferences.getString('role_id');
  if (roleId != null && roleId.trim().isNotEmpty) {
    Get.offAllNamed(AppRoutes.home);
  } else {
    Get.offAllNamed(AppRoutes.roleSelection);
  }
}
