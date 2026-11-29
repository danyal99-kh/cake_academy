import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config/app_config.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/storage/preferences_provider.dart';
import '../data/mock_image_upload_repository.dart';
import '../data/remote_image_upload_repository.dart';
import '../domain/image_upload_repository.dart';
import 'image_picker_service.dart';

final imageUploadRepositoryProvider = Provider<ImageUploadRepository>((ref) {
  if (AppConfig.isMock) {
    return MockImageUploadRepository(ref.watch(sharedPreferencesProvider));
  }
  return RemoteImageUploadRepository(ref.watch(dioProvider));
});

final imagePickerServiceProvider =
    Provider<ImagePickerService>((ref) => DeviceImagePickerService());
