import 'package:cake_academy/core/refresh/refreshable_scroll.dart';
import 'package:cake_academy/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/info_chip.dart';
import '../../courses/domain/course.dart';
import '../../courses/domain/course_session.dart';
import '../domain/admin_models.dart';
import 'admin_providers.dart';
import 'widgets/admin_shell.dart';
import 'widgets/session_editor_sheet.dart';

class AdminSessionsPage extends ConsumerStatefulWidget {
  const AdminSessionsPage({super.key});

  @override
  ConsumerState<AdminSessionsPage> createState() => _State();
}

class _State extends ConsumerState<AdminSessionsPage> {
  String? _courseFilter;

  Future<void> _openEditor(List<Course> courses,
      {CourseSession? session}) async {
    final messenger = ScaffoldMessenger.of(context);
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => SessionEditorSheet(courses: courses, session: session),
    );
    if (saved == true) {
      messenger.showSnackBar(SnackBar(
        content:
            Text(session == null ? 'گروه ساخته شد.' : 'تغییرات گروه ذخیره شد.'),
      ));
    }
  }

  Future<void> _toggle(CourseSession s, bool open) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(adminRepositoryProvider).setRegistrationOpen(s.id, open);
      refreshAdminData(ref);
      messenger.showSnackBar(SnackBar(
        content: Text(
            open ? 'ثبت‌نام این گروه باز شد.' : 'ثبت‌نام این گروه بسته شد.'),
      ));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final sessionsAsync = ref.watch(adminSessionsProvider);
    final coursesAsync = ref.watch(adminCoursesProvider);
    final courses = coursesAsync.valueOrNull ?? const <AdminCourseItem>[];
    final editable = [
      for (final i in courses)
        if (!i.course.isArchived) i.course
    ];

    return AdminShell(
      current: AdminTab.sessions,
      title: 'مدیریت جلسات',
      onRefresh: () => reloadAll([
        () => ref.reload(adminSessionsProvider),
        () => ref.reload(adminCoursesProvider),
      ]),
      skeleton: (_) => const AdminListSkeleton(withFilters: false),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: editable.isEmpty ? null : () => _openEditor(editable),
        icon: const Icon(Icons.add_rounded),
        label: const Text('گروه جدید'),
      ),
      child: sessionsAsync.when(
        skipError: true,
        loading: () => const SizedBox(height: 300, child: LoadingView()),
        error: (_, __) =>
            ErrorView(onRetry: () => ref.invalidate(adminSessionsProvider)),
        data: (all) {
          final byId = {for (final i in courses) i.course.id: i.course};
          final list = _courseFilter == null
              ? all
              : all.where((s) => s.courseId == _courseFilter).toList();
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InputDecorator(
                decoration:
                    const InputDecoration(labelText: 'فیلتر بر اساس دوره'),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    isExpanded: true,
                    value: _courseFilter,
                    items: [
                      const DropdownMenuItem<String?>(
                          value: null, child: Text('همه دوره‌ها')),
                      for (final i in courses)
                        DropdownMenuItem<String?>(
                          value: i.course.id,
                          child: Text(i.course.title,
                              overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => _courseFilter = v),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (list.isEmpty)
                const EmptyView(
                  title: 'گروهی پیدا نشد',
                  message: 'با دکمه «گروه جدید» برای یک دوره گروه تعریف کنید.',
                )
              else
                for (final s in list)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _SessionTile(
                      session: s,
                      course: byId[s.courseId],
                      onEdit: () => _openEditor(editable, session: s),
                      onToggle: (v) => _toggle(s, v),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.session,
    required this.course,
    required this.onEdit,
    required this.onToggle,
  });

  final CourseSession session;
  final Course? course;
  final VoidCallback onEdit;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = session;
    final now = DateTime.now();
    final String status;
    final Color color;
    if (!s.registrationOpen) {
      status = 'ثبت‌نام بسته';
      color = const Color(0xFFE3DEE3);
    } else if (!s.isRegistrationWindowOpen(now)) {
      status = 'خارج از مهلت ثبت‌نام';
      color = const Color(0xFFE3DEE3);
    } else if (s.remaining == 0) {
      status = 'ظرفیت تکمیل';
      color = AppColors.butter;
    } else {
      status = 'ثبت‌نام باز';
      color = const Color(0xFFCDE8D8);
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(course?.title ?? 'دوره حذف‌شده', style: t.bodySmall),
            Text(s.title, style: t.titleMedium),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              InfoChip(label: status, color: color),
              if (course != null) InfoChip(label: course!.type.label),
              if (s.meetings.isNotEmpty)
                InfoChip(label: '${s.meetings.length} جلسه'),
            ]),
            const SizedBox(height: 10),
            Text('شروع: ${DateFormatters.weekdayDate(s.startDate)}',
                style: t.bodySmall),
            Text('پایان: ${DateFormatters.date(s.endDate)}',
                style: t.bodySmall),
            Text(
              'ثبت‌نام: ${DateFormatters.date(s.registrationOpensAt)} تا ${DateFormatters.date(s.registrationClosesAt)}',
              style: t.bodySmall,
            ),
            if (s.location != null)
              Text('مکان: ${s.location}', style: t.bodySmall),
            const SizedBox(height: 10),
            Semantics(
              label: 'ظرفیت ${s.reservedCount} از ${s.capacity}',
              child: LinearProgressIndicator(
                value: s.capacity == 0
                    ? 0
                    : (s.reservedCount / s.capacity).clamp(0, 1).toDouble(),
                minHeight: 8,
                borderRadius: BorderRadius.circular(8),
                color: AppColors.pink,
                backgroundColor: AppColors.border,
              ),
            ),
            const SizedBox(height: 4),
            Text('${s.reservedCount} از ${s.capacity} نفر', style: t.bodySmall),
            Row(
              children: [
                Text('ثبت‌نام باز', style: t.bodyMedium),
                Switch(value: s.registrationOpen, onChanged: onToggle),
                const Spacer(),
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('ویرایش'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
