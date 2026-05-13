import 'package:flutter/material.dart';
import 'package:flutter_application_1/api/links.dart';
import 'package:flutter_application_1/api/module_api.dart';
import 'package:flutter_application_1/modules/dashboard/controllers/featured_campaigns_controller.dart';
import 'package:flutter_application_1/modules/dashboard/controllers/role_dashboard_controller.dart';
import 'package:flutter_application_1/modules/history/screens/role_history_screen.dart';
import 'package:flutter_application_1/modules/notifications/controllers/notifications_controller.dart';
import 'package:flutter_application_1/modules/proposal/screens/news_activities_screen.dart';
import 'package:flutter_application_1/modules/proposal/screens/partners_screen.dart';
import 'package:flutter_application_1/modules/sponsorship/screens/beneficiary_my_projects_screen.dart';
import 'package:flutter_application_1/modules/sponsorship/screens/beneficiary_pending_projects_screen.dart';
import 'package:flutter_application_1/modules/sponsorship/screens/beneficiary_submit_project_screen.dart';
import 'package:flutter_application_1/modules/sponsorship/screens/sponsorship_overview_screen.dart';
import 'package:flutter_application_1/modules/support/screens/support_section.dart';
import 'package:flutter_application_1/widgets/firebase_screen_add.dart';
import 'package:flutter_application_1/localization/content_localizer.dart';
import 'package:flutter_application_1/localization/locale_service.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'package:flutter_application_1/core/app_state.dart';
import 'package:flutter_application_1/core/theme/app_theme_config.dart';
import 'package:flutter_application_1/routes/app_routes.dart';

import '../data/featured_campaigns.dart';

class DashboardHomeSection extends StatelessWidget {
  const DashboardHomeSection({super.key});

