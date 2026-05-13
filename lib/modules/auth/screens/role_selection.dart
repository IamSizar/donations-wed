import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/api/auth_session.dart';
import 'package:flutter_application_1/api/device_token_api.dart';
import 'package:flutter_application_1/api/links.dart';
import 'package:flutter_application_1/core/app_event_firestore.dart';
import 'package:flutter_application_1/core/app_haptics.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:flutter_application_1/core/theme/app_theme_config.dart';
import 'package:flutter_application_1/routes/app_routes.dart';
import 'package:flutter_application_1/shared/widgets/app_feedback.dart';
import 'package:flutter_application_1/shared/widgets/glass_ui.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

/// Dashboard tab index for each [roleId] from [choose_role] API.
int dashboardTabForServerRoleId(int roleId) {
  switch (roleId) {
    case 1:
      return 0; // Donor home
    case 2:
      return 0; // Beneficiary home
    case 3:
      return 0; // Volunteer home
    default:
      return 0;
  }
}

class RoleSelectionController extends GetxController {
  var isLoading = false.obs;
  var errorMessage = ''.obs;

  /// Handles role selection: update server, set role_id, switch tabs, navigate home.
  Future<void> handleRoleSelection(
    BuildContext context, {
    required int roleId,
  }) async {
    // Prevent double tap glitches by ignoring if already loading
    if (isLoading.value) return;

    final existingRole = sharedPreferences.getString('role_id');
    if (existingRole != null && existingRole.trim().isNotEmpty) {
      Get.offAllNamed(AppRoutes.home);
      return;
    }

    String? userIdStr = sharedPreferences.getString('id_user');
    int? userId = int.tryParse(userIdStr ?? '');
    if (userId == null || userId <= 0) {
      AppFeedback.error(
        'Error',
        'No user ID found. Please re-login.',
      );
      return;
    }
    AppHaptics.selection();
    // Set loading before making server request
    isLoading.value = true;
    final restored = await ensureApiSession(expectedUserId: userId.toString());
    if (!restored) {
      isLoading.value = false;
      errorMessage.value = 'Your session expired. Please sign in again.'.tr;
      return;
    }
    bool ok = await updateUserRole(userId: userId, roleId: roleId);
    if (ok) {
      AppHaptics.success();
      final savedRole =
          int.tryParse(sharedPreferences.getString('role_id') ?? '') ?? roleId;
      dashboardTabNotifier.value = dashboardTabForServerRoleId(savedRole);
      // Clear loading before navigation
      isLoading.value = false;
      // Delay fix: ensure loading overlay is removed before navigation to avoid animation glitches
      await Future.delayed(const Duration(milliseconds: 100));
      if (Get.currentRoute != AppRoutes.home) {
        Get.offAllNamed(AppRoutes.home);
      }
    } else {
      isLoading.value = false;
      AppHaptics.error();
      AppFeedback.error(
        'Error',
        errorMessage.value,
      );
    }
  }

  Future<bool> updateUserRole({
    required int userId,
    required int roleId,
    bool allowRetry = true,
  }) async {
    try {
      final response = await http.post(
        Uri.parse(chooseRoleUrl),
        headers: withApiAuthHeaders({'Content-Type': 'application/json'}),
        body: jsonEncode(
          withApiAuthJsonBody({'user_id': userId, 'role_id': roleId}),
        ),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        if (data['success'] == true) {
          final raw = data['role_id'];
          final rid = raw is int ? raw : int.tryParse(raw?.toString() ?? '');
          if (rid != null && rid > 0) {
            await sharedPreferences.setString('role_id', rid.toString());
          }
          await DeviceTokenApi.sync();
          await AppEventFirestore.log(
            eventType: 'role_select',
            eventLabel: 'Role selected',
            module: 'auth',
            action: 'choose_role',
            userId: userId,
            roleId: roleId,
            note: _roleLabel(roleId),
            metadata: {'selected_role_id': roleId},
          );
          return true;
        } else {
          errorMessage.value =
              data['error']?.toString() ?? 'Failed to update user role.';
        }
      } else if (response.statusCode == 401) {
        if (allowRetry) {
          final refreshed = await ensureApiSession(
            expectedUserId: userId.toString(),
            forceRefresh: true,
          );
          if (refreshed) {
            return updateUserRole(
              userId: userId,
              roleId: roleId,
              allowRetry: false,
            );
          }
        }
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        errorMessage.value =
            data['error']?.toString() ??
            'Your session expired. Please sign in again.'.tr;
      } else if (response.statusCode == 400) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        errorMessage.value = data['error']?.toString() ?? 'Bad Request';
      } else if (response.statusCode == 405) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        errorMessage.value = data['error']?.toString() ?? 'Method not allowed';
      } else if (response.statusCode == 500) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        errorMessage.value =
            data['error']?.toString() ?? 'Failed to update user role.'.tr;
      } else {
        errorMessage.value = 'Unexpected error: ${response.statusCode}';
      }
    } catch (e) {
      errorMessage.value = 'Error: $e';
    }
    return false;
  }
}

