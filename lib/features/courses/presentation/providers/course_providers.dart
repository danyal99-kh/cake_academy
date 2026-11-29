import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/config/app_config.dart';
import '../../../../core/mock/mock_providers.dart';
import '../../../../core/network/network_providers.dart';
import '../../data/mock_course_repository.dart';
import '../../data/remote_course_repository.dart';
import '../../domain/course.dart';
import '../../domain/course_filter.dart';
import '../../domain/course_overview.dart';
import '../../domain/course_repository.dart';

final courseRepositoryProvider = Provider<CourseRepository>((ref) {
  if (AppConfig.isMock) {
    return MockCourseRepository(ref.watch(mockDatabaseProvider));
  }
  return RemoteCourseRepository(ref.watch(dioProvider));
});

final courseOverviewsProvider = FutureProvider<List<CourseOverview>>(
  (ref) => ref.watch(courseRepositoryProvider).getPublishedCourses(),
);

final courseOverviewProvider =
    FutureProvider.family<CourseOverview, String>(
  (ref, slug) => ref.watch(courseRepositoryProvider).getCourseBySlug(slug),
);

class CourseFilterNotifier extends Notifier<CourseFilter> {
  @override
  CourseFilter build() => const CourseFilter();

  void setQuery(String v) => state = CourseFilter(
      query: v, type: state.type, level: state.level, category: state.category, sort: state.sort);

  void setType(CourseType? v) => state = CourseFilter(
      query: state.query, type: v, level: state.level, category: state.category, sort: state.sort);

  void setLevel(CourseLevel? v) => state = CourseFilter(
      query: state.query, type: state.type, level: v, category: state.category, sort: state.sort);

  void setCategory(CourseCategory? v) => state = CourseFilter(
      query: state.query, type: state.type, level: state.level, category: v, sort: state.sort);

  void setSort(CourseSort v) => state = CourseFilter(
      query: state.query, type: state.type, level: state.level, category: state.category, sort: v);

  void reset() => state = const CourseFilter();
}

final courseFilterProvider =
    NotifierProvider<CourseFilterNotifier, CourseFilter>(
        CourseFilterNotifier.new);

final filteredCoursesProvider =
    Provider<AsyncValue<List<CourseOverview>>>((ref) {
  final filter = ref.watch(courseFilterProvider);
  return ref
      .watch(courseOverviewsProvider)
      .whenData((all) => applyCourseFilter(all, filter));
});
