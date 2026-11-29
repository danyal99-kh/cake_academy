import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config/app_config.dart';
import '../../../core/mock/mock_providers.dart';
import '../../../core/network/network_providers.dart';
import '../data/mock_settings_repository.dart';
import '../data/remote_settings_repository.dart';
import '../domain/academy_settings.dart';
import '../domain/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  if (AppConfig.isMock) {
    return MockSettingsRepository(ref.watch(mockDatabaseProvider));
  }
  return RemoteSettingsRepository(ref.watch(dioProvider));
});

final academySettingsProvider = FutureProvider<AcademySettings>(
  (ref) => ref.watch(settingsRepositoryProvider).getSettings(),
);

/// Settings for display: the loaded values, or placeholders while loading.
final academySettingsOrDefaultProvider = Provider<AcademySettings>(
  (ref) =>
      ref.watch(academySettingsProvider).valueOrNull ??
      AcademySettings.placeholder(),
);
