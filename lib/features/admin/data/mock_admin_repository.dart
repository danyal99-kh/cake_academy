import '../../../core/errors/failures.dart';
import '../../../core/mock/mock_database.dart';
import '../../courses/domain/course.dart';
import '../../courses/domain/course_session.dart';
import '../../enrollment/domain/enrollment.dart';
import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';

class MockAdminRepository implements AdminRepository {
  MockAdminRepository(
    this._db, {
    required this.studentCount,
    this.latency = const Duration(milliseconds: 250),
  });

  final MockDatabase _db;
  final Future<int> Function() studentCount;
  final Duration latency;

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<DashboardData> getDashboard() async {
    await _wait();
    final base = _db.stats();
    final students = await studentCount();
    return DashboardData(
      stats: AdminStats(
        totalCourses: base.totalCourses,
        publishedCourses: base.publishedCourses,
        activeSessions: base.activeSessions,
        totalStudents: students,
        pendingReview: base.pendingReview,
        pendingPayment: base.pendingPayment,
        confirmed: base.confirmed,
        expiringReservations: base.expiringReservations,
      ),
      activity: _db.recentActivity(),
    );
  }

  @override
  Future<List<AdminCourseItem>> getCourses() async {
    await _wait();
    final list = [..._db.courses]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return [
      for (final c in list)
        AdminCourseItem(
          course: c,
          sessionCount: _db.sessionCountForCourse(c.id),
          enrollmentCount: _db.enrollmentCountForCourse(c.id),
        ),
    ];
  }

  @override
  Future<Course> getCourse(String id) async {
    await _wait();
    return _db.courses.firstWhere(
      (c) => c.id == id,
      orElse: () => throw const NotFoundFailure('دوره پیدا نشد.'),
    );
  }

  @override
  Future<Course> saveCourse(Course course) async {
    await _wait();
    return _db.saveCourse(course);
  }

  @override
  Future<Course> setCoursePublished(String id, bool published) async {
    await _wait();
    return _db.setCoursePublished(id, published);
  }

  @override
  Future<Course> setCourseArchived(String id, bool archived) async {
    await _wait();
    return _db.setCourseArchived(id, archived);
  }

  @override
  Future<List<CourseSession>> getSessions() async {
    await _wait();
    final list = _db.sessions()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    return list;
  }

  @override
  Future<void> deleteCourse(String id, {bool force = false}) async {
    await _wait();
    _db.deleteCourse(id, force: force);
  }

  @override
  Future<CourseSession> saveSession(CourseSession session) async {
    await _wait();
    return _db.saveSession(session);
  }

  @override
  Future<CourseSession> setRegistrationOpen(String id, bool open) async {
    await _wait();
    return _db.setRegistrationOpen(id, open);
  }

  @override
  Future<List<Enrollment>> getEnrollments() async {
    await _wait();
    final list = [..._db.allEnrollments()]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<Enrollment> getEnrollment(String id) async {
    await _wait();
    return _db.enrollmentById(id);
  }

  @override
  Future<Enrollment> approveEnrollment(String id) async {
    await _wait();
    return _db.approve(id);
  }

  @override
  Future<Enrollment> rejectEnrollment(String id) async {
    await _wait();
    return _db.reject(id);
  }
}
