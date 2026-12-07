import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failures.dart';
import '../../authentication/presentation/auth_providers.dart';
import '../domain/enrollment.dart';
import 'enrollment_providers.dart';

/// "فیش را فرستادیم": confirm, then move to PENDING_REVIEW.
/// This only reports the receipt; it never approves payment.
Future<void> reportPaymentFlow(
  BuildContext context,
  WidgetRef ref,
  Enrollment enrollment,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('تأیید ارسال فیش'),
      content: const Text(
        'آیا عکس فیش واریزی را همراه با کد پیگیری در تلگرام من فرستاده‌اید؟',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('هنوز نه'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('بله، فرستادم'),
        ),
      ],
    ),
  );
  if (ok != true || !context.mounted) return;

  final messenger = ScaffoldMessenger.of(context);
  final user = ref.read(currentUserProvider);
  if (user == null) return;
  try {
    await ref
        .read(studentRepositoryProvider)
        .reportPayment(user.id, enrollment.id);
    refreshEnrollmentData(ref);
    messenger.showSnackBar(const SnackBar(
      content: Text('ثبت شد. ثبت‌جان شما در انتظار بررسی من است.'),
    ));
  } on AppFailure catch (e) {
    refreshEnrollmentData(ref);
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('متأسفانه گزارش فیش پرداخت انجام نشد. لطفاً دوباره تلاش کنید.')),
    );
  }
}
