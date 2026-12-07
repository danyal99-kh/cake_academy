import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/page_section.dart';
import '../../enrollment/domain/enrollment.dart';
import '../../enrollment/presentation/enrollment_providers.dart';
import '../../enrollment/presentation/widgets/enrollment_card.dart';
import 'student_shell.dart';

class StudentEnrollmentsPage extends ConsumerStatefulWidget {
  const StudentEnrollmentsPage({super.key});

  @override
  ConsumerState<StudentEnrollmentsPage> createState() => _State();
}

class _State extends ConsumerState<StudentEnrollmentsPage> {
  EnrollmentStatus? _filter;

  /// Pull-to-refresh: fetch fresh enrollments.
  Future<void> _onRefresh() async {
    ref.invalidate(myEnrollmentsProvider);
    await ref.read(myEnrollmentsProvider.future);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final async = ref.watch(myEnrollmentsProvider);

    return StudentShell(
      current: StudentTab.enrollments,
      onRefresh: _onRefresh,
      child: PageSection(
        verticalPadding: 16,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text('ثبت‌جان‌های من', style: t.headlineMedium),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('همه'),
                  selected: _filter == null,
                  selectedColor: AppColors.pink.withValues(alpha: 0.5),
                  onSelected: (_) => setState(() => _filter = null),
                ),
                for (final s in EnrollmentStatus.values)
                  ChoiceChip(
                    label: Text(s.label),
                    selected: _filter == s,
                    selectedColor: AppColors.pink.withValues(alpha: 0.5),
                    onSelected: (_) => setState(() => _filter = s),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            async.when(
              loading: () => const SizedBox(height: 240, child: LoadingView()),
              error: (_, __) => ErrorView(
                onRetry: () => ref.invalidate(myEnrollmentsProvider),
              ),
              data: (all) {
                final list = _filter == null
                    ? all
                    : all.where((e) => e.status == _filter).toList();
                if (list.isEmpty) {
                  return EmptyView(
                    title: all.isEmpty
                        ? 'هنوز ثبت‌جان ندارید'
                        : 'ثبت‌جان با این وضعیت پیدا نشد',
                    message: all.isEmpty
                        ? 'دوره مورد نظرتان را انتخاب کنید و ثبت‌جان را شروع کنید.'
                        : null,
                    actionLabel: all.isEmpty ? 'مشاهده دوره‌ها' : null,
                    onAction: all.isEmpty ? () => context.go(AppRoutes.courses) : null,
                  );
                }
                return EnrollmentGrid(items: list);
              },
            ),
          ],
        ),
      ),
    );
  }
}
