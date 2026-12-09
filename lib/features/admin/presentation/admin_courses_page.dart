import 'package:cake_academy/core/refresh/refreshable_scroll.dart';
import 'package:cake_academy/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_image.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/info_chip.dart';
import '../domain/admin_models.dart';
import 'admin_providers.dart';
import 'widgets/admin_shell.dart';

enum _CourseFilter { all, published, draft, archived }

class AdminCoursesPage extends ConsumerStatefulWidget {
  const AdminCoursesPage({super.key});

  @override
  ConsumerState<AdminCoursesPage> createState() => _State();
}

class _State extends ConsumerState<AdminCoursesPage> {
  _CourseFilter _filter = _CourseFilter.all;

  static const _labels = {
    _CourseFilter.all: 'همه',
    _CourseFilter.published: 'منتشرشده',
    _CourseFilter.draft: 'پیش‌نویس',
    _CourseFilter.archived: 'آرشیو',
  };

  bool _match(AdminCourseItem i) {
    final c = i.course;
    return switch (_filter) {
      _CourseFilter.all => true,
      _CourseFilter.published => c.isPublished && !c.isArchived,
      _CourseFilter.draft => !c.isPublished && !c.isArchived,
      _CourseFilter.archived => c.isArchived,
    };
  }

  Future<void> _run(Future<void> Function() action, String success) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      refreshAdminData(ref);
      messenger.showSnackBar(SnackBar(content: Text(success)));
    } on AppFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  Future<void> _delete(AdminCourseItem i) async {
    final hasEnrollments = i.enrollmentCount > 0;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف دوره'),
        content: Text(
          hasEnrollments
              ? 'دوره «${i.course.title}» ${i.enrollmentCount} ثبت‌نام دارد. '
                  'آیا از حذف آن مطمئن هستید؟ '
                  'با حذف دوره، گروه‌ها و تمام ثبت‌نام‌های آن هم برای همیشه پاک می‌شود و قابل بازگشت نیست.'
              : 'دوره «${i.course.title}»'
                  '${i.sessionCount > 0 ? ' و ${i.sessionCount} گروه آن' : ''}'
                  ' برای همیشه حذف می‌شود. این کار قابل بازگشت نیست.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف')),
          FilledButton(
            key: const Key('confirm-delete-course'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(hasEnrollments ? 'بله، حذف کن' : 'حذف کن'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(
      () => ref
          .read(adminRepositoryProvider)
          .deleteCourse(i.course.id, force: hasEnrollments),
      'دوره حذف شد.',
    );
  }

  Future<void> _archive(AdminCourseItem i) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('آرشیو دوره'),
        content: Text(
          'دوره «${i.course.title}» از سایت پنهان می‌شود.'
          '${i.enrollmentCount > 0 ? ' سوابق ${i.enrollmentCount} ثبت‌نام آن حفظ می‌شود.' : ''}'
          ' دوره حذف نمی‌شود و هر زمان می‌توانید آن را از آرشیو خارج کنید.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('آرشیو کن')),
        ],
      ),
    );
    if (ok != true) return;
    await _run(
      () => ref
          .read(adminRepositoryProvider)
          .setCourseArchived(i.course.id, true),
      'دوره آرشیو شد.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminCoursesProvider);

    Future<void> _onRefresh() async {
      ref.invalidate(adminCoursesProvider);
      await ref.read(adminCoursesProvider.future);
    }

    return AdminShell(
      current: AdminTab.courses,
      title: 'مدیریت دوره‌ها',
      onRefresh: () => ref.reload(adminCoursesProvider),
      skeleton: (_) => const AdminListSkeleton(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.go(AppRoutes.adminCourseCreate),
        icon: const Icon(Icons.add_rounded),
        label: const Text('دوره جدید'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in _CourseFilter.values)
                ChoiceChip(
                  label: Text(_labels[f]!),
                  selected: _filter == f,
                  selectedColor: AppColors.pink.withValues(alpha: 0.5),
                  onSelected: (_) => setState(() => _filter = f),
                ),
            ],
          ),
          const SizedBox(height: 16),
          async.when(
            loading: () => const SizedBox(height: 260, child: LoadingView()),
            error: (_, __) =>
                ErrorView(onRetry: () => ref.invalidate(adminCoursesProvider)),
            data: (all) {
              final list = all.where(_match).toList();
              if (list.isEmpty) {
                return EmptyView(
                  title: all.isEmpty
                      ? 'هنوز دوره‌ای ندارید'
                      : 'دوره‌ای در این دسته نیست',
                  actionLabel: all.isEmpty ? 'ساخت اولین دوره' : null,
                  onAction: all.isEmpty
                      ? () => context.go(AppRoutes.adminCourseCreate)
                      : null,
                );
              }
              return Column(
                children: [
                  for (final item in list)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _CourseTile(
                        item: item,
                        onEdit: () => context
                            .go(AppRoutes.adminCourseEdit(item.course.id)),
                        onTogglePublish: (v) => _run(
                          () => ref
                              .read(adminRepositoryProvider)
                              .setCoursePublished(item.course.id, v),
                          v ? 'دوره منتشر شد.' : 'دوره از حالت انتشار خارج شد.',
                        ),
                        onArchive: () => _archive(item),
                        onDelete: () => _delete(item),
                        onRestore: () => _run(
                          () => ref
                              .read(adminRepositoryProvider)
                              .setCourseArchived(item.course.id, false),
                          'دوره از آرشیو خارج شد (پیش‌نویس).',
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CourseTile extends StatelessWidget {
  const _CourseTile({
    required this.item,
    required this.onDelete,
    required this.onEdit,
    required this.onTogglePublish,
    required this.onArchive,
    required this.onRestore,
  });

  final AdminCourseItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<bool> onTogglePublish;
  final VoidCallback onArchive;
  final VoidCallback onRestore;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = item.course;
    final statusLabel =
        c.isArchived ? 'آرشیو' : (c.isPublished ? 'منتشرشده' : 'پیش‌نویس');
    final statusColor = c.isArchived
        ? const Color(0xFFE3DEE3)
        : (c.isPublished ? const Color(0xFFCDE8D8) : AppColors.butter);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onEdit,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 96,
                    height: 60,
                    child: AppImage(c.coverImage,
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.title,
                            style: t.titleMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 6),
                        Wrap(spacing: 6, runSpacing: 6, children: [
                          InfoChip(label: statusLabel, color: statusColor),
                          InfoChip(label: c.type.label),
                          InfoChip(label: c.level.label),
                        ]),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${Formatters.toman(c.price)}  |  ${item.sessionCount} گروه  |  ${item.enrollmentCount} ثبت‌نام',
                style: t.bodySmall,
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  if (!c.isArchived) ...[
                    Text('انتشار', style: t.bodyMedium),
                    Switch(value: c.isPublished, onChanged: onTogglePublish),
                  ],
                  const Spacer(),
                  TextButton.icon(
                    onPressed: onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('ویرایش'),
                  ),
                  if (c.isArchived)
                    TextButton.icon(
                      onPressed: onRestore,
                      icon: const Icon(Icons.unarchive_outlined, size: 18),
                      label: const Text('خروج از آرشیو'),
                    )
                  else
                    IconButton(
                      tooltip: 'آرشیو دوره',
                      icon: const Icon(Icons.archive_outlined),
                      onPressed: onArchive,
                    ),
                  IconButton(
                    tooltip: 'حذف دوره',
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.error),
                    onPressed: onDelete,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
