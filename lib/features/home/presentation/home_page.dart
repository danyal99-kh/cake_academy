import 'package:cake_academy/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/refresh/refreshable_scroll.dart';
import '../../../shared/widgets/public_scaffold.dart';
import '../../academy/presentation/academy_providers.dart';
import '../../courses/presentation/providers/course_providers.dart';
import 'widgets/home_hero.dart';
import 'widgets/home_sections.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PublicScaffold(
      onRefresh: () => reloadAll([
        () => ref.reload(courseOverviewsProvider),
        () => ref.reload(academySettingsProvider),
      ]),
      skeleton: (_) => const HomePageSkeleton(),
      child: const Column(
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
