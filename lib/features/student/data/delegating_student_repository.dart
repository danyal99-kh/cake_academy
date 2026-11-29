import '../../authentication/domain/app_user.dart';
import '../../authentication/domain/authentication_repository.dart';
import '../../enrollment/domain/enrollment.dart';
import '../../enrollment/domain/enrollment_repository.dart';
import '../domain/student_repository.dart';

class DelegatingStudentRepository implements StudentRepository {
  DelegatingStudentRepository(this._auth, this._enrollments);

  final AuthenticationRepository _auth;
  final EnrollmentRepository _enrollments;

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String firstName,
    required String lastName,
    required String mobile,
  }) =>
      _auth.updateProfile(
        userId: userId,
        firstName: firstName,
        lastName: lastName,
        mobile: mobile,
      );

  @override
  Future<List<Enrollment>> getEnrollments(String studentId) =>
      _enrollments.getMyEnrollments(studentId);

  @override
  Future<Enrollment> getEnrollment(String studentId, String enrollmentId) =>
      _enrollments.getMyEnrollment(studentId, enrollmentId);

  @override
  Future<Enrollment> reportPayment(String studentId, String enrollmentId) =>
      _enrollments.reportPayment(studentId, enrollmentId);
}
