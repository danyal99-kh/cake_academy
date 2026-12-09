import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/constants/academy_info.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_image.dart';
import '../../../shared/widgets/page_section.dart';
import '../../../shared/widgets/public_scaffold.dart';
import '../../../shared/widgets/section_heading.dart';
import 'academy_providers.dart';

class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  static const _values = [
    (Icons.menu_book_outlined, 'اصول قبل از تقلید',
      'دلیل هر مرحله را توضیح می‌دهم تا بتوانید خودتان مشکل را تشخیص دهید.'),
    (Icons.handyman_outlined, 'تمرین عملی',
      'بیشتر زمان کلاس صرف کار با دست و دریافت بازخورد مستقیم می‌شود.'),
    (Icons.diversity_1_outlined, 'گروه‌های کوچک',
      'تعداد ثبت‌نام‌های محدود، توجه بیشتر و محیط راحت برای پرسیدن.'),
    (Icons.verified_outlined, 'شفافیت',
      'برنامه، شهریه و ظرفیت هر گروه از ابتدا مشخص است.'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final desktop = context.isDesktop;

    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeading(
          eyebrow: 'درباره کیک سروه',
          title: 'آموزشگاه کیک سروه',
        ),
        const SizedBox(height: 16),
        Text(
          'این آموزشگاه برای کسانی ساخته شده که می‌خواهند کیک‌پزی و تزئین کیک را اصولی و با کیفیت یاد بگیرند؛ چه برای علاقه شخصی و چه برای شروع یک کسب‌وکار. آموزش‌ها به‌صورت حضوری و آنلاین ارائه می‌شود و مسیر یادگیری با پشتیبانی در تلگرام ادامه پیدا می‌کند.',
          style: t.bodyLarge,
        ),
        const SizedBox(height: 12),
        // TODO: replace with the real academy story.
        Text(
          'متن معرفی کامل کیک سروه را می‌توانید در همین بخش جایگزین کنید.',
          style: t.bodySmall,
        ),
      ],
    );
    final image = AspectRatio(
      aspectRatio: 4 / 3,
      child: AppImage(
        ref.watch(academySettingsOrDefaultProvider).workshopImage,
        semanticLabel: 'کارگاه آموزشی',
        borderRadius: BorderRadius.circular(28),
      ),
    );

    return PublicScaffold(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageSection(
            child: desktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(child: intro),
                      const SizedBox(width: 56),
                      Expanded(child: image),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [intro, const SizedBox(height: 28), image],
                  ),
          ),
          PageSection(
            background: AppColors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionHeading(title: 'اصولی که به آن‌ها پایبندم'),
                const SizedBox(height: 24),
                Wrap(
                  spacing: 20,
                  runSpacing: 20,
                  children: [
                    for (final v in _values)
                      SizedBox(
                        width: desktop ? 270 : double.infinity,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(v.$1, size: 28),
                              const SizedBox(height: 12),
                              Text(v.$2, style: t.titleMedium),
                              const SizedBox(height: 6),
                              Text(v.$3, style: t.bodyMedium),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          PageSection(
            child: Column(
              children: [
                Text('آماده شروع هستید؟',
                    style: t.headlineMedium, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    AppButton(
                      label: 'مشاهده دوره‌ها',
                      onPressed: () => context.go(AppRoutes.courses),
                    ),
                    AppButton(
                      label: 'تماس با من',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => context.go(AppRoutes.contact),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
