import '../../courses/domain/course.dart';
import '../../courses/domain/course_session.dart';
import '../../enrollment/domain/enrollment.dart';
import 'admin_models.dart';

/// All methods require the admin role; the backend must enforce this.
/// Courses are never physically deleted (archive instead) so enrollment
/// history is preserved. Failures: [ValidationFailure], [ConflictFailure],
/// [NotFoundFailure].
abstract class AdminRepository {
  Future<DashboardData> getDashboard();

  Future<List<AdminCourseItem>> getCourses();
  Future<Course> getCourse(String id);

  /// Permanently deletes a course (and its sessions). Throws [ConflictFailure]
  /// when the course has enrollments; archive it instead.
  Future<void> deleteCourse(String id, {bool force = false});

  /// Creates when [course].id is empty, otherwise updates.
  Future<Course> saveCourse(Course course);
  Future<Course> setCoursePublished(String id, bool published);
  Future<Course> setCourseArchived(String id, bool archived);

  Future<List<CourseSession>> getSessions();

  /// Creates when [session].id is empty, otherwise updates.
  Future<CourseSession> saveSession(CourseSession session);
  Future<CourseSession> setRegistrationOpen(String id, bool open);

  Future<List<Enrollment>> getEnrollments();
  Future<Enrollment> getEnrollment(String id);
  Future<Enrollment> approveEnrollment(String id);
  Future<Enrollment> rejectEnrollment(String id);
}
