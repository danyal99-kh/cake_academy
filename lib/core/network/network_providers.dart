import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import 'api_client.dart';
import 'server_clock.dart';

final serverClockProvider = Provider<ServerClock>((ref) => ServerClock());

/// Shared Dio for remote mode: base URL `<API_BASE_URL>/api/v1/`.
final dioProvider = Provider<Dio>(
  (ref) => createApiDio(
    baseUrl: AppConfig.normalizedApiBaseUrl,
    serverClock: ref.watch(serverClockProvider),
  ),
);
