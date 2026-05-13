import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/api/module_api.dart';
import 'package:flutter_application_1/api/profile_api.dart';
import 'package:flutter_application_1/core/app_state.dart';
import 'package:flutter_application_1/localization/content_localizer.dart';
import 'package:flutter_application_1/localization/locale_service.dart';
import 'package:flutter_application_1/modules/notifications/controllers/notifications_controller.dart';
import 'package:flutter_application_1/shared/widgets/app_feedback.dart';
import 'package:flutter_application_1/shared/widgets/glass_ui.dart';
import 'package:get/get.dart';

class SupportSection extends StatefulWidget {
  const SupportSection({super.key});

  @override
  State<SupportSection> createState() => _SupportSectionState();
}

class _SupportSectionState extends State<SupportSection> {
  late Future<Map<String, dynamic>> _future;
  bool _isRefreshing = false;

  int get _userId =>
      int.tryParse(sharedPreferences.getString('id_user') ?? '') ?? 0;

  @override
  void initState() {
    super.initState();
    _future = _load();
    dashboardRefreshNotifier.addListener(_handleGlobalRefresh);
  }

  @override
  void dispose() {
    dashboardRefreshNotifier.removeListener(_handleGlobalRefresh);
    super.dispose();
  }

  void _handleGlobalRefresh() {
    if (!mounted) return;
    _refresh();
  }

