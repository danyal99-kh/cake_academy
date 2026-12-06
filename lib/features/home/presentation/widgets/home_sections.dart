import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/constants/academy_info.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_image.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../shared/widgets/page_section.dart';
import '../../../../shared/widgets/section_heading.dart';
import '../../../academy/presentation/academy_providers.dart';
import '../../../courses/domain/course.dart';
import '../../../courses/presentation/providers/course_providers.dart';
import '../../../courses/presentation/widgets/course_card.dart';
import '../../data/home_content.dart';

/// Lays out [children] in equal-width columns that wrap on small screens.
class _ResponsiveWrap extends StatelessWidget {
  const _ResponsiveWrap({required this.children, this.maxColumns = 4});
  final List<Widget> children;
  final int maxColumns;
  final double gap = 20;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      var cols = w >= 960 ? maxColumns : (w >= 560 ? 2 : 1);
      if (cols > maxColumns) cols = maxColumns;
      final itemW = (w - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final ch in children) SizedBox(width: itemW, child: ch)
        ],
      );
    });
  }
}

class IntroSection extends ConsumerWidget {
  const IntroSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final desktop = context.isDesktop;

    final image = AspectRatio(
      aspectRatio: 4 / 3,
      child: AppImage(
        ref.watch(academySettingsOrDefaultProvider).aboutImage,
        semanticLabel: 'فضای آموزشگاه',
        borderRadius: BorderRadius.circular(28),
      ),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(
          eyebrow: 'درباره ${AcademyInfo.name}',
          title: 'جایی که شیرینی‌پزی جدی گرفته می‌شود',
        ),
        const SizedBox(height: 16),
        Text(
          'ما معتقدیم کیک خوب از اصول درست شروع می‌شود. در آموزشگاه ما هر مهارت، از پخت تا تزئین، با توضیح دلیل هر مرحله و تمرین عملی یاد داده می‌شود تا فقط تقلید نکنید، بلکه بتوانید خودتان طراحی کنید.',
          style: t.bodyLarge,
        ),
        const SizedBox(height: 20),
        const Wrap(
          spacing: 24,
          runSpacing: 8,
          children: [
            _Tick('کلاس‌های حضوری با ظرفیت محدود'),
            _Tick('دوره‌های آنلاین ضبط‌شده'),
            _Tick('پشتیبانی در کانال تلگرام'),
          ],
        ),
        const SizedBox(height: 24),
        AppButton(
          label: 'بیشتر بدانید',
          variant: AppButtonVariant.secondary,
          onPressed: () => context.go(AppRoutes.about),
        ),
      ],
    );

    return PageSection(
      child: desktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: image),
                const SizedBox(width: 56),
                Expanded(child: text),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [text, const SizedBox(height: 28), image],
            ),
    );
  }
}

class _Tick extends StatelessWidget {
  const _Tick(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle_rounded,
              size: 20, color: AppColors.success),
          const SizedBox(width: 8),
          Flexible(child: Text(label)),
        ],
      );
}

class FeaturedCoursesSection extends ConsumerWidget {
  const FeaturedCoursesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(courseOverviewsProvider);

    return PageSection(
      background: AppColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            runSpacing: 12,
            spacing: 16,
            children: [
              const SectionHeading(
                eyebrow: 'دوره‌های منتخب',
                title: 'از همین‌جا شروع کنید',
              ),
              AppButton(
                label: 'همه دوره‌ها',
                variant: AppButtonVariant.ghost,
                icon: Icons.arrow_forward_rounded,
                onPressed: () => context.go(AppRoutes.courses),
              ),
            ],
          ),
          const SizedBox(height: 32),
          async.when(
            loading: () => const SizedBox(height: 240, child: LoadingView()),
            error: (e, _) => ErrorView(
              onRetry: () => ref.invalidate(courseOverviewsProvider),
            ),
            data: (all) {
              final sorted = [...all]..sort(
                  (a, b) => b.course.createdAt.compareTo(a.course.createdAt));
              final items = sorted.take(3).toList();
              if (items.isEmpty) {
                return const EmptyView(
                  title: 'هنوز دوره‌ای منتشر نشده است',
                  message: 'به‌زودی دوره‌های جدید اضافه می‌شود.',
                );
              }
              return CourseGrid(items: items);
            },
          ),
        ],
      ),
    );
  }
}

class CategoriesSection extends StatelessWidget {
  const CategoriesSection({super.key});

