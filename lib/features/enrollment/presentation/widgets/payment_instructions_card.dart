import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/utils/jalali.dart';
import '../../../../core/utils/launcher.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/ltr_text.dart';
import '../../../../shared/widgets/error_banner.dart';
import '../../../academy/domain/academy_settings.dart';
import '../../domain/enrollment.dart';
import '../../domain/telegram_message.dart';
import 'countdown.dart';

class PaymentInstructionsCard extends StatelessWidget {
  const PaymentInstructionsCard({
    super.key,
    required this.enrollment,
    required this.settings,
    required this.now,
    required this.onReport,
    this.onExpired,
  });

  final Enrollment enrollment;
  final AcademySettings settings;
  final DateTime Function() now;
  final VoidCallback onReport;
  final VoidCallback? onExpired;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = enrollment;
    final cardText = settings.isPaymentPlaceholder
        ? settings.bankCardNumber
        : Formatters.cardNumber(settings.bankCardNumber);
    final message = buildTelegramMessage(
      studentName: e.studentName,
      courseTitle: e.courseTitle,
      trackingCode: e.trackingCode,
    );

    Widget row(String label, Widget value, {Widget? trailing}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 110,
                child: Text(label, style: t.bodySmall),
              ),
              Expanded(
                child: Align(alignment: AlignmentDirectional.centerStart, child: value),
              ),
              if (trailing != null) trailing,
            ],
          ),
        );

    Widget copyButton(String text, String label) => IconButton(
          tooltip: 'کپی $label',
          icon: const Icon(Icons.copy_rounded, size: 20),
          onPressed: () => copyText(context, text, label: label),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('اطلاعات پرداخت', style: t.titleLarge),
            const SizedBox(height: 12),
            if (settings.isPaymentPlaceholder) ...[
              const InfoBanner(
                'اطلاعات حساب هنوز توسط آموزشگاه تنظیم نشده و مقادیر زیر نمونه است. تا اعلام شماره کارت واقعی واریز نکنید.',
                icon: Icons.warning_amber_rounded,
                color: AppColors.butter,
              ),
              const SizedBox(height: 8),
            ],
            row('دوره', Text(e.courseTitle, style: t.bodyMedium)),
            row('مبلغ', Text(Formatters.toman(e.price),
                style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700))),
            row('شماره کارت', LtrText(cardText, style: t.bodyLarge, selectable: true),
                trailing: copyButton(settings.bankCardNumber, 'شماره کارت')),
            row('به نام', Text(settings.cardholderName, style: t.bodyMedium)),
            row('کد پیگیری',
                LtrText(e.trackingCode,
                    style: t.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
                    selectable: true),
                trailing: copyButton(e.trackingCode, 'کد پیگیری')),
            row('آیدی تلگرام',
                LtrText(settings.telegramUsername, style: t.bodyMedium, selectable: true)),
            row(
              'مهلت پرداخت',
              Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(DateFormatters.dateTime(e.reservationExpiresAt),
                      style: t.bodyMedium),
                  Countdown(
                    until: e.reservationExpiresAt,
                    now: now,
                    onExpired: onExpired,
                    style: t.bodyMedium?.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppButton(
                  label: 'کپی پیام تلگرام',
                  icon: Icons.copy_all_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => copyText(context, message, label: 'پیام تلگرام'),
                ),
                AppButton(
                  label: 'باز کردن تلگرام',
                  icon: Icons.send_rounded,
                  variant: AppButtonVariant.secondary,
                  onPressed: () async {
                    final ok = await openTelegram(settings.telegramUsername,
                        message: message);
                    if (!ok && context.mounted) {
                      showAppSnack(context, 'باز کردن تلگرام ممکن نشد.');
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            AppButton(
              key: const Key('report-payment'),
              label: 'فیش را ارسال کردم',
              icon: Icons.check_rounded,
              expand: true,
              onPressed: onReport,
            ),
          ],
        ),
      ),
    );
  }
}
