import '../../../core/mock/mock_database.dart';
import '../../authentication/domain/app_user.dart';
import '../domain/enrollment.dart';
import '../domain/enrollment_repository.dart';

class MockEnrollmentRepository implements EnrollmentRepository {
  MockEnrollmentRepository(
    this._db, {
    this.latency = const Duration(milliseconds: 400),
  });

  final MockDatabase _db;
  final Duration latency;

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<Enrollment> createEnrollment({
    required AppUser student,
    required String courseSlug,
    required String sessionId,
  }) async {
    await _wait();
    return _db.createEnrollment(
      student: student,
      courseSlug: courseSlug,
      sessionId: sessionId,
    );
  }

  @override
  Future<List<Enrollment>> getMyEnrollments(String studentId) async {
    await _wait();
    return _db.enrollmentsFor(studentId);
  }

  @override
  Future<Enrollment> getMyEnrollment(
      String studentId, String enrollmentId) async {
    await _wait();
    return _db.enrollmentById(enrollmentId, studentId: studentId);
  }

  @override
  Future<Enrollment> reportPayment(
      String studentId, String enrollmentId) async {
    await _wait();
    return _db.reportPayment(studentId: studentId, enrollmentId: enrollmentId);
  }
}
