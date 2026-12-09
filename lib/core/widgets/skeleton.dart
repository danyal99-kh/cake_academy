import 'package:flutter/material.dart';
import 'package:flutter/material.dart';

import '../../shared/widgets/page_section.dart';
import 'skeleton.dart';
import '../responsive/responsive.dart';

/// یک بار دور کل Skeleton بپیچید؛ همه‌ی [Bone]ها هماهنگ Shimmer می‌شوند.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.reduceMotion) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? const Color(0xFF3A3640) : const Color(0xFFE9E3E3);
    final hi = dark ? const Color(0xFF55505C) : const Color(0xFFF8F4F2);
    final reduce = context.reduceMotion;

    return Semantics(
      label: 'در حال بارگذاری',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _c,
          child: widget.child,
          builder: (context, child) => ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (rect) => LinearGradient(
              colors: [base, hi, base],
              stops: const [0.35, 0.5, 0.65],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              // با Reduced Motion نور خارج از کادر می‌ماند (رنگ ثابت)
              transform: _Slide(reduce ? -1 : -1 + 2 * _c.value),
            ).createShader(rect),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.t);
  final double t;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * t, 0, 0);
}

/// بلوک خاکستری (رنگ نهایی را Shimmer تعیین می‌کند).
class Bone extends StatelessWidget {
  const Bone({
    super.key,
    this.width,
    this.height = 14,
    this.radius = 8,
    this.circle = false,
  });

  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: const Color(0xFFD9D9D9),
          shape: circle ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: circle ? null : BorderRadius.circular(radius),
        ),
      );
}

/// خطوط شبیه متن با عرض‌های متفاوت (کسری از عرض موجود).
class BoneLines extends StatelessWidget {
  const BoneLines({
    super.key,
    this.fractions = const [1, .9, .6],
    this.height = 12,
    this.gap = 8,
  });

  final List<double> fractions;
  final double height;
  final double gap;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < fractions.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            FractionallySizedBox(
              widthFactor: fractions[i],
              alignment: AlignmentDirectional.centerStart,
              child: Bone(height: height),
            ),
          ],
        ],
      );
}

/// قاب کارت (همان Card تم برنامه) برای نگه‌داشتن Boneها.
class BoneCard extends StatelessWidget {
  const BoneCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      );
}

// ======================= دوره‌ها =======================
class CourseCardSkeleton extends StatelessWidget {
  const CourseCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          AspectRatio(
            aspectRatio: context.isMobile ? 2.2 : 4 / 3,
            child: const Bone(radius: 0, height: double.infinity),
          ),
          Padding(
            padding: EdgeInsets.all(context.isMobile ? 12 : 18),
            child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Bone(width: 70, height: 12),
                  SizedBox(height: 8),
                  BoneLines(fractions: [1, .7], height: 18),
                  SizedBox(height: 12),
                  BoneLines(fractions: [1, .95, .6]),
                  SizedBox(height: 14),
                  Row(children: [
                    Bone(width: 70, height: 26, radius: 999),
                    SizedBox(width: 8),
                    Bone(width: 110, height: 26, radius: 999),
                  ]),
                  Divider(height: 28),
                  Row(children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Bone(width: 120, height: 18),
                      ),
                    ),
                    Bone(width: 90, height: 14),
                  ]),
                ]),
          ),
        ]),
      );
}

/// همان نقاط شکست CourseGrid (۱/۲/۳ ستون).
class CourseGridSkeleton extends StatelessWidget {
  const CourseGridSkeleton({super.key, this.count = 3});
  final int count;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final w = c.maxWidth;
        final cols = w >= 900 ? 3 : (w >= 560 ? 2 : 1);
        const gap = 24.0;
        final itemW = (w - gap * (cols - 1)) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (var i = 0; i < count; i++)
            SizedBox(width: itemW, child: const CourseCardSkeleton()),
        ]);
      });
}

class SectionHeadingSkeleton extends StatelessWidget {
  const SectionHeadingSkeleton({super.key, this.subtitle = true});
  final bool subtitle;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Bone(width: 80, height: 13),
        const SizedBox(height: 8),
        const Bone(width: 220, height: 28),
        if (subtitle) ...const [
          SizedBox(height: 10),
          Bone(width: 300, height: 14),
        ],
      ]);
}

