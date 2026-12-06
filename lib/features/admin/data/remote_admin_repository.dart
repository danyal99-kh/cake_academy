import 'package:dio/dio.dart';

import '../../../core/network/api_mappers.dart';
import '../../../core/network/error_mapper.dart';
import '../../courses/domain/course.dart';
import '../../courses/domain/course_session.dart';
import '../../enrollment/domain/enrollment.dart';
import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';

/// Every endpoint is admin-only; the backend must enforce the role.
class RemoteAdminRepository implements AdminRepository {
  RemoteAdminRepository(this._dio);
  final Dio _dio;

  String _id(String id) => Uri.encodeComponent(id);

  @override
  Future<DashboardData> getDashboard() => guardApi(() async {
        final r = await _dio.get<dynamic>('admin/dashboard/');
        return dashboardFromJson(r.data);
      });
  @override
  Future<void> deleteCourse(String id, {bool force = false}) =>
      guardApi(() async {
        await _dio.delete<dynamic>(
          'admin/courses/${_id(id)}/',
          queryParameters: force ? {'force': 'true'} : null,
        );
      });
  @override
  Future<List<AdminCourseItem>> getCourses() => guardApi(() async {
        final r = await _dio.get<dynamic>('admin/courses/');
        return resultsOf(r.data).map(adminCourseItemFromJson).toList();
      });

  @override
  Future<Course> getCourse(String id) => guardApi(() async {
        final r = await _dio.get<dynamic>('admin/courses/${_id(id)}/');
        return courseFromJson(r.data);
      });

  @override
  Future<Course> saveCourse(Course course) => guardApi(() async {
        final r = course.id.isEmpty
            ? await _dio.post<dynamic>('admin/courses/',
                data: courseToJson(course))
            : await _dio.put<dynamic>('admin/courses/${_id(course.id)}/',
                data: courseToJson(course));
        return courseFromJson(r.data);
      });

  @override
  Future<Course> setCoursePublished(String id, bool published) =>
      guardApi(() async {
        final r = await _dio.post<dynamic>('admin/courses/${_id(id)}/publish/',
            data: {'published': published});
        return courseFromJson(r.data);
      });

  @override
  Future<Course> setCourseArchived(String id, bool archived) =>
      guardApi(() async {
        final r = await _dio.post<dynamic>('admin/courses/${_id(id)}/archive/',
            data: {'archived': archived});
        return courseFromJson(r.data);
      });

  @override
  Future<List<CourseSession>> getSessions() => guardApi(() async {
        final r = await _dio.get<dynamic>('admin/sessions/');
        return resultsOf(r.data).map(sessionFromJson).toList();
      });

  @override
  Future<CourseSession> saveSession(CourseSession session) =>
      guardApi(() async {
        final r = session.id.isEmpty
            ? await _dio.post<dynamic>('admin/sessions/',
                data: sessionToJson(session))
            : await _dio.put<dynamic>('admin/sessions/${_id(session.id)}/',
                data: sessionToJson(session));
        return sessionFromJson(r.data);
      });

  @override
  Future<CourseSession> setRegistrationOpen(String id, bool open) =>
      guardApi(() async {
        final r = await _dio.post<dynamic>(
            'admin/sessions/${_id(id)}/registration/',
            data: {'open': open});
        return sessionFromJson(r.data);
      });

  @override
  Future<List<Enrollment>> getEnrollments() => guardApi(() async {
        final r = await _dio.get<dynamic>('admin/enrollments/');
        return resultsOf(r.data).map(enrollmentFromJson).toList();
      });

  @override
  Future<Enrollment> getEnrollment(String id) => guardApi(() async {
        final r = await _dio.get<dynamic>('admin/enrollments/${_id(id)}/');
        return enrollmentFromJson(r.data);
      });

  @override
  Future<Enrollment> approveEnrollment(String id) => guardApi(() async {
        final r =
            await _dio.post<dynamic>('admin/enrollments/${_id(id)}/approve/');
        return enrollmentFromJson(r.data);
      });

  @override
  Future<Enrollment> rejectEnrollment(String id) => guardApi(() async {
        final r =
            await _dio.post<dynamic>('admin/enrollments/${_id(id)}/reject/');
        return enrollmentFromJson(r.data);
      });
}
