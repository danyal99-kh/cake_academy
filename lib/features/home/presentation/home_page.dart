import 'package:flutter/material.dart';

import '../../../shared/widgets/public_scaffold.dart';
import 'widgets/home_hero.dart';
import 'widgets/home_sections.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PublicScaffold(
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
