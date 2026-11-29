import '../../../core/errors/failures.dart';
import '../../../core/mock/mock_database.dart';
import '../domain/course.dart';
import '../domain/course_overview.dart';
import '../domain/course_repository.dart';
import '../domain/course_session.dart';

/// Reads from the shared [MockDatabase]; capacity reflects live enrollments.
class MockCourseRepository implements CourseRepository {
  MockCourseRepository(
    this._db, {
    this.latency = const Duration(milliseconds: 300),
  });

  final MockDatabase _db;
  final Duration latency;

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  CourseOverview _overview(Course c, List<CourseSession> all) =>
      CourseOverview(
        course: c,
        sessions: all.where((s) => s.courseId == c.id).toList()
          ..sort((a, b) => a.startDate.compareTo(b.startDate)),
      );

  @override
  Future<List<CourseOverview>> getPublishedCourses() async {
    await _wait();
    final sessions = _db.sessions();
    return _db.courses
        .where((c) => c.isPublished && !c.isArchived)
        .map((c) => _overview(c, sessions))
        .toList();
  }

  @override
  Future<CourseOverview> getCourseBySlug(String slug) async {
    await _wait();
    final match = _db.courses.where(
      (c) => c.slug == slug && c.isPublished && !c.isArchived,
    );
    if (match.isEmpty) throw const NotFoundFailure('این دوره پیدا نشد.');
    return _overview(match.first, _db.sessions());
  }
}
