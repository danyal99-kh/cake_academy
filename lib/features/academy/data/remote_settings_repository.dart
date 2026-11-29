import 'package:dio/dio.dart';

import '../../../core/network/api_mappers.dart';
import '../../../core/network/error_mapper.dart';
import '../domain/academy_settings.dart';
import '../domain/settings_repository.dart';

class RemoteSettingsRepository implements SettingsRepository {
  RemoteSettingsRepository(this._dio);
  final Dio _dio;

  @override
  Future<AcademySettings> getSettings() => guardApi(() async {
        final r = await _dio.get<dynamic>('settings/public/');
        return settingsFromJson(r.data);
      });

  @override
  Future<AcademySettings> updateSettings(AcademySettings settings) =>
      guardApi(() async {
        final r = await _dio.put<dynamic>('admin/settings/',
            data: settingsToJson(settings));
        return settingsFromJson(r.data);
      });
}
