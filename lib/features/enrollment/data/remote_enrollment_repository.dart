import 'package:dio/dio.dart';

import '../../../core/network/api_mappers.dart';
import '../../../core/network/error_mapper.dart';
import '../../authentication/domain/app_user.dart';
import '../domain/enrollment.dart';
import '../domain/enrollment_repository.dart';

/// The server identifies the student from the session cookie; the
/// `studentId` arguments exist for the mock and are ignored here.
class RemoteEnrollmentRepository implements EnrollmentRepository {
  RemoteEnrollmentRepository(this._dio);
  final Dio _dio;

  @override
  Future<Enrollment> createEnrollment({
    required AppUser student,
    required String courseSlug,
    required String sessionId,
  }) =>
      guardApi(() async {
        final r = await _dio.post<dynamic>('enrollments/', data: {
          'course_slug': courseSlug,
          'session_id': sessionId,
        });
        return enrollmentFromJson(r.data);
      });

  @override
  Future<List<Enrollment>> getMyEnrollments(String studentId) =>
      guardApi(() async {
        final r = await _dio.get<dynamic>('enrollments/mine/');
        return resultsOf(r.data).map(enrollmentFromJson).toList();
      });

  @override
  Future<Enrollment> getMyEnrollment(String studentId, String enrollmentId) =>
      guardApi(() async {
        final r = await _dio.get<dynamic>(
            'enrollments/${Uri.encodeComponent(enrollmentId)}/');
        return enrollmentFromJson(r.data);
      });

  @override
  Future<Enrollment> reportPayment(String studentId, String enrollmentId) =>
      guardApi(() async {
        final r = await _dio.post<dynamic>(
            'enrollments/${Uri.encodeComponent(enrollmentId)}/report-payment/');
        return enrollmentFromJson(r.data);
      });
}
