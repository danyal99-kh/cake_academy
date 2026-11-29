import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/responsive/responsive.dart';
import '../../../shared/widgets/public_scaffold.dart';

enum StudentTab {
  dashboard('داشبورد', AppRoutes.studentDashboard, Icons.dashboard_outlined),
  enrollments('ثبت‌نام‌های من', AppRoutes.studentEnrollments, Icons.receipt_long_outlined),
  profile('پروفایل', AppRoutes.studentProfile, Icons.person_outline_rounded);

  const StudentTab(this.label, this.route, this.icon);
  final String label;
  final String route;
  final IconData icon;
}

/// Page frame for the student area: site header + tab bar + content.
class StudentShell extends StatelessWidget {
  const StudentShell({super.key, required this.current, required this.child});
  final StudentTab current;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PublicScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ContentContainer(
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
          ),
          child,
        ],
      ),
    );
  }
}
