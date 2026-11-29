import 'package:dio/dio.dart';

import '../../../core/network/api_mappers.dart';
import '../../../core/network/error_mapper.dart';
import '../domain/course_overview.dart';
import '../domain/course_repository.dart';

class RemoteCourseRepository implements CourseRepository {
  RemoteCourseRepository(this._dio);
  final Dio _dio;

  @override
  Future<List<CourseOverview>> getPublishedCourses() => guardApi(() async {
        final r = await _dio.get<dynamic>('courses/');
        return resultsOf(r.data).map(overviewFromJson).toList();
      });

  @override
  Future<CourseOverview> getCourseBySlug(String slug) => guardApi(() async {
        final r = await _dio.get<dynamic>('courses/${Uri.encodeComponent(slug)}/');
        return overviewFromJson(r.data);
      });
}
