import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/jalali.dart';
import '../../domain/enrollment.dart';
import 'status_chip.dart';

class EnrollmentTimeline extends StatelessWidget {
  const EnrollmentTimeline({super.key, required this.events});
  final List<EnrollmentEvent> events;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      children: [
        for (var i = 0; i < events.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 24,
                  child: Column(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        margin: const EdgeInsets.only(top: 5),
                        decoration: BoxDecoration(
                          color: events[i].status == null
                              ? AppColors.muted
                              : statusColor(events[i].status!),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.charcoal, width: 1.5),
                        ),
                      ),
                      if (i != events.length - 1)
                        Expanded(
                          child: Container(width: 2, color: AppColors.border),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(events[i].message, style: t.bodyMedium),
                        Text(DateFormatters.dateTime(events[i].at), style: t.bodySmall),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
