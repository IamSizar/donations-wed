import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme_config.dart';
import 'package:flutter_application_1/shared/widgets/glass_ui.dart';
import 'package:get/get.dart';

import '../controllers/notifications_controller.dart';
import '../widgets/notification_tile.dart';

class NotificationsScreen extends GetView<NotificationsController> {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientScreen(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: PageTopBar(title: 'Notifications'),
            ),
            Expanded(
              child: Obx(() {
                final items = controller.filteredNotifications;
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                final error = controller.errorMessage.value;
                if (error != null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        error,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppThemeConfig.mutedText(context),
                          fontSize: 16,
                          height: 1.4,
                        ),
                      ),
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: controller.refreshNotifications,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                    children: [
                      _NotificationSummary(controller: controller),
                      const SizedBox(height: 16),
                      _FilterSection(controller: controller),
                      const SizedBox(height: 16),
                      if (items.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 40,
                          ),
                          child: Text(
                            'No notifications match the selected filters.'.tr,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppThemeConfig.mutedText(context),
                              fontSize: 16,
                              height: 1.4,
                            ),
                          ),
                        )
                      else ...[
                        for (var i = 0; i < items.length; i++) ...[
                          NotificationTile(
                            notification: items[i],
                            onTap: () => controller.openNotification(items[i]),
                            onDismissed: items[i].isRead
                                ? null
                                : () => controller.markAsRead(items[i]),
                          ),
                          if (i < items.length - 1) const SizedBox(height: 12),
                        ],
                      ],
                    ],
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationSummary extends StatelessWidget {
  const _NotificationSummary({required this.controller});

  final NotificationsController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppThemeConfig.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppThemeConfig.border(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryItem(
              label: 'All'.tr,
              value: controller.notifications.length.toString(),
            ),
          ),
          Expanded(
            child: _SummaryItem(
              label: 'Unread'.tr,
              value: controller.unreadCount.toString(),
            ),
          ),
          Expanded(
            child: _SummaryItem(
              label: 'Read'.tr,
              value: (controller.notifications.length - controller.unreadCount)
                  .toString(),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: AppThemeConfig.text(context),
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: AppThemeConfig.mutedText(context),
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({required this.controller});

  final NotificationsController controller;

  @override
  Widget build(BuildContext context) {
    final categories = const [
      ('all', 'All categories'),
      ('urgent', 'Urgent'),
      ('payment', 'Payment'),
      ('campaign', 'Campaign'),
      ('system', 'System'),
      ('reminder', 'Reminder'),
      ('normal', 'Normal'),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppThemeConfig.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppThemeConfig.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter by status'.tr,
            style: TextStyle(
              color: AppThemeConfig.text(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in const [
                ('all', 'All'),
                ('unread', 'Unread'),
                ('read', 'Read'),
              ])
                ChoiceChip(
                  label: Text(entry.$2.tr),
                  selected: controller.selectedReadStatus.value == entry.$1,
                  onSelected: (_) => controller.setReadStatus(entry.$1),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Filter by category'.tr,
            style: TextStyle(
              color: AppThemeConfig.text(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in categories)
                ChoiceChip(
                  label: Text(entry.$2.tr),
                  selected: controller.selectedCategory.value == entry.$1,
                  onSelected: (_) => controller.setCategory(entry.$1),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Filter by type'.tr,
            style: TextStyle(
              color: AppThemeConfig.text(context),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            value: controller.selectedType.value,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppThemeConfig.softSurface(context),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppThemeConfig.border(context)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppThemeConfig.border(context)),
              ),
            ),
            items: [
              DropdownMenuItem<String>(
                value: 'all',
                child: Text('All types'.tr),
              ),
              ...controller.availableTypes.map(
                (type) =>
                    DropdownMenuItem<String>(value: type, child: Text(type)),
              ),
            ],
            onChanged: (value) => controller.setType(value ?? 'all'),
          ),
        ],
      ),
    );
  }
}
