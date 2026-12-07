import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/widgets/public_scaffold.dart';
import '../../academy/presentation/academy_providers.dart';
import '../../courses/presentation/providers/course_providers.dart';
import 'widgets/home_hero.dart';
import 'widgets/home_sections.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  /// Pull-to-refresh: fetch fresh courses and site settings.
  Future<void> _onRefresh(WidgetRef ref) async {
    ref.invalidate(courseOverviewsProvider);
    ref.invalidate(academySettingsProvider);
    await ref.read(courseOverviewsProvider.future);
    await ref.read(academySettingsProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PublicScaffold(
      onRefresh: () => _onRefresh(ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HomeHero(),
          IntroSection(),
          FeaturedCoursesSection(),
          CategoriesSection(),
          WhyUsSection(),
          InstructorSection(),
          ProcessSection(),
          TestimonialsSection(),
          RegisterCtaSection(),
        ],
      ),
    );
  }
}
