import 'package:cake_academy/core/refresh/refreshable_scroll.dart';
import 'package:cake_academy/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/jalali.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/state_views.dart';
import '../domain/admin_models.dart';
import 'admin_providers.dart';
import 'widgets/admin_shell.dart';

class AdminDashboardPage extends ConsumerWidget {
  const AdminDashboardPage({super.key});

  /// Pull-to-refresh: fetch fresh dashboard data.
  Future<void> _onRefresh(WidgetRef ref) async {
    ref.invalidate(adminDashboardProvider);
    await ref.read(adminDashboardProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(adminDashboardProvider);
    return AdminShell(
      current: AdminTab.dashboard,
      title: 'داشبورد مدیریت',
      onRefresh: () => ref.reload(adminDashboardProvider),
      skeleton: (_) => const AdminDashboardSkeleton(),
      child: async.when(
        loading: () => const SizedBox(height: 300, child: LoadingView()),
        error: (_, __) =>
            ErrorView(onRetry: () => ref.invalidate(adminDashboardProvider)),
        data: (d) => _Body(data: d),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.data});
  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = data.stats;

    final tiles = <_Tile>[
      _Tile(
          'در انتظار بررسی',
          s.pendingReview,
          Icons.hourglass_top_rounded,
          AppColors.lavender,
          AppRoutes.adminEnrollmentsFiltered('pendingReview'),
          highlight: s.pendingReview > 0),
      _Tile(
          'در انتظار پرداخت',
          s.pendingPayment,
          Icons.payments_outlined,
          AppColors.butter,
          AppRoutes.adminEnrollmentsFiltered('pendingPayment')),
      _Tile(
          'ثبت‌جان‌های تاییدشده',
          s.confirmed,
          Icons.verified_outlined,
          const Color(0xFFCDE8D8),
          AppRoutes.adminEnrollmentsFiltered('confirmed')),
      _Tile('کل دوره‌ها', s.totalCourses, Icons.cake_outlined, AppColors.pink,
          AppRoutes.adminCourses),
      _Tile('دوره‌های منتشرشده', s.publishedCourses, Icons.public_rounded,
          AppColors.pink, AppRoutes.adminCourses),
      _Tile('گروه‌های فعال', s.activeSessions, Icons.event_available_outlined,
          AppColors.pink, AppRoutes.adminSessions),
      _Tile('کل هنرجویان', s.totalStudents, Icons.groups_2_outlined,
          AppColors.pink, AppRoutes.adminEnrollments),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (s.pendingReview > 0) ...[
          Card(
            color: AppColors.lavender.withValues(alpha: 0.5),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.notifications_active_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('${s.pendingReview} فیش منتظر بررسی من است.',
                        style: t.titleSmall),
                  ),
                  AppButton(
                    label: 'بررسی',
                    onPressed: () => context.go(
                        AppRoutes.adminEnrollmentsFiltered('pendingReview')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 760 ? 4 : 2;
          const gap = 12.0;
          final w = (c.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final tile in tiles) SizedBox(width: w, child: tile)
            ],
          );
        }),
        const SizedBox(height: 28),
        Text('آخرین فعالیت‌ها', style: t.headlineSmall),
        const SizedBox(height: 12),
        if (data.activity.isEmpty)
          const Card(
            child: EmptyView(
              title: 'هنوز فعالیتی ثبت نشده است',
              message:
                  'با ثبت‌جان هنرجویان، فعالیت‌ها اینجا نمایش داده می‌شود.',
            ),
          )
        else
          Card(
            child: Column(
              children: [
                for (var i = 0; i < data.activity.length; i++) ...[
                  _ActivityTile(item: data.activity[i]),
                  if (i != data.activity.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, this.icon, this.color, this.route,
      {this.highlight = false});
  final String label;
  final int value;
  final IconData icon;
  final Color color;
  final String route;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$label: $value',
      child: Material(
        color: color.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => context.go(route),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: highlight
                  ? Border.all(color: AppColors.charcoal, width: 1.5)
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, size: 22),
                const SizedBox(height: 8),
                Text('$value', style: t.headlineMedium),
                Text(label,
                    style: t.bodySmall?.copyWith(color: AppColors.charcoal)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.item});
  final ActivityItem item;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ListTile(
      onTap: () => context.go(AppRoutes.adminEnrollment(item.enrollmentId)),
      title: Text('${item.studentName} - ${item.courseTitle}',
          style: t.titleSmall),
      subtitle: Text('${item.message}\n${DateFormatters.dateTime(item.at)}',
          style: t.bodySmall),
      isThreeLine: true,
      trailing: const Icon(Icons.chevron_left_rounded),
    );
  }
}
