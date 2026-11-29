import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/failures.dart';
import '../../../core/mock/mock_providers.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/page_section.dart';
import '../../../shared/widgets/public_scaffold.dart';
import '../../academy/presentation/academy_providers.dart';
import '../domain/enrollment.dart';
import 'enrollment_actions.dart';
import 'enrollment_providers.dart';
import 'widgets/payment_instructions_card.dart';
import 'widgets/status_chip.dart';

class EnrollmentSuccessPage extends ConsumerWidget {
  const EnrollmentSuccessPage({super.key, required this.enrollmentId});
  final String enrollmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enrollmentAsync = ref.watch(enrollmentProvider(enrollmentId));
    final settingsAsync = ref.watch(academySettingsProvider);
    final clock = ref.watch(clockProvider);
    final t = Theme.of(context).textTheme;

    return PublicScaffold(
      child: PageSection(
        verticalPadding: 40,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: enrollmentAsync.when(
              loading: () => const SizedBox(height: 360, child: LoadingView()),
              error: (e, _) => e is NotFoundFailure
                  ? EmptyView(
                      title: 'ثبت‌نام پیدا نشد',
                      actionLabel: 'ثبت‌نام‌های من',
                      onAction: () => context.go(AppRoutes.studentEnrollments),
                    )
                  : ErrorView(
                      onRetry: () => ref.invalidate(enrollmentProvider(enrollmentId)),
                    ),
              data: (e) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.check_circle_rounded,
                      size: 56, color: AppColors.success),
                  const SizedBox(height: 12),
                  Semantics(
                    header: true,
                    child: Text(
                      'درخواست ثبت‌نام شما با موفقیت ثبت شد',
                      style: t.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'برای تکمیل ثبت‌نام، مبلغ دوره را به شماره کارت اعلام‌شده واریز کنید و تصویر فیش واریزی را همراه با کد پیگیری خود به آیدی تلگرام آموزشگاه ارسال کنید.',
                    style: t.bodyLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  if (e.status == EnrollmentStatus.pendingPayment)
                    settingsAsync.when(
                      loading: () => const SizedBox(height: 120, child: LoadingView()),
                      error: (_, __) => ErrorView(
                        onRetry: () => ref.invalidate(academySettingsProvider),
                      ),
                      data: (settings) => PaymentInstructionsCard(
                        enrollment: e,
                        settings: settings,
                        now: clock,
                        onReport: () => reportPaymentFlow(context, ref, e),
                        onExpired: () => refreshEnrollmentData(ref),
                      ),
                    )
                  else
                    _StatusSummary(enrollment: e),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      AppButton(
                        label: 'جزئیات ثبت‌نام',
                        variant: AppButtonVariant.secondary,
                        onPressed: () =>
                            context.go(AppRoutes.studentEnrollment(e.id)),
                      ),
                      AppButton(
                        label: 'ثبت‌نام‌های من',
                        variant: AppButtonVariant.ghost,
                        onPressed: () => context.go(AppRoutes.studentEnrollments),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusSummary extends StatelessWidget {
  const _StatusSummary({required this.enrollment});
  final Enrollment enrollment;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = enrollment;
    final text = switch (e.status) {
      EnrollmentStatus.pendingReview =>
        'ارسال فیش شما ثبت شد و در انتظار بررسی آموزشگاه است.${e.reviewExpiresAt == null ? '' : ' مهلت بررسی تا ${DateFormatters.dateTime(e.reviewExpiresAt!)}'}',
      EnrollmentStatus.confirmed => 'پرداخت شما تأیید شد و ثبت‌نام قطعی است.',
      EnrollmentStatus.rejected => 'پرداخت شما تأیید نشد و رزرو لغو شد.',
      EnrollmentStatus.expired => 'مهلت این ثبت‌نام تمام شد و رزرو لغو شد.',
      EnrollmentStatus.pendingPayment => '',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusChip(e.status),
            const SizedBox(height: 12),
            Text(text, style: t.bodyLarge),
            if (e.status == EnrollmentStatus.expired ||
                e.status == EnrollmentStatus.rejected) ...[
              const SizedBox(height: 12),
              const ErrorBanner('برای ثبت‌نام دوباره، به صفحه دوره بروید.'),
            ],
          ],
        ),
      ),
    );
  }
}
