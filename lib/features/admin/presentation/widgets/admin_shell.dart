import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/refresh/refreshable_scroll.dart';
import '../../../authentication/presentation/auth_providers.dart';

enum AdminTab {
  dashboard('داشبورد', Icons.dashboard_outlined, Icons.dashboard_rounded,
      AppRoutes.adminDashboard),
  courses('دوره‌ها', Icons.cake_outlined, Icons.cake_rounded,
      AppRoutes.adminCourses),
  sessions('جلسات', Icons.event_outlined, Icons.event_rounded,
      AppRoutes.adminSessions),
  enrollments('ثبت‌نام‌ها', Icons.receipt_long_outlined,
      Icons.receipt_long_rounded, AppRoutes.adminEnrollments),
  settings('تنظیمات', Icons.settings_outlined, Icons.settings_rounded,
      AppRoutes.adminSettings);

  const AdminTab(this.label, this.icon, this.selectedIcon, this.route);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final String route;
}

/// Mobile-first admin frame: bottom NavigationBar on phones, NavigationRail
/// from 840px up. Content scrolls and is centered with a max width.
class AdminShell extends ConsumerWidget {
  const AdminShell({
    super.key,
    required this.current,
    required this.title,
    required this.child,
    this.floatingActionButton,
    this.onBack,
    this.onRefresh,
    this.skeleton,
  });

  final AdminTab current;
  final String title;
  final Widget child;
  final Widget? floatingActionButton;

  /// When set, shows a back arrow (used by detail/form pages).
  final VoidCallback? onBack;

  /// null => بدون Pull-to-Refresh.
  final Future<void> Function()? onRefresh;
  final WidgetBuilder? skeleton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final index = AdminTab.values.indexOf(current);

    void select(int i) => context.go(AdminTab.values[i].route);

    final body = RefreshableScroll(
      onRefresh: onRefresh,
      // Skeleton هم داخل همان ستون حداکثر ۱۰۰۰ پیکسلی قرار می‌گیرد.
      skeleton: skeleton == null
          ? null
          : (ctx) => Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: skeleton!(ctx),
                ),
              ),
      padding: EdgeInsets.fromLTRB(
          16, 16, 16, floatingActionButton == null ? 24 : 96),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: child,
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: onBack == null
            ? null
            : IconButton(
                tooltip: 'بازگشت',
                icon: const Icon(Icons.arrow_forward_rounded),
                onPressed: onBack,
              ),
        automaticallyImplyLeading: false,
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'مشاهده سایت',
            icon: const Icon(Icons.public_rounded),
            onPressed: () => context.go(AppRoutes.home),
          ),
          IconButton(
            tooltip: 'خروج از حساب',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              context.go(AppRoutes.home);
              await ref.read(authControllerProvider.notifier).logout();
            },
          ),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: index,
                  onDestinationSelected: select,
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: AppColors.cream,
                  destinations: [
                    for (final t in AdminTab.values)
                      NavigationRailDestination(
                        icon: Icon(t.icon),
                        selectedIcon: Icon(t.selectedIcon),
                        label: Text(t.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: index,
              onDestinationSelected: select,
              backgroundColor: AppColors.white,
              indicatorColor: AppColors.pink.withValues(alpha: 0.5),
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                for (final t in AdminTab.values)
                  NavigationDestination(
                    icon: Icon(t.icon),
                    selectedIcon: Icon(t.selectedIcon),
                    label: t.label,
                  ),
              ],
            ),
      floatingActionButton: floatingActionButton,
    );
  }
}
