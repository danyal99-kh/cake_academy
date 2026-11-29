import 'package:dio/dio.dart';

import '../../../core/network/api_mappers.dart';
import '../../../core/network/error_mapper.dart';
import '../../../core/utils/formatters.dart';
import '../domain/app_user.dart';
import '../domain/authentication_repository.dart';

/// Cookie-session auth against Django. No token is ever stored in
/// SharedPreferences; the session lives in httpOnly cookies.
class RemoteAuthenticationRepository implements AuthenticationRepository {
  RemoteAuthenticationRepository(this._dio);
  final Dio _dio;

  @override
  Future<AppUser?> restoreSession() async {
    try {
      final r = await _dio.get<dynamic>('auth/me/');
      return userFromJson(r.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) return null;
      throw mapDioException(e);
    }
  }

  @override
  Future<AppUser> login({required String mobile, required String password}) =>
      guardApi(() async {
        final r = await _dio.post<dynamic>('auth/login/', data: {
          'mobile': Formatters.normalizeMobile(mobile),
          'password': password,
        });
        return userFromJson(r.data);
      });

  @override
  Future<AppUser> register({
    required String firstName,
    required String lastName,
    required String mobile,
    required String password,
  }) =>
      guardApi(() async {
        final r = await _dio.post<dynamic>('auth/register/', data: {
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
          'mobile': Formatters.normalizeMobile(mobile),
          'password': password,
        });
        return userFromJson(r.data);
      });

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String firstName,
    required String lastName,
    required String mobile,
  }) =>
      guardApi(() async {
        final r = await _dio.patch<dynamic>('auth/me/', data: {
          'first_name': firstName.trim(),
          'last_name': lastName.trim(),
          'mobile': Formatters.normalizeMobile(mobile),
        });
        return userFromJson(r.data);
      });

  @override
  Future<int> countStudents() => guardApi(() async {
        final r = await _dio.get<dynamic>('admin/students/count/');
        return asMap(r.data)['count'] as int;
      });

  @override
  Future<void> logout() => guardApi(() async {
        await _dio.post<dynamic>('auth/logout/');
      });
}
