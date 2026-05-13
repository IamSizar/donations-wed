import 'package:flutter_application_1/api/module_api.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:get/get.dart';

class RoleHistoryController extends GetxController {
  static const Duration _cacheLifetime = Duration(minutes: 3);

  final isLoading = false.obs;
  final errorMessage = RxnString();
  final role = ''.obs;
  final summary = <String, dynamic>{}.obs;
  final items = <Map<String, dynamic>>[].obs;
  final kindOptions = <String>[].obs;
  final statusOptions = <String>[].obs;
  final selectedKind = 'all'.obs;
  final selectedStatus = 'all'.obs;
  final selectedDateRange = 'all'.obs;

  DateTime? _lastFetchedAt;
  int _loadedUserId = 0;
  bool _hasLoaded = false;

  int get _userId =>
      int.tryParse(sharedPreferences.getString('id_user') ?? '') ?? 0;

  @override
  void onInit() {
    super.onInit();
    ensureHistoryLoaded();
  }

  Future<void> ensureHistoryLoaded() async {
    if (_userId <= 0) {
      resetHistory();
      errorMessage.value = 'Please sign in again to load your history.'.tr;
      return;
    }

    final userChanged = _loadedUserId != 0 && _loadedUserId != _userId;
    final cacheExpired =
        _lastFetchedAt == null ||
        DateTime.now().difference(_lastFetchedAt!) > _cacheLifetime;

    if (userChanged) {
      resetHistory();
    }

    if (!_hasLoaded || userChanged || cacheExpired) {
      await fetchHistory(force: true);
    }
  }

  Future<void> fetchHistory({bool force = true}) async {
    if (_userId <= 0) {
      errorMessage.value = 'Please sign in again to load your history.'.tr;
      resetHistory();
      return;
    }

    final cacheExpired =
        _lastFetchedAt == null ||
        DateTime.now().difference(_lastFetchedAt!) > _cacheLifetime;
    if (!force && _hasLoaded && _loadedUserId == _userId && !cacheExpired) {
      return;
    }

    isLoading.value = true;
    errorMessage.value = null;
    try {
      final data = await const ModuleApi().roleHistory(userId: _userId);
      role.value = (data['role'] ?? '').toString();
      summary.assignAll(
        Map<String, dynamic>.from(data['summary'] as Map? ?? {}),
      );
      items.assignAll(
        ((data['items'] as List?) ?? const []).whereType<Map>().map(
          (item) => Map<String, dynamic>.from(item),
        ),
      );
      kindOptions.assignAll(
        ((data['kind_options'] as List?) ?? const ['all'])
            .map((item) => item.toString())
            .toSet()
            .toList(),
      );
      statusOptions.assignAll(
        ((data['status_options'] as List?) ?? const ['all'])
            .map((item) => item.toString())
            .toSet()
            .toList(),
      );
      if (!kindOptions.contains(selectedKind.value)) {
        selectedKind.value = 'all';
      }
      if (!statusOptions.contains(selectedStatus.value)) {
        selectedStatus.value = 'all';
      }
      _loadedUserId = _userId;
      _lastFetchedAt = DateTime.now();
      _hasLoaded = true;
    } catch (e) {
      resetHistory(keepFilters: true);
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> refreshNow() => fetchHistory(force: true);

  void resetHistory({bool keepFilters = false}) {
    role.value = '';
    items.clear();
    summary.clear();
    kindOptions.clear();
    statusOptions.clear();
    _loadedUserId = 0;
    _lastFetchedAt = null;
    _hasLoaded = false;
    if (!keepFilters) {
      selectedKind.value = 'all';
      selectedStatus.value = 'all';
      selectedDateRange.value = 'all';
    }
  }

  List<Map<String, dynamic>> get filteredItems {
    final now = DateTime.now();
    return items
        .where((item) {
          final kind = (item['kind'] ?? '').toString();
          if (selectedKind.value != 'all' && selectedKind.value != kind) {
            return false;
          }

          final status = (item['status'] ?? '').toString();
          if (selectedStatus.value != 'all' && selectedStatus.value != status) {
            return false;
          }

          if (selectedDateRange.value == 'all') {
            return true;
          }

          final rawDate = (item['occurred_at'] ?? '').toString().trim();
          final parsed =
              DateTime.tryParse(rawDate.replaceFirst(' ', 'T')) ??
              DateTime.tryParse(rawDate);
          if (parsed == null) {
            return false;
          }

          final difference = now.difference(parsed).inDays;
          return switch (selectedDateRange.value) {
            '30d' => difference <= 30,
            '90d' => difference <= 90,
            _ => true,
          };
        })
        .toList(growable: false);
  }

  String get title => switch (role.value) {
    'donor' => 'Donation history',
    'volunteer' => 'Volunteer history',
    'beneficiary' => 'Beneficiary history',
    _ => 'My history',
  };

  String get subtitle => switch (role.value) {
    'donor' =>
      'Review donations, sponsorships, payment status, and references in one place.',
    'volunteer' =>
      'Review mission signups, application status, attendance, and completed work.',
    'beneficiary' =>
      'Review your cases, help requests, support tickets, and status changes.',
    _ => 'Review your recent platform activity in one place.',
  };

  void setKind(String value) => selectedKind.value = value;

  void setStatus(String value) => selectedStatus.value = value;

  void setDateRange(String value) => selectedDateRange.value = value;
}
