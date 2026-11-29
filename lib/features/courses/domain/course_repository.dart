import 'course_overview.dart';

abstract class CourseRepository {
  /// Published, non-archived courses with their sessions.
  Future<List<CourseOverview>> getPublishedCourses();

  /// Throws [NotFoundFailure] when the slug does not exist / is not public.
  Future<CourseOverview> getCourseBySlug(String slug);
}
