import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/theme/app_theme_config.dart';
import 'package:flutter_application_1/localization/content_localizer.dart';
import 'package:flutter_application_1/localization/locale_service.dart';
import 'package:flutter_application_1/modules/history/controllers/role_history_controller.dart';
import 'package:flutter_application_1/shared/widgets/glass_ui.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

final NumberFormat _historyNumberFormat = NumberFormat.decimalPattern();

class RoleHistoryScreen extends StatefulWidget {
  const RoleHistoryScreen({super.key});

  @override
  State<RoleHistoryScreen> createState() => _RoleHistoryScreenState();
}

class _RoleHistoryScreenState extends State<RoleHistoryScreen> {
  late final RoleHistoryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.isRegistered<RoleHistoryController>()
        ? Get.find<RoleHistoryController>()
        : Get.put(RoleHistoryController());
    _controller.ensureHistoryLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return SectionScaffold(
      title: _historyText('my_history'),
      subtitle: _historyText('screen_subtitle'),
      trailing: IconButton.filledTonal(
        onPressed: () => _controller.refreshNow(),
        icon: const Icon(Icons.refresh_rounded),
        tooltip: 'Refresh'.tr,
      ),
      child: Obx(() {
        final filtered = _controller.filteredItems;
        return RefreshIndicator(
          onRefresh: _controller.refreshNow,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 44),
            children: [
              _HistoryHero(controller: _controller),
              const SizedBox(height: 18),
              if (_controller.errorMessage.value != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: SectionTile(
                    icon: Icons.error_outline_rounded,
                    title: _controller.title,
                    subtitle: _controller.errorMessage.value!,
                    color: Colors.orange,
                    onTap: () => _controller.refreshNow(),
                  ),
                ),
              _FilterSection(controller: _controller),
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    _controller.title.tr,
                    style: TextStyle(
                      color: AppThemeConfig.text(context),
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${filtered.length} ${'records'.tr}',
                    style: TextStyle(
                      color: AppThemeConfig.mutedText(context),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_controller.isLoading.value && _controller.items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (filtered.isEmpty)
                const GlassPanel(
                  child: Text('No history records match the selected filters.'),
                )
              else
                ...filtered.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _HistoryCard(
                      item: item,
                      onTap: () => _showDetails(context, item),
                    ),
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Future<void> _showDetails(
    BuildContext context,
    Map<String, dynamic> item,
  ) async {
    final details = Map<String, dynamic>.from(item['details'] as Map? ?? {});
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: GlassPanel(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _itemTitle(item),
                            style: TextStyle(
                              color: AppThemeConfig.text(context),
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        _StatusBadge(status: (item['status'] ?? '').toString()),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _itemSubtitle(item),
                      style: TextStyle(
                        color: AppThemeConfig.mutedText(context),
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ...details.entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 122,
                              child: Text(
                                _detailLabel(entry.key),
                                style: TextStyle(
                                  color: AppThemeConfig.mutedText(context),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                _detailValue(entry.key, entry.value, item),
                                style: TextStyle(
                                  color: AppThemeConfig.text(context),
                                  fontWeight: FontWeight.w700,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HistoryHero extends StatelessWidget {
  const _HistoryHero({required this.controller});

  final RoleHistoryController controller;

  @override
  Widget build(BuildContext context) {
    final summary = Map<String, dynamic>.from(controller.summary);
    final stats = switch (controller.role.value) {
      'donor' => [
        _HeroMetric(
          label: 'Total given',
          value:
              '${_historyNumberFormat.format(_historyNum(summary['donation_total']).round())} IQD',
        ),
        _HeroMetric(
          label: 'Successful donations',
          value: '${_historyInt(summary['successful_donations'])}',
        ),
        _HeroMetric(
          label: 'Pending payments',
          value: '${_historyInt(summary['pending_payments'])}',
        ),
        _HeroMetric(
          label: 'Active sponsorships',
          value: '${_historyInt(summary['active_sponsorships'])}',
        ),
        _HeroMetric(
          label: 'In-kind donations',
          value: '${_historyInt(summary['in_kind_donations'])}',
        ),
      ],
      'volunteer' => [
        _HeroMetric(
          label: 'Mission records',
          value: '${_historyNestedCount(summary, 'kind_counts', 'mission')}',
        ),
        _HeroMetric(
          label: _historyText('completed'),
          value: '${_historyInt(summary['completed_missions'])}',
        ),
        _HeroMetric(
          label: _historyText('hours_served'),
          value: _formattedHours(summary['hours_served']),
        ),
        _HeroMetric(
          label: _historyText('application'),
          value: _statusLabel(
            (summary['application_status'] ?? '—').toString(),
          ),
        ),
      ],
      _ => [
        _HeroMetric(
          label: 'Cases',
          value: '${_historyNestedCount(summary, 'kind_counts', 'case')}',
        ),
        _HeroMetric(
          label: 'Requests',
          value: '${_historyNestedCount(summary, 'kind_counts', 'request')}',
        ),
        _HeroMetric(
          label: _historyText('approved'),
          value: '${_historyInt(summary['approved_items'])}',
        ),
        _HeroMetric(
          label: _historyText('pending'),
          value: '${_historyInt(summary['pending_items'])}',
        ),
      ],
    };

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF2563EB), Color(0xFF0EA5A4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.teal.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              controller.title.tr,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            controller.subtitle.tr,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.92),
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(spacing: 10, runSpacing: 10, children: stats),
        ],
      ),
    );
  }
}

num _historyNum(dynamic value) {
  if (value is num) {
    return value;
  }
  return num.tryParse((value ?? '').toString()) ?? 0;
}

int _historyInt(dynamic value) => _historyNum(value).round();

int _historyNestedCount(
  Map<String, dynamic> summary,
  String parentKey,
  String childKey,
) {
  final parent = summary[parentKey];
  if (parent is Map) {
    return _historyInt(parent[childKey]);
  }
  return 0;
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 140),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label.tr,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.86),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSection extends StatelessWidget {
  const _FilterSection({required this.controller});

  final RoleHistoryController controller;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filters'.tr,
            style: TextStyle(
              color: AppThemeConfig.text(context),
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          _ChoiceChips(
            title: 'Type',
            currentValue: controller.selectedKind.value,
            values: controller.kindOptions,
            onSelected: controller.setKind,
          ),
          const SizedBox(height: 12),
          _ChoiceChips(
            title: 'Status',
            currentValue: controller.selectedStatus.value,
            values: controller.statusOptions,
            onSelected: controller.setStatus,
          ),
          const SizedBox(height: 12),
          _ChoiceChips(
            title: 'Date',
            currentValue: controller.selectedDateRange.value,
            values: const ['all', '30d', '90d'],
            onSelected: controller.setDateRange,
          ),
        ],
      ),
    );
  }
}

class _ChoiceChips extends StatelessWidget {
  const _ChoiceChips({
    required this.title,
    required this.currentValue,
    required this.values,
    required this.onSelected,
  });

  final String title;
  final String currentValue;
  final List<String> values;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.tr,
          style: TextStyle(
            color: AppThemeConfig.mutedText(context),
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: values
              .map(
                (value) => ChoiceChip(
                  label: Text(_filterLabel(value).tr),
                  selected: currentValue == value,
                  onSelected: (_) => onSelected(value),
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final amount = item['amount'];
    final currency = (item['currency'] ?? 'IQD').toString();
    return InkWell(
      borderRadius: BorderRadius.circular(28),
      onTap: onTap,
      child: GlassPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TileIcon(
                  icon: _iconForKind((item['kind'] ?? '').toString()),
                  color: _colorForStatus((item['status'] ?? '').toString()),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _itemTitle(item),
                        style: TextStyle(
                          color: AppThemeConfig.text(context),
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _itemSubtitle(item),
                        style: TextStyle(
                          color: AppThemeConfig.mutedText(context),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
                _StatusBadge(status: (item['status'] ?? '').toString()),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                InfoChip(
                  icon: Icons.category_rounded,
                  label: _kindLabel((item['kind'] ?? 'record').toString()),
                ),
                if (amount != null)
                  InfoChip(
                    icon: Icons.payments_rounded,
                    label:
                        '${_historyNumberFormat.format((amount as num).round())} $currency',
                  ),
                InfoChip(
                  icon: Icons.schedule_rounded,
                  label: _dateLabel((item['date_label'] ?? '').toString()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = _colorForStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
      ),
    );
  }
}

String _filterLabel(String value) {
  if (_historyStatusKeys.contains(value)) {
    return _statusLabel(value);
  }
  if (_historyKindKeys.contains(value)) {
    return _kindLabel(value);
  }
  return switch (value) {
    'all' => 'All',
    '30d' => 'Last 30 days',
    '90d' => 'Last 90 days',
    _ => _prettyLabel(value),
  };
}

String _prettyLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return 'Unknown';
  return trimmed
      .replaceAll('_', ' ')
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

String _dateLabel(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '—';
  final parsed =
      DateTime.tryParse(trimmed.replaceFirst(' ', 'T')) ??
      DateTime.tryParse(trimmed);
  if (parsed == null) return trimmed;
  return AppLocaleService.formatReadableDate(parsed, Get.locale);
}

IconData _iconForKind(String kind) {
  return switch (kind) {
    'donation' => Icons.volunteer_activism_rounded,
    'sponsorship' => Icons.favorite_rounded,
    'application' => Icons.badge_rounded,
    'mission' => Icons.task_alt_rounded,
    'case' => Icons.assignment_rounded,
    'request' => Icons.flag_rounded,
    'support' => Icons.support_agent_rounded,
    _ => Icons.history_rounded,
  };
}

Color _colorForStatus(String status) {
  if ([
    'approved',
    'success',
    'resolved',
    'completed',
    'active',
    'joined',
  ].contains(status)) {
    return Colors.green;
  }
  if ([
    'pending',
    'submitted',
    'under_review',
    'in_progress',
    'open',
    'completion_requested',
  ].contains(status)) {
    return Colors.orange;
  }
  if ([
    'rejected',
    'failed',
    'closed',
    'cancelled',
    'inactive',
    'no_show',
  ].contains(status)) {
    return Colors.redAccent;
  }
  return Colors.blueGrey;
}

const Set<String> _historyStatusKeys = {
  'approved',
  'success',
  'resolved',
  'completed',
  'active',
  'joined',
  'rejected',
  'pending',
  'submitted',
  'under_review',
  'in_progress',
  'open',
  'completion_requested',
  'failed',
  'closed',
  'cancelled',
  'inactive',
  'no_show',
  'unknown',
};

const Set<String> _historyKindKeys = {
  'donation',
  'sponsorship',
  'in_kind',
  'application',
  'mission',
  'case',
  'request',
  'support',
  'record',
};

String _historyText(String key) {
  final variant = AppLocaleService.contentVariant(Get.locale);
  final values = switch (variant) {
    'badini' => {
      'my_history': 'دیرۆکا من',
      'screen_subtitle':
          'بەردەوام بە لەشوێنکەوتنی تۆمارە تایبەتەکانی ڕۆڵەکەت ب فلتەرێن خێرا و وردەکاریێن ئاشکەرا.',
      'approved': 'پەسەندکری',
      'success': 'سەرکەفتی',
      'resolved': 'چارەسەرکری',
      'completed': 'ب دووماهی هاتی',
      'active': 'چالاک',
      'joined': 'پشکداربووی',
      'hours_served': 'دەمژمێرێن کارکری',
      'rejected': 'رەتکری',
      'pending': 'ل هیڤیێ',
      'application': 'داخوازییا خۆبەخشیێ',
      'mission': 'ئەرک',
      'donation': 'بەخشین',
      'sponsorship': 'کەفالەت',
      'in_kind': 'بەخشینا کەلوپەلان',
      'case': 'حالەت',
      'request': 'داخوازی',
      'support': 'پشتەڤانی',
      'record': 'تۆمار',
    },
    'sorani' => {
      'my_history': 'مێژووی من',
      'screen_subtitle':
          'بەردەوام بە لە شوێنکەوتنی تۆمارە تایبەتییەکانی ڕۆڵەکەت بە فلتەرە خێراکان و وردەکارییە ڕوونەکان.',
      'approved': 'پەسەندکراو',
      'success': 'سەرکەوتوو',
      'resolved': 'چارەسەرکراو',
      'completed': 'تەواوکراو',
      'active': 'چالاک',
      'joined': 'بەشداربوو',
      'hours_served': 'کاتژمێرە خزمەتکراوەکان',
      'rejected': 'ڕەتکراوە',
      'pending': 'چاوەڕوان',
      'application': 'داواکاری خۆبەخشی',
      'mission': 'ئەرک',
      'donation': 'بەخشین',
      'sponsorship': 'کەفالەت',
      'in_kind': 'بەخشینی کاڵا',
      'case': 'کەیس',
      'request': 'داواکاری',
      'support': 'پشتگیری',
      'record': 'تۆمار',
    },
    'ar' => {
      'my_history': 'سجلي',
      'screen_subtitle':
          'تابع سجلات دورك مع فلاتر سريعة وتفاصيل واضحة وسهلة الفهم.',
      'approved': 'تمت الموافقة',
      'success': 'ناجح',
      'resolved': 'تم الحل',
      'completed': 'مكتمل',
      'active': 'نشط',
      'joined': 'منضم',
      'hours_served': 'ساعات الخدمة',
      'rejected': 'مرفوض',
      'pending': 'قيد الانتظار',
      'application': 'طلب التطوع',
      'mission': 'مهمة',
      'donation': 'تبرع',
      'sponsorship': 'كفالة',
      'in_kind': 'تبرع عيني',
      'case': 'حالة',
      'request': 'طلب',
      'support': 'دعم',
      'record': 'سجل',
    },
    _ => {
      'my_history': 'My history',
      'screen_subtitle':
          'Follow your role-specific records with quick filters and clear details.',
      'approved': 'Approved',
      'success': 'Success',
      'resolved': 'Resolved',
      'completed': 'Completed',
      'active': 'Active',
      'joined': 'Joined',
      'hours_served': 'Hours served',
      'rejected': 'Rejected',
      'pending': 'Pending',
      'application': 'Application',
      'mission': 'Mission',
      'donation': 'Donation',
      'sponsorship': 'Sponsorship',
      'in_kind': 'In-kind donation',
      'case': 'Case',
      'request': 'Request',
      'support': 'Support',
      'record': 'Record',
    },
  };
  return values[key] ?? key;
}

String _statusLabel(String key) {
  final normalized = key.trim().toLowerCase();
  final variant = AppLocaleService.contentVariant(Get.locale);
  final values = switch (variant) {
    'badini' => {
      'approved': 'پەسەندکری',
      'success': 'سەرکەفتی',
      'resolved': 'چارەسەرکری',
      'completed': 'ب دووماهی هاتی',
      'active': 'چالاک',
      'joined': 'پشکداربووی',
      'rejected': 'رەتکری',
      'pending': 'ل هیڤیێ',
      'submitted': 'هاتیە ناردن',
      'under_review': 'ل بن ڤەکولینێ',
      'in_progress': 'ل پێشڤەچوونێ',
      'open': 'ڤەکری',
      'completion_requested': 'داخوازییا تەمامکرنێ هاتیە',
      'failed': 'سەرنەکەفتی',
      'closed': 'گرتی',
      'cancelled': 'هەلوەشایە',
      'inactive': 'نەچالاک',
      'no_show': 'ئامادەنەبووی',
      'unknown': 'نەنێراو',
    },
    'sorani' => {
      'approved': 'پەسەندکراو',
      'success': 'سەرکەوتوو',
      'resolved': 'چارەسەرکراو',
      'completed': 'تەواوکراو',
      'active': 'چالاک',
      'joined': 'بەشداربوو',
      'rejected': 'ڕەتکراوە',
      'pending': 'چاوەڕوان',
      'submitted': 'نێردراو',
      'under_review': 'لە ژێر پێداچوونەوە',
      'in_progress': 'لە کاردایە',
      'open': 'کراوە',
      'completion_requested': 'داواکاری تەواوکردن نێردراوە',
      'failed': 'شکستی هێناوە',
      'closed': 'داخراو',
      'cancelled': 'هەڵوەشایەوە',
      'inactive': 'ناچالاک',
      'no_show': 'ئامادەنەبوو',
      'unknown': 'نەناسراو',
    },
    'ar' => {
      'approved': 'تمت الموافقة',
      'success': 'ناجح',
      'resolved': 'تم الحل',
      'completed': 'مكتمل',
      'active': 'نشط',
      'joined': 'منضم',
      'rejected': 'مرفوض',
      'pending': 'قيد الانتظار',
      'submitted': 'تم الإرسال',
      'under_review': 'قيد المراجعة',
      'in_progress': 'قيد التنفيذ',
      'open': 'مفتوح',
      'completion_requested': 'تم إرسال طلب الإكمال',
      'failed': 'فشل',
      'closed': 'مغلق',
      'cancelled': 'ملغي',
      'inactive': 'غير نشط',
      'no_show': 'عدم حضور',
      'unknown': 'غير معروف',
    },
    _ => {
      'approved': 'Approved',
      'success': 'Success',
      'resolved': 'Resolved',
      'completed': 'Completed',
      'active': 'Active',
      'joined': 'Joined',
      'rejected': 'Rejected',
      'pending': 'Pending',
      'submitted': 'Submitted',
      'under_review': 'Under review',
      'in_progress': 'In progress',
      'open': 'Open',
      'completion_requested': 'Completion requested',
      'failed': 'Failed',
      'closed': 'Closed',
      'cancelled': 'Cancelled',
      'inactive': 'Inactive',
      'no_show': 'No-show',
      'unknown': 'Unknown',
    },
  };
  return values[normalized] ?? _prettyLabel(normalized);
}

String _kindLabel(String key) {
  final normalized = key.trim().toLowerCase();
  return switch (normalized) {
    'mission' => _historyText('mission'),
    'application' => _historyText('application'),
    'donation' => _historyText('donation'),
    'sponsorship' => _historyText('sponsorship'),
    'in_kind' => _historyText('in_kind'),
    'case' => _historyText('case'),
    'request' => _historyText('request'),
    'support' => _historyText('support'),
    _ => _historyText('record'),
  };
}

String _itemTitle(Map<String, dynamic> item) {
  return localizedContentFromMap(
    item,
    'title',
    fallback: (item['title'] ?? 'Record').toString(),
  );
}

String _itemSubtitle(Map<String, dynamic> item) {
  final status = (item['status'] ?? '').toString().trim().toLowerCase();
  final kind = (item['kind'] ?? '').toString().trim().toLowerCase();
  if (status.isEmpty) {
    return (item['subtitle'] ?? '').toString();
  }
  if (kind == 'application') {
    return _statusLabel(status);
  }
  return '${_statusLabel(status)} · ${_kindLabel(kind)}';
}

String _formattedHours(dynamic stats) {
  final hours = _historyNumberFormat.format(_historyNum(stats).round());
  return switch (AppLocaleService.contentVariant(Get.locale)) {
    'badini' => '$hours دەمژمێر',
    'sorani' => '$hours کاتژمێر',
    'ar' => '$hours ساعة',
    _ => '${hours}h',
  };
}

String _detailLabel(String key) {
  final normalized = key.trim().toLowerCase();
  final variant = AppLocaleService.contentVariant(Get.locale);
  final values = switch (variant) {
    'badini' => {
      'record type': 'جورێ تۆمارێ',
      'campaign': 'کەمپەین',
      'status': 'بار',
      'amount': 'بڕ',
      'payment method': 'رێکا پارەدانێ',
      'reference': 'ژمارا مرجعێ',
      'message': 'پەیام',
      'impact note': 'تێبینییا کاریگەریێ',
      'plan': 'پلان',
      'schedule': 'خشتە',
      'next due date': 'دێتێ پارەدانێ یا بهێ',
      'notes': 'تێبینی',
      'category': 'پۆل',
      'item': 'بابەت',
      'quantity': 'بڕ',
      'condition': 'حاڵەت',
      'pickup address': 'ناڤنیشانا وەرگرتنێ',
      'full name': 'ناڤێ تەمام',
      'phone': 'ژمارا تەلەفونێ',
      'city': 'شار',
      'skills': 'لێهاتی',
      'experience': 'ئەزموون',
      'availability': 'بەرهەڤبوون',
      'mission': 'ئەرک',
      'mission date': 'دێتا ئەرکی',
      'hours served': 'دەمژمێرێن کارکری',
      'checked in at': 'دەمێ تۆماربوونێ',
      'completion requested at': 'دەمێ داخوازا تەمامکرنێ',
      'completed at': 'دەمێ تەمامبوونێ',
      'completion note': 'تێبینییا تەمامبوونێ',
      'case code': 'کۆدا حالەتێ',
      'priority': 'گرنگی',
      'district': 'قەزا',
      'review notes': 'تێبینیێن ڤەکولینێ',
      'amount needed': 'بڕا پێدڤی',
      'raised amount': 'بڕا کۆمکری',
      'location': 'شوێن',
      'community name': 'ناڤێ کۆمەڵێ',
      'summary': 'کورتە',
      'subject': 'بابەت',
    },
    'sorani' => {
      'record type': 'جۆری تۆمار',
      'campaign': 'کەمپەین',
      'status': 'دۆخ',
      'amount': 'بڕ',
      'payment method': 'شێوازی پارەدان',
      'reference': 'ژمارەی پەیوەند',
      'message': 'پەیام',
      'impact note': 'تێبینی کاریگەری',
      'plan': 'پلاندانان',
      'schedule': 'خشتە',
      'next due date': 'بەرواری داهاتووی پارەدان',
      'notes': 'تێبینی',
      'category': 'پۆل',
      'item': 'بابەت',
      'quantity': 'چەندێتی',
      'condition': 'دۆخ',
      'pickup address': 'ناونیشانی وەرگرتن',
      'full name': 'ناوی تەواو',
      'phone': 'ژمارەی تەلەفۆن',
      'city': 'شار',
      'skills': 'لێهاتووییەکان',
      'experience': 'ئەزموون',
      'availability': 'بەردەستی',
      'mission': 'ئەرک',
      'mission date': 'بەرواری ئەرک',
      'hours served': 'کاتژمێرە خزمەتکراوەکان',
      'checked in at': 'کاتی تۆماربوونی ئامادەبوون',
      'completion requested at': 'کاتی داواکاری تەواوکردن',
      'completed at': 'کاتی تەواوبوون',
      'completion note': 'تێبینی تەواوکردن',
      'case code': 'کۆدی کەیس',
      'priority': 'گرنگی',
      'district': 'قەزا',
      'review notes': 'تێبینییەکانی پێداچوونەوە',
      'amount needed': 'بڕی پێویست',
      'raised amount': 'بڕی کۆکراوە',
      'location': 'شوێن',
      'community name': 'ناوی کۆمەڵگا',
      'summary': 'پوختە',
      'subject': 'بابەت',
    },
    'ar' => {
      'record type': 'نوع السجل',
      'campaign': 'الحملة',
      'status': 'الحالة',
      'amount': 'المبلغ',
      'payment method': 'طريقة الدفع',
      'reference': 'المرجع',
      'message': 'الرسالة',
      'impact note': 'ملاحظة الأثر',
      'plan': 'الخطة',
      'schedule': 'الجدول',
      'next due date': 'تاريخ الاستحقاق القادم',
      'notes': 'ملاحظات',
      'category': 'الفئة',
      'item': 'العنصر',
      'quantity': 'الكمية',
      'condition': 'الحالة',
      'pickup address': 'عنوان الاستلام',
      'full name': 'الاسم الكامل',
      'phone': 'الهاتف',
      'city': 'المدينة',
      'skills': 'المهارات',
      'experience': 'الخبرة',
      'availability': 'التوفر',
      'mission': 'المهمة',
      'mission date': 'تاريخ المهمة',
      'hours served': 'ساعات الخدمة',
      'checked in at': 'وقت تسجيل الحضور',
      'completion requested at': 'وقت طلب الإكمال',
      'completed at': 'وقت الإكمال',
      'completion note': 'ملاحظة الإكمال',
      'case code': 'رمز الحالة',
      'priority': 'الأولوية',
      'district': 'المنطقة',
      'review notes': 'ملاحظات المراجعة',
      'amount needed': 'المبلغ المطلوب',
      'raised amount': 'المبلغ المجمع',
      'location': 'الموقع',
      'community name': 'اسم المجتمع',
      'summary': 'الملخص',
      'subject': 'الموضوع',
    },
    _ => const <String, String>{},
  };
  return values[normalized] ?? key.tr;
}

String _detailValue(String key, dynamic value, Map<String, dynamic> item) {
  final normalized = key.trim().toLowerCase();
  if (normalized == 'status') {
    return _statusLabel((item['status'] ?? value ?? '').toString());
  }
  if (normalized == 'record type') {
    return _kindLabel((item['kind'] ?? '').toString());
  }
  if (normalized == 'mission' || normalized == 'campaign') {
    return _itemTitle(item);
  }
  if (normalized == 'hours served') {
    return _formattedHours(value);
  }
  return (value ?? '—').toString();
}
