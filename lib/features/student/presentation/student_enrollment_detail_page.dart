import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/errors/failures.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/utils/launcher.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/ltr_text.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/error_banner.dart';
import '../../../shared/widgets/page_section.dart';
import '../../academy/domain/academy_settings.dart';
import '../../academy/presentation/academy_providers.dart';
import '../../courses/domain/course.dart';
import '../../enrollment/domain/enrollment.dart';
import '../../enrollment/presentation/enrollment_actions.dart';
import '../../enrollment/presentation/enrollment_providers.dart';
import '../../enrollment/presentation/widgets/enrollment_timeline.dart';
import '../../enrollment/presentation/widgets/payment_instructions_card.dart';
import '../../enrollment/presentation/widgets/status_chip.dart';
import 'student_shell.dart';

class StudentEnrollmentDetailPage extends ConsumerWidget {
  const StudentEnrollmentDetailPage({super.key, required this.enrollmentId});
  final String enrollmentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(enrollmentProvider(enrollmentId));
    final settingsAsync = ref.watch(academySettingsProvider);
    final t = Theme.of(context).textTheme;

    return StudentShell(
      current: StudentTab.enrollments,
      child: PageSection(
        verticalPadding: 16,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: async.when(
              loading: () => const SizedBox(height: 300, child: LoadingView()),
              error: (e, _) => e is NotFoundFailure
                  ? EmptyView(
                      icon: Icons.search_off_rounded,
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
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      label: 'بازگشت به ثبت‌نام‌ها',
                      icon: Icons.arrow_forward_rounded,
                      variant: AppButtonVariant.ghost,
                      onPressed: () => context.go(AppRoutes.studentEnrollments),
                    ),
                  ),
                  Text(e.courseTitle, style: t.headlineMedium),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    StatusChip(e.status),
                    StatusChip(e.status, payment: true),
                  ]),
                  const SizedBox(height: 20),
                  _StatusBlock(
                    enrollment: e,
                    settingsAsync: settingsAsync,
                    onReport: () => reportPaymentFlow(context, ref, e),
                  ),
                  const SizedBox(height: 20),
                  _InfoCard(enrollment: e),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('روند ثبت‌نام', style: t.titleLarge),
                          const SizedBox(height: 14),
                          EnrollmentTimeline(events: e.events),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: AppButton(
                      label: 'پیام به من در تلگرام',
                      icon: Icons.send_rounded,
                      variant: AppButtonVariant.secondary,
                      onPressed: settingsAsync.valueOrNull == null
                          ? null
                          : () async {
                              final ok = await openTelegram(
                                settingsAsync.value!.telegramUsername,
                              );
                              if (!ok && context.mounted) {
                                showAppSnack(context, 'متأسفانه باز کردن تلگرام ممکن نشد. لطفاً برنامه تلگرام را باز کنید.');
                              }
                            },
                    ),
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

class _StatusBlock extends StatelessWidget {
  const _StatusBlock({
    required this.enrollment,
    required this.settingsAsync,
    required this.onReport,
  });

  final Enrollment enrollment;
  final AsyncValue<AcademySettings> settingsAsync;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = enrollment;

    switch (e.status) {
      case EnrollmentStatus.pendingPayment:
        return settingsAsync.when(
          loading: () => const SizedBox(height: 120, child: LoadingView()),
          error: (_, __) => const ErrorBanner('دریافت اطلاعات پرداخت ممکن نشد.'),
          data: (s) => PaymentInstructionsCard(
            enrollment: e,
            settings: s,
            onReport: onReport,
          ),
        );
      case EnrollmentStatus.pendingReview:
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('در انتظار بررسی آموزشگاه', style: t.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'فیش شما ثبت شد. ظرفیت برای شما نگه داشته شده و بعد از بررسی، نتیجه همین‌جا نمایش داده می‌شود.',
                  style: t.bodyMedium,
                ),
                
              ],
            ),
          ),
        );
      case EnrollmentStatus.confirmed:
        return Card(
          color: const Color(0xFFCDE8D8).withValues(alpha: 0.5),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.success),
                  const SizedBox(width: 8),
                  Text('ثبت‌نام شما قطعی شد', style: t.titleLarge),
                ]),
                const SizedBox(height: 8),
                Text(
                  e.courseType == CourseType.online
                      ? 'من شما را به کانال خصوصی تلگرام دوره اضافه می‌کنم. اگر پیامی دریافت نکردید، در تلگرام به من پیام بدهید.'
                      : 'منتظر شروع کلاس در تاریخ اعلام‌شده باشید. برای هر سوالی در تلگرام به من پیام بدهید.',
                  style: t.bodyMedium,
                ),
              ],
            ),
          ),
        );
      case EnrollmentStatus.rejected:
      case EnrollmentStatus.expired:
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.status == EnrollmentStatus.rejected
                      ? 'پرداخت شما تایید نشد'
                      : 'مهلت ثبت‌جان تمام شد',
                  style: t.titleLarge,
                ),
                const SizedBox(height: 8),
                Text('رزرو لغو و ظرفیت آزاد شده است. در صورت تمایل دوباره ثبت‌جان کنید.',
                    style: t.bodyMedium),
                const SizedBox(height: 12),
                AppButton(
                  label: 'ثبت‌نام مجدد',
                  onPressed: () => context.go(AppRoutes.courseDetails(e.courseSlug)),
                ),
              ],
            ),
          ),
        );
    }
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.enrollment});
  final Enrollment enrollment;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = enrollment;

    Widget row(String k, Widget v, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(width: 120, child: Text(k, style: t.bodySmall)),
              Expanded(
                child: Align(alignment: AlignmentDirectional.centerStart, child: v),
              ),
              if (trailing != null) trailing,
            ],
          ),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('اطلاعات دوره و گروه', style: t.titleLarge),
            const SizedBox(height: 8),
            row('دوره', Text(e.courseTitle, style: t.bodyMedium)),
            row('نوع دوره', Text(e.courseType.label, style: t.bodyMedium)),
            row('گروه انتخابی', Text(e.sessionTitle, style: t.bodyMedium)),
            row('شروع', Text(DateFormatters.weekdayDate(e.sessionStart), style: t.bodyMedium)),
            if (e.courseType == CourseType.inPerson && e.sessionLocation != null)
              row('مکان', Text(e.sessionLocation!, style: t.bodyMedium)),
            row('مبلغ', Text(Formatters.toman(e.price), style: t.bodyMedium)),
            row(
              'کد پیگیری',
              LtrText(e.trackingCode,
                  style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                  selectable: true),
              trailing: IconButton(
                tooltip: 'کپی کد پیگیری',
                icon: const Icon(Icons.copy_rounded, size: 20),
                onPressed: () => copyText(context, e.trackingCode, label: 'کد پیگیری'),
              ),
            ),
            row('تاریخ ثبت‌نام', Text(DateFormatters.dateTime(e.createdAt), style: t.bodyMedium)),
          ],
        ),
      ),
    );
  }
}