class CoursesPageSkeleton extends StatelessWidget {
  const CoursesPageSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const PageSection(
        verticalPadding: 40,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionHeadingSkeleton(),
          SizedBox(height: 24),
          Bone(height: 56, radius: 16),
          SizedBox(height: 20),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Bone(width: 60, height: 36, radius: 10),
            Bone(width: 70, height: 36, radius: 10),
            Bone(width: 70, height: 36, radius: 10),
            Bone(width: 80, height: 36, radius: 10),
          ]),
          SizedBox(height: 28),
          CourseGridSkeleton(count: 6),
        ]),
      );
}

// ======================= صفحه اصلی =======================
class HomePageSkeleton extends StatelessWidget {
  const HomePageSkeleton({super.key});

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PageSection(
          child: LayoutBuilder(builder: (context, c) {
            final wide = c.maxWidth >= 800;
            const text = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Bone(width: 180, height: 28, radius: 999),
                SizedBox(height: 20),
                BoneLines(fractions: [1, .8], height: 32, gap: 10),
                SizedBox(height: 16),
                BoneLines(fractions: [1, .85, .5], height: 14),
                SizedBox(height: 28),
                Row(children: [
                  Bone(width: 150, height: 48, radius: 16),
                  SizedBox(width: 12),
                  Bone(width: 150, height: 48, radius: 16),
                ]),
              ],
            );
            final img = AspectRatio(
              aspectRatio: wide ? 4 / 5 : 4 / 3,
              child: const Bone(radius: 32, height: double.infinity),
            );
            return wide
                ? Row(children: [
                    const Expanded(flex: 6, child: text),
                    const SizedBox(width: 56),
                    Expanded(flex: 5, child: img),
                  ])
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [text, const SizedBox(height: 32), img],
                  );
          }),
        ),
        const PageSection(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionHeadingSkeleton(subtitle: false),
            SizedBox(height: 32),
            CourseGridSkeleton(),
          ]),
        ),
      ]);
}

// ======================= جزئیات دوره =======================
class CourseDetailsSkeleton extends StatelessWidget {
  const CourseDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const PageSection(
        verticalPadding: 40,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Bone(width: 80, height: 26, radius: 999),
            SizedBox(width: 8),
            Bone(width: 60, height: 26, radius: 999),
            SizedBox(width: 8),
            Bone(width: 70, height: 26, radius: 999),
          ]),
          SizedBox(height: 12),
          Bone(width: 320, height: 36),
          SizedBox(height: 10),
          BoneLines(fractions: [1, .6], height: 14),
          SizedBox(height: 28),
          AspectRatio(
            aspectRatio: 16 / 10,
            child: Bone(radius: 24, height: double.infinity),
          ),
          SizedBox(height: 28),
          BoneLines(fractions: [1, 1, .95, .7], height: 14),
          SizedBox(height: 28),
          BoneCard(child: BoneLines(fractions: [.5, 1, .8, .6], height: 14)),
          SizedBox(height: 12),
          BoneCard(child: BoneLines(fractions: [.5, 1, .8, .6], height: 14)),
        ]),
      );
}

// ======================= ثبت‌نام‌ها / پنل هنرجو =======================
class EnrollmentCardSkeleton extends StatelessWidget {
  const EnrollmentCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const BoneCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Bone(width: 220, height: 18),
          SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Bone(width: 60, height: 26, radius: 999),
            Bone(width: 100, height: 26, radius: 999),
            Bone(width: 110, height: 26, radius: 999),
          ]),
          SizedBox(height: 14),
          Bone(width: 160, height: 14),
          SizedBox(height: 8),
          BoneLines(fractions: [.7, .5], height: 12),
        ]),
      );
}

/// همان ۱/۲ ستون EnrollmentGrid.
class EnrollmentGridSkeleton extends StatelessWidget {
  const EnrollmentGridSkeleton({super.key, this.count = 3});
  final int count;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final cols = c.maxWidth >= 800 ? 2 : 1;
        const gap = 16.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(spacing: gap, runSpacing: gap, children: [
          for (var i = 0; i < count; i++)
            SizedBox(width: w, child: const EnrollmentCardSkeleton()),
        ]);
      });
}

