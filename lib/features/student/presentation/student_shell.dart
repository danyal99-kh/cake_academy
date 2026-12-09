import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/widgets/skeleton.dart';
import '../../../shared/widgets/public_scaffold.dart';

enum StudentTab {
  dashboard('داشبورد', AppRoutes.studentDashboard, Icons.dashboard_outlined),
  enrollments('ثبت‌نام‌های من', AppRoutes.studentEnrollments,
      Icons.receipt_long_outlined),
  profile('پروفایل', AppRoutes.studentProfile, Icons.person_outline_rounded);

  const StudentTab(this.label, this.route, this.icon);
  final String label;
  final String route;
  final IconData icon;
}

/// Page frame for the student area: site header + tab bar + content.
class StudentShell extends StatelessWidget {
  const StudentShell({
    super.key,
    required this.current,
    required this.child,
    this.onRefresh,
    this.skeleton,
  });

  final StudentTab current;
  final Widget child;

  /// null => بدون Pull-to-Refresh (مثلاً صفحه پروفایل).
  final Future<void> Function()? onRefresh;
  final WidgetBuilder? skeleton;

  @override
  Widget build(BuildContext context) {
    final tabs = ContentContainer(
      verticalPadding: 16,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final tab in StudentTab.values)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  avatar: Icon(tab.icon, size: 18),
                  label: Text(tab.label),
                  selected: tab == current,
                  selectedColor: AppColors.pink.withValues(alpha: 0.5),
                  onSelected: (_) => context.go(tab.route),
                ),
              ),
          ],
        ),
      ),
    );

    // تب‌ها هم هنگام Loading به Skeleton تبدیل می‌شوند (جابه‌جایی چیدمان نداریم).
    const tabsSkeleton = ContentContainer(
      verticalPadding: 16,
      child: Row(
        children: const [
          Bone(width: 100, height: 40, radius: 10),
          SizedBox(width: 8),
          Bone(width: 130, height: 40, radius: 10),
          SizedBox(width: 8),
          Bone(width: 90, height: 40, radius: 10),
        ],
      ),
    );

    return PublicScaffold(
      onRefresh: onRefresh,
      skeleton: skeleton == null
          ? null
          : (ctx) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [tabsSkeleton, skeleton!(ctx)],
              ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [tabs, child],
      ),
    );
  }
}
