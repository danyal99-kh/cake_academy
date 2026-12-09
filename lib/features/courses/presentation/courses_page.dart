import 'package:cake_academy/core/refresh/refreshable_scroll.dart';
import 'package:cake_academy/core/widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/state_views.dart';
import '../../../shared/widgets/page_section.dart';
import '../../../shared/widgets/public_scaffold.dart';
import '../../../shared/widgets/section_heading.dart';
import '../domain/course.dart';
import '../domain/course_filter.dart';
import 'providers/course_providers.dart';
import 'widgets/course_card.dart';

class CoursesPage extends ConsumerStatefulWidget {
  const CoursesPage({super.key, this.initialCategory});

  /// CourseCategory.name from the URL (?category=baking), if any.
  final String? initialCategory;

  @override
  ConsumerState<CoursesPage> createState() => _CoursesPageState();
}

class _CoursesPageState extends ConsumerState<CoursesPage> {
  late final TextEditingController _search;

  CourseCategory? _parse(String? name) {
    for (final c in CourseCategory.values) {
      if (c.name == name) return c;
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: ref.read(courseFilterProvider).query);
    final cat = _parse(widget.initialCategory);
    if (cat != null) {
      Future.microtask(() {
        if (mounted) ref.read(courseFilterProvider.notifier).setCategory(cat);
      });
    }
  }

  @override
  void didUpdateWidget(covariant CoursesPage old) {
    super.didUpdateWidget(old);
    if (old.initialCategory != widget.initialCategory) {
      ref
          .read(courseFilterProvider.notifier)
          .setCategory(_parse(widget.initialCategory));
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final filter = ref.watch(courseFilterProvider);
    final notifier = ref.read(courseFilterProvider.notifier);
    final async = ref.watch(filteredCoursesProvider);

    Future<void> _onRefresh() async {
      ref.invalidate(courseOverviewsProvider);
      await ref.read(courseOverviewsProvider.future);
    }

    Widget group(String label, List<Widget> chips) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: t.titleSmall),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: chips),
          ],
        );

    ChoiceChip chip<T>(
            String label, T? value, T? current, void Function(T?) set) =>
        ChoiceChip(
          label: Text(label),
          selected: current == value,
          selectedColor: AppColors.pink.withValues(alpha: 0.5),
          onSelected: (_) => set(value),
        );

    return PublicScaffold(
      onRefresh: () => ref.reload(courseOverviewsProvider),
      skeleton: (_) => const CoursesPageSkeleton(),
      child: PageSection(
        verticalPadding: 40,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeading(
              eyebrow: 'دوره‌ها',
              title: 'دوره‌های من',
              subtitle:
                  'دوره حضوری یا آنلاین را بر اساس علاقه‌تان انتخاب کنید.',
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _search,
              onChanged: notifier.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'جستجوی دوره‌ها...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: filter.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'پاک کردن جستجو',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          notifier.setQuery('');
                        },
                      ),
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 32,
              runSpacing: 16,
              children: [
                group('نوع دوره', [
                  chip<CourseType>('همه', null, filter.type, notifier.setType),
                  for (final v in CourseType.values)
                    chip<CourseType>(v.label, v, filter.type, notifier.setType),
                ]),
                group('سطح', [
                  chip<CourseLevel>(
                      'همه', null, filter.level, notifier.setLevel),
                  for (final v in CourseLevel.values)
                    chip<CourseLevel>(
                        v.label, v, filter.level, notifier.setLevel),
                ]),
                group('موضوع', [
                  chip<CourseCategory>(
                      'همه', null, filter.category, notifier.setCategory),
                  for (final v in CourseCategory.values)
                    chip<CourseCategory>(
                        v.label, v, filter.category, notifier.setCategory),
                ]),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    async.maybeWhen(
                      data: (l) => '${l.length} دوره',
                      orElse: () => '',
                    ),
                    style: t.bodySmall,
                  ),
                ),
                Text('مرتب‌سازی: ', style: t.bodySmall),
                DropdownButton<CourseSort>(
                  value: filter.sort,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final s in CourseSort.values)
                      DropdownMenuItem(value: s, child: Text(s.label)),
                  ],
                  onChanged: (v) {
                    if (v != null) notifier.setSort(v);
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            async.when(
              skipError: true,
              loading: () => const SizedBox(height: 280, child: LoadingView()),
              error: (e, _) => ErrorView(
                onRetry: () => ref.invalidate(courseOverviewsProvider),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return EmptyView(
                    icon: Icons.search_off_rounded,
                    title: 'دوره‌ای پیدا نشد',
                    message: 'جستجو یا فیلترها را تغییر دهید.',
                    actionLabel: 'حذف فیلترها',
                    onAction: () {
                      _search.clear();
                      notifier.reset();
                    },
                  );
                }
                return CourseGrid(items: items);
              },
            ),
          ],
        ),
      ),
    );
  }
}
