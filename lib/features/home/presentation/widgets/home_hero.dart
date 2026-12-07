import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/fade_in.dart';
import '../../../../shared/widgets/info_chip.dart';
import '../../../academy/presentation/academy_providers.dart';

class HomeHero extends ConsumerWidget {
  const HomeHero({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heroImage = ref.watch(academySettingsOrDefaultProvider).heroImage;
    final desktop = context.isDesktop;
    final t = Theme.of(context).textTheme;

    final text = FadeIn(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const InfoChip(
            label: 'کیک سروه - آموزشگاه کیک و شیرینی‌پزی',
            icon: Icons.cake_outlined,
            color: AppColors.butter,
          ),
          const SizedBox(height: 20),
          Semantics(
            header: true,
            child: Text(
              'سلام! من سروه هستم و می‌خواهم با هم کیک بپزیم.',
              style: desktop ? t.displayMedium : t.headlineLarge,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'در اینجا هنر کیک‌پزی و تزئین کیک را اصولی یاد می‌گیرید. خلاقیت خود را با من به یک مهارت واقعی تبدیل کنید.',
            style: t.bodyLarge?.copyWith(
              color: AppColors.charcoal.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(height: 28),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              AppButton(
                label: 'مشاهده دوره‌ها',
                icon: Icons.arrow_forward_rounded,
                onPressed: () => context.go(AppRoutes.courses),
              ),
              AppButton(
                label: 'درباره من',
                variant: AppButtonVariant.secondary,
                onPressed: () => context.go(AppRoutes.about),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _Highlight(Icons.place_outlined, 'کلاس‌های حضوری'),
              _Highlight(Icons.play_circle_outline_rounded, 'دوره‌های آنلاین'),
              _Highlight(Icons.send_outlined, 'پشتیبانی در تلگرام'),
            ],
          ),
        ],
      ),
    );

    final image = FadeIn(
      child: Stack(
        children: [
          AspectRatio(
            aspectRatio: 4 / 3,
            child: AppImage(
              heroImage,
              semanticLabel: 'کیک تزئین‌شده',
              borderRadius: BorderRadius.circular(32),
            ),
          ),
          PositionedDirectional(
            bottom: 16,
            start: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.auto_awesome_rounded,
                      size: 18, color: AppColors.charcoal),
                  const SizedBox(width: 8),
                  Text('آموزش اصولی و عملی', style: t.labelLarge),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return SizedBox(
      width: double.infinity,
      child: Stack(
        children: [
          PositionedDirectional(
            top: -90,
            end: -90,
            child: _Blob(300, AppColors.pink.withValues(alpha: 0.35)),
          ),
          PositionedDirectional(
            bottom: -70,
            start: -70,
            child: _Blob(220, AppColors.lavender.withValues(alpha: 0.5)),
          ),
          ContentContainer(
            verticalPadding: desktop ? 72 : 36,
            child: desktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(flex: 6, child: text),
                      const SizedBox(width: 56),
                      Expanded(flex: 5, child: image),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [text, const SizedBox(height: 32), image],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob(this.size, this.color);
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      );
}

class _Highlight extends StatelessWidget {
  const _Highlight(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ],
      );
}
