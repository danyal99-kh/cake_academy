import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import '../network/network_providers.dart';
import '../storage/preferences_provider.dart';
import 'mock_database.dart';

/// Injectable clock. Mock mode: device clock (override in tests). Remote
/// mode: the SERVER clock, so timestamps match the backend's timestamps.
final clockProvider = Provider<Clock>((ref) {
  if (AppConfig.isMock) return DateTime.now;
  return ref.watch(serverClockProvider).now;
});

final mockDatabaseProvider = Provider<MockDatabase>(
  (ref) => MockDatabase(
    prefs: ref.watch(sharedPreferencesProvider),
    clock: ref.watch(clockProvider),
  ),
);