  Future<Map<String, dynamic>> _load() async {
    if (_userId <= 0) {
      return {
        'success': true,
        'items': <Map<String, dynamic>>[],
        'applications': <Map<String, dynamic>>[],
        'joined_missions': <Map<String, dynamic>>[],
      };
    }
    try {
      return await const ModuleApi()
          .volunteerDashboard(_userId)
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
        'items': <Map<String, dynamic>>[],
        'applications': <Map<String, dynamic>>[],
        'joined_missions': <Map<String, dynamic>>[],
      };
    }
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;
    final next = _load();
    if (mounted) {
      setState(() {
        _isRefreshing = true;
        _future = next;
      });
    }
    await next;
    if (mounted) {
      setState(() => _isRefreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SectionScaffold(
      title: 'Volunteer',
      subtitle: _volunteerDashboardText('mission_instruction'),
      trailing: IconButton.filledTonal(
        onPressed: _isRefreshing ? null : _refresh,
        icon: _isRefreshing
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.refresh_rounded),
        tooltip: 'Refresh'.tr,
      ),
      child: FutureBuilder<Map<String, dynamic>>(
        future: _future,
        builder: (context, snapshot) {
          final data = snapshot.data ?? const <String, dynamic>{};
          final loadError = data['success'] == false
              ? (data['error'] ?? 'Unable to load volunteer missions.')
                    .toString()
              : '';
          final missions = _listFrom(data['items']);
          final applications = _listFrom(data['applications']);
          final joinedMissions = _listFrom(data['joined_missions']);
          final latestApplication = applications.isEmpty
              ? null
              : applications.first;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 120),
              children: [
                SectionTile(
                  icon: Icons.person_add_alt_1_rounded,
                  title: latestApplication == null
                      ? _volunteerDashboardText('volunteer_application')
                      : _volunteerDashboardText('application_progress'),
                  subtitle: latestApplication == null
                      ? _volunteerDashboardText('submit_skills_availability')
                      : _applicationSubtitle(latestApplication),
                  color: _applicationColor(
                    (latestApplication?['status'] ?? '').toString(),
                  ),
                  onTap: () async {
                    final changed = await Get.to<bool>(
                      () => const VolunteerApplicationFormScreen(),
                    );
                    if (changed == true && mounted) {
                      await _refresh();
                    }
                  },
                ),
                const SizedBox(height: 12),
                if (joinedMissions.isNotEmpty) ...[
                  const SectionLabel(title: 'My requests and missions'),
                  const SizedBox(height: 12),
                  for (final mission in joinedMissions) ...[
                    SectionTile(
                      icon: Icons.task_alt_rounded,
                      title: _localizedMissionTitle(mission),
                      subtitle: _missionSubtitle(mission),
                      color: Colors.green,
                      onTap: () async {
                        final changed = await Get.to<bool>(
                          () => VolunteerMissionDetailScreen(
                            mission: mission,
                            alreadyJoined: true,
                            signupStatus: (mission['signup_status'] ?? '')
                                .toString(),
                            latestApplication: latestApplication,
                          ),
                        );
                        if (changed == true && mounted) await _refresh();
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                const SectionLabel(title: 'Available Missions'),
                const SizedBox(height: 12),
                if (_volunteerApplicationRequirementMessage(
                      latestApplication,
                    ) !=
                    null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassPanel(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: Color(0xFF0F766E),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _volunteerApplicationRequirementMessage(
                                latestApplication,
                              )!,
                              style: const TextStyle(
                                color: Color(0xFF334155),
                                fontWeight: FontWeight.w600,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(child: CircularProgressIndicator()),
                if (loadError.isNotEmpty)
                  SectionTile(
                    icon: Icons.assignment_turned_in_rounded,
                    title: 'Available Missions',
                    subtitle: loadError,
                    color: Colors.cyan,
                    onTap: _refresh,
                  ),
                if (loadError.isEmpty &&
                    snapshot.connectionState != ConnectionState.waiting &&
                    missions.isEmpty)
                  const SectionTile(
                    icon: Icons.assignment_turned_in_rounded,
                    title: 'Available Missions',
                    subtitle: 'No open volunteer missions are available yet.',
                    color: Colors.cyan,
                  ),
                for (final mission in missions) ...[
                  SectionTile(
                    icon: Icons.assignment_turned_in_rounded,
                    title: _localizedMissionTitle(mission),
                    subtitle: _missionSubtitle(mission),
                    color: Colors.cyan,
                    onTap: () async {
                      final joinedRecord = _joinedMissionRecordFor(
                        mission,
                        joinedMissions,
                      );
                      final signupStatus =
                          (joinedRecord?['signup_status'] ?? '').toString();
                      final missionPayload = joinedRecord == null
                          ? mission
                          : {...mission, ...joinedRecord};
                      final changed = await Get.to<bool>(
                        () => VolunteerMissionDetailScreen(
                          mission: missionPayload,
                          alreadyJoined: signupStatus.isNotEmpty,
                          signupStatus: signupStatus,
                          latestApplication: latestApplication,
                        ),
                      );
                      if (changed == true && mounted) await _refresh();
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class VolunteerMissionDetailScreen extends StatefulWidget {
  const VolunteerMissionDetailScreen({
    super.key,
    required this.mission,
    required this.alreadyJoined,
    required this.signupStatus,
    required this.latestApplication,
  });

  final Map<String, dynamic> mission;
  final bool alreadyJoined;
  final String signupStatus;
  final Map<String, dynamic>? latestApplication;

  @override
  State<VolunteerMissionDetailScreen> createState() =>
      _VolunteerMissionDetailScreenState();
}

class _VolunteerMissionDetailScreenState
    extends State<VolunteerMissionDetailScreen> {
  bool _loading = false;
  late bool _joined;
  late String _signupStatus;
  late Map<String, dynamic> _mission;
  late final TextEditingController _completionNoteController;
  late final TextEditingController _hoursServedController;

  bool get _canJoinMission =>
      _joined || _volunteerApplicationReady(widget.latestApplication);

  String? get _joinBlockedReason => _joined
      ? null
      : _volunteerApplicationRequirementMessage(widget.latestApplication);

  @override
  void initState() {
    super.initState();
    _joined = widget.alreadyJoined;
    _signupStatus = widget.signupStatus;
    _mission = Map<String, dynamic>.from(widget.mission);
    _completionNoteController = TextEditingController(
      text: (_mission['volunteer_completion_note'] ?? '').toString(),
    );
    final existingHours = (_mission['hours_served'] ?? '').toString().trim();
    _hoursServedController = TextEditingController(
      text: existingHours == '0' ? '' : existingHours,
    );
  }

  @override
  void dispose() {
    _completionNoteController.dispose();
    _hoursServedController.dispose();
    super.dispose();
  }

  Future<void> _joinMission() async {
    final userId = int.tryParse(sharedPreferences.getString('id_user') ?? '');
    final missionId = int.tryParse((widget.mission['id'] ?? '').toString());
    if (userId == null || userId <= 0 || missionId == null || missionId <= 0) {
      AppFeedback.error('Error'.tr, 'Please sign in again before joining.'.tr);
      return;
    }

    setState(() => _loading = true);
    try {
      final response = await const ModuleApi().joinVolunteerMission(
        userId: userId,
        missionId: missionId,
      );
      if (!mounted) return;
      final nextStatus = (response['status'] ?? 'pending').toString();
      setState(() {
        _joined = true;
        _signupStatus = nextStatus;
      });
      final message = switch (nextStatus) {
        'approved' => 'You are already approved for this mission.'.tr,
        'joined' => 'Your mission attendance is already recorded.'.tr,
        'completed' => 'This mission is already completed for you.'.tr,
        _ => 'Join request sent for admin approval.'.tr,
      };
      AppFeedback.success('Submitted'.tr, message);
    } catch (e) {
      if (mounted) AppFeedback.error('Error'.tr, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitCompletion() async {
    final userId = int.tryParse(sharedPreferences.getString('id_user') ?? '');
    final missionId = int.tryParse((_mission['id'] ?? '').toString());
    if (userId == null || userId <= 0 || missionId == null || missionId <= 0) {
      AppFeedback.error(
        'Error'.tr,
        'Please sign in again before submitting completion.'.tr,
      );
      return;
    }
    final note = _completionNoteController.text.trim();
    if (note.isEmpty) {
      AppFeedback.error(
        'Error'.tr,
        'Add a short completion note before sending this to admin.'.tr,
      );
      return;
    }
    final hours = double.tryParse(_hoursServedController.text.trim());
    if (hours == null || hours <= 0) {
      AppFeedback.error('Error'.tr, 'Enter served hours greater than zero.'.tr);
      return;
    }

    setState(() => _loading = true);
    try {
      final response = await const ModuleApi().submitVolunteerMissionCompletion(
        userId: userId,
        missionId: missionId,
        hoursServed: hours,
        completionNote: note,
      );
      if (!mounted) return;
      setState(() {
        _signupStatus = (response['status'] ?? 'completion_requested')
            .toString();
        _mission = {
          ..._mission,
          'signup_status': _signupStatus,
          'hours_served': response['hours_served'] ?? hours,
          'volunteer_completion_note': response['completion_note'] ?? note,
          'completion_requested_at': DateTime.now()
              .toIso8601String()
              .replaceFirst('T', ' '),
        };
      });
      AppFeedback.success(
        'Submitted'.tr,
        'Completion sent to admin for final review.'.tr,
      );
      Get.back<bool>(result: true);
    } catch (e) {
      if (mounted) AppFeedback.error('Error'.tr, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final description = _localizedMissionDescription(_mission);
    return SectionScaffold(
      title: _localizedMissionTitle(_mission),
      subtitle: _missionSubtitle({..._mission, 'signup_status': _signupStatus}),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    InfoChip(
                      icon: Icons.location_on_rounded,
                      label:
                          (_mission['city'] ??
                                  _volunteerMissionText('flexible'))
                              .toString(),
                    ),
                    InfoChip(
                      icon: Icons.event_rounded,
                      label:
                          (_mission['mission_date'] ??
                                  _volunteerMissionText('flexible'))
                              .toString(),
                    ),
                    InfoChip(
                      icon: Icons.groups_rounded,
                      label: _missionCapacityLabel(_mission),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  description.trim().isEmpty
                      ? _volunteerMissionText('no_description')
                      : description,
                  style: const TextStyle(height: 1.5),
                ),
                const SizedBox(height: 18),
                if (_joined) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _missionStatusSurface(_signupStatus),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _missionStatusAccent(_signupStatus),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _volunteerMissionStatusLabel(_signupStatus),
                          style: TextStyle(
                            color: _missionStatusAccent(_signupStatus),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _missionStatusDescription(_signupStatus),
                          style: const TextStyle(
                            color: Color(0xFF334155),
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            if ((_mission['checked_in_at'] ?? '')
                                .toString()
                                .trim()
                                .isNotEmpty)
                              InfoChip(
                                icon: Icons.login_rounded,
                                label:
                                    '${_volunteerMissionText('attendance')}: ${(_mission['checked_in_at'] ?? '').toString()}',
                              ),
                            if ((_mission['completion_requested_at'] ?? '')
                                .toString()
                                .trim()
                                .isNotEmpty)
                              InfoChip(
                                icon: Icons.fact_check_rounded,
                                label:
                                    '${_volunteerMissionText('completion_sent')}: ${(_mission['completion_requested_at'] ?? '').toString()}',
                              ),
                            if ((_mission['completed_at'] ?? '')
                                .toString()
                                .trim()
                                .isNotEmpty)
                              InfoChip(
                                icon: Icons.verified_rounded,
                                label:
                                    '${_volunteerMissionText('completed_at')}: ${(_mission['completed_at'] ?? '').toString()}',
                              ),
                            if ((_mission['hours_served'] ?? '')
                                .toString()
                                .trim()
                                .isNotEmpty)
                              InfoChip(
                                icon: Icons.timer_rounded,
                                label:
                                    '${(_mission['hours_served'] ?? '0').toString()} ${_volunteerMissionText('hours_served_short')}',
                              ),
                          ],
                        ),
                        if ((_mission['volunteer_completion_note'] ?? '')
                            .toString()
                            .trim()
                            .isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            _volunteerMissionText('completion_note'),
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            (_mission['volunteer_completion_note'] ?? '')
                                .toString(),
                            style: const TextStyle(
                              color: Color(0xFF0F172A),
                              height: 1.45,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                if (!_joined && _joinBlockedReason != null) ...[
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.assignment_late_rounded,
                            color: Color(0xFFB45309),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _joinBlockedReason!,
                            style: const TextStyle(
                              color: Color(0xFF9A3412),
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (!_joined)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loading || !_canJoinMission
                          ? null
                          : _joinMission,
                      icon: const Icon(Icons.front_hand_rounded),
                      label: Text(
                        _missionJoinButtonLabel(_signupStatus, _joined),
                      ),
                    ),
                  ),
                if (_joined && _signupStatus == 'joined') ...[
                  const SizedBox(height: 8),
                  _VolunteerTextField(
                    controller: _hoursServedController,
                    label: _volunteerMissionText('hours_served'),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  _VolunteerTextField(
                    controller: _completionNoteController,
                    label: _volunteerMissionText('what_completed'),
                    maxLines: 4,
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _submitCompletion,
                      icon: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.fact_check_rounded),
                      label: Text(_volunteerMissionText('send_completion')),
                    ),
                  ),
                ],
                if (!_joined && _joinBlockedReason != null) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final changed = await Get.to<bool>(
                          () => const VolunteerApplicationFormScreen(),
                        );
                        if (!mounted) return;
                        if (changed == true) {
                          Get.back<bool>(result: true);
                        }
                      },
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: Text('Complete volunteer application'.tr),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VolunteerApplicationFormScreen extends StatefulWidget {
  const VolunteerApplicationFormScreen({super.key});

  @override
  State<VolunteerApplicationFormScreen> createState() =>
      _VolunteerApplicationFormScreenState();
}

class _VolunteerApplicationFormScreenState
    extends State<VolunteerApplicationFormScreen> {
  static const List<_VolunteerSkillOption> _skillOptions = [
    _VolunteerSkillOption(
      key: 'medical_support',
      english: 'Medical support',
      arabic: 'دعم طبي',
      sorani: 'پشتیوانی پزیشکی',
      badini: 'پشتەڤانیا پزیشکی',
    ),
    _VolunteerSkillOption(
      key: 'nursing',
      english: 'Nursing',
      arabic: 'تمريض',
      sorani: 'پەرستاری',
      badini: 'پەرستاری',
    ),
    _VolunteerSkillOption(
      key: 'first_aid',
      english: 'First aid',
      arabic: 'إسعافات أولية',
      sorani: 'فریاگوزاری سەرەتایی',
      badini: 'هەوارچوونا دەستپێکی',
    ),
    _VolunteerSkillOption(
      key: 'teaching',
      english: 'Teaching',
      arabic: 'تدريس / تعليم',
      sorani: 'وانەگوتنەوە',
      badini: 'وانەگوتن',
    ),
    _VolunteerSkillOption(
      key: 'child_care',
      english: 'Child care',
      arabic: 'رعاية الأطفال',
      sorani: 'چاودێری منداڵ',
      badini: 'چاودێریا زارۆکان',
    ),
    _VolunteerSkillOption(
      key: 'social_work',
      english: 'Social work',
      arabic: 'خدمة اجتماعية',
      sorani: 'کاری کۆمەڵایەتی',
      badini: 'کارێ جڤاکی',
    ),
    _VolunteerSkillOption(
      key: 'psychological_support',
      english: 'Psychological support',
      arabic: 'دعم نفسي',
      sorani: 'پشتیوانی دەروونی',
      badini: 'پشتەڤانیا دەروونی',
    ),
    _VolunteerSkillOption(
      key: 'translation',
      english: 'Translation',
      arabic: 'ترجمة',
      sorani: 'وەرگێڕان',
      badini: 'وەرگێڕان',
    ),
    _VolunteerSkillOption(
      key: 'driving',
      english: 'Driving',
      arabic: 'سياقة',
      sorani: 'شۆفێری',
      badini: 'شۆفێری',
    ),
    _VolunteerSkillOption(
      key: 'delivery_transport',
      english: 'Delivery / Transport',
      arabic: 'توصيل / نقل',
      sorani: 'گەیاندن / گواستنەوە',
      badini: 'گەهاندن / ڤەگوهاستن',
    ),
    _VolunteerSkillOption(
      key: 'distribution_help',
      english: 'Distribution help',
      arabic: 'مساعدة في التوزيع',
      sorani: 'یارمەتیدانی دابەشکردن',
      badini: 'هاریکاری دابەشکرنێ',
    ),
    _VolunteerSkillOption(
      key: 'logistics',
      english: 'Logistics',
      arabic: 'لوجستيات',
      sorani: 'لۆجیستی',
      badini: 'لۆجستی',
    ),
    _VolunteerSkillOption(
      key: 'event_support',
      english: 'Event support',
      arabic: 'دعم الفعاليات',
      sorani: 'پشتیوانی چالاکییەکان',
      badini: 'پشتەڤانیا چالاکیان',
    ),
    _VolunteerSkillOption(
      key: 'admin_office_help',
      english: 'Admin / Office help',
      arabic: 'عمل إداري / مكتبي',
      sorani: 'کاری کارگێڕی / نووسینگە',
      badini: 'کارێ کارگێری / نڤیسینگه‌هێ',
    ),
    _VolunteerSkillOption(
      key: 'data_entry',
      english: 'Data entry',
      arabic: 'إدخال بيانات',
      sorani: 'داخڵکردنی داتا',
      badini: 'داخلكرنا داتایان',
    ),
    _VolunteerSkillOption(
      key: 'technical_support',
      english: 'Technical support',
      arabic: 'دعم فني',
      sorani: 'پشتیوانی تەکنیکی',
      badini: 'پشتەڤانیا تەکنیکی',
    ),
    _VolunteerSkillOption(
      key: 'design',
      english: 'Design',
      arabic: 'تصميم',
      sorani: 'دیزاین',
      badini: 'دیزاین',
    ),
    _VolunteerSkillOption(
      key: 'photography_media',
      english: 'Photography / Media',
      arabic: 'تصوير / إعلام',
      sorani: 'وێنەگری / ڕاگەیاندن',
      badini: 'وێنەگری / ڕاگەهاندن',
    ),
    _VolunteerSkillOption(
      key: 'cleaning',
      english: 'Cleaning',
      arabic: 'تنظيف',
      sorani: 'پاککردنەوە',
      badini: 'پاقژکرن',
    ),
    _VolunteerSkillOption(
      key: 'cooking_food_prep',
      english: 'Cooking / Food prep',
      arabic: 'طبخ / تحضير الطعام',
      sorani: 'چێشتلێنان / ئامادەکردنی خۆراک',
      badini: 'چێکرنا خوارنێ / ئامادەکرنا خوارنێ',
    ),
    _VolunteerSkillOption(
      key: 'other',
      english: 'Other',
      arabic: 'أخرى',
      sorani: 'هی تر',
      badini: 'یێن دی',
    ),
  ];

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _city = TextEditingController();
  final _skills = TextEditingController();
  final _experience = TextEditingController();
  final _availability = TextEditingController();
  final _availabilityNote = TextEditingController();
  final _otherSkill = TextEditingController();
  final _cvLink = TextEditingController();
  final _cvFileName = TextEditingController();
  String? _cvFilePath;
  bool _loading = false;
  final Set<String> _selectedSkillKeys = <String>{};
  final Map<String, _VolunteerAvailabilitySlot> _availabilitySchedule =
      <String, _VolunteerAvailabilitySlot>{};

  static const List<_VolunteerAvailabilityDay> _availabilityDays = [
    _VolunteerAvailabilityDay(
      key: 'sunday',
      english: 'Sunday',
      arabic: 'الأحد',
      sorani: 'یەکشەممە',
      badini: 'یەکشەم',
    ),
    _VolunteerAvailabilityDay(
      key: 'monday',
      english: 'Monday',
      arabic: 'الاثنين',
      sorani: 'دووشەممە',
      badini: 'دووشەم',
    ),
    _VolunteerAvailabilityDay(
      key: 'tuesday',
      english: 'Tuesday',
      arabic: 'الثلاثاء',
      sorani: 'سێشەممە',
      badini: 'سێشەم',
    ),
    _VolunteerAvailabilityDay(
      key: 'wednesday',
      english: 'Wednesday',
      arabic: 'الأربعاء',
      sorani: 'چوارشەممە',
      badini: 'چوارشەم',
    ),
    _VolunteerAvailabilityDay(
      key: 'thursday',
      english: 'Thursday',
      arabic: 'الخميس',
      sorani: 'پێنجشەممە',
      badini: 'پێنجشەم',
    ),
    _VolunteerAvailabilityDay(
      key: 'friday',
      english: 'Friday',
      arabic: 'الجمعة',
      sorani: 'هەینی',
      badini: 'هەینی',
    ),
    _VolunteerAvailabilityDay(
      key: 'saturday',
      english: 'Saturday',
      arabic: 'السبت',
      sorani: 'شەممە',
      badini: 'شەممە',
    ),
  ];

  List<String> get _missingProfileFields =>
      missingProfileFieldsFromPreferences();

  bool get _profileComplete => _missingProfileFields.isEmpty;
  bool get _hasOtherSkill => _selectedSkillKeys.contains('other');
  String get _localeVariant => AppLocaleService.contentVariant(Get.locale);

  List<_VolunteerSkillOption> get _selectedSkillOptions => _skillOptions
      .where((option) => _selectedSkillKeys.contains(option.key))
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _name.text = sharedPreferences.getString('name_user')?.trim() ?? '';
    _phone.text = sharedPreferences.getString('phone_user')?.trim() ?? '';
    _city.text =
        sharedPreferences.getString('city_user')?.trim().isNotEmpty == true
        ? sharedPreferences.getString('city_user')!.trim()
        : sharedPreferences.getString('address_user')?.trim() ?? '';
    _skills.addListener(_syncSelectedSkillsFromText);
    _syncSelectedSkillsFromText();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    _skills.dispose();
    _experience.dispose();
    _availability.dispose();
    _availabilityNote.dispose();
    _otherSkill.dispose();
    _cvLink.dispose();
    _cvFileName.dispose();
    super.dispose();
  }

  void _syncSelectedSkillsFromText() {
    final raw = _skills.text.trim();
    if (raw.isEmpty || _selectedSkillKeys.isNotEmpty) return;
    final values = raw
        .split(RegExp(r'\s*,\s*'))
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList(growable: false);
    final matched = <String>{};
    String? otherText;
    for (final value in values) {
      final match = _skillOptions.where((option) {
        final labels = [
          option.english,
          option.arabic,
          option.sorani,
          option.badini,
        ];
        return labels.any(
          (label) => label.trim().toLowerCase() == value.toLowerCase(),
        );
      }).firstOrNull;
      if (match != null && match.key != 'other') {
        matched.add(match.key);
      } else if (value.isNotEmpty) {
        matched.add('other');
        otherText = value;
      }
    }
    if (matched.isEmpty) return;
    _selectedSkillKeys.addAll(matched);
    if (otherText != null && _otherSkill.text.trim().isEmpty) {
      _otherSkill.text = otherText;
    }
  }

  void _rebuildSkillsValue() {
    final values = _selectedSkillOptions
        .where((option) => option.key != 'other')
        .map((option) => option.labelFor(_localeVariant))
        .toList(growable: true);
    if (_hasOtherSkill && _otherSkill.text.trim().isNotEmpty) {
      values.add(_otherSkill.text.trim());
    }
    _skills.text = values.join(', ');
  }

  List<_VolunteerAvailabilityDay> get _selectedAvailabilityDays =>
      _availabilityDays
          .where((day) => _availabilitySchedule.containsKey(day.key))
          .toList(growable: false);

  void _toggleAvailabilityDay(_VolunteerAvailabilityDay day) {
    setState(() {
      if (_availabilitySchedule.containsKey(day.key)) {
        _availabilitySchedule.remove(day.key);
      } else {
        _availabilitySchedule[day.key] = _VolunteerAvailabilitySlot(
          start: const TimeOfDay(hour: 9, minute: 0),
          end: const TimeOfDay(hour: 13, minute: 0),
        );
      }
      _rebuildAvailabilityValue();
    });
  }

  Future<void> _pickAvailabilityTime(
    _VolunteerAvailabilityDay day, {
    required bool isStart,
  }) async {
    final current = _availabilitySchedule[day.key];
    if (current == null) return;
    final initialTime = isStart
        ? (current.start ?? const TimeOfDay(hour: 9, minute: 0))
        : (current.end ?? const TimeOfDay(hour: 13, minute: 0));
    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (picked == null || !mounted) return;
    setState(() {
      final updated = current.copyWith(
        start: isStart ? picked : current.start,
        end: isStart ? current.end : picked,
      );
      _availabilitySchedule[day.key] = updated;
      _rebuildAvailabilityValue();
    });
  }

  void _toggleAnyTime(_VolunteerAvailabilityDay day, bool value) {
    final current = _availabilitySchedule[day.key];
    if (current == null) return;
    setState(() {
      _availabilitySchedule[day.key] = current.copyWith(anyTime: value);
      _rebuildAvailabilityValue();
    });
  }

  String _formatStoredTimeRaw(TimeOfDay value) {
    final hour = value.hourOfPeriod == 0 ? 12 : value.hourOfPeriod;
    final minute = value.minute.toString().padLeft(2, '0');
    final period = value.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  String _formatDisplayTime(TimeOfDay value) {
    final hour = value.hourOfPeriod == 0 ? 12 : value.hourOfPeriod;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = _localizedTimePeriod(value);
    return '$hour:$minute $suffix';
  }

  String _dayLabel(_VolunteerAvailabilityDay day) =>
      day.labelFor(_localeVariant);

  List<String> _availabilityLines({required bool localized}) {
    final lines = <String>[];
    for (final day in _selectedAvailabilityDays) {
      final slot = _availabilitySchedule[day.key];
      if (slot == null) continue;
      final dayText = localized ? _dayLabel(day) : day.english;
      if (slot.anyTime) {
        lines.add(
          localized ? '$dayText: ${'Any time'.tr}' : '$dayText: Any time',
        );
        continue;
      }
      final start = slot.start;
      final end = slot.end;
      if (start == null || end == null) continue;
      lines.add(
        '$dayText: ${localized ? _formatDisplayTime(start) : _formatStoredTimeRaw(start)} - ${localized ? _formatDisplayTime(end) : _formatStoredTimeRaw(end)}',
      );
    }
    final note = _availabilityNote.text.trim();
    if (note.isNotEmpty) {
      lines.add(localized ? '${'Note'.tr}: $note' : 'Note: $note');
    }
    return lines;
  }

  String get _localizedAvailabilitySummary =>
      _availabilityLines(localized: true).join(' | ');

  void _rebuildAvailabilityValue() {
    _availability.text = _availabilityLines(localized: false).join(' | ');
  }

  String? _validateAvailability() {
    if (_availabilitySchedule.isEmpty) {
      return 'Choose at least one available day.'.tr;
    }
    for (final day in _selectedAvailabilityDays) {
      final slot = _availabilitySchedule[day.key];
      if (slot == null) continue;
      if (slot.anyTime) continue;
      if (slot.start == null || slot.end == null) {
        return 'Choose start and end time for @day.'.trParams({
          'day': _dayLabel(day),
        });
      }
      final startMinutes = slot.start!.hour * 60 + slot.start!.minute;
      final endMinutes = slot.end!.hour * 60 + slot.end!.minute;
      if (endMinutes <= startMinutes) {
        return 'End time must be after start time for @day.'.trParams({
          'day': _dayLabel(day),
        });
      }
    }
    _rebuildAvailabilityValue();
    if (_availability.text.trim().isEmpty) {
      return 'Choose the volunteer schedule first.'.tr;
    }
    return null;
  }

  Future<void> _openSkillsPicker() async {
    final current = Set<String>.from(_selectedSkillKeys);
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final searchController = TextEditingController();
        var filtered = List<_VolunteerSkillOption>.from(_skillOptions);
        return StatefulBuilder(
          builder: (context, setModalState) {
            void applyFilter(String query) {
              final normalized = query.trim().toLowerCase();
              filtered = _skillOptions
                  .where((option) {
                    final labels = [
                      option.english,
                      option.arabic,
                      option.sorani,
                      option.badini,
                    ];
                    if (normalized.isEmpty) return true;
                    return labels.any(
                      (label) => label.toLowerCase().contains(normalized),
                    );
                  })
                  .toList(growable: false);
              setModalState(() {});
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              minChildSize: 0.55,
              maxChildSize: 0.92,
              expand: false,
              builder: (context, scrollController) {
                return DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 48,
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          _volunteerApplicationUiText('choose_skills'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _volunteerApplicationUiText('skill_search'),
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: searchController,
                          onChanged: applyFilter,
                          decoration: InputDecoration(
                            prefixIcon: const Icon(Icons.search_rounded),
                            hintText: _volunteerApplicationUiText(
                              'search_skills',
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Expanded(
                          child: ListView.separated(
                            controller: scrollController,
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final option = filtered[index];
                              final selected = current.contains(option.key);
                              return Material(
                                color: selected
                                    ? const Color(0xFFE6FFFB)
                                    : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(16),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    if (selected) {
                                      current.remove(option.key);
                                    } else {
                                      current.add(option.key);
                                    }
                                    setModalState(() {});
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 13,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          selected
                                              ? Icons.check_circle_rounded
                                              : Icons.circle_outlined,
                                          color: selected
                                              ? const Color(0xFF0F766E)
                                              : const Color(0xFF94A3B8),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            option.labelFor(_localeVariant),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: Text('Cancel'.tr),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () =>
                                    Navigator.of(context).pop(current),
                                child: Text('Done'.tr),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;
    setState(() {
      _selectedSkillKeys
        ..clear()
        ..addAll(result);
      if (!_hasOtherSkill) {
        _otherSkill.clear();
      }
      _rebuildSkillsValue();
    });
  }

  Future<void> _pickCvFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'doc', 'docx'],
    );
    if (result == null || result.files.isEmpty) {
      return;
    }
    final file = result.files.first;
    if ((file.path ?? '').trim().isEmpty) {
      AppFeedback.error('Error'.tr, 'Could not read the selected CV file.'.tr);
      return;
    }
    setState(() {
      _cvFilePath = file.path!.trim();
      _cvFileName.text = file.name.trim();
    });
  }

  String? _validate() {
    final userId = int.tryParse(sharedPreferences.getString('id_user') ?? '');
    if (userId == null || userId <= 0) {
      return 'Please sign in again before submitting.'.tr;
    }

    if (!_profileComplete) {
      return 'Complete your profile first: @fields'.trParams({
        'fields': _missingProfileFields.join(', '),
      });
    }

    _rebuildSkillsValue();
    final availabilityError = _validateAvailability();
    if (availabilityError != null) {
      return availabilityError;
    }

    for (final entry in {
      'Full name': _name.text,
      'Phone': _phone.text,
      'City': _city.text,
      'Skills': _skills.text,
    }.entries) {
      if (entry.value.trim().isEmpty) {
        return 'Enter @field.'.trParams({'field': entry.key.tr});
      }
    }

    final digits = _phone.text.replaceAll(RegExp(r'[\s()+-]'), '');
    if (digits.length < 7) {
      return 'Enter a valid phone number.'.tr;
    }
    if (_hasOtherSkill && _otherSkill.text.trim().isEmpty) {
      return 'Enter the other skill details.'.tr;
    }
    return null;
  }

  Future<void> _submit() async {
    final error = _validate();
    if (error != null) {
      AppFeedback.error('Error'.tr, error);
      return;
    }

    setState(() => _loading = true);
    try {
      final userId =
          int.tryParse(sharedPreferences.getString('id_user') ?? '') ?? 0;
      await const ModuleApi().submitVolunteerApplication(
        userId: userId,
        fullName: _name.text.trim(),
        phone: _phone.text.trim(),
        city: _city.text.trim(),
        skills: _skills.text.trim(),
        skillTags: _selectedSkillKeys.join(','),
        experience: _experience.text.trim(),
        availability: _availability.text.trim(),
        otherSkill: _otherSkill.text.trim(),
        cvLink: _cvLink.text.trim(),
        cvFilePath: _cvFilePath,
        cvFileName: _cvFileName.text.trim(),
      );
      await sharedPreferences.setString('phone_user', _phone.text.trim());
      await sharedPreferences.setString('city_user', _city.text.trim());
      if (!mounted) return;
      if (Get.isRegistered<NotificationsController>()) {
        await Get.find<NotificationsController>().refreshNotifications();
      }
      Get.back<bool>(result: true);
      AppFeedback.success('Submitted'.tr, 'Volunteer application saved.'.tr);
    } catch (e) {
      if (mounted) AppFeedback.error('Error'.tr, e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SectionScaffold(
      title: 'Volunteer application',
      subtitle: 'Tell the institution how you can help.',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
        children: [
          if (!_profileComplete) ...[
            GlassPanel(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    color: Color(0xFFD97706),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Complete your profile first'.tr,
                          style: const TextStyle(
                            color: Color(0xFF9A3412),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'You cannot submit the volunteer application until your profile is complete.'
                              .tr,
                          style: const TextStyle(
                            color: Color(0xFF9A3412),
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Missing: @fields'.trParams({
                            'fields': _missingProfileFields.join(', '),
                          }),
                          style: const TextStyle(
                            color: Color(0xFF7C2D12),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            dashboardTabNotifier.value = 6;
                            Get.back();
                          },
                          icon: const Icon(Icons.person_rounded),
                          label: Text('Open profile'.tr),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          GlassPanel(
            child: Column(
              children: [
                _VolunteerTextField(controller: _name, label: 'Full name'),
                _VolunteerTextField(
                  controller: _phone,
                  label: 'Phone',
                  keyboardType: TextInputType.phone,
                ),
                _VolunteerTextField(controller: _city, label: 'City'),
                _VolunteerTextField(
                  controller: _skills,
                  label: 'Skills',
                  readOnly: true,
                  maxLines: 3,
                  suffixIcon: IconButton(
                    onPressed: _openSkillsPicker,
                    icon: const Icon(Icons.expand_more_rounded),
                  ),
                  onTap: _openSkillsPicker,
                  helperText: _volunteerApplicationUiText('skills_helper'),
                ),
                if (_selectedSkillKeys.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _selectedSkillOptions
                            .map((option) {
                              return InputChip(
                                label: Text(option.labelFor(_localeVariant)),
                                selected: true,
                                onDeleted: () {
                                  setState(() {
                                    _selectedSkillKeys.remove(option.key);
                                    if (option.key == 'other') {
                                      _otherSkill.clear();
                                    }
                                    _rebuildSkillsValue();
                                  });
                                },
                              );
                            })
                            .toList(growable: false),
                      ),
                    ),
                  ),
                if (_hasOtherSkill)
                  _VolunteerTextField(
                    controller: _otherSkill,
                    label: _volunteerApplicationUiText('other_skill'),
                    maxLines: 2,
                    onChanged: (_) {
                      _rebuildSkillsValue();
                    },
                  ),
                _VolunteerTextField(
                  controller: _experience,
                  label: 'Experience',
                  maxLines: 3,
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Availability'.tr,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _volunteerApplicationUiText('availability_hint'),
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _availabilityDays
                      .map(
                        (day) => FilterChip(
                          selected: _availabilitySchedule.containsKey(day.key),
                          label: Text(_dayLabel(day)),
                          onSelected: (_) => _toggleAvailabilityDay(day),
                        ),
                      )
                      .toList(growable: false),
                ),
                if (_selectedAvailabilityDays.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  ..._selectedAvailabilityDays.map(
                    (day) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _VolunteerAvailabilityCard(
                        label: _dayLabel(day),
                        slot: _availabilitySchedule[day.key]!,
                        onPickStart: () =>
                            _pickAvailabilityTime(day, isStart: true),
                        onPickEnd: () =>
                            _pickAvailabilityTime(day, isStart: false),
                        onAnyTimeChanged: (value) => _toggleAnyTime(day, value),
                        formatTime: _formatDisplayTime,
                      ),
                    ),
                  ),
                ],
                _VolunteerTextField(
                  controller: _availabilityNote,
                  label: _volunteerApplicationUiText('availability_note'),
                  maxLines: 2,
                  helperText: _volunteerApplicationUiText(
                    'availability_note_hint',
                  ),
                  onChanged: (_) => _rebuildAvailabilityValue(),
                ),
                if (_availability.text.trim().isNotEmpty)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _volunteerApplicationUiText('availability_summary'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _localizedAvailabilitySummary,
                          style: const TextStyle(
                            color: Color(0xFF334155),
                            height: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _volunteerApplicationUiText('cv_details'),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _VolunteerTextField(
                  controller: _cvLink,
                  label: _volunteerApplicationUiText('cv_link'),
                  keyboardType: TextInputType.url,
                  helperText: _volunteerApplicationUiText('cv_helper'),
                ),
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: _pickCvFile,
                          borderRadius: BorderRadius.circular(18),
                          child: Ink(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _cvFileName.text.trim().isNotEmpty
                                  ? const Color(0xFFE6FFFB)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: _cvFileName.text.trim().isNotEmpty
                                    ? const Color(0xFF99F6E4)
                                    : const Color(0xFFD7E3F4),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: _cvFileName.text.trim().isNotEmpty
                                        ? const Color(0xFFCCFBF1)
                                        : const Color(0xFFEFF6FF),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Icon(
                                    _cvFileName.text.trim().isNotEmpty
                                        ? Icons.description_rounded
                                        : Icons.attach_file_rounded,
                                    color: _cvFileName.text.trim().isNotEmpty
                                        ? const Color(0xFF0F766E)
                                        : const Color(0xFF2563EB),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _cvFileName.text.trim().isNotEmpty
                                            ? _cvFileName.text
                                            : _volunteerApplicationUiText(
                                                'choose_file',
                                              ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _cvFileName.text.trim().isNotEmpty
                                            ? _volunteerApplicationUiText(
                                                'replace_file',
                                              )
                                            : _volunteerApplicationUiText(
                                                'cv_formats',
                                              ),
                                        style: TextStyle(
                                          color:
                                              _cvFileName.text.trim().isNotEmpty
                                              ? const Color(0xFF0F766E)
                                              : const Color(0xFF64748B),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  _cvFileName.text.trim().isNotEmpty
                                      ? Icons.edit_rounded
                                      : Icons.arrow_forward_ios_rounded,
                                  size: 18,
                                  color: _cvFileName.text.trim().isNotEmpty
                                      ? const Color(0xFF0F766E)
                                      : const Color(0xFF64748B),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (_cvFileName.text.trim().isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () {
                              setState(() {
                                _cvFilePath = null;
                                _cvFileName.clear();
                              });
                            },
                            icon: const Icon(Icons.close_rounded),
                            label: Text(
                              _volunteerApplicationUiText('remove_file'),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _loading || !_profileComplete ? null : _submit,
                    child: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text('Submit application'.tr),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VolunteerTextField extends StatelessWidget {
  const _VolunteerTextField({
    required this.controller,
    required this.label,
    this.maxLines = 1,
    this.keyboardType,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.helperText,
    this.suffixIcon,
  });

  final TextEditingController controller;
  final String label;
  final int maxLines;
  final TextInputType? keyboardType;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final String? helperText;
  final Widget? suffixIcon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        readOnly: readOnly,
        onTap: onTap,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: label.tr,
          helperText: helperText,
          suffixIcon: suffixIcon,
        ),
      ),
    );
  }
}

class _VolunteerAvailabilityCard extends StatelessWidget {
  const _VolunteerAvailabilityCard({
    required this.label,
    required this.slot,
    required this.onPickStart,
    required this.onPickEnd,
    required this.onAnyTimeChanged,
    required this.formatTime,
  });

  final String label;
  final _VolunteerAvailabilitySlot slot;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;
  final ValueChanged<bool> onAnyTimeChanged;
  final String Function(TimeOfDay value) formatTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              Switch.adaptive(value: slot.anyTime, onChanged: onAnyTimeChanged),
            ],
          ),
          Text(
            slot.anyTime
                ? _volunteerApplicationUiText('any_time')
                : _volunteerApplicationUiText('choose_time'),
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w600,
            ),
          ),
          if (!slot.anyTime) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onPickStart,
                    icon: const Icon(Icons.schedule_rounded),
                    label: Text(
                      slot.start == null
                          ? 'Start time'.tr
                          : formatTime(slot.start!),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onPickEnd,
                    icon: const Icon(Icons.schedule_send_rounded),
                    label: Text(
                      slot.end == null ? 'End time'.tr : formatTime(slot.end!),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _VolunteerSkillOption {
  const _VolunteerSkillOption({
    required this.key,
    required this.english,
    required this.arabic,
    required this.sorani,
    required this.badini,
  });

  final String key;
  final String english;
  final String arabic;
  final String sorani;
  final String badini;

  String labelFor(String variant) {
    return switch (variant) {
      'ar' => arabic,
      'sorani' => sorani,
      'badini' => badini,
      _ => english,
    };
  }
}

class _VolunteerAvailabilityDay {
  const _VolunteerAvailabilityDay({
    required this.key,
    required this.english,
    required this.arabic,
    required this.sorani,
    required this.badini,
  });

  final String key;
  final String english;
  final String arabic;
  final String sorani;
  final String badini;

  String labelFor(String variant) {
    return switch (variant) {
      'ar' => arabic,
      'sorani' => sorani,
      'badini' => badini,
      _ => english,
    };
  }
}

class _VolunteerAvailabilitySlot {
  const _VolunteerAvailabilitySlot({
    this.anyTime = false,
    this.start,
    this.end,
  });

  final bool anyTime;
  final TimeOfDay? start;
  final TimeOfDay? end;

  _VolunteerAvailabilitySlot copyWith({
    bool? anyTime,
    TimeOfDay? start,
    TimeOfDay? end,
  }) {
    return _VolunteerAvailabilitySlot(
      anyTime: anyTime ?? this.anyTime,
      start: start ?? this.start,
      end: end ?? this.end,
    );
  }
}

List<Map<String, dynamic>> _listFrom(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

String _localizedMissionTitle(Map<String, dynamic> mission) {
  return localizedContentFromMap(
    mission,
    'title',
    fallback: 'Volunteer mission'.tr,
  );
}

String _localizedMissionDescription(Map<String, dynamic> mission) {
  return localizedContentFromMap(mission, 'description');
}

String _missionSubtitle(Map<String, dynamic> mission) {
  return [
    (mission['city'] ?? '').toString(),
    (mission['mission_date'] ?? _volunteerMissionText('flexible')).toString(),
    _missionCapacityLabel(mission),
    if ((mission['signup_status'] ?? '').toString().isNotEmpty)
      _volunteerMissionStatusLabel(mission['signup_status']),
  ].where((value) => value.trim().isNotEmpty).join(' - ');
}

String _applicationSubtitle(Map<String, dynamic> application) {
  return [
    _volunteerApplicationStatusLabel(application['status']),
    (application['city'] ?? '').toString(),
    _localizedAvailabilityText((application['availability'] ?? '').toString()),
  ].where((value) => value.trim().isNotEmpty).join(' - ');
}

Color _applicationColor(String status) {
  return switch (status) {
    'approved' => Colors.green,
    'rejected' => Colors.redAccent,
    'inactive' => Colors.orange,
    _ => Colors.indigo,
  };
}

Map<String, dynamic>? _joinedMissionRecordFor(
  Map<String, dynamic> mission,
  List<Map<String, dynamic>> joinedMissions,
) {
  final missionId = (mission['id'] ?? '').toString();
  for (final item in joinedMissions) {
    if ((item['id'] ?? '').toString() == missionId) {
      return item;
    }
  }
  return null;
}

String _missionCapacityLabel(Map<String, dynamic> mission) {
  final needed =
      int.tryParse((mission['needed_volunteers'] ?? '').toString()) ?? 0;
  final accepted =
      int.tryParse((mission['accepted_volunteers'] ?? '').toString()) ?? 0;
  final pending =
      int.tryParse((mission['pending_volunteers'] ?? '').toString()) ?? 0;
  if (needed <= 0) {
    return pending > 0
        ? '$pending ${_volunteerMissionText('pending_short')}'
        : '';
  }
  final pendingText = pending > 0
      ? ', $pending ${_volunteerMissionText('pending_short')}'
      : '';
  return '$accepted / $needed ${_volunteerMissionText('volunteers')}$pendingText';
}

String _localizedAvailabilityText(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return '';
  final dayMap = <String, String>{
    'Sunday': 'Sunday'.tr,
    'Monday': 'Monday'.tr,
    'Tuesday': 'Tuesday'.tr,
    'Wednesday': 'Wednesday'.tr,
    'Thursday': 'Thursday'.tr,
    'Friday': 'Friday'.tr,
    'Saturday': 'Saturday'.tr,
  };
  final parts = value.split(RegExp(r'\s*\|\s*'));
  final localized = parts
      .map((part) {
        var output = part.trim();
        dayMap.forEach((english, translated) {
          if (output.startsWith('$english:')) {
            output = output.replaceFirst('$english:', '$translated:');
          }
        });
        output = output.replaceAll('Any time', 'Any time'.tr);
        output = output.replaceAll('Note:', '${'Note'.tr}:');
        return output;
      })
      .where((part) => part.isNotEmpty);
  return localized.join(' | ');
}

String _missionJoinButtonLabel(String status, bool joined) {
  final normalized = status.trim();
  return switch (normalized) {
    'pending' => _volunteerMissionText('approval_pending'),
    'approved' => _volunteerMissionText('approved_to_join'),
    'joined' => _volunteerMissionText('attendance_recorded'),
    'completion_requested' => _volunteerMissionText(
      'waiting_completion_review',
    ),
    'completed' => _volunteerMissionText('completed'),
    'no_show' => _volunteerMissionText('marked_absent'),
    'cancelled' => _volunteerMissionText('cancelled'),
    'rejected' => _volunteerMissionText('request_declined'),
    _ =>
      joined
          ? _volunteerMissionText('request_sent')
          : _volunteerMissionText('request_this_mission'),
  };
}

String _volunteerApplicationStatusLabel(dynamic value) {
  return switch (value?.toString().trim()) {
    'approved' => 'Ready for missions'.tr,
    'submitted' => 'Waiting for review'.tr,
    'inactive' => 'Needs update'.tr,
    'rejected' => 'Needs correction'.tr,
    _ => 'Waiting for review'.tr,
  };
}

String _volunteerMissionStatusLabel(dynamic value) {
  final normalized = value?.toString().trim() ?? '';
  return switch (normalized) {
    'pending' => _volunteerMissionText('waiting_for_approval'),
    'approved' => _volunteerMissionText('approved_to_join'),
    'joined' => _volunteerMissionText('attendance_recorded'),
    'completion_requested' => _volunteerMissionText(
      'waiting_admin_completion_review',
    ),
    'completed' => _volunteerMissionText('completed'),
    'no_show' => _volunteerMissionText('marked_absent'),
    'cancelled' => _volunteerMissionText('cancelled'),
    'rejected' => _volunteerMissionText('request_declined'),
    _ => normalized.replaceAll('_', ' ').tr,
  };
}

String _missionStatusDescription(String status) {
  final normalized = status.trim();
  final variant = AppLocaleService.contentVariant(Get.locale);
  return switch (variant) {
    'badini' => switch (normalized) {
      'pending' => 'داخوازیا تە یا ئەرکی ل هیڤیا پەسەندکرنا بەرپرسی یە.',
      'approved' =>
        'بەرپرسی داخوازیا تە پەسەند کر. ل هیڤیێ بە هەتا ل رۆژا ئەرکی ئامادەبوونا تە دهێتە تۆمارکرن.',
      'joined' =>
        'ئامادەبوونا تە هاتە تۆمارکرن. پشتی ب دووماهی هاتنا کاری، دەمژمێرێن کارکرنێ و تێبینیەکا کورت دەربارەی ب دووماهی هاتنێ بنێرە.',
      'completion_requested' =>
        'تە تێبینیا ب دووماهی هاتنێ و دەمژمێرێن کارکرنێ ناردن. بەرپرس پێدڤی ب پشتراستکرنا کاری یە.',
      'completed' => 'بەرپرسی پشتراست کر کو ئەڤ ئەرکە ب دووماهی هاتیە.',
      'no_show' =>
        'بەرپرسی ئەڤ ئەرکە وەک ئامادەنەبووی یان تەمام نەکری د نێڤ کاریدا دیار کر.',
      'cancelled' => 'ئەڤ داخوازیا ئەرکی هاتە هەلوەشاندن.',
      'rejected' => 'ئەڤ داخوازیا ئەرکی هاتە رەتکرن.',
      _ => 'پێشڤەچوونا ئەرکی دهێتە چاڤدێریکرن.',
    },
    'sorani' => switch (normalized) {
      'pending' => 'داواکاری ئەرکەکەت چاوەڕێی پەسەندکردنی بەڕێوەبەرە.',
      'approved' =>
        'بەڕێوەبەر داواکارییەکەت پەسەند کرد. چاوەڕێ بکە تا لە ڕۆژی ئەرکەکەدا ئامادەبوونت تۆمار دەکرێت.',
      'joined' =>
        'ئامادەبوونت تۆمارکراوە. دوای تەواوبوونی کارەکە، کاتژمێرەکان و تێبینییەکی کورتی کۆتایی بنێرە.',
      'completion_requested' =>
        'تۆ تێبینی کۆتایی و کاتژمێرەکانت ناردووە. بەڕێوەبەر هێشتا پێویستە کارەکە پشتڕاست بکاتەوە.',
      'completed' => 'بەڕێوەبەر کۆتایی هاتنی ئەم ئەرکەی پشتڕاست کردەوە.',
      'no_show' =>
        'بەڕێوەبەر ئەم ئەرکەی وەک ئامادەنەبوو یان تەواونەکراو لە مەیدانی کاردا دیاریکرد.',
      'cancelled' => 'داواکاری ئەم ئەرکە هەڵوەشایەوە.',
      'rejected' => 'داواکاری ئەم ئەرکە ڕەتکرایەوە.',
      _ => 'بەرەوپێشچوونی ئەرکەکە لە ژێر چاودێریدایە.',
    },
    'ar' => switch (normalized) {
      'pending' => 'طلب المهمة الخاص بك قيد الانتظار لموافقة المسؤول.',
      'approved' => 'وافق المسؤول على طلبك. انتظر تسجيل الحضور في يوم المهمة.',
      'joined' =>
        'تم تسجيل حضورك. يرجى تقديم ساعات العمل وملاحظة إتمام قصيرة بعد الانتهاء.',
      'completion_requested' =>
        'لقد أرسلت ملاحظة الإتمام وساعات العمل. لا يزال المسؤول بحاجة لتأكيد العمل.',
      'completed' => 'أكد المسؤول إتمام هذه المهمة.',
      'no_show' => 'حدد المسؤول هذه المهمة كعدم حضور أو لم تكتمل في الميدان.',
      'cancelled' => 'تم إلغاء طلب المهمة هذا.',
      'rejected' => 'تم رفض طلب المهمة هذا.',
      _ => 'يتم تتبع تقدم المهمة.',
    },
    _ => switch (normalized) {
      'pending' => 'Your mission request is waiting for admin approval.',
      'approved' =>
        'Admin approved your request. Wait for attendance to be recorded on mission day.',
      'joined' =>
        'Your attendance is recorded. Submit your hours and a short completion note after the work is done.',
      'completion_requested' =>
        'You sent your completion note and hours. Admin still needs to confirm the work.',
      'completed' => 'Admin confirmed this mission as completed.',
      'no_show' =>
        'Admin marked this mission as no-show or not completed in the field.',
      'cancelled' => 'This mission request was cancelled.',
      'rejected' => 'This mission request was declined.',
      _ => 'Mission progress is being tracked.',
    },
  };
}

String _volunteerMissionText(String key) {
  final variant = AppLocaleService.contentVariant(Get.locale);
  return switch (variant) {
    'badini' => switch (key) {
      'flexible' => 'ڤەکراو',
      'no_description' => 'هێشتا هیچ وەسفەکا ئەرکی نەهاتیە زیادکرن.',
      'attendance' => 'ئامادەبوون',
      'completion_sent' => 'کۆتایی هاتن هاتە ناردن',
      'completed_at' => 'دووماهی هات',
      'hours_served_short' => 'دەمژمێر خزمەتێ',
      'completion_note' => 'تێبینیا کۆتایی',
      'hours_served' => 'دەمژمێرێن خزمەتێ',
      'what_completed' => 'تە چ شت تەواو کر؟',
      'send_completion' => 'کۆتایی هاتنێ بۆ بەرپرسی بنێرە',
      'pending_short' => 'ل هیڤیێ',
      'volunteers' => 'خۆبەخش',
      'approval_pending' => 'پەسەندکرن ل هیڤیێ یە',
      'approved_to_join' => 'هاتیە پەسەندکرن بۆ بەشداربوونێ',
      'attendance_recorded' => 'ئامادەبوون هاتە تۆمارکرن',
      'waiting_completion_review' => 'چاڤەڕوانی هەلسەنگاندنا کۆتایی هاتنێ',
      'completed' => 'تەواوبوو',
      'marked_absent' => 'وەک نەهاتن دیارکرا',
      'cancelled' => 'هاتە هەلوەشاندن',
      'request_declined' => 'داخوازی هاتە رەتکرن',
      'request_sent' => 'داخوازی هاتە ناردن',
      'request_this_mission' => 'داخوازیا ڤی ئەرکی بکە',
      'waiting_for_approval' => 'چاڤەڕوانی پەسەندکرنێ',
      'waiting_admin_completion_review' =>
        'چاڤەڕوانی هەلسەنگاندنا بەرپرسی بۆ کۆتایی هاتنێ',
      _ => key,
    },
    'sorani' => switch (key) {
      'flexible' => 'ئازاد',
      'no_description' => 'هێشتا هیچ وەسفێک بۆ ئەم ئەرکە زیاد نەکراوە.',
      'attendance' => 'ئامادەبوون',
      'completion_sent' => 'کۆتایی نێردرا',
      'completed_at' => 'تەواوبوو',
      'hours_served_short' => 'کاتژمێر خزمەت',
      'completion_note' => 'تێبینی کۆتایی',
      'hours_served' => 'کاتژمێرەکانی خزمەت',
      'what_completed' => 'چیت تەواو کرد؟',
      'send_completion' => 'کۆتایی بۆ بەڕێوەبەر بنێرە',
      'pending_short' => 'چاوەڕوان',
      'volunteers' => 'خۆبەخش',
      'approval_pending' => 'چاوەڕێی پەسەندکردنە',
      'approved_to_join' => 'پەسەندکرا بۆ بەشداربوون',
      'attendance_recorded' => 'ئامادەبوون تۆمارکرا',
      'waiting_completion_review' => 'چاوەڕێی هەڵسەنگاندنی کۆتایی',
      'completed' => 'تەواوبوو',
      'marked_absent' => 'وەک نەهاتن دیاریکرا',
      'cancelled' => 'هەڵوەشایەوە',
      'request_declined' => 'داواکاری ڕەتکرایەوە',
      'request_sent' => 'داواکاری نێردرا',
      'request_this_mission' => 'داوای ئەم ئەرکە بکە',
      'waiting_for_approval' => 'چاوەڕێی پەسەندکردن',
      'waiting_admin_completion_review' =>
        'چاوەڕێی هەڵسەنگاندنی بەڕێوەبەر بۆ کۆتایی',
      _ => key,
    },
    'ar' => switch (key) {
      'flexible' => 'مرن',
      'no_description' => 'لا يوجد وصف متاح لهذه المهمة حتى الآن.',
      'attendance' => 'الحضور',
      'completion_sent' => 'تم إرسال الإتمام',
      'completed_at' => 'اكتملت',
      'hours_served_short' => 'ساعة خدمة',
      'completion_note' => 'ملاحظة الإتمام',
      'hours_served' => 'ساعات الخدمة',
      'what_completed' => 'ماذا أنجزت؟',
      'send_completion' => 'إرسال الإتمام إلى المسؤول',
      'pending_short' => 'قيد الانتظار',
      'volunteers' => 'متطوع',
      'approval_pending' => 'الموافقة قيد الانتظار',
      'approved_to_join' => 'تمت الموافقة على الانضمام',
      'attendance_recorded' => 'تم تسجيل الحضور',
      'waiting_completion_review' => 'بانتظار مراجعة الإتمام',
      'completed' => 'مكتملة',
      'marked_absent' => 'تم تحديده كغياب',
      'cancelled' => 'تم الإلغاء',
      'request_declined' => 'تم رفض الطلب',
      'request_sent' => 'تم إرسال الطلب',
      'request_this_mission' => 'اطلب هذه المهمة',
      'waiting_for_approval' => 'بانتظار الموافقة',
      'waiting_admin_completion_review' =>
        'بانتظار مراجعة المسؤول لإتمام المهمة',
      _ => key,
    },
    _ => switch (key) {
      'flexible' => 'Flexible',
      'no_description' => 'No mission description is available yet.',
      'attendance' => 'Attendance',
      'completion_sent' => 'Completion sent',
      'completed_at' => 'Completed',
      'hours_served_short' => 'h served',
      'completion_note' => 'Completion note',
      'hours_served' => 'Hours served',
      'what_completed' => 'What did you complete?',
      'send_completion' => 'Send completion to admin',
      'pending_short' => 'pending',
      'volunteers' => 'volunteers',
      'approval_pending' => 'Approval pending',
      'approved_to_join' => 'Approved to join',
      'attendance_recorded' => 'Attendance recorded',
      'waiting_completion_review' => 'Waiting for completion review',
      'completed' => 'Completed',
      'marked_absent' => 'Marked absent',
      'cancelled' => 'Cancelled',
      'request_declined' => 'Request declined',
      'request_sent' => 'Request sent',
      'request_this_mission' => 'Request this mission',
      'waiting_for_approval' => 'Waiting for approval',
      'waiting_admin_completion_review' =>
        'Waiting for admin completion review',
      _ => key,
    },
  };
}

Color _missionStatusAccent(String status) {
  return switch (status) {
    'completed' => Colors.green,
    'joined' => Colors.teal,
    'completion_requested' => Colors.orange,
    'approved' => Colors.blue,
    'no_show' || 'rejected' || 'cancelled' => Colors.redAccent,
    _ => Colors.indigo,
  };
}

Color _missionStatusSurface(String status) {
  return switch (status) {
    'completed' => const Color(0xFFE8FFF3),
    'joined' => const Color(0xFFE6FFFB),
    'completion_requested' => const Color(0xFFFFF7ED),
    'approved' => const Color(0xFFEFF6FF),
    'no_show' || 'rejected' || 'cancelled' => const Color(0xFFFFF1F2),
    _ => const Color(0xFFF8FAFC),
  };
}

bool _volunteerApplicationReady(Map<String, dynamic>? application) {
  if (application == null) return false;
  if ((application['status'] ?? '').toString() != 'approved') return false;
  for (final field in [
    'full_name',
    'phone',
    'city',
    'skills',
    'availability',
  ]) {
    if ((application[field] ?? '').toString().trim().isEmpty) {
      return false;
    }
  }
  return true;
}

String? _volunteerApplicationRequirementMessage(
  Map<String, dynamic>? application,
) {
  if (application == null) {
    return _volunteerApplicationRequirementText('complete_and_wait');
  }
  for (final field in [
    'full_name',
    'phone',
    'city',
    'skills',
    'availability',
  ]) {
    if ((application[field] ?? '').toString().trim().isEmpty) {
      return _volunteerApplicationRequirementText('complete_details');
    }
  }
  final status = (application['status'] ?? '').toString();
  if (status != 'approved') {
    return _volunteerApplicationRequirementText('approved_before_join');
  }
  return null;
}

String _volunteerApplicationRequirementText(String key) {
  final variant = AppLocaleService.contentVariant(Get.locale);
  return switch (variant) {
    'badini' => switch (key) {
      'complete_and_wait' =>
        'پێدڤی یە تو داخوازیا خۆبەخشیێ تەواو بکەی و ل هیڤیا پەسەندکرنا بەرپرسی بی بەری تو بشێی پشکداری ئەرکان ببی.',
      'complete_details' =>
        'پێدڤی یە تو زانیاریێن داخوازیا خۆبەخشیێ تە تەواو بکەی بەری تو بشێی پشکداری ئەرکان ببی.',
      'approved_before_join' =>
        'پێدڤی یە داخوازیا تە یا خۆبەخشیێ ژ لایێ بەرپرسی ڤە بهێتە پەسەندکرن بەری تو بشێی پشکداری ئەرکان ببی.',
      _ => key,
    },
    'sorani' => switch (key) {
      'complete_and_wait' =>
        'پێویستە داواکاری خۆبەخشییەکەت تەواو بکەیت و چاوەڕێی پەسەندکردنی بەڕێوەبەر بیت پێش ئەوەی بتوانیت بەشداری ئەرکەکان بکەیت.',
      'complete_details' =>
        'پێویستە زانیارییەکانی داواکاری خۆبەخشییەکەت تەواو بکەیت پێش ئەوەی بتوانیت بەشداری ئەرکەکان بکەیت.',
      'approved_before_join' =>
        'پێویستە داواکاری خۆبەخشییەکەت لەلایەن بەڕێوەبەرەوە پەسەند بکرێت پێش ئەوەی بتوانیت بەشداری ئەرکەکان بکەیت.',
      _ => key,
    },
    'ar' => switch (key) {
      'complete_and_wait' =>
        'يجب إكمال طلب التطوع والانتظار حتى يوافق عليه المسؤول قبل أن تتمكن من الانضمام إلى المهام.',
      'complete_details' =>
        'يجب إكمال تفاصيل طلب التطوع قبل أن تتمكن من الانضمام إلى المهام.',
      'approved_before_join' =>
        'يجب أن تتم الموافقة على طلب التطوع الخاص بك من قبل المسؤول قبل أن تتمكن من الانضمام إلى المهام.',
      _ => key,
    },
    _ => switch (key) {
      'complete_and_wait' =>
        'Complete your volunteer application and wait for admin approval before joining missions.',
      'complete_details' =>
        'Complete your volunteer application details before joining missions.',
      'approved_before_join' =>
        'Your volunteer application must be approved by admin before you can join missions.',
      _ => key,
    },
  };
}

String _volunteerDashboardText(String key) {
  final variant = AppLocaleService.contentVariant(Get.locale);
  return switch (variant) {
    'badini' => switch (key) {
      'mission_instruction' =>
        'داخوازیا خۆ تەمام بکە، داخوازا ئەرکان بکە، و پێرابوونان گەنگەژە بکە هەتا ب دووماهی دهێت.',
      'application_progress' => 'پێشڤەچوونا داخوازیێ',
      'volunteer_application' => 'داخوازیا خۆبەخشیێ',
      'submit_skills_availability' =>
        'بۆ دامەزراندنێ بێژە تو د شتێن چی یا کارامەیی و کاتێن خۆبەخشیێدا چۆن هاریکار دکەی.',
      _ => key,
    },
    'sorani' => switch (key) {
      'mission_instruction' =>
        'داواکارییەکەت تەواو بکە، داوای ئەرک بکە، و هەنگاو بە هەنگاو بەدواداچوون بکە هەتا کۆتایی هاتن.',
      'application_progress' => 'بەرەوپێشچوونی داواکاری',
      'volunteer_application' => 'داواکاری خۆبەخشی',
      'submit_skills_availability' =>
        'بۆ دامەزراوەکە ڕوون بکەرەوە چۆن دەتوانیت بە توانا و بەردەستبوونی خۆت یارمەتیدەر بیت.',
      _ => key,
    },
    'ar' => switch (key) {
      'mission_instruction' =>
        'أكمل طلبك، واطلب المهام، واتبع كل خطوة حتى الإتمام.',
      'application_progress' => 'تقدم الطلب',
      'volunteer_application' => 'طلب التطوع',
      'submit_skills_availability' =>
        'أخبر المؤسسة كيف يمكنك المساعدة من خلال مهاراتك ومدى توفرك.',
      _ => key,
    },
    _ => switch (key) {
      'mission_instruction' =>
        'Complete your application, request missions, and follow each step until completion.',
      'application_progress' => 'Application progress',
      'volunteer_application' => 'Volunteer application',
      'submit_skills_availability' =>
        'Submit your skills and availability to the institution.',
      _ => key,
    },
  };
}

String _volunteerApplicationUiText(String key) {
  final variant = AppLocaleService.contentVariant(Get.locale);
  return switch (variant) {
    'badini' => switch (key) {
      'choose_skills' => 'لێهاتیێن خۆبەخشیێ هەلبژێرە',
      'skill_search' =>
        'ل لێهاتیان بگەرە و ئەو لێهاتیێن هەڤتەریب دگەل ڤی خۆبەخشی هەلبژێرە.',
      'search_skills' => 'ل لێهاتیان بگەرە',
      'skills_helper' => 'ل بەرزترین جۆرێن لێهاتییا خۆبەخشیێ بگەڕێ و هەلبژێرە.',
      'other_skill' => 'لێهاتیەکا دی',
      'availability_hint' =>
        'ئەو رۆژ و دەمژمێران هەلبژێرە یێن کو خۆبەخش ب راستی دشێت تێدا هاریکار بیت. ئەڤە کارێ بەرپرسی گەلەک ب ساناهیتر لێ دکەت.',
      'any_time' => 'یا بەرهەڤە ل هەر دەمەکی',
      'choose_time' => 'دەمێ دەستپێکرن و ب دووماهی هاتنێ هەلبژێرە',
      'availability_note' => 'تێبینیا بەرهەڤبوونێ (ب دلێ تە)',
      'availability_note_hint' =>
        'تێبینیا ب دلێ تە وەک: ب تنێ ب رێکا ئۆنلاین، رۆژێن بێهنڤەدانێ یان پشتی دەوامێ.',
      'availability_summary' => 'کورتیا بەرهەڤبوونێ',
      'cv_details' => 'پێزانینێن CV یێ (ب دلێ تە)',
      'cv_link' => 'لینکێ CV یێ (ب دلێ تە)',
      'cv_helper' => 'لینکەکێ ب دلێ تە بۆ CV یا خۆبەخشی.',
      'upload_cv' => 'بارکرنا CV یێ (ب دلێ تە)',
      'cv_attach_hint' =>
        'فایلەکێ PDF یان Word بۆ CV یێ زێدە بکە ئەگەر هەبیت. ئەڤە ب دلێ تە یە.',
      'choose_file' => 'فایلێ CV یێ هەلبژێرە',
      'replace_file' => 'فایلێ CV یێ بگۆهڕە',
      'remove_file' => 'فایلێ CV یێ ژێبە',
      'no_cv_selected' => 'هێشتا هیچ فایلێ CV یێ نەهاتیە هەلبژارتن.',
      'cv_selected' => 'فایلێ CV یێ هاتە هەلبژارتن',
      'cv_formats' => 'PDF, DOC, DOCX',
      'cv_ready' => 'ئەڤ فایلە دگەل داخوازیا تە دهێتە ناردن.',
      'cv_pick_hint' => 'فایلێ CV یێ ژ ئامێرا خۆ هەلبژێرە.',
      _ => key,
    },
    'sorani' => switch (key) {
      'choose_skills' => 'لێهاتووییەکانی خۆبەخشی هەڵبژێرە',
      'skill_search' =>
        'بگەڕێ بۆ ئەو لێهاتووییانەی کە لەگەڵ ئەم خۆبەخشە دەگونجێن و دیارییان بکە.',
      'search_skills' => 'بگەڕێ بۆ لێهاتووییەکان',
      'skills_helper' =>
        'لە ناو گرنگترین جۆرەکانی لێهاتوویی خۆبەخشی بگەڕێ و هەڵیبژێرە.',
      'other_skill' => 'لێهاتووییەکی تر',
      'availability_hint' =>
        'ئەو ڕۆژ و کاتژمێرانە هەڵبژێرە کە خۆبەخشەکە دەتوانێت بە ڕاستی یارمەتیدەر بێت. ئەمە پێداچوونەوەی بەڕێوەبەر زۆر ئاسانتر دەکات.',
      'any_time' => 'لە هەر کاتێکدا ئامادەیە',
      'choose_time' => 'کاتی دەستپێکردن و کۆتایی هەڵبژێرە',
      'availability_note' => 'تێبینی ئامادەیی (ئارەزوومەندانە)',
      'availability_note_hint' =>
        'تێبینی ئارەزوومەندانە وەک: تەنها ئۆنلاین، کۆتایی هەفتەکان، یان دوای کار.',
      'availability_summary' => 'کورتیی ئامادەیی',
      'cv_details' => 'زانیارییەکانی CV (ئارەزوومەندانە)',
      'cv_link' => 'لینکی CV (ئارەزوومەندانە)',
      'cv_helper' => 'لینکێکی ئارەزوومەندانە بۆ CVی خۆبەخشەکە.',
      'upload_cv' => 'بارکردنی CV (ئارەزوومەندانە)',
      'cv_attach_hint' =>
        'فایلێکی PDF یان Word هاوپێچ بکە ئەگەر خۆبەخشەکە هەیبێت. ئەمە بە ئارەزوومەندانە دەمێنێتەوە.',
      'choose_file' => 'فایلی CV هەڵبژێرە',
      'replace_file' => 'فایلی CV بگۆڕە',
      'remove_file' => 'فایلەکە لاببە',
      'no_cv_selected' => 'هێشتا هیچ فایلێکی CV هەڵنەبژێردراوە.',
      'cv_selected' => 'فایلی CV هەڵبژێردرا',
      'cv_formats' => 'PDF, DOC, DOCX',
      'cv_ready' => 'ئەم فایلە لەگەڵ داواکارییەکەت دەنێردرێت.',
      'cv_pick_hint' => 'فایلی CV لە ئامێرەکەت هەڵبژێرە.',
      _ => key,
    },
    'ar' => switch (key) {
      'choose_skills' => 'اختر مهارات المتطوع',
      'skill_search' => 'ابحث واضغط على المهارات التي تتناسب مع هذا المتطوع.',
      'search_skills' => 'ابحث عن المهارات',
      'skills_helper' => 'ابحث واختر من أهم أنواع مهارات التطوع الشائعة.',
      'other_skill' => 'مهارة أخرى',
      'availability_hint' =>
        'اختر الأيام والساعات التي يمكن للمتطوع المساعدة فيها حقاً. هذا يجعل مراجعة المسؤول أبسط بكثير.',
      'any_time' => 'متاح في أي وقت',
      'choose_time' => 'اختر وقت البدء والانتهاء',
      'availability_note' => 'ملاحظة التوفر (اختياري)',
      'availability_note_hint' =>
        'ملاحظة اختيارية مثل: عبر الإنترنت فقط، يفضل عطلات نهاية الأسبوع، أو بعد العمل.',
      'availability_summary' => 'ملخص التوفر',
      'cv_details' => 'تفاصيل السيرة الذاتية الاختيارية',
      'cv_link' => 'رابط السيرة الذاتية (اختياري)',
      'cv_helper' => 'رابط اختياري للسيرة الذاتية للمتطوع.',
      'upload_cv' => 'رفع السيرة الذاتية (اختياري)',
      'cv_attach_hint' =>
        'أرفق سيرة ذاتية بصيغة PDF أو Word إذا كان لدى المتطوع واحدة. هذا يبقى اختيارياً.',
      'choose_file' => 'اختر ملف السيرة الذاتية',
      'replace_file' => 'استبدال الملف',
      'remove_file' => 'إزالة الملف',
      'no_cv_selected' => 'لم يتم اختيار ملف سيرة ذاتية بعد.',
      'cv_selected' => 'تم اختيار ملف السيرة الذاتية',
      'cv_formats' => 'PDF, DOC, DOCX',
      'cv_ready' => 'سيتم إرسال هذا الملف مع الطلب.',
      'cv_pick_hint' => 'اختر ملف السيرة الذاتية من جهازك.',
      _ => key,
    },
    _ => switch (key) {
      'choose_skills' => 'Choose volunteer skills',
      'skill_search' => 'Search and tap the skills that match this volunteer.',
      'search_skills' => 'Search skills',
      'skills_helper' =>
        'Search and choose from the top volunteer skill types.',
      'other_skill' => 'Other skill',
      'availability_hint' =>
        'Choose the days and hours the volunteer can really help. This makes admin review much simpler.',
      'any_time' => 'Available any time',
      'choose_time' => 'Choose start and end time',
      'availability_note' => 'Availability note (optional)',
      'availability_note_hint' =>
        'Optional note like online only, weekends preferred, or after work.',
      'availability_summary' => 'Availability summary',
      'cv_details' => 'Optional CV details',
      'cv_link' => 'CV link (optional)',
      'cv_helper' => 'Optional link to the volunteer CV.',
      'upload_cv' => 'Upload CV (optional)',
      'cv_attach_hint' =>
        'Attach a PDF or Word CV if the volunteer has one. This stays optional.',
      'choose_file' => 'Choose CV file',
      'replace_file' => 'Replace file',
      'remove_file' => 'Remove file',
      'no_cv_selected' => 'No CV file selected yet.',
      'cv_selected' => 'CV file selected',
      'cv_formats' => 'PDF, DOC, DOCX',
      'cv_ready' => 'This file will be sent with the application.',
      'cv_pick_hint' => 'Choose a CV file from your device.',
      _ => key,
    },
  };
}

String _localizedTimePeriod(TimeOfDay value) {
  final variant = AppLocaleService.contentVariant(Get.locale);
  final hour = value.hour;
  if (variant == 'badini') {
    if (hour < 12) return 'سپێدێ / بەیانی';
    if (hour < 17) return 'پشتی نیڤرۆ';
    if (hour < 21) return 'ئێڤاری';
    return 'شەڤ';
  }
  if (variant == 'sorani') {
    if (hour < 12) return 'بەیانی';
    if (hour < 17) return 'دوای نیوەڕۆ';
    if (hour < 21) return 'ئێوارە';
    return 'شەو';
  }
  return value.period == DayPeriod.am ? 'AM' : 'PM';
}