  static const _icons = {
    CourseCategory.baking: Icons.bakery_dining_outlined,
    CourseCategory.decoration: Icons.brush_outlined,
    CourseCategory.fondant: Icons.draw_outlined,
    CourseCategory.dessert: Icons.icecream_outlined,
  };
  static const _colors = [
    AppColors.pink,
    AppColors.butter,
    AppColors.lavender,
    AppColors.pink
  ];

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const cats = CourseCategory.values;
    return PageSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            eyebrow: 'دسته‌بندی دوره‌ها',
            title: 'کدام مهارت را می‌خواهید یاد بگیرید؟',
          ),
          const SizedBox(height: 28),
          _ResponsiveWrap(
            children: [
              for (var i = 0; i < cats.length; i++)
                Material(
                  color: _colors[i].withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () =>
                        context.go(AppRoutes.coursesByCategory(cats[i].name)),
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(_icons[cats[i]], size: 32),
                          const SizedBox(height: 16),
                          Text(cats[i].label, style: t.titleLarge),
                          const SizedBox(height: 6),
                          Text(cats[i].description, style: t.bodyMedium),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class WhyUsSection extends StatelessWidget {
  const WhyUsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PageSection(
      background: AppColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            eyebrow: 'چرا ${AcademyInfo.name}؟',
            title: 'یادگیری که به مهارت واقعی ختم شود',
          ),
          const SizedBox(height: 28),
          _ResponsiveWrap(
            children: [
              for (final f in HomeContent.whyUs)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Icon(f.icon),
                    ),
                    const SizedBox(height: 14),
                    Text(f.title, style: t.titleMedium),
                    const SizedBox(height: 6),
                    Text(f.text, style: t.bodyMedium),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class InstructorSection extends ConsumerWidget {
  const InstructorSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final desktop = context.isDesktop;

    final image = AspectRatio(
      aspectRatio: 4 / 5,
      child: AppImage(
        ref.watch(academySettingsOrDefaultProvider).instructorImage,
        semanticLabel: 'مربی آموزشگاه',
        borderRadius: BorderRadius.circular(28),
      ),
    );
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(
            eyebrow: 'مربی', title: AcademyInfo.instructorName),
        const SizedBox(height: 16),
        // TODO: replace with the real instructor biography.
        Text(
          'مربی آموزشگاه، آموزش را با تمرین عملی و توضیح دلیل هر مرحله پیش می‌برد تا هنرجو بتواند مستقل کار کند. متن معرفی کامل مربی را از بخش تنظیمات یا مستقیم در کد جایگزین کنید.',
          style: t.bodyLarge,
        ),
        const SizedBox(height: 24),
        AppButton(
          label: 'ارتباط با مربی',
          variant: AppButtonVariant.secondary,
          onPressed: () => context.go(AppRoutes.contact),
        ),
      ],
    );

    return PageSection(
      background: AppColors.lavender.withValues(alpha: 0.3),
      child: desktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(flex: 5, child: text),
                const SizedBox(width: 56),
                SizedBox(width: 380, child: image),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [image, const SizedBox(height: 28), text],
            ),
    );
  }
}

class ProcessSection extends StatelessWidget {
  const ProcessSection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PageSection(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            eyebrow: 'مسیر یادگیری',
            title: 'ثبت‌نام در چهار قدم ساده',
          ),
          const SizedBox(height: 28),
          _ResponsiveWrap(
            children: [
              for (var i = 0; i < HomeContent.process.length; i++)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.butter,
                      child: Text('${i + 1}', style: t.titleMedium),
                    ),
                    const SizedBox(height: 14),
                    Text(HomeContent.process[i].title, style: t.titleMedium),
                    const SizedBox(height: 6),
                    Text(HomeContent.process[i].text, style: t.bodyMedium),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class TestimonialsSection extends StatelessWidget {
  const TestimonialsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PageSection(
      background: AppColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeading(
            eyebrow: 'تجربه هنرجویان',
            title: 'آن‌ها چه می‌گویند',
          ),
          const SizedBox(height: 28),
          _ResponsiveWrap(
            maxColumns: 3,
            children: [
              for (final x in HomeContent.testimonials)
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.format_quote_rounded,
                          size: 32, color: AppColors.pink),
                      const SizedBox(height: 8),
                      Text(x.quote, style: t.bodyMedium),
                      const SizedBox(height: 16),
                      Text(x.name, style: t.titleSmall),
                      Text(x.course, style: t.bodySmall),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class RegisterCtaSection extends StatelessWidget {
  const RegisterCtaSection({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PageSection(
      child: Container(
        padding: EdgeInsets.all(context.isMobile ? 28 : 48),
        decoration: BoxDecoration(
          color: AppColors.charcoal,
          borderRadius: BorderRadius.circular(32),
        ),
        child: Column(
          children: [
            Text(
              'آماده‌اید اولین کیک حرفه‌ای‌تان را بپزید؟',
              style: (context.isMobile ? t.headlineSmall : t.headlineLarge)
                  ?.copyWith(color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              'همین حالا ثبت‌نام کنید و ظرفیت دوره مورد نظرتان را رزرو کنید.',
              style: t.bodyLarge?.copyWith(color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: [
                AppButton(
                  label: 'ثبت‌نام در آموزشگاه',
                  onPressed: () => context.go(AppRoutes.register),
                ),
                FilledButton(
                  onPressed: () => context.go(AppRoutes.courses),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.charcoal,
                  ),
                  child: const Text('دیدن دوره‌ها'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
