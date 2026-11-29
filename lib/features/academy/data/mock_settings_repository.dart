import '../../../core/mock/mock_database.dart';
import '../domain/academy_settings.dart';
import '../domain/settings_repository.dart';

class MockSettingsRepository implements SettingsRepository {
  MockSettingsRepository(
    this._db, {
    this.latency = const Duration(milliseconds: 150),
  });

  final MockDatabase _db;
  final Duration latency;

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<AcademySettings> getSettings() async {
    await _wait();
    return _db.settings;
  }

  @override
  Future<AcademySettings> updateSettings(AcademySettings settings) async {
    await _wait();
    return _db.updateSettings(settings);
  }
}