class StudentDashboardSkeleton extends StatelessWidget {
  const StudentDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const PageSection(
        verticalPadding: 16,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Bone(width: 200, height: 28),
          SizedBox(height: 8),
          Bone(width: 280, height: 14),
          SizedBox(height: 20),
          BoneCard(
            child: Row(children: [
              Bone(width: 52, height: 52, circle: true),
              SizedBox(width: 14),
              Expanded(child: BoneLines(fractions: [.5, .35], height: 14)),
              Bone(width: 70, height: 36, radius: 12),
            ]),
          ),
          SizedBox(height: 24),
          Wrap(spacing: 12, runSpacing: 12, children: [
            Bone(width: 170, height: 84, radius: 20),
            Bone(width: 170, height: 84, radius: 20),
            Bone(width: 170, height: 84, radius: 20),
          ]),
          SizedBox(height: 28),
          EnrollmentGridSkeleton(count: 2),
        ]),
      );
}

class StudentEnrollmentsSkeleton extends StatelessWidget {
  const StudentEnrollmentsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => const PageSection(
        verticalPadding: 16,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Bone(width: 180, height: 28),
          SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            Bone(width: 60, height: 36, radius: 10),
            Bone(width: 110, height: 36, radius: 10),
            Bone(width: 110, height: 36, radius: 10),
            Bone(width: 90, height: 36, radius: 10),
          ]),
          SizedBox(height: 20),
          EnrollmentGridSkeleton(),
        ]),
      );
}

// ======================= پنل مدیریت =======================
// (داخل ستون ۱۰۰۰پیکسلیِ AdminShell نمایش داده می‌شوند)
class AdminListSkeleton extends StatelessWidget {
  const AdminListSkeleton({super.key, this.count = 4, this.withFilters = true});
  final int count;
  final bool withFilters;

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (withFilters) ...const [
          Wrap(spacing: 8, runSpacing: 8, children: [
            Bone(width: 60, height: 36, radius: 10),
            Bone(width: 90, height: 36, radius: 10),
            Bone(width: 80, height: 36, radius: 10),
          ]),
          SizedBox(height: 16),
        ],
        for (var i = 0; i < count; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: BoneCard(
              padding: EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Bone(width: 84, height: 72, radius: 14),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  BoneLines(fractions: [.8], height: 17),
                                  SizedBox(height: 10),
                                  Row(children: [
                                    Bone(width: 70, height: 24, radius: 999),
                                    SizedBox(width: 6),
                                    Bone(width: 50, height: 24, radius: 999),
                                  ]),
                                ]),
                          ),
                        ]),
                    SizedBox(height: 12),
                    Bone(width: 220, height: 12),
                  ]),
            ),
          ),
      ]);
}

class AdminDashboardSkeleton extends StatelessWidget {
  const AdminDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        LayoutBuilder(builder: (context, c) {
          final cols = c.maxWidth >= 760 ? 4 : 2;
          const gap = 12.0;
          final w = (c.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: gap, children: [
            for (var i = 0; i < 8; i++)
              SizedBox(width: w, child: const Bone(height: 96, radius: 20)),
          ]);
        }),
        const SizedBox(height: 28),
        const Bone(width: 160, height: 22),
        const SizedBox(height: 12),
        const BoneCard(
          padding: EdgeInsets.all(16),
          child: Column(children: [
            BoneLines(fractions: [.6, .9, .35], height: 13),
            SizedBox(height: 16),
            BoneLines(fractions: [.5, .8, .3], height: 13),
            SizedBox(height: 16),
            BoneLines(fractions: [.65, .85, .4], height: 13),
          ]),
        ),
      ]);
}

class AdminEnrollmentsSkeleton extends StatelessWidget {
  const AdminEnrollmentsSkeleton({super.key});

  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Bone(height: 56, radius: 16),
        const SizedBox(height: 12),
        const Wrap(spacing: 8, runSpacing: 8, children: [
          Bone(width: 60, height: 36, radius: 10),
          Bone(width: 110, height: 36, radius: 10),
          Bone(width: 110, height: 36, radius: 10),
          Bone(width: 90, height: 36, radius: 10),
        ]),
        const SizedBox(height: 16),
        for (var i = 0; i < 5; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: BoneCard(
              padding: EdgeInsets.all(14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Bone(width: 140, height: 17),
                        ),
                      ),
                      Bone(width: 110, height: 26, radius: 999),
                    ]),
                    SizedBox(height: 8),
                    Bone(width: 110, height: 12),
                    SizedBox(height: 8),
                    BoneLines(fractions: [.8], height: 13),
                    SizedBox(height: 8),
                    Row(children: [
                      Bone(width: 90, height: 14),
                      Spacer(),
                      Bone(width: 80, height: 12),
                    ]),
                  ]),
            ),
          ),
      ]);
}
