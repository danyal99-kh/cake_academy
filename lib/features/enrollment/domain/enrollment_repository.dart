import '../../authentication/domain/app_user.dart';
import 'enrollment.dart';

/// The backend is the final authority on capacity and payment approval
/// (DB transactions + row locking). Failures: [CapacityFailure],
/// [DuplicateEnrollmentFailure], [ValidationFailure], [NotFoundFailure],
/// [ConflictFailure].
abstract class EnrollmentRepository {
  Future<Enrollment> createEnrollment({
    required AppUser student,
    required String courseSlug,
    required String sessionId,
  });

  Future<List<Enrollment>> getMyEnrollments(String studentId);

  Future<Enrollment> getMyEnrollment(String studentId, String enrollmentId);

  /// Student says the receipt was sent. Only moves to PENDING_REVIEW;
  /// it NEVER approves payment.
  Future<Enrollment> reportPayment(String studentId, String enrollmentId);
}
