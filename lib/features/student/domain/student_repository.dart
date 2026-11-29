import '../../authentication/domain/app_user.dart';
import '../../enrollment/domain/enrollment.dart';

/// Student-area facade: profile + the student's own enrollments.
/// Mock and remote modes both implement it by delegating to the
/// authentication and enrollment repositories.
abstract class StudentRepository {
  Future<AppUser> updateProfile({
    required String userId,
    required String firstName,
    required String lastName,
    required String mobile,
  });

  Future<List<Enrollment>> getEnrollments(String studentId);
  Future<Enrollment> getEnrollment(String studentId, String enrollmentId);

  /// Only reports the receipt (PENDING_REVIEW); never approves payment.
  Future<Enrollment> reportPayment(String studentId, String enrollmentId);
}
