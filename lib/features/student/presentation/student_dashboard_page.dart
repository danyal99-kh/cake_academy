import 'package:cake_academy/core/refresh/refreshable_scroll.dart';
import 'package:cake_academy/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/launcher.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/ltr_text.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/page_section.dart';
import '../../academy/presentation/academy_providers.dart';
import '../../authentication/presentation/auth_providers.dart';
import '../../enrollment/domain/enrollment.dart';
import '../../enrollment/presentation/enrollment_providers.dart';
import '../../enrollment/presentation/widgets/enrollment_card.dart';
import 'student_shell.dart';

class StudentDashboardPage extends ConsumerWidget {
  const StudentDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final async = ref.watch(myEnrollmentsProvider);
    final t = Theme.of(context).textTheme;

    return StudentShell(
      current: StudentTab.dashboard,
      onRefresh: () => reloadAll([
        () => ref.reload(myEnrollmentsProvider),
        () => ref.reload(academySettingsProvider),
      ]),
      skeleton: (_) => const StudentDashboardSkeleton(),
      child: PageSection(
        verticalPadding: 16,
        child: user == null
            ? const LoadingView()
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text('سلام، ${user.firstName} عزیز، خوش آمدید!',
                        style: t.headlineMedium),
                  ),
                  const SizedBox(height: 4),
                  Text('وضعیت ثبت‌جان‌های خود را از اینجا دنبال کنید.',
                      style: t.bodyLarge),
                  const SizedBox(height: 20),
                  _ProfileCard(
                    name: user.fullName,
                    mobile: user.mobile,
                    onEdit: () => context.go(AppRoutes.studentProfile),
                  ),
                  const SizedBox(height: 24),
                  async.when(
                    skipError: true,
                    loading: () =>
                        const SizedBox(height: 200, child: LoadingView()),
                    error: (_, __) => ErrorView(
                      onRetry: () => ref.invalidate(myEnrollmentsProvider),
                    ),
                    data: (all) => _Content(enrollments: all),
                  ),
                  const SizedBox(height: 28),
                  const _QuickActions(),
                ],
              ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard(
      {required this.name, required this.mobile, required this.onEdit});
  final String name;
  final String mobile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: AppColors.pink.withValues(alpha: 0.5),
              child:
                  const Icon(Icons.person_rounded, color: AppColors.charcoal),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: t.titleMedium),
                  LtrText(mobile, style: t.bodyMedium),
                ],
              ),
            ),
            AppButton(
              label: 'ویرایش',
              variant: AppButtonVariant.ghost,
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.enrollments});
  final List<Enrollment> enrollments;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    List<Enrollment> by(Set<EnrollmentStatus> s) =>
        enrollments.where((e) => s.contains(e.status)).toList();

    final pendingPayment = by({EnrollmentStatus.pendingPayment});
    final underReview = by({EnrollmentStatus.pendingReview});
    final confirmed = by({EnrollmentStatus.confirmed});
    final active =
        by({EnrollmentStatus.pendingPayment, EnrollmentStatus.pendingReview});
    final history = by({EnrollmentStatus.rejected, EnrollmentStatus.expired});

    if (enrollments.isEmpty) {
      return Card(
        child: EmptyView(
          title: 'هنوز ثبت‌جان نکرده‌اید',
          message:
              'از میان دوره‌های حضوری و آنلاین، دوره مناسب خود را انتخاب کنید.',
          actionLabel: 'مشاهده دوره‌ها',
          onAction: () => context.go(AppRoutes.courses),
        ),
      );
    }

    Widget stat(String label, int n, Color color) => Container(
          width: 170,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$n', style: t.headlineMedium),
              Text(label, style: t.bodyMedium),
            ],
          ),
        );

    Widget section(String title, List<Enrollment> list, String emptyText) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: t.headlineSmall),
            const SizedBox(height: 12),
            if (list.isEmpty)
              Text(emptyText, style: t.bodyMedium)
            else
              EnrollmentGrid(items: list),
            const SizedBox(height: 28),
          ],
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            stat('در انتظار پرداخت', pendingPayment.length, AppColors.butter),
            stat('در انتظار بررسی', underReview.length, AppColors.lavender),
            stat('ثبت‌جان‌های تاییدشده', confirmed.length,
                const Color(0xFFCDE8D8)),
          ],
        ),
        const SizedBox(height: 28),
        section('ثبت‌جان‌های فعال', active, 'ثبت‌جان فعالی ندارید.'),
        section(
            'ثبت‌جان‌های تاییدشده', confirmed, 'هنوز ثبت‌جان قطعی‌ای ندارید.'),
        section('تاریخچه', history.take(4).toList(), 'تاریخچه‌ای وجود ندارد.'),
        if (history.length > 4)
          AppButton(
            label: 'همه ثبت‌نام‌ها',
            variant: AppButtonVariant.secondary,
            onPressed: () => context.go(AppRoutes.studentEnrollments),
          ),
      ],
    );
  }
}

class _QuickActions extends ConsumerWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final settings = ref.watch(academySettingsProvider).valueOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('دسترسی سریع', style: t.headlineSmall),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            AppButton(
              label: 'مشاهده دوره‌ها',
              icon: Icons.cake_outlined,
              onPressed: () => context.go(AppRoutes.courses),
            ),
            AppButton(
              label: 'ثبت‌نام‌های من',
              icon: Icons.receipt_long_outlined,
              variant: AppButtonVariant.secondary,
              onPressed: () => context.go(AppRoutes.studentEnrollments),
            ),
            AppButton(
              label: 'پیام در تلگرام',
              icon: Icons.send_rounded,
              variant: AppButtonVariant.secondary,
              onPressed: settings == null
                  ? null
                  : () async {
                      final ok = await openTelegram(settings.telegramUsername);
                      if (!ok && context.mounted) {
                        showAppSnack(context,
                            'متأسفانه باز کردن تلگرام ممکن نشد. لطفاً برنامه تلگرام را باز کنید.');
                      }
                    },
            ),
          ],
        ),
      ],
    );
  }
}
