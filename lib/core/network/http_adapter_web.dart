import 'package:dio/browser.dart';
import 'package:dio/dio.dart';

/// Flutter Web: send/receive httpOnly cookies (session) cross-origin.
/// Requires CORS with Access-Control-Allow-Credentials and an explicit origin.
void configureHttpAdapter(Dio dio) {
  dio.httpClientAdapter = BrowserHttpClientAdapter(withCredentials: true);
}
