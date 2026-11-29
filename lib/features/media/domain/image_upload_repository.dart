import 'dart:typed_data';

/// Uploads one image and returns the reference to store on the course/settings:
/// an https URL in remote mode, `mock-upload://id` in mock mode.
/// Failures: [ValidationFailure] (type/size), [NetworkFailure], [UnknownFailure].
abstract class ImageUploadRepository {
  Future<String> uploadImage({
    required Uint8List bytes,
    required String fileName,
  });
}
