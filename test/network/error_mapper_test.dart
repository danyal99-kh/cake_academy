import 'package:cake_academy/core/errors/failures.dart';
import 'package:cake_academy/core/network/error_mapper.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

DioException http(int status, [Object? body]) {
  final ro = RequestOptions(path: '/x');
  return DioException(
    requestOptions: ro,
    type: DioExceptionType.badResponse,
    response: Response<dynamic>(requestOptions: ro, statusCode: status, data: body),
  );
}

void main() {
  test('status codes map to domain failures', () {
    expect(mapDioException(http(401)), isA<UnauthorizedFailure>());
    expect(mapDioException(http(403)), isA<ForbiddenFailure>());
    expect(mapDioException(http(404)), isA<NotFoundFailure>());
    expect(mapDioException(http(422, {'detail': 'نام معتبر نیست.'})),
        isA<ValidationFailure>().having((f) => f.message, 'message', 'نام معتبر نیست.'));
    expect(mapDioException(http(400)), isA<ValidationFailure>());
    expect(mapDioException(http(500)), isA<UnknownFailure>());
    expect(mapDioException(http(429)), isA<UnknownFailure>());
  });

  test('server detail (Persian) is used when present', () {
    final f = mapDioException(http(401, {'detail': 'شماره موبایل یا رمز عبور اشتباه است.'}));
    expect(f.message, 'شماره موبایل یا رمز عبور اشتباه است.');
  });

  test('409 variants: duplicate enrollment, capacity, generic conflict', () {
    final dup = mapDioException(
        http(409, {'code': 'duplicate_enrollment', 'enrollment_id': 'e9'}));
    expect(dup, isA<DuplicateEnrollmentFailure>()
        .having((f) => f.existingEnrollmentId, 'id', 'e9'));

    expect(mapDioException(http(409, {'code': 'capacity_full'})), isA<CapacityFailure>());
    expect(mapDioException(http(409, {'code': 'other', 'detail': 'تعارض'})),
        isA<ConflictFailure>().having((f) => f.message, 'message', 'تعارض'));
    expect(mapDioException(http(409)), isA<ConflictFailure>());
  });

  test('transport errors map to NetworkFailure', () {
    final ro = RequestOptions(path: '/x');
    for (final t in [
      DioExceptionType.connectionTimeout,
      DioExceptionType.sendTimeout,
      DioExceptionType.receiveTimeout,
      DioExceptionType.connectionError,
    ]) {
      expect(mapDioException(DioException(requestOptions: ro, type: t)),
          isA<NetworkFailure>());
    }
    expect(mapDioException(DioException(requestOptions: ro)), isA<NetworkFailure>());
  });

  test('guardApi only lets AppFailure escape', () async {
    expect(guardApi<int>(() async => throw http(404)), throwsA(isA<NotFoundFailure>()));
    expect(guardApi<int>(() async => throw const CapacityFailure()),
        throwsA(isA<CapacityFailure>()));
    expect(guardApi<String>(() async => (null as dynamic) as String),
        throwsA(isA<UnknownFailure>()));
    expect(guardApi<int>(() async => throw const FormatException('bad')),
        throwsA(isA<UnknownFailure>()));
    expect(await guardApi<int>(() async => 5), 5);
  });
}
