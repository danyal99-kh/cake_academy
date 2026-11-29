import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/responsive/responsive.dart';
import '../../core/utils/launcher.dart';
import '../../core/widgets/brand_mark.dart';
import '../../core/widgets/ltr_text.dart';
import '../../features/academy/domain/academy_settings.dart';
import '../../features/academy/presentation/academy_providers.dart';

class SiteFooter extends ConsumerWidget {
  const SiteFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(academySettingsProvider).valueOrNull ?? AcademySettings.placeholder();
    final t = Theme.of(context).textTheme;
    final w = context.isMobile ? double.infinity : 280.0;
    final muted = t.bodyMedium?.copyWith(color: Colors.white70);

    Widget link(String label, String path) => Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            onPressed: () => context.go(path),
            style: TextButton.styleFrom(foregroundColor: Colors.white70),
            child: Text(label),
          ),
        );

    return Container(
      width: double.infinity,
      color: AppColors.charcoal,
      child: ContentContainer(
        verticalPadding: 48,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 48,
              runSpacing: 32,
              children: [
                SizedBox(
                  width: w,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Theme(
                        data: Theme.of(context).copyWith(
                          colorScheme: Theme.of(context)
                              .colorScheme
                              .copyWith(onSurface: Colors.white),
                        ),
                        child: const BrandMark(size: 22),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        settings.description,
                        style: muted,
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: w,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('دسترسی سریع',
                          style: t.titleMedium?.copyWith(color: Colors.white)),
                      link('دوره‌ها', AppRoutes.courses),
                      link('درباره آموزشگاه', AppRoutes.about),
                      link('تماس با ما', AppRoutes.contact),
                      link('ثبت‌نام', AppRoutes.register),
                    ],
                  ),
                ),
                SizedBox(
                  width: w,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ارتباط با ما',
                          style: t.titleMedium?.copyWith(color: Colors.white)),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => openTelegram(settings.telegramUsername),
                        style: TextButton.styleFrom(foregroundColor: Colors.white70),
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: LtrText(settings.telegramUsername),
                      ),
                      TextButton.icon(
                        onPressed: () => openPhone(settings.phone),
                        style: TextButton.styleFrom(foregroundColor: Colors.white70),
                        icon: const Icon(Icons.phone_rounded, size: 18),
                        label: LtrText(settings.phone),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            const Divider(color: Colors.white24),
            const SizedBox(height: 12),
            Text('© ${settings.name} - تمامی حقوق محفوظ است.',
                style: t.bodySmall?.copyWith(color: Colors.white60)),
          ],
        ),
      ),
    );
  }
}