  static const Color _primary = Color(0xFF0F766E);
  static const Color _accent = Color(0xFF14B8A6);
  static const Color _ink = Color(0xFF0F172A);
  static const AlwaysScrollableScrollPhysics _refreshPhysics =
      AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics());

  String _roleKey(RoleDashboardController controller) {
    final backendRole = controller.roleKey.value.trim();
    if (backendRole.isNotEmpty && backendRole != 'guest') {
      return backendRole;
    }
    return switch (sharedPreferences.getString('role_id')) {
      '1' => 'donor',
      '2' => 'beneficiary',
      '3' => 'volunteer',
      _ => 'guest',
    };
  }

  int _intValue(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _doubleValue(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  List<Map<String, dynamic>> _listValue(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  }

  String _historyLabel(String key, {Map<String, dynamic>? stats}) {
    final variant = AppLocaleService.contentVariant(Get.locale);
    return switch (variant) {
      'badini' => switch (key) {
        'my_history' => 'دیرۆکا من',
        'open_missions' => 'ئەرکێن ڤەکری',
        'current_missions' => 'ئەرکێن نوکە',
        'hours_served_label' => 'دەمژمێرێن کارکری',
        'hours_served_value' =>
          '${_doubleValue(stats ?? const {}, 'hours_served').toStringAsFixed(0)} دەمژمێر',
        _ => key,
      },
      'sorani' => switch (key) {
        'my_history' => 'مێژووی من',
        'open_missions' => 'ئەرکە کراوەکان',
        'current_missions' => 'ئەرکەکانی ئێستا',
        'hours_served_label' => 'کاتژمێرە خزمەتکراوەکان',
        'hours_served_value' =>
          '${_doubleValue(stats ?? const {}, 'hours_served').toStringAsFixed(0)} کاتژمێر',
        _ => key,
      },
      'ar' => switch (key) {
        'my_history' => 'سجلي',
        'open_missions' => 'مهام مفتوحة',
        'current_missions' => 'المهام الحالية',
        'hours_served_label' => 'ساعات الخدمة',
        'hours_served_value' =>
          '${_doubleValue(stats ?? const {}, 'hours_served').toStringAsFixed(0)} ساعة',
        _ => key,
      },
      _ => switch (key) {
        'my_history' => 'My history',
        'open_missions' => 'Open missions',
        'current_missions' => 'Current missions',
        'hours_served_label' => 'Hours served',
        'hours_served_value' =>
          '${_doubleValue(stats ?? const {}, 'hours_served').toStringAsFixed(0)}h',
        _ => key,
      },
    };
  }

  String _moneyLabel(num amount) {
    return '${NumberFormat.decimalPattern().format(amount.round())} IQD';
  }

  String _localizedMissionTitle(Map<String, dynamic> mission) {
    return localizedContentFromMap(mission, 'title', fallback: 'Mission'.tr);
  }

  String _firstName() {
    final raw = (sharedPreferences.getString('name_user') ?? '').trim();
    if (raw.isEmpty) {
      return 'User'.tr;
    }

    final parts = raw.split(RegExp(r'\s+'));
    return parts.isEmpty ? 'User'.tr : parts.first;
  }

  String _paymentStatusLabel(dynamic value) {
    switch (value?.toString()) {
      case '1':
        return 'Successful'.tr;
      case '2':
        return 'Pending'.tr;
      default:
        return 'Failed'.tr;
    }
  }

  String _statusLabel(dynamic value, {String fallback = 'Pending'}) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return fallback.tr;
    return raw.replaceAll('_', ' ').tr;
  }

  String _volunteerApplicationLabel(dynamic value) {
    return switch (value?.toString().trim()) {
      'approved' => 'Ready for missions'.tr,
      'submitted' => 'Waiting for review'.tr,
      'inactive' => 'Needs update'.tr,
      'rejected' => 'Needs correction'.tr,
      'not_started' || '' || null => 'Not started'.tr,
      _ => _statusLabel(value, fallback: 'Not started'),
    };
  }

  String _volunteerMissionLabel(dynamic value) {
    return switch (value?.toString().trim()) {
      'pending' => 'Waiting for approval'.tr,
      'approved' => 'Approved to join'.tr,
      'joined' => 'Attendance recorded'.tr,
      'completion_requested' => 'Waiting for completion review'.tr,
      'completed' => 'Completed'.tr,
      'no_show' => 'Marked absent'.tr,
      'cancelled' => 'Cancelled'.tr,
      'rejected' => 'Declined'.tr,
      _ => _statusLabel(value),
    };
  }

  String _dateLabel(dynamic value) {
    final raw = value?.toString() ?? '';
    if (raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return AppLocaleService.formatReadableDate(parsed, Get.locale);
  }

  String _roleSubtitle(String roleKey) {
    return switch (roleKey) {
      'beneficiary' =>
        'Follow your requests, approvals, and support progress from one place.',
      'volunteer' =>
        'Keep your missions, application status, and field updates in view.',
      _ => 'Track your donations, campaigns, and trust signals from one place.',
    };
  }

  String _heroBadge(String roleKey) {
    return switch (roleKey) {
      'beneficiary' => 'Support follow-up',
      'volunteer' => 'Mission tracker',
      _ => 'Giving analytics',
    };
  }

  String _heroBody(String roleKey) {
    return switch (roleKey) {
      'beneficiary' =>
        'See what is under review, what needs action, and which requests have already moved forward.',
      'volunteer' =>
        'Stay ready for the next mission, keep an eye on approvals, and track the work you have already completed.',
      _ =>
        'Your giving is supporting families, community requests, and trusted campaigns with live updates.',
    };
  }

  Widget _buildRefreshButton(
    RoleDashboardController controller,
    Future<void> Function() onRefresh,
  ) {
    return _HeaderIconButton(
      tooltip: 'Refresh'.tr,
      icon: controller.isLoading.value
          ? Icons.hourglass_top_rounded
          : Icons.refresh_rounded,
      onPressed: controller.isLoading.value ? () {} : onRefresh,
    );
  }

  Widget _buildHero({
    required String firstName,
    required String badge,
    required String body,
    required Widget primaryAction,
    required Widget secondaryAction,
    required List<Widget> stats,
  }) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_ink, _primary, _accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: _primary.withValues(alpha: 0.22),
            blurRadius: 26,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -8,
            top: 8,
            child: Icon(
              Icons.volunteer_activism_rounded,
              color: Colors.white.withValues(alpha: 0.08),
              size: 156,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      badge.tr,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'Welcome back,\n@name'.trParams({'name': firstName}),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 31,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                body.tr,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(child: primaryAction),
                  const SizedBox(width: 12),
                  secondaryAction,
                ],
              ),
              const SizedBox(height: 22),
              Row(children: stats),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDonorDashboard(
    BuildContext context,
    Map<String, dynamic> summary,
    FeaturedCampaignsController campaignsController,
    Future<void> Function() onRefresh,
  ) {
    final stats = Map<String, dynamic>.from(summary['stats'] as Map? ?? {});
    final recentDonations = _listValue(summary, 'recent_donations');
    final recentNotifications = _listValue(summary, 'recent_notifications');
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: _refreshPhysics,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
        children: [
          _buildHero(
            firstName: _firstName(),
            badge: _heroBadge('donor'),
            body: _heroBody('donor'),
            primaryAction: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => dashboardTabNotifier.value = 4,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'Make donation'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            secondaryAction: _WatchNowButton(
              label: _historyLabel('my_history'),
              onTap: () => Get.to(() => const RoleHistoryScreen()),
            ),
            stats: [
              Expanded(
                child: _DashboardHeroStat(
                  value: _moneyLabel(_doubleValue(stats, 'successful_amount')),
                  label: 'Given so far',
                  icon: Icons.payments_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DashboardHeroStat(
                  value: '${_intValue(stats, 'active_sponsorships')}',
                  label: 'Active sponsorships',
                  icon: Icons.favorite_rounded,
                  onTap: () => Get.to(() => const SponsorshipOverviewScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'successful_count')}',
                  subtitle: 'Confirmed donations',
                  icon: Icons.volunteer_activism_rounded,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'pending_count')}',
                  subtitle: 'Pending payments',
                  icon: Icons.hourglass_top_rounded,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'active_campaigns')}',
                  subtitle: 'Open campaigns',
                  icon: Icons.track_changes_rounded,
                  color: Colors.indigo,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'pending_sponsorships')}',
                  subtitle: 'Pending sponsorships',
                  icon: Icons.schedule_rounded,
                  color: Colors.pink,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Quick actions'),
          const SizedBox(height: 12),
          _GlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.send_rounded,
                    label: 'Donate',
                    color: Colors.orange,
                    onTap: () => dashboardTabNotifier.value = 4,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.receipt_long_rounded,
                    label: 'History',
                    color: Colors.blueAccent,
                    onTap: () => Get.to(() => const RoleHistoryScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.favorite_rounded,
                    label: 'Sponsorships',
                    color: Colors.teal,
                    onTap: () =>
                        Get.to(() => const SponsorshipOverviewScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const _SectionLabel(title: 'Recent donations'),
              const Spacer(),
              Text(
                'See all'.tr,
                style: const TextStyle(
                  color: _primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (recentDonations.isEmpty)
            const _GlassPanel(child: Text('No donations yet.'))
          else
            _GlassPanel(
              child: Column(
                children: [
                  for (var i = 0; i < recentDonations.length; i++) ...[
                    _DashboardActivityTile(
                      icon: Icons.receipt_long_rounded,
                      color: Colors.teal,
                      title: _moneyLabel(
                        _doubleValue(recentDonations[i], 'amount'),
                      ),
                      subtitle:
                          '${((recentDonations[i]['campaign_title'] ?? 'General support').toString()).tr} · ${_paymentStatusLabel(recentDonations[i]['payment_status'])}',
                      time: _dateLabel(recentDonations[i]['transaction_date']),
                      onTap: () => Get.to(() => const RoleHistoryScreen()),
                    ),
                    if (i != recentDonations.length - 1)
                      const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 22),
          Row(
            children: [
              const _SectionLabel(title: 'Featured campaigns'),
              const Spacer(),
              Text(
                'See all'.tr,
                style: const TextStyle(
                  color: _primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Obx(() {
            if (campaignsController.isLoading.value) {
              return const SizedBox(
                height: 320,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (campaignsController.errorMessage.value != null) {
              return SizedBox(
                height: 200,
                child: Center(
                  child: Text(
                    campaignsController.errorMessage.value!,
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            if (campaignsController.campaigns.isEmpty) {
              return const _GlassPanel(child: Text('No campaigns available.'));
            }
            return SizedBox(
              height: 320,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: campaignsController.campaigns
                    .map((campaign) => _CampaignCard(campaign: campaign))
                    .toList(),
              ),
            );
          }),
          const SizedBox(height: 20),
          const _SectionLabel(title: 'Community spotlight'),
          const SizedBox(height: 12),
          const _DashboardSpotlightCarousel(),
          const SizedBox(height: 20),
          const _SectionLabel(title: 'Latest alerts'),
          const SizedBox(height: 12),
          if (recentNotifications.isEmpty)
            const _GlassPanel(child: Text('No recent alerts.'))
          else
            _GlassPanel(
              child: Column(
                children: [
                  for (var i = 0; i < recentNotifications.length; i++) ...[
                    _DashboardActivityTile(
                      icon: Icons.notifications_active_rounded,
                      color: Colors.amber,
                      title: (recentNotifications[i]['title'] ?? 'Notification')
                          .toString(),
                      subtitle: (recentNotifications[i]['body'] ?? '')
                          .toString(),
                      time: _dateLabel(recentNotifications[i]['created_at']),
                      onTap: () => Get.toNamed(AppRoutes.notifications),
                    ),
                    if (i != recentNotifications.length - 1)
                      const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBeneficiaryDashboard(
    BuildContext context,
    Map<String, dynamic> summary,
    Future<void> Function() onRefresh,
  ) {
    final stats = Map<String, dynamic>.from(summary['stats'] as Map? ?? {});
    final recentCases = _listValue(summary, 'recent_cases');
    final recentRequests = _listValue(summary, 'recent_requests');
    final recentNotifications = _listValue(summary, 'recent_notifications');
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: _refreshPhysics,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
        children: [
          _buildHero(
            firstName: _firstName(),
            badge: _heroBadge('beneficiary'),
            body: _heroBody('beneficiary'),
            primaryAction: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                onLongPress: () {
                  Get.to(() => const FirebaseScreenAdd());
                },
                borderRadius: BorderRadius.circular(8),
                onTap: () =>
                    Get.to(() => const BeneficiarySubmitProjectScreen()),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'Submit request'.tr,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            secondaryAction: _WatchNowButton(
              label: _historyLabel('my_history'),
              onTap: () => Get.to(() => const RoleHistoryScreen()),
            ),
            stats: [
              Expanded(
                child: _DashboardHeroStat(
                  value: '${_intValue(stats, 'active_cases')}',
                  label: 'Active cases',
                  icon: Icons.assignment_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DashboardHeroStat(
                  value: '${_intValue(stats, 'pending_requests')}',
                  label: 'Pending requests',
                  icon: Icons.schedule_rounded,
                  onTap: () =>
                      Get.to(() => const BeneficiaryPendingProjectsScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'approved_cases')}',
                  subtitle: 'Approved cases',
                  icon: Icons.verified_rounded,
                  color: Colors.green,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'needs_changes_cases')}',
                  subtitle: 'Needs changes',
                  icon: Icons.edit_note_rounded,
                  color: Colors.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'approved_requests')}',
                  subtitle: 'Approved requests',
                  icon: Icons.volunteer_activism_rounded,
                  color: Colors.teal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'open_support_tickets')}',
                  subtitle: 'Open support tickets',
                  icon: Icons.support_agent_rounded,
                  color: Colors.indigo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Quick actions'),
          const SizedBox(height: 12),
          _GlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.add_circle_outline_rounded,
                    label: 'Submit',
                    color: Colors.orange,
                    onTap: () =>
                        Get.to(() => const BeneficiarySubmitProjectScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.folder_open_rounded,
                    label: 'My requests',
                    color: Colors.blueAccent,
                    onTap: () =>
                        Get.to(() => const BeneficiaryMyProjectsScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.hourglass_bottom_rounded,
                    label: 'Pending',
                    color: Colors.teal,
                    onTap: () =>
                        Get.to(() => const BeneficiaryPendingProjectsScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Recent case updates'),
          const SizedBox(height: 12),
          if (recentCases.isEmpty)
            const _GlassPanel(child: Text('No beneficiary cases yet.'))
          else
            _GlassPanel(
              child: Column(
                children: [
                  for (var i = 0; i < recentCases.length; i++) ...[
                    _DashboardActivityTile(
                      icon: Icons.assignment_rounded,
                      color: Colors.indigo,
                      title: (recentCases[i]['public_title'] ?? 'Case')
                          .toString(),
                      subtitle:
                          '${_statusLabel(recentCases[i]['verification_status'], fallback: 'submitted')} · ${_statusLabel(recentCases[i]['priority_level'], fallback: 'medium')}',
                      time: _dateLabel(recentCases[i]['updated_at']),
                      onTap: () => Get.to(() => const RoleHistoryScreen()),
                    ),
                    if (i != recentCases.length - 1) const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Project request progress'),
          const SizedBox(height: 12),
          if (recentRequests.isEmpty)
            const _GlassPanel(child: Text('No submitted requests yet.'))
          else
            _GlassPanel(
              child: Column(
                children: [
                  for (var i = 0; i < recentRequests.length; i++) ...[
                    _DashboardActivityTile(
                      icon: Icons.flag_rounded,
                      color: Colors.teal,
                      title: (recentRequests[i]['project_title'] ?? 'Request')
                          .toString(),
                      subtitle:
                          '${_moneyLabel(_doubleValue(recentRequests[i], 'amount_needed'))} · ${_statusLabel(recentRequests[i]['status'], fallback: 'submitted')}',
                      time: _dateLabel(recentRequests[i]['updated_at']),
                      onTap: () => Get.to(() => const RoleHistoryScreen()),
                    ),
                    if (i != recentRequests.length - 1)
                      const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Community spotlight'),
          const SizedBox(height: 12),
          const _DashboardSpotlightCarousel(),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Latest alerts'),
          const SizedBox(height: 12),
          if (recentNotifications.isEmpty)
            const _GlassPanel(child: Text('No recent alerts.'))
          else
            _GlassPanel(
              child: Column(
                children: [
                  for (var i = 0; i < recentNotifications.length; i++) ...[
                    _DashboardActivityTile(
                      icon: Icons.notifications_active_rounded,
                      color: Colors.amber,
                      title: (recentNotifications[i]['title'] ?? 'Notification')
                          .toString(),
                      subtitle: (recentNotifications[i]['body'] ?? '')
                          .toString(),
                      time: _dateLabel(recentNotifications[i]['created_at']),
                      onTap: () => Get.toNamed(AppRoutes.notifications),
                    ),
                    if (i != recentNotifications.length - 1)
                      const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVolunteerDashboard(
    BuildContext context,
    Map<String, dynamic> summary,
    Future<void> Function() onRefresh,
  ) {
    final stats = Map<String, dynamic>.from(summary['stats'] as Map? ?? {});
    final upcomingMissions = _listValue(summary, 'upcoming_missions');
    final recentNotifications = _listValue(summary, 'recent_notifications');
    final applicationStatus = (stats['application_status'] ?? '').toString();
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        physics: _refreshPhysics,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
        children: [
          _buildHero(
            firstName: _firstName(),
            badge: _heroBadge('volunteer'),
            body: _heroBody('volunteer'),
            primaryAction: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => dashboardTabNotifier.value = 7,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    _historyLabel('open_missions'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            secondaryAction: _WatchNowButton(
              label: _historyLabel('my_history'),
              onTap: () => Get.to(() => const RoleHistoryScreen()),
            ),
            stats: [
              Expanded(
                child: _DashboardHeroStat(
                  value: '${_intValue(stats, 'active_missions')}',
                  label: _historyLabel('current_missions'),
                  icon: Icons.task_alt_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _DashboardHeroStat(
                  value: _historyLabel('hours_served_value', stats: stats),
                  label: _historyLabel('hours_served_label'),
                  icon: Icons.timer_rounded,
                  onTap: () => dashboardTabNotifier.value = 7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'available_missions')}',
                  subtitle: 'Available missions',
                  icon: Icons.assignment_turned_in_rounded,
                  color: Colors.cyan,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'completed_missions')}',
                  subtitle: 'Completed missions',
                  icon: Icons.workspace_premium_rounded,
                  color: Colors.green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  title: _volunteerApplicationLabel(applicationStatus),
                  subtitle: 'Application progress',
                  icon: Icons.person_add_alt_1_rounded,
                  color: Colors.orange,
                  titleFontSize: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  title: '${_intValue(stats, 'pending_missions')}',
                  subtitle: 'Pending requests',
                  icon: Icons.hourglass_top_rounded,
                  color: Colors.indigo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Quick actions'),
          const SizedBox(height: 12),
          _GlassPanel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.front_hand_rounded,
                    label: 'Missions',
                    color: Colors.orange,
                    onTap: () => dashboardTabNotifier.value = 7,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.badge_rounded,
                    label: 'Apply',
                    color: Colors.blueAccent,
                    onTap: () =>
                        Get.to(() => const VolunteerApplicationFormScreen()),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.notifications_active_rounded,
                    label: 'History',
                    color: Colors.teal,
                    onTap: () => Get.to(() => const RoleHistoryScreen()),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          _GlassPanel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.alt_route_rounded, color: _primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    
                    applicationStatus == 'approved'
                        ? 'Your volunteer profile is approved. You can request open missions, wait for admin approval, record attendance, then submit completion for final admin confirmation.'
                              .tr
                        : 'Volunteer flow: complete the application, wait for admin approval, request a mission, record attendance, then submit completion for admin confirmation.'
                              .tr,
                    style: const TextStyle(
                      color: Color(0xFF334155),
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Mission progress'),
          const SizedBox(height: 12),
          if (upcomingMissions.isEmpty)
            const _GlassPanel(child: Text('No missions joined yet.'))
          else
            _GlassPanel(
              child: Column(
                children: [
                  for (var i = 0; i < upcomingMissions.length; i++) ...[
                    _DashboardActivityTile(
                      icon: Icons.task_alt_rounded,
                      color: Colors.cyan,
                      title: _localizedMissionTitle(upcomingMissions[i]),
                      subtitle:
                          '${_volunteerMissionLabel(upcomingMissions[i]['signup_status'])} · ${(upcomingMissions[i]['city'] ?? '').toString()}',
                      time: _dateLabel(upcomingMissions[i]['mission_date']),
                      onTap: () => Get.to(() => const RoleHistoryScreen()),
                    ),
                    if (i != upcomingMissions.length - 1)
                      const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Community spotlight'),
          const SizedBox(height: 12),
          const _DashboardSpotlightCarousel(),
          const SizedBox(height: 22),
          const _SectionLabel(title: 'Latest alerts'),
          const SizedBox(height: 12),
          if (recentNotifications.isEmpty)
            const _GlassPanel(child: Text('No recent alerts.'))
          else
            _GlassPanel(
              child: Column(
                children: [
                  for (var i = 0; i < recentNotifications.length; i++) ...[
                    _DashboardActivityTile(
                      icon: Icons.notifications_active_rounded,
                      color: Colors.amber,
                      title: (recentNotifications[i]['title'] ?? 'Notification')
                          .toString(),
                      subtitle: (recentNotifications[i]['body'] ?? '')
                          .toString(),
                      time: _dateLabel(recentNotifications[i]['created_at']),
                      onTap: () => Get.toNamed(AppRoutes.notifications),
                    ),
                    if (i != recentNotifications.length - 1)
                      const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: dashboardRefreshNotifier,
      builder: (context, __, ___) {
        return ValueListenableBuilder<int>(
          valueListenable: userProfileRefreshNotifier,
          builder: (context, _, ____) {
            final campaignsController =
                Get.isRegistered<FeaturedCampaignsController>()
                ? Get.find<FeaturedCampaignsController>()
                : Get.put(FeaturedCampaignsController());
            if (!Get.isRegistered<RoleDashboardController>()) {
              Get.put(RoleDashboardController());
            }

            return GetBuilder<RoleDashboardController>(
              id: RoleDashboardController.homeUpdateId,
              builder: (controller) {
                final roleKey = _roleKey(controller);
                Future<void> refreshAll() async {
                  await controller.fetchSummary();
                  if (Get.isRegistered<NotificationsController>()) {
                    await Get.find<NotificationsController>()
                        .refreshNotifications();
                  }
                  if (roleKey == 'donor') {
                    await campaignsController.refreshCampaigns();
                  }
                }

                return _SectionScaffold(
                  title: roleKey == 'donor'
                      ? 'Donor dashboard'
                      : roleKey == 'beneficiary'
                      ? 'Beneficiary dashboard'
                      : roleKey == 'volunteer'
                      ? 'Volunteer dashboard'
                      : 'Dashboard',
                  subtitle: _roleSubtitle(roleKey),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _HeaderIconButton(
                        tooltip: 'Notifications'.tr,
                        icon: Icons.notifications_none_rounded,
                        onPressed: () => Get.toNamed(AppRoutes.notifications),
                      ),
                      const SizedBox(width: 8),
                      _buildRefreshButton(controller, refreshAll),
                    ],
                  ),
                  child: Builder(
                    builder: (context) {
                      if (controller.isLoading.value &&
                          controller.summary.isEmpty) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (controller.errorMessage.value != null &&
                          controller.summary.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  controller.errorMessage.value!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppThemeConfig.mutedText(context),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: controller.fetchSummary,
                                  child: Text('Retry'.tr),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      final summary = Map<String, dynamic>.from(
                        controller.summary,
                      );
                      return switch (roleKey) {
                        'beneficiary' => _buildBeneficiaryDashboard(
                          context,
                          summary,
                          refreshAll,
                        ),
                        'volunteer' => _buildVolunteerDashboard(
                          context,
                          summary,
                          refreshAll,
                        ),
                        _ => _buildDonorDashboard(
                          context,
                          summary,
                          campaignsController,
                          refreshAll,
                        ),
                      };
                    },
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _DashboardSpotlightCarousel extends StatefulWidget {
  const _DashboardSpotlightCarousel();

  @override
  State<_DashboardSpotlightCarousel> createState() =>
      _DashboardSpotlightCarouselState();
}

class _DashboardSpotlightCarouselState
    extends State<_DashboardSpotlightCarousel> {
  late Future<List<_SpotlightCardData>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<_SpotlightCardData>> _load() async {
    const api = ModuleApi();
    final results = await Future.wait([api.partners(), api.mediaPosts()]);
    final partners = results[0].take(4).map((item) {
      final name = (item['name'] ?? 'Partner').toString().trim();
      final type = (item['partner_type'] ?? 'Supporting partner')
          .toString()
          .trim();
      final description = (item['description'] ?? '').toString().trim();
      return _SpotlightCardData(
        eyebrow: 'Partner',
        title: name.isEmpty ? 'Partner' : name,
        subtitle: [
          if (type.isNotEmpty) type,
          if (description.isNotEmpty) description,
        ].join(' · '),
        icon: Icons.handshake_rounded,
        startColor: const Color(0xFF0F766E),
        endColor: const Color(0xFF14B8A6),
        imageUrl: _spotlightAssetUrl(item['logo_path']),
        onTap: () => Get.to(() => const PartnersScreen()),
      );
    });
    final posts = results[1].take(4).map((item) {
      final title = (item['title'] ?? 'News and activities').toString().trim();
      final postType = (item['post_type'] ?? 'update').toString().trim();
      final body = (item['body'] ?? '').toString().trim();
      return _SpotlightCardData(
        eyebrow: 'Update',
        title: title.isEmpty ? 'News and activities' : title,
        subtitle: [
          if (postType.isNotEmpty) postType.replaceAll('_', ' '),
          if (body.isNotEmpty) body,
        ].join(' · '),
        icon: Icons.campaign_rounded,
        startColor: const Color(0xFF1D4ED8),
        endColor: const Color(0xFF38BDF8),
        imageUrl: _spotlightAssetUrl(item['media_url']),
        onTap: () => Get.to(() => const NewsActivitiesScreen()),
      );
    });

    return [...partners, ...posts];
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<_SpotlightCardData>>(
      future: _future,
      builder: (context, snapshot) {
        final items = snapshot.data ?? const <_SpotlightCardData>[];
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 180,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError || items.isEmpty) {
          return _GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Browse partners and the latest activities from the services area.',
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () => Get.to(() => const PartnersScreen()),
                        child: Text('Partners'.tr),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () =>
                            Get.to(() => const NewsActivitiesScreen()),
                        child: Text('News'.tr),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        return SizedBox(
          height: 170,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) => _SpotlightCard(item: items[index]),
          ),
        );
      },
    );
  }
}

class _SpotlightCardData {
  const _SpotlightCardData({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.startColor,
    required this.endColor,
    this.imageUrl,
    required this.onTap,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color startColor;
  final Color endColor;
  final String? imageUrl;
  final VoidCallback onTap;
}

class _SpotlightCard extends StatelessWidget {
  const _SpotlightCard({required this.item});

  final _SpotlightCardData item;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 268,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: item.onTap,
          child: Ink(
            decoration: BoxDecoration(
              color: AppThemeConfig.surface(context),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppThemeConfig.border(context)),
              boxShadow: [
                BoxShadow(
                  color: AppThemeConfig.shadow(context),
                  blurRadius: 18,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 6,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [item.startColor, item.endColor],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 16, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            _SpotlightThumb(item: item),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: item.endColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                item.eyebrow.tr,
                                style: TextStyle(
                                  color: item.startColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: AppThemeConfig.mutedText(context),
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppThemeConfig.text(context),
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Expanded(
                          child: Text(
                            item.subtitle,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppThemeConfig.mutedText(context),
                              fontSize: 13,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpotlightThumb extends StatelessWidget {
  const _SpotlightThumb({required this.item});

  final _SpotlightCardData item;

  @override
  Widget build(BuildContext context) {
    final imageUrl = item.imageUrl;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: item.startColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: item.startColor.withValues(alpha: 0.16)),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageUrl == null
          ? Icon(item.icon, color: item.startColor, size: 22)
          : Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Icon(item.icon, color: item.startColor, size: 22),
            ),
    );
  }
}

String? _spotlightAssetUrl(dynamic value) {
  final path = (value ?? '').toString().trim();
  if (path.isEmpty) return null;
  final uri = Uri.tryParse(path);
  if (uri != null && uri.hasScheme) return path;
  if (RegExp(
    r'^(www\.)?[-a-zA-Z0-9@:%._+~#=]{2,256}\.[a-zA-Z]{2,}\b',
  ).hasMatch(path)) {
    return 'https://$path';
  }
  return Uri.parse(
    publicBaseUrl,
  ).resolve(path.replaceFirst(RegExp(r'^/+'), '')).toString();
}

class _SectionScaffold extends StatelessWidget {
  const _SectionScaffold({
    required this.title,
    required this.subtitle,
    required this.child,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppThemeConfig.backgroundTop(context),
              AppThemeConfig.backgroundBottom(context),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.tr,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: AppThemeConfig.text(context),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            subtitle.tr,
                            style: TextStyle(
                              color: AppThemeConfig.mutedText(context),
                              fontSize: 15,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (trailing != null) trailing!,
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeConfig.surface(context),
            AppThemeConfig.elevatedSurface(context),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppThemeConfig.border(context)),
        boxShadow: [
          BoxShadow(
            color: AppThemeConfig.shadow(context),
            blurRadius: 20,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: AppThemeConfig.text(context), size: 22),
          ),
        ),
      ),
    );
  }
}

class _WatchNowButton extends StatelessWidget {
  const _WatchNowButton({required this.onTap, required this.label});

  final VoidCallback onTap;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14B8A6).withValues(alpha: 0.28),
            blurRadius: 22,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: TextButton.icon(
        onPressed: onTap,
        style: TextButton.styleFrom(
          backgroundColor: const Color(0xFF0F766E),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: 0.2,
          ),
          elevation: 2,
        ),
        icon: const Icon(Icons.play_arrow_rounded, size: 22),
        label: Text(label.tr),
      ),
    );
  }
}

class _GlassPanel extends StatelessWidget {
  const _GlassPanel({
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppThemeConfig.surface(context),
            AppThemeConfig.elevatedSurface(context),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppThemeConfig.border(context)),
        boxShadow: [
          BoxShadow(
            color: AppThemeConfig.shadow(context),
            blurRadius: 26,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title.tr,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppThemeConfig.text(context),
          ),
        ),
      ],
    );
  }
}

class _IconShell extends StatelessWidget {
  const _IconShell({
    required this.icon,
    required this.color,
    this.size = 54,
    this.iconSize = 24,
  });

  final IconData icon;
  final Color color;
  final double size;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withValues(alpha: 0.24), color.withValues(alpha: 0.1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(color: color.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Icon(icon, color: color, size: iconSize),
    );
  }
}

class _TileIcon extends StatelessWidget {
  const _TileIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return _IconShell(icon: icon, color: color, size: 50, iconSize: 22);
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    this.titleFontSize = 28,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  /// Smaller sizes work better for non-numeric titles (e.g. status phrases).
  final double titleFontSize;

  @override
  Widget build(BuildContext context) {
    return _GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _IconShell(icon: icon, color: color, size: 56, iconSize: 25),
              const Spacer(),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppThemeConfig.softSurface(context),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.arrow_outward_rounded,
                  size: 18,
                  color: AppThemeConfig.mutedText(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title.tr,
            style: TextStyle(
              fontSize: titleFontSize,
              fontWeight: FontWeight.w800,
              color: AppThemeConfig.text(context),
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle.tr,
            style: TextStyle(color: AppThemeConfig.mutedText(context)),
          ),
        ],
      ),
    );
  }
}

class _DashboardHeroStat extends StatelessWidget {
  const _DashboardHeroStat({
    required this.value,
    required this.label,
    required this.icon,
    this.onTap,
  });

  final String value;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final child = Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.24),
                  Colors.white.withValues(alpha: 0.12),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label.tr,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return child;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: child,
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
            decoration: BoxDecoration(
              color: AppThemeConfig.softSurface(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppThemeConfig.border(context)),
            ),
            child: Column(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        color.withValues(alpha: 0.24),
                        color.withValues(alpha: 0.08),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: color.withValues(alpha: 0.14)),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Icon(icon, color: color, size: 28),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  label.tr,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppThemeConfig.text(context),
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

class _CampaignCard extends StatelessWidget {
  const _CampaignCard({required this.campaign});

  final FeaturedCampaignData campaign;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 244,
      margin: const EdgeInsets.only(right: 14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppThemeConfig.elevatedSurface(context),
              campaign.color.withValues(alpha: 0.18),
              campaign.color.withValues(alpha: 0.08),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppThemeConfig.border(context)),
          boxShadow: [
            BoxShadow(
              color: campaign.color.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _IconShell(
                  icon: campaign.icon,
                  color: campaign.color,
                  size: 56,
                  iconSize: 28,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppThemeConfig.surface(context),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        campaign.category.trim().isNotEmpty
                            ? campaign.category
                            : 'Trending'.tr,
                        style: TextStyle(
                          color: campaign.color.withValues(alpha: 0.95),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 14),
                    Text(
                      campaign.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppThemeConfig.text(context),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      campaign.summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: AppThemeConfig.mutedText(context),
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (campaign.location.trim().isNotEmpty ||
                        campaign.impact.trim().isNotEmpty)
                      Column(
                        children: [
                          if (campaign.location.trim().isNotEmpty)
                            _CampaignInfoLine(
                              icon: Icons.place_rounded,
                              label: campaign.location,
                              color: campaign.color,
                            ),
                          if (campaign.location.trim().isNotEmpty &&
                              campaign.impact.trim().isNotEmpty)
                            const SizedBox(height: 8),
                          if (campaign.impact.trim().isNotEmpty)
                            _CampaignInfoLine(
                              icon: Icons.groups_rounded,
                              label: campaign.impact,
                              color: campaign.color,
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            if (campaign.location.trim().isNotEmpty ||
                campaign.impact.trim().isNotEmpty)
              const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.trending_up_rounded,
                  size: 18,
                  color: campaign.color.withValues(alpha: 0.9),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    campaign.fundingAmountsLine.isNotEmpty
                        ? '${campaign.fundedLabel} · ${campaign.fundingAmountsLine}'
                        : campaign.fundedLabel,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: campaign.color.withValues(alpha: 0.95),
                      fontSize: 12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    color: campaign.color.withValues(alpha: 0.95),
                    size: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 8,
                color: campaign.color.withValues(alpha: 0.12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: campaign.fundedProgress,
                    child: Container(color: campaign.color),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CampaignInfoLine extends StatelessWidget {
  const _CampaignInfoLine({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: color.withValues(alpha: 0.95)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: AppThemeConfig.mutedText(context),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _DashboardActivityTile extends StatelessWidget {
  const _DashboardActivityTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.time,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String time;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TileIcon(icon: icon, color: color),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.tr,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppThemeConfig.text(context),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle.tr,
                style: TextStyle(
                  color: AppThemeConfig.mutedText(context),
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Text(
          time.tr,
          style: TextStyle(
            color: AppThemeConfig.mutedText(context),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );

    if (onTap == null) return row;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: row,
        ),
      ),
    );
  }
}
