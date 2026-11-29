import 'package:dio/dio.dart';

import 'http_adapter.dart';
import 'server_clock.dart';

/// Reads the server time from `X-Server-Time` (ISO 8601). The backend must
/// list it in Access-Control-Expose-Headers.
class ServerTimeInterceptor extends Interceptor {
  ServerTimeInterceptor(this._clock);
  final ServerClock _clock;

  @override
  void onResponse(Response<dynamic> response, ResponseInterceptorHandler handler) {
    final raw = response.headers.value('x-server-time');
    final parsed = raw == null ? null : DateTime.tryParse(raw);
    if (parsed != null) _clock.update(parsed);
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final raw = err.response?.headers.value('x-server-time');
    final parsed = raw == null ? null : DateTime.tryParse(raw);
    if (parsed != null) _clock.update(parsed);
    handler.next(err);
  }
}

/// Django-style CSRF for cookie sessions: fetch a token from
/// `GET auth/csrf/` once, send it as `X-CSRFToken` on unsafe methods, and
/// retry once if the server answers 403 `csrf_failed`.
class CsrfInterceptor extends Interceptor {
  CsrfInterceptor(this._dio, this._tokenDio);

  final Dio _dio;
  final Dio _tokenDio;
  String? _token;

  static const _unsafe = {'POST', 'PUT', 'PATCH', 'DELETE'};

  Future<String> _fetchToken() async {
    final r = await _tokenDio.get<Map<String, dynamic>>('auth/csrf/');
    final token = r.data?['csrf_token'] as String?;
    if (token == null || token.isEmpty) {
      throw DioException(
        requestOptions: r.requestOptions,
        message: 'Missing csrf_token in auth/csrf/ response',
      );
    }
    return token;
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (_unsafe.contains(options.method.toUpperCase())) {
      try {
        _token ??= await _fetchToken();
        options.headers['X-CSRFToken'] = _token;
      } on DioException catch (e) {
        return handler.reject(e);
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final data = err.response?.data;
    final csrfFailed = err.response?.statusCode == 403 &&
        data is Map &&
        data['code'] == 'csrf_failed';
    if (csrfFailed && err.requestOptions.extra['csrf_retried'] != true) {
      _token = null;
      try {
        final opts = err.requestOptions;
        opts.extra['csrf_retried'] = true;
        final response = await _dio.fetch<dynamic>(opts);
        return handler.resolve(response);
      } on DioException catch (e) {
        return handler.next(e);
      }
    }
    handler.next(err);
  }
}

/// Builds the app Dio. [adapterOverride] is for tests.
Dio createApiDio({
  required String baseUrl,
  required ServerClock serverClock,
  HttpClientAdapter? adapterOverride,
}) {
  Dio build() {
    final dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 20),
      headers: {'Accept': 'application/json'},
      contentType: Headers.jsonContentType,
      responseType: ResponseType.json,
    ));
    if (adapterOverride != null) {
      dio.httpClientAdapter = adapterOverride;
    } else {
      configureHttpAdapter(dio);
    }
    return dio;
  }

  final dio = build();
  final tokenDio = build();
  dio.interceptors.addAll([
    ServerTimeInterceptor(serverClock),
    CsrfInterceptor(dio, tokenDio),
  ]);
  return dio;
}
