import 'academy_settings.dart';

abstract class SettingsRepository {
  Future<AcademySettings> getSettings();
  Future<AcademySettings> updateSettings(AcademySettings settings);
}
