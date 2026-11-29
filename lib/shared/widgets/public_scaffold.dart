import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/responsive/responsive.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/brand_mark.dart';
import '../../features/authentication/presentation/auth_providers.dart';
import '../../app/router/auth_guard.dart' show homeFor;
import 'site_footer.dart';

const _navItems = <(String, String, IconData)>[
  ('خانه', AppRoutes.home, Icons.home_outlined),
  ('دوره‌ها', AppRoutes.courses, Icons.cake_outlined),
  ('درباره ما', AppRoutes.about, Icons.info_outline_rounded),
  ('تماس با ما', AppRoutes.contact, Icons.chat_bubble_outline_rounded),
];

/// Shell for all public pages: responsive header, drawer (mobile), footer.
class PublicScaffold extends StatelessWidget {
  const PublicScaffold({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const PublicHeader(),
      drawer: context.isDesktop ? null : const PublicDrawer(),
      body: SingleChildScrollView(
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
    );
  }
}

class PublicHeader extends ConsumerWidget implements PreferredSizeWidget {
  const PublicHeader({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(72);

  bool _active(String location, String path) =>
      path == AppRoutes.home ? location == '/' : location.startsWith(path);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desktop = context.isDesktop;
    final location = GoRouterState.of(context).uri.path;
    final user = ref.watch(currentUserProvider);

    return Material(
      color: AppColors.cream,
      child: Container(
        height: 72,
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: ContentContainer(
          child: Row(
            children: [
              if (!desktop)
                Builder(
                  builder: (ctx) => IconButton(
                    tooltip: 'منو',
                    icon: const Icon(Icons.menu_rounded),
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
                              backgroundColor: AppColors.pink.withValues(alpha: 0.28),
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
                      await ref.read(authControllerProvider.notifier).logout();
                    },
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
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
              Text(user.fullName, style: Theme.of(context).textTheme.titleMedium),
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
