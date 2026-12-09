import 'package:cake_academy/core/responsive/responsive.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../shared/widgets/info_chip.dart';
import '../../domain/course.dart';
import '../../domain/course_overview.dart';

Color availabilityColor(EnrollmentAvailability a) => switch (a) {
      EnrollmentAvailability.open => const Color(0xFFCDE8D8),
      EnrollmentAvailability.full => AppColors.butter,
      EnrollmentAvailability.closed => const Color(0xFFE3DEE3),
    };

class CourseCard extends StatelessWidget {
  const CourseCard({super.key, required this.overview});
  final CourseOverview overview;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = overview.course;
    final now = DateTime.now();
    final availability = overview.availability(now);
    final mobile = context.isMobile;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(AppRoutes.courseDetails(c.slug)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              // موبایل: تصویر کم‌ارتفاع‌تر (حدود ۴۰٪ کوچک‌تر از قبل)
              aspectRatio: mobile ? 2.2 : 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  AppImage(c.coverImage, semanticLabel: c.title),
                  PositionedDirectional(
                    top: mobile ? 8 : 12,
                    start: mobile ? 8 : 12,
                    child: InfoChip(
                      label: c.type.label,
                      icon: c.type == CourseType.online
                          ? Icons.play_circle_outline_rounded
                          : Icons.place_outlined,
                      color: c.type == CourseType.online
                          ? AppColors.lavender
                          : AppColors.butter,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.all(mobile ? 12 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(c.category.label, style: t.bodySmall),
                  SizedBox(height: mobile ? 2 : 4),
                  Text(c.title,
                      style: mobile
                          ? t.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700, height: 1.5)
                          : t.titleLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  SizedBox(height: mobile ? 4 : 8),
                  Text(c.summary,
                      style: mobile
                          ? t.bodyMedium?.copyWith(fontSize: 13.5, height: 1.65)
                          : t.bodyMedium,
                      maxLines: mobile ? 2 : 3,
                      overflow: TextOverflow.ellipsis),
                  SizedBox(height: mobile ? 10 : 14),
                  Wrap(
                    spacing: mobile ? 6 : 8,
                    runSpacing: mobile ? 6 : 8,
                    children: [
                      InfoChip(
                          label: c.level.label,
                          icon: Icons.signal_cellular_alt_rounded),
                      InfoChip(
                        label: availability == EnrollmentAvailability.open
                            ? 'ظرفیت باقی‌مانده: ${overview.remainingCapacity(now)}'
                            : availability.label,
                        color: availabilityColor(availability),
                      ),
                    ],
                  ),
                  Divider(height: mobile ? 20 : 28),
                  Row(
                    children: [
                      Expanded(
                        child: Text(Formatters.toman(c.price),
                            style: t.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: mobile ? 15 : null)),
                      ),
                      Text('مشاهده جزئیات',
                          style: mobile
                              ? t.labelLarge?.copyWith(fontSize: 13.5)
                              : t.labelLarge),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded, size: mobile ? 16 : 18),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Responsive 1/2/3 column grid.
class CourseGrid extends StatelessWidget {
  const CourseGrid({super.key, required this.items});
  final List<CourseOverview> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final cols = width >= 900 ? 3 : (width >= 560 ? 2 : 1);
        final gap = context.isMobile ? 14.0 : 24.0;
        final itemWidth = (width - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final o in items)
              SizedBox(width: itemWidth, child: CourseCard(overview: o)),
          ],
        );
      },
    );
  }
}
