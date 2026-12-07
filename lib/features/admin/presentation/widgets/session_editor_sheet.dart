import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../shared/widgets/error_banner.dart';
import '../../../courses/domain/course.dart';
import '../../../courses/domain/course_session.dart';
import '../admin_providers.dart';
import 'jalali_date_field.dart';

class _MeetingDraft {
  _MeetingDraft(this.date, this.start, this.end);
  DateTime date;
  TimeOfDay start;
  TimeOfDay end;

  DateTime at(TimeOfDay t) => DateTime(date.year, date.month, date.day, t.hour, t.minute);
}

/// Bottom sheet to create/edit a session. Pops `true` after a successful save.
class SessionEditorSheet extends ConsumerStatefulWidget {
  const SessionEditorSheet({super.key, required this.courses, this.session});
  final List<Course> courses;
  final CourseSession? session;

  @override
  ConsumerState<SessionEditorSheet> createState() => _SessionEditorSheetState();
}

class _SessionEditorSheetState extends ConsumerState<SessionEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _capacity;
  late final TextEditingController _location;
  late String? _courseId;
  late DateTime _opensAt;
  late DateTime _closesAt;
  late DateTime _startDate;
  late DateTime _endDate;
  late bool _registrationOpen;
  final List<_MeetingDraft> _meetings = [];
  bool _saving = false;
  String? _error;

  bool get _isEdit => widget.session != null;

  CourseType? get _type => widget.courses
      .where((c) => c.id == _courseId)
      .map((c) => c.type)
      .firstOrNull;

  @override
  void initState() {
    super.initState();
    final s = widget.session;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _courseId = s?.courseId ?? (widget.courses.isEmpty ? null : widget.courses.first.id);
    _title = TextEditingController(text: s?.title ?? '');
    _capacity = TextEditingController(text: s == null ? '' : '${s.capacity}');
    _location = TextEditingController(text: s?.location ?? '');
    final start = DateTime(today.year, today.month, today.day + 14, 10);
    _opensAt = s?.registrationOpensAt ?? today;
    _closesAt = s?.registrationClosesAt ??
        DateTime(start.year, start.month, start.day - 1, 23, 59);
    _startDate = s?.startDate ?? start;
    _endDate = s?.endDate ?? DateTime(today.year, today.month, today.day + 70, 18);
    _registrationOpen = s?.registrationOpen ?? true;
    for (final m in s?.meetings ?? const <MeetingTime>[]) {
      _meetings.add(_MeetingDraft(
        DateTime(m.start.year, m.start.month, m.start.day),
        TimeOfDay.fromDateTime(m.start),
        TimeOfDay.fromDateTime(m.end),
      ));
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _capacity.dispose();
    _location.dispose();
    super.dispose();
  }

  void _addMeeting() {
    setState(() {
      if (_meetings.isEmpty) {
        _meetings.add(_MeetingDraft(
          DateTime(_startDate.year, _startDate.month, _startDate.day),
          const TimeOfDay(hour: 10, minute: 0),
          const TimeOfDay(hour: 13, minute: 0),
        ));
      } else {
        final last = _meetings.last;
        _meetings.add(_MeetingDraft(
          DateTime(last.date.year, last.date.month, last.date.day + 7),
          last.start,
          last.end,
        ));
      }
    });
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final courseId = _courseId;
    if (courseId == null) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final inPerson = _type == CourseType.inPerson;
      final meetings = inPerson
          ? ([
              for (final m in _meetings)
                MeetingTime(start: m.at(m.start), end: m.at(m.end)),
            ]..sort((a, b) => a.start.compareTo(b.start)))
          : <MeetingTime>[];
      final computed = meetings.isNotEmpty;
      final base = widget.session;
      final session = CourseSession(
        id: base?.id ?? '',
        courseId: courseId,
        title: _title.text.trim(),
        capacity: Formatters.parseInt(_capacity.text) ?? 0,
        reservedCount: base?.reservedCount ?? 0,
        registrationOpensAt: _opensAt,
        registrationClosesAt: _closesAt,
        startDate: computed ? meetings.first.start : _startDate,
        endDate: computed ? meetings.last.end : _endDate,
        location: inPerson && _location.text.trim().isNotEmpty ? _location.text.trim() : null,
        meetings: meetings,
        registrationOpen: _registrationOpen,
      );
      await ref.read(adminRepositoryProvider).saveSession(session);
      refreshAdminData(ref);
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'متأسفانه ذخیره گروه انجام نشد. لطفاً دوباره تلاش کنید.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const gap = SizedBox(height: 16);
    final inPerson = _type == CourseType.inPerson;
    final hasMeetings = inPerson && _meetings.isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_isEdit ? 'ویرایش گروه' : 'گروه جدید', style: t.headlineSmall),
              const SizedBox(height: 16),
              if (_error != null) ErrorBanner(_error!),
              InputDecorator(
                decoration: const InputDecoration(labelText: 'دوره'),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _courseId,
                    items: [
                      for (final c in widget.courses)
                        DropdownMenuItem(value: c.id, child: Text(c.title, overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setState(() => _courseId = v),
                  ),
                ),
              ),
              gap,
              TextFormField(
                key: const Key('session-title'),
                controller: _title,
                validator: (v) => Validators.required(v, 'عنوان گروه'),
                decoration: const InputDecoration(
                  labelText: 'عنوان گروه',
                  hintText: 'مثلاً: گروه صبح (شنبه‌ها)',
                ),
              ),
              gap,
              TextFormField(
                key: const Key('session-capacity'),
                controller: _capacity,
                validator: (v) => Validators.integer(v, 'ظرفیت'),
                keyboardType: TextInputType.number,
                textDirection: TextDirection.ltr,
                textAlign: TextAlign.left,
                decoration: const InputDecoration(labelText: 'ظرفیت (نفر)'),
              ),
              gap,
              JalaliDateField(
                label: 'شروع ثبت‌نام',
                value: _opensAt,
                onChanged: (v) => setState(() => _opensAt = v),
              ),
              gap,
              JalaliDateField(
                label: 'پایان ثبت‌نام',
                value: _closesAt,
                onChanged: (v) => setState(() => _closesAt = v),
              ),
              gap,
              if (!hasMeetings) ...[
                JalaliDateField(
                  label: 'تاریخ شروع دوره',
                  value: _startDate,
                  onChanged: (v) => setState(() => _startDate = v),
                ),
                gap,
                JalaliDateField(
                  label: 'تاریخ پایان دوره',
                  value: _endDate,
                  onChanged: (v) => setState(() => _endDate = v),
                ),
                gap,
              ] else ...[
                Text('تاریخ شروع و پایان دوره از روی جلسات محاسبه می‌شود.',
                    style: t.bodySmall),
                gap,
              ],
              if (inPerson) ...[
                TextFormField(
                  controller: _location,
                  validator: (v) => Validators.required(v, 'مکان برگزاری'),
                  decoration: const InputDecoration(labelText: 'مکان برگزاری'),
                ),
                gap,
                Text('جلسات', style: t.titleMedium),
                const SizedBox(height: 8),
                for (var i = 0; i < _meetings.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text('جلسه ${i + 1}', style: t.titleSmall)),
                                IconButton(
                                  tooltip: 'حذف جلسه ${i + 1}',
                                  icon: const Icon(Icons.delete_outline_rounded),
                                  onPressed: () => setState(() => _meetings.removeAt(i)),
                                ),
                              ],
                            ),
                            JalaliDateField(
                              label: 'تاریخ',
                              value: _meetings[i].date,
                              onChanged: (v) => setState(() => _meetings[i].date = v),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                TimeButton(
                                  label: 'شروع',
                                  value: _meetings[i].start,
                                  onChanged: (v) => setState(() => _meetings[i].start = v),
                                ),
                                TimeButton(
                                  label: 'پایان',
                                  value: _meetings[i].end,
                                  onChanged: (v) => setState(() => _meetings[i].end = v),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppButton(
                    key: const Key('add-meeting'),
                    label: 'افزودن جلسه',
                    icon: Icons.add_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: _addMeeting,
                  ),
                ),
                gap,
              ],
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('ثبت‌جان باز باشد'),
                  value: _registrationOpen,
                  onChanged: (v) => setState(() => _registrationOpen = v),
                ),
                const SizedBox(height: 12),
                AppButton(
                  key: const Key('session-save'),
                  label: _isEdit ? 'ذخیره تغییرات' : 'ساخت گروه',
                  expand: true,
                  isLoading: _saving,
                  onPressed: _save,
                ),
                const SizedBox(height: 8),
                AppButton(
                  label: 'انصراف',
                  variant: AppButtonVariant.ghost,
                  expand: true,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
