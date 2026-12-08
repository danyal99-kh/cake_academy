import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:ui' show ImageFilter;
import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/responsive/responsive.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/brand_mark.dart';
import '../../features/authentication/presentation/auth_providers.dart';
import '../../app/router/auth_guard.dart' show homeFor;
import 'site_footer.dart';
import '../../core/widgets/pull_to_refresh.dart';
import '../../features/academy/presentation/academy_providers.dart';
import '../../features/courses/presentation/providers/course_providers.dart';
import '../../features/enrollment/presentation/enrollment_providers.dart';

const _navItems = <(String, String, IconData)>[
  ('خانه', AppRoutes.home, Icons.home_outlined),
  ('دوره‌ها', AppRoutes.courses, Icons.cake_outlined),
  ('درباره من', AppRoutes.about, Icons.info_outline_rounded),
  ('تماس با من', AppRoutes.contact, Icons.chat_bubble_outline_rounded),
];

/// Shell for all public pages: responsive header, drawer (mobile), footer.
/// If [onRefresh] is provided, the body is wrapped in a [RefreshIndicator]
/// so users can pull-to-refresh on mobile. Desktop scrolling is unaffected.
class PublicScaffold extends ConsumerWidget {
  const PublicScaffold({super.key, required this.child});
  final Widget child;

  Future<void> _safe(Future<void> f) async {
    try {
      await f;
    } catch (_) {}
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(courseOverviewsProvider);
    ref.invalidate(courseOverviewProvider);
    ref.invalidate(academySettingsProvider);
    ref.invalidate(myEnrollmentsProvider);
    ref.invalidate(enrollmentProvider);
    await Future.wait([
      _safe(ref.read(courseOverviewsProvider.future)),
      _safe(ref.read(academySettingsProvider.future)),
    ]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PullToRefresh(
      onRefresh: () => _refresh(ref),
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: const PublicHeader(),
        drawer: context.isDesktop ? null : const PublicDrawer(),
        body: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.only(top: PublicHeader.height),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.sizeOf(context).height * 0.6,
                ),
                child: child,
              ),
              const SiteFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

class PublicHeader extends ConsumerWidget implements PreferredSizeWidget {
  const PublicHeader({super.key});

  static const double barHeight = 64;
  static const double outerPadding = 12; // فاصله از بالا و کنار
  static const double height = barHeight + outerPadding * 2;
  static const double radius = 32;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  bool _active(String location, String path) =>
      path == AppRoutes.home ? location == '/' : location.startsWith(path);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desktop = context.isDesktop;
    final location = GoRouterState.of(context).uri.path;
    final user = ref.watch(currentUserProvider);
    final shape = BorderRadius.circular(radius);

    return Material(
        type: MaterialType.transparency, // برای InkWell دکمه‌ها لازم است
        child: ContentContainer(
          verticalPadding:
              outerPadding, // از لبه‌ها فاصله دارد (کنارها هم با pageGutter)
          child: DecoratedBox(
            // سایه بیرون از clip باشد تا بریده نشود
            decoration: BoxDecoration(
              borderRadius: shape,
              boxShadow: [
                BoxShadow(
                  color: AppColors.charcoal.withValues(alpha: 0.10),
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: shape,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                  height: barHeight,
                  padding: const EdgeInsetsDirectional.only(start: 16, end: 12),
                  decoration: BoxDecoration(
                    borderRadius: shape,
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [
                        Colors.white.withValues(alpha: 0.16),
                        Colors.white.withValues(alpha: 0.04),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.35),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      if (!desktop)
                        Builder(
                          builder: (ctx) => IconButton(
                            tooltip: 'منو',
                            icon: const Icon(Icons.menu_rounded),
                            style: IconButton.styleFrom(
                              minimumSize: const Size(44, 44),
                              padding: EdgeInsets.zero,
                              shape: const CircleBorder(),
                            ),
                            onPressed: () => Scaffold.of(ctx).openDrawer(),
                          ),
                        ),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => context.go(AppRoutes.home),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: BrandMark(size: desktop ? 24 : 20),
                        ),
                      ),
                      if (desktop) ...[
                        const SizedBox(width: 24),
                        for (final item in _navItems)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 4),
                            child: TextButton(
                              onPressed: () => context.go(item.$2),
                              style: _active(location, item.$2)
                                  ? TextButton.styleFrom(
                                      backgroundColor: AppColors.pink
                                          .withValues(alpha: 0.28),
                                    )
                                  : null,
                              child: Text(item.$1),
                            ),
                          ),
                      ],
                      const Spacer(),
                      if (user == null) ...[
                        AppButton(
                          label: 'ورود',
                          variant: AppButtonVariant.ghost,
                          onPressed: () => context.go(AppRoutes.login),
                        ),
                        if (desktop) ...[
                          const SizedBox(width: 8),
                          AppButton(
                            label: 'ثبت‌نام',
                            onPressed: () => context.go(AppRoutes.register),
                          ),
                        ],
                      ] else ...[
                        AppButton(
                          label: user.isAdmin ? 'پنل مدیریت' : 'حساب من',
                          icon: user.isAdmin
                              ? Icons.dashboard_outlined
                              : Icons.person_outline_rounded,
                          onPressed: () => context.go(homeFor(user.role)),
                        ),
                        if (desktop) ...[
                          const SizedBox(width: 8),
                          AppButton(
                            label: 'خروج',
                            variant: AppButtonVariant.ghost,
                            onPressed: () async {
                              context.go(AppRoutes.home);
                              await ref
                                  .read(authControllerProvider.notifier)
                                  .logout();
                            },
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ));
  }
}

class PublicDrawer extends ConsumerWidget {
  const PublicDrawer({super.key});

  void _go(BuildContext context, String path) {
    Navigator.of(context).pop();
    context.go(path);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    return Drawer(
      backgroundColor: AppColors.cream,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: BrandMark(size: 22),
            ),
            const SizedBox(height: 24),
            for (final item in _navItems)
              ListTile(
                leading: Icon(item.$3),
                title: Text(item.$1),
                onTap: () => _go(context, item.$2),
              ),
            const Divider(height: 32),
            if (user == null) ...[
              AppButton(
                label: 'ورود',
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => _go(context, AppRoutes.login),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'ثبت‌نام',
                expand: true,
                onPressed: () => _go(context, AppRoutes.register),
              ),
            ] else ...[
              Text(user.fullName,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              AppButton(
                label: user.isAdmin ? 'پنل مدیریت' : 'حساب من',
                expand: true,
                onPressed: () => _go(context, homeFor(user.role)),
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'خروج از حساب',
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () async {
                  _go(context, AppRoutes.home);
                  await ref.read(authControllerProvider.notifier).logout();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
