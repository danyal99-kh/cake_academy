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
import '../../courses/domain/course.dart';
import '../../enrollment/domain/enrollment.dart';
import '../../enrollment/presentation/widgets/enrollment_timeline.dart';
import '../../enrollment/presentation/widgets/status_chip.dart';
import 'admin_providers.dart';
import 'widgets/admin_shell.dart';

class AdminEnrollmentDetailPage extends ConsumerStatefulWidget {
  const AdminEnrollmentDetailPage({super.key, required this.enrollmentId});
  final String enrollmentId;

  @override
  ConsumerState<AdminEnrollmentDetailPage> createState() => _State();
}

class _State extends ConsumerState<AdminEnrollmentDetailPage> {
  bool _busy = false;

  Future<void> _approve(Enrollment e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأیید پرداخت'),
        content: Text(
          'پرداخت «${e.studentName}» برای دوره «${e.courseTitle}» تأیید شود؟ ثبت‌نام قطعی می‌شود و ظرفیت او حفظ خواهد شد.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(
            key: const Key('confirm-approve'),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأیید پرداخت'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(adminRepositoryProvider).approveEnrollment(e.id);
      refreshAdminData(ref);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 40),
          title: const Text('پرداخت تأیید شد'),
          content: Text(
            'ثبت‌نام ${e.studentName} قطعی شد.\n\n'
            'یادآوری: این هنرجو را به‌صورت دستی به کانال خصوصی تلگرام دوره اضافه کنید.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                copyText(ctx, e.studentMobile, label: 'شماره موبایل');
              },
              child: const Text('کپی شماره موبایل'),
            ),
            FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('متوجه شدم')),
          ],
        ),
      );
    } on AppFailure catch (err) {
      refreshAdminData(ref);
      if (mounted) showAppSnack(context, err.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reject(Enrollment e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رد پرداخت'),
        content: Text(
          'پرداخت «${e.studentName}» رد شود؟ رزرو لغو و ظرفیت آزاد می‌شود. این کار قابل بازگشت نیست.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(
            key: const Key('confirm-reject'),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('رد پرداخت'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(adminRepositoryProvider).rejectEnrollment(e.id);
      refreshAdminData(ref);
      if (mounted) showAppSnack(context, 'پرداخت رد شد و ظرفیت آزاد شد.');
    } on AppFailure catch (err) {
      refreshAdminData(ref);
      if (mounted) showAppSnack(context, err.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminEnrollmentProvider(widget.enrollmentId));
    void back() => context.go(AppRoutes.adminEnrollments);

    return AdminShell(
      current: AdminTab.enrollments,
      title: 'جزئیات ثبت‌نام',
      onBack: back,
      child: async.when(
        loading: () => const SizedBox(height: 300, child: LoadingView()),
        error: (err, _) => err is NotFoundFailure
            ? EmptyView(
                title: 'ثبت‌نام پیدا نشد',
                actionLabel: 'بازگشت به لیست',
                onAction: back,
              )
            : ErrorView(
                onRetry: () => ref.invalidate(adminEnrollmentProvider(widget.enrollmentId)),
              ),
        data: (e) => _Body(
          enrollment: e,
          busy: _busy,
          onApprove: () => _approve(e),
          onReject: () => _reject(e),
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.enrollment,
    required this.busy,
    required this.onApprove,
    required this.onReject,
  });

  final Enrollment enrollment;
  final bool busy;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = enrollment;
    final canReview = e.status == EnrollmentStatus.pendingReview;

    Widget row(String k, Widget v, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SizedBox(width: 110, child: Text(k, style: t.bodySmall)),
              Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: v)),
              if (trailing != null) trailing,
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(e.studentName, style: t.headlineMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          StatusChip(e.status),
          StatusChip(e.status, payment: true),
        ]),
        const SizedBox(height: 16),
        if (canReview)
          Card(
            color: AppColors.lavender.withValues(alpha: 0.4),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('این فیش منتظر بررسی شماست', style: t.titleMedium),
                  if (e.reviewExpiresAt != null)
                    Text('مهلت بررسی: ${DateFormatters.dateTime(e.reviewExpiresAt!)}',
                        style: t.bodySmall),
                  const SizedBox(height: 12),
                  AppButton(
                    key: const Key('approve-payment'),
                    label: 'تأیید پرداخت',
                    icon: Icons.check_rounded,
                    expand: true,
                    isLoading: busy,
                    onPressed: onApprove,
                  ),
                  const SizedBox(height: 8),
                  AppButton(
                    key: const Key('reject-payment'),
                    label: 'رد پرداخت',
                    icon: Icons.close_rounded,
                    variant: AppButtonVariant.secondary,
                    expand: true,
                    onPressed: busy ? null : onReject,
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                switch (e.status) {
                  EnrollmentStatus.pendingPayment =>
                    'هنوز فیشی اعلام نشده است. تا زمان اعلام هنرجو امکان تأیید وجود ندارد.',
                  EnrollmentStatus.confirmed => 'این ثبت‌نام تأیید و قطعی شده است.',
                  EnrollmentStatus.rejected => 'پرداخت این ثبت‌نام رد شده است.',
                  EnrollmentStatus.expired => 'مهلت این ثبت‌نام تمام شده و ظرفیت آزاد شده است.',
                  EnrollmentStatus.pendingReview => '',
                },
                style: t.bodyMedium,
              ),
            ),
          ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('اطلاعات هنرجو', style: t.titleLarge),
                row('موبایل', LtrText(e.studentMobile, style: t.bodyLarge, selectable: true),
                    trailing: IconButton(
                      tooltip: 'کپی شماره موبایل',
                      icon: const Icon(Icons.copy_rounded, size: 20),
                      onPressed: () => copyText(context, e.studentMobile, label: 'شماره موبایل'),
                    )),
                const SizedBox(height: 4),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  AppButton(
                    label: 'تلگرام هنرجو',
                    icon: Icons.send_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: () async {
                      final ok = await openTelegramByPhone(e.studentMobile);
                      if (!ok && context.mounted) {
                        showAppSnack(context, 'باز کردن تلگرام ممکن نشد.');
                      }
                    },
                  ),
                  AppButton(
                    label: 'تماس',
                    icon: Icons.phone_rounded,
                    variant: AppButtonVariant.secondary,
                    onPressed: () => openPhone(e.studentMobile),
                  ),
                ]),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('اطلاعات ثبت‌نام', style: t.titleLarge),
                row('دوره', Text(e.courseTitle, style: t.bodyMedium)),
                row('نوع', Text(e.courseType.label, style: t.bodyMedium)),
                row('گروه', Text(e.sessionTitle, style: t.bodyMedium)),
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
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تاریخچه', style: t.titleLarge),
                const SizedBox(height: 14),
                EnrollmentTimeline(events: e.events),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