String _roleLabel(int roleId) {
  switch (roleId) {
    case 1:
      return 'Donor';
    case 2:
      return 'Beneficiary';
    case 3:
      return 'Volunteer';
    default:
      return 'Role $roleId';
  }
}

class RoleSelectionPage extends StatefulWidget {
  const RoleSelectionPage({super.key});

  @override
  State<RoleSelectionPage> createState() => _RoleSelectionPageState();
}

class _RoleSelectionPageState extends State<RoleSelectionPage> {
  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<RoleSelectionController>()) {
      Get.put(RoleSelectionController());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final roleId = sharedPreferences.getString('role_id');
      if (roleId != null && roleId.trim().isNotEmpty) {
        Get.offAllNamed(AppRoutes.home);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<RoleSelectionController>();

    return GradientScreen(
      child: SafeArea(
        child: Obx(
          () => Stack(
            children: [
              AbsorbPointer(
                absorbing: controller.isLoading.value,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PageTopBar(
                        title: 'Choose your role',
                        hideBack: true,
                      ),
                      const SizedBox(height: 18),
                      GlassPanel(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 68,
                              height: 68,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: AppThemeConfig.heroGradient,
                                ),
                              ),
                              child: const Icon(
                                Icons.diversity_3_rounded,
                                color: Colors.white,
                                size: 34,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              'A personalized experience for every contributor'
                                  .tr,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: AppThemeConfig.text(context),
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Pick the path that best describes how you want to support or receive community services.'
                                  .tr,
                              style: TextStyle(
                                fontSize: 15,
                                color: AppThemeConfig.mutedText(context),
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                InfoChip(
                                  icon: Icons.shield_outlined,
                                  label: 'Secure onboarding',
                                ),
                                InfoChip(
                                  icon: Icons.bolt_rounded,
                                  label: 'Fast access',
                                ),
                                InfoChip(
                                  icon: Icons.public_rounded,
                                  label: 'Community first',
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      ModernRoleButton(
                        icon: Icons.volunteer_activism_rounded,
                        label: 'Donor',
                        description:
                            'Fund campaigns, sponsor families, and track your impact in real time.',
                        color: Colors.amber,
                        onTap: controller.isLoading.value
                            ? null
                            : () => controller.handleRoleSelection(
                                context,
                                roleId: 1,
                              ),
                      ),
                      const SizedBox(height: 14),
                      ModernRoleButton(
                        icon: Icons.family_restroom_rounded,
                        label: 'Beneficiary',
                        description:
                            'Access aid programs, community services, and support updates.',
                        color: Colors.deepOrangeAccent,
                        onTap: controller.isLoading.value
                            ? null
                            : () => controller.handleRoleSelection(
                                context,
                                roleId: 2,
                              ),
                      ),
                      const SizedBox(height: 14),
                      ModernRoleButton(
                        icon: Icons.handshake_rounded,
                        label: 'Volunteer',
                        description:
                            'Join field activities, help local teams, and coordinate outreach efforts.',
                        color: Colors.lightBlue,
                        onTap: controller.isLoading.value
                            ? null
                            : () => controller.handleRoleSelection(
                                context,
                                roleId: 3,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
              if (controller.isLoading.value)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.15),
                    child: const Center(
                      child: CircularProgressIndicator.adaptive(),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class ModernRoleButton extends StatelessWidget {
  const ModernRoleButton({
    super.key,
    required this.icon,
    required this.label,
    required this.description,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String description;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppThemeConfig.elevatedSurface(context).withValues(alpha: 0.96),
                color.withValues(alpha: 0.12),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.16),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(
              color: color.withValues(alpha: 0.22),
              width: 1.2,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(icon, color: color, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label.tr,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.2,
                          color: AppThemeConfig.text(context),
                          fontSize: 20,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        description.tr,
                        style: TextStyle(
                          color: AppThemeConfig.mutedText(context),
                          fontSize: 14,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppThemeConfig.elevatedSurface(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: AppThemeConfig.text(context),
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
