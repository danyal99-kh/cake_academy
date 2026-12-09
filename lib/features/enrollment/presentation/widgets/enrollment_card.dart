import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/utils/jalali.dart';
import '../../../../core/widgets/ltr_text.dart';
import '../../../../shared/widgets/info_chip.dart';
import '../../../courses/domain/course.dart';
import '../../domain/enrollment.dart';
import 'status_chip.dart';

class EnrollmentCard extends StatelessWidget {
  const EnrollmentCard({super.key, required this.enrollment});
  final Enrollment enrollment;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final e = enrollment;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => context.go(AppRoutes.studentEnrollment(e.id)),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: Text(e.courseTitle, style: t.titleMedium)),
                  const Icon(Icons.chevron_left_rounded),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InfoChip(
                    label: e.courseType.label,
                    icon: e.courseType == CourseType.online
                        ? Icons.play_circle_outline_rounded
                        : Icons.place_outlined,
                  ),
                  StatusChip(e.status),
                  StatusChip(e.status, payment: true),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text('کد پیگیری: ', style: t.bodySmall),
                  LtrText(e.trackingCode,
                      style: t.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 4),
              Text('تاریخ ثبت‌نام: ${DateFormatters.dateTime(e.createdAt)}', style: t.bodySmall),
              Text('گروه: ${e.sessionTitle}', style: t.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Lays enrollment cards out in 1 or 2 columns.
class EnrollmentGrid extends StatelessWidget {
  const EnrollmentGrid({super.key, required this.items});
  final List<Enrollment> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final cols = c.maxWidth >= 800 ? 2 : 1;
      const gap = 16.0;
      final w = (c.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final e in items)
            SizedBox(width: w, child: EnrollmentCard(enrollment: e)),
        ],
      );
    });
  }
}
