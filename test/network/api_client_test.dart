import 'package:cake_academy/core/network/api_client.dart';
import 'package:cake_academy/core/network/server_clock.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  const base = 'http://test/api/v1/';

  test('unsafe requests fetch a CSRF token once and send it as X-CSRFToken', () async {
    final adapter = FakeAdapter((o) {
      if (o.uri.path.endsWith('auth/csrf/')) {
        return jsonResponse({'csrf_token': 'tok'});
      }
      return jsonResponse({'ok': true});
    });
    final dio = createApiDio(
        baseUrl: base, serverClock: ServerClock(), adapterOverride: adapter);

    await dio.post<dynamic>('enrollments/', data: {'a': 1});
    await dio.post<dynamic>('enrollments/', data: {'a': 2});
    await dio.get<dynamic>('courses/');

    expect(adapter.count('GET', 'auth/csrf/'), 1);
    final posts = adapter.requests.where((r) => r.method == 'POST').toList();
    expect(posts.every((r) => r.headers['X-CSRFToken'] == 'tok'), isTrue);
    final get = adapter.requests.firstWhere((r) => r.uri.path.endsWith('courses/'));
    expect(get.headers.containsKey('X-CSRFToken'), isFalse);
  });

  test('403 csrf_failed refreshes the token and retries once', () async {
    var tokens = 0;
    final adapter = FakeAdapter((o) {
      if (o.uri.path.endsWith('auth/csrf/')) {
        tokens++;
        return jsonResponse({'csrf_token': 'tok$tokens'});
      }
      if (o.headers['X-CSRFToken'] != 'tok2') {
        return jsonResponse({'code': 'csrf_failed', 'detail': 'x'}, status: 403);
      }
      return jsonResponse({'ok': true});
    });
    final dio = createApiDio(
        baseUrl: base, serverClock: ServerClock(), adapterOverride: adapter);

    final r = await dio.post<dynamic>('enrollments/', data: {});
    expect(r.statusCode, 200);
    expect(adapter.count('GET', 'auth/csrf/'), 2);
  });

  test('X-Server-Time updates the server clock offset', () async {
    final clock = ServerClock();
    final adapter = FakeAdapter((o) => jsonResponse(
          {'ok': true},
          headers: {'x-server-time': '2031-01-01T00:00:00Z'},
        ));
    final dio = createApiDio(
        baseUrl: base, serverClock: clock, adapterOverride: adapter);

    await dio.get<dynamic>('courses/');
    final diff = clock.now().toUtc().difference(DateTime.utc(2031, 1, 1)).abs();
    expect(diff, lessThan(const Duration(seconds: 5)));
    expect(clock.offset.inDays, greaterThan(365));
  });

  test('CSRF fetch failure surfaces as a DioException', () async {
    final adapter = FakeAdapter((o) => jsonResponse({'detail': 'down'}, status: 500));
    final dio = createApiDio(
        baseUrl: base, serverClock: ServerClock(), adapterOverride: adapter);
    expect(dio.post<dynamic>('enrollments/', data: {}), throwsA(isA<DioException>()));
  });
}
