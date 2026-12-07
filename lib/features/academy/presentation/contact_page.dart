import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/launcher.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/ltr_text.dart';
import '../../../shared/widgets/page_section.dart';
import '../../../shared/widgets/public_scaffold.dart';
import '../../../shared/widgets/section_heading.dart';
import '../domain/academy_settings.dart';
import 'academy_providers.dart';

class ContactPage extends ConsumerWidget {
  const ContactPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings =
        ref.watch(academySettingsProvider).valueOrNull ?? AcademySettings.placeholder();
    return PublicScaffold(
      child: PageSection(
        verticalPadding: 48,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(
              eyebrow: 'تماس با من',
              title: 'سوالی دارید؟ من پاسخ می‌دهم',
              subtitle: 'سریع‌ترین راه ارتباط، پیام در تلگرام است.',
            ),
            const SizedBox(height: 28),
            Wrap(
              spacing: 20,
              runSpacing: 20,
              children: [
                _ContactCard(
                  icon: Icons.send_rounded,
                  title: 'تلگرام من',
                  value: settings.telegramUsername,
                  ltr: true,
                  actions: [
                    AppButton(
                      label: 'باز کردن تلگرام',
                      onPressed: () async {
                        final ok = await openTelegram(settings.telegramUsername);
                        if (!ok && context.mounted) {
                          showAppSnack(context, 'متأسفانه باز کردن تلگرام ممکن نشد. لطفاً برنامه تلگرام را باز کنید.');
                        }
                      },
                    ),
                    AppButton(
                      label: 'کپی آیدی',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => copyText(
                        context,
                        settings.telegramUsername,
                        label: 'آیدی تلگرام',
                      ),
                    ),
                  ],
                ),
                _ContactCard(
                  icon: Icons.phone_rounded,
                  title: 'تلفن من',
                  value: settings.phone,
                  ltr: true,
                  actions: [
                    AppButton(
                      label: 'تماس',
                      onPressed: () async {
                        final ok = await openPhone(settings.phone);
                        if (!ok && context.mounted) {
                          showAppSnack(context, 'برقراری تماس ممکن نشد.');
                        }
                      },
                    ),
                    AppButton(
                      label: 'کپی شماره',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => copyText(
                        context,
                        settings.phone,
                        label: 'شماره تلفن',
                      ),
                    ),
                  ],
                ),
                _ContactCard(
                  icon: Icons.place_outlined,
                  title: 'نشانی',
                  value: settings.address,
                  actions: [
                    AppButton(
                      label: 'کپی نشانی',
                      variant: AppButtonVariant.secondary,
                      onPressed: () => copyText(
                        context,
                        settings.address,
                        label: 'نشانی',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.actions,
    this.ltr = false,
  });

  final IconData icon;
  final String title;
  final String value;
  final bool ltr;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360, minWidth: 260),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: AppColors.pink.withValues(alpha: 0.4),
                child: Icon(icon, color: AppColors.charcoal),
              ),
              const SizedBox(height: 14),
              Text(title, style: t.titleMedium),
              const SizedBox(height: 6),
              ltr
                  ? LtrText(value, style: t.bodyLarge, selectable: true)
                  : SelectableText(value, style: t.bodyMedium),
              const SizedBox(height: 16),
              Wrap(spacing: 8, runSpacing: 8, children: actions),
            ],
          ),
        ),
      ),
    );
  }
}
