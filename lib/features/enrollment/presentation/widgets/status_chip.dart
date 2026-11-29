import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../shared/widgets/info_chip.dart';
import '../../domain/enrollment.dart';

Color statusColor(EnrollmentStatus s) => switch (s) {
      EnrollmentStatus.pendingPayment => AppColors.butter,
      EnrollmentStatus.pendingReview => AppColors.lavender,
      EnrollmentStatus.confirmed => const Color(0xFFCDE8D8),
      EnrollmentStatus.rejected => const Color(0xFFF3C6C3),
      EnrollmentStatus.expired => const Color(0xFFE3DEE3),
    };

class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key, this.payment = false});
  final EnrollmentStatus status;

  /// Show the payment label instead of the enrollment label.
  final bool payment;

  @override
  Widget build(BuildContext context) => InfoChip(
        label: payment ? 'پرداخت: ${status.paymentLabel}' : status.label,
        color: statusColor(status),
      );
}
