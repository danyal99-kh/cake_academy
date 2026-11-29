import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/failures.dart';
import '../../../core/media/uploaded_images.dart';
import '../domain/image_upload_repository.dart';
import '../domain/image_validation.dart';

/// MOCK: keeps the (already compressed) image in browser storage. Browser
/// storage is small (~5 MB), so this is only for demos; real uploads go to
/// the server in remote mode.
class MockImageUploadRepository implements ImageUploadRepository {
  MockImageUploadRepository(
    this._prefs, {
    this.latency = const Duration(milliseconds: 300),
    Random? random,
  }) : _random = random ?? Random();

  final SharedPreferences _prefs;
  final Duration latency;
  final Random _random;

  @override
  Future<String> uploadImage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    validateImageBytes(bytes);

    final id =
        '${DateTime.now().microsecondsSinceEpoch}-${_random.nextInt(1 << 20)}';
    bool saved;
    try {
      saved = await _prefs.setString('$kMockImageKeyPrefix$id', base64Encode(bytes));
    } catch (_) {
      saved = false;
    }
    if (!saved) {
      throw const UnknownFailure(
        'حافظه آزمایشی مرورگر پر است. تصویر کوچک‌تری انتخاب کنید یا از حالت واقعی (سرور) استفاده کنید.',
      );
    }
    return '$kMockUploadScheme$id';
  }
}
