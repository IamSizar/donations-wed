import 'package:get/get.dart';
import 'package:flutter_application_1/api/links.dart';
import 'package:flutter_application_1/api/module_api.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:flutter_application_1/modules/proposal/screens/news_activities_screen.dart';
import 'package:flutter_application_1/modules/proposal/screens/partners_screen.dart';
import 'package:flutter_application_1/modules/proposal/screens/proposal_services_section.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/app_notification_model.dart';

class NotificationsController extends GetxController {
  final notifications = <AppNotificationModel>[].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();
  final selectedReadStatus = 'all'.obs;
  final selectedCategory = 'all'.obs;
  final selectedType = 'all'.obs;

  int get unreadCount =>
      notifications.where((notification) => !notification.isRead).length;

  List<AppNotificationModel> get unreadNotifications => notifications
      .where((notification) => !notification.isRead)
      .toList(growable: false);

  List<String> get availableTypes {
    final values =
        notifications
            .map((notification) => notification.notificationType.trim())
            .where((type) => type.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return values;
  }

  List<AppNotificationModel> get filteredNotifications {
    return notifications
        .where((notification) {
          final matchesRead = switch (selectedReadStatus.value) {
            'read' => notification.isRead,
            'unread' => !notification.isRead,
            _ => true,
          };
          final matchesCategory =
              selectedCategory.value == 'all' ||
              notification.normalizedCategory == selectedCategory.value;
          final matchesType =
              selectedType.value == 'all' ||
              notification.notificationType == selectedType.value;
          return matchesRead && matchesCategory && matchesType;
        })
        .toList(growable: false);
  }

  @override
  void onInit() {
    super.onInit();
    refreshNotifications();
  }

  Future<void> refreshNotifications() async {
    final userId = sharedPreferences.getString('id_user') ?? '';
    final roleId = sharedPreferences.getString('role_id') ?? '';
    final query = <String, String>{
      if (userId.isNotEmpty) 'user_id': userId,
      if (roleId.isNotEmpty) 'role_id': roleId,
    };
    final uri = Uri.parse(appNotificationsUrl).replace(queryParameters: query);
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final rows = await const ModuleApi().getItems(uri.toString());
      notifications.assignAll(
        rows.map(
          (row) => AppNotificationModel(
            id: (row['id'] ?? '').toString(),
            title: (row['title'] ?? 'Notification').toString(),
            titleAr: (row['title_ar'] ?? '').toString(),
            titleSorani: (row['title_sorani'] ?? '').toString(),
            titleBadini: (row['title_badini'] ?? '').toString(),
            message: (row['body'] ?? '').toString(),
            messageAr: (row['body_ar'] ?? '').toString(),
            messageSorani: (row['body_sorani'] ?? '').toString(),
            messageBadini: (row['body_badini'] ?? '').toString(),
            notificationType: (row['notification_type'] ?? '').toString(),
            notificationCategory: (row['notification_category'] ?? '')
                .toString(),
            priority: int.tryParse((row['priority'] ?? '0').toString()) ?? 0,
            isRead: (row['is_read'] ?? '0').toString() == '1',
            createdAt: DateTime.tryParse((row['created_at'] ?? '').toString()),
            readAt: DateTime.tryParse((row['read_at'] ?? '').toString()),
            actionUrl: (row['action_url'] ?? '').toString(),
            relatedEntityType: (row['related_entity_type'] ?? '').toString(),
            relatedEntityId: (row['related_entity_id'] ?? '').toString(),
          ),
        ),
      );
      notifications.sort((a, b) {
        final aPinned =
            !a.isRead &&
            (a.normalizedCategory == 'urgent' ||
                a.normalizedCategory == 'payment');
        final bPinned =
            !b.isRead &&
            (b.normalizedCategory == 'urgent' ||
                b.normalizedCategory == 'payment');
        if (aPinned != bPinned) return aPinned ? -1 : 1;
        final weightCompare = b.sortWeight.compareTo(a.sortWeight);
        if (weightCompare != 0) return weightCompare;
        final aTime = a.createdAt?.millisecondsSinceEpoch ?? 0;
        final bTime = b.createdAt?.millisecondsSinceEpoch ?? 0;
        return bTime.compareTo(aTime);
      });
    } catch (e) {
      notifications.clear();
      errorMessage.value = 'Unable to load notifications.'.tr;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> markAsRead(AppNotificationModel notification) async {
    final userId = sharedPreferences.getString('id_user') ?? '';
    if (userId.isEmpty || notification.isRead) return;

    final index = notifications.indexWhere(
      (item) => item.id == notification.id,
    );
    if (index < 0) return;
    final updated = notification.copyWith(isRead: true, readAt: DateTime.now());
    notifications[index] = updated;
    notifications.refresh();
    try {
      await const ModuleApi().postJson(appNotificationsUrl, {
        'action': 'mark_read',
        'id': notification.id,
        'user_id': userId,
      });
    } catch (_) {
      notifications[index] = notification;
      notifications.refresh();
      errorMessage.value = 'Unable to mark notification as read.'.tr;
    }
  }

  void setReadStatus(String value) {
    selectedReadStatus.value = value;
  }

  void setCategory(String value) {
    selectedCategory.value = value;
  }

  void setType(String value) {
    selectedType.value = value;
  }

  Future<void> openNotification(AppNotificationModel notification) async {
    await markAsRead(notification);
    if (notification.hasActionUrl) {
      final uri = Uri.tryParse(notification.actionUrl.trim());
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    }
    switch (notification.notificationType) {
      case 'media_post':
      case 'news':
      case 'activity':
        Get.to(() => const NewsActivitiesScreen());
        break;
      case 'partner':
        Get.to(() => const PartnersScreen());
        break;
      case 'support_ticket':
        Get.to(() => const SupportTicketFormScreen());
        break;
      default:
        break;
    }
  }
}
