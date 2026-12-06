import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

class PickedImage {
  const PickedImage(this.bytes, this.name);
  final Uint8List bytes;
  final String name;
}

/// Opens the phone/desktop gallery. Abstracted so tests can fake it.
abstract class ImagePickerService {
  Future<PickedImage?> pickOne();
  Future<List<PickedImage>> pickMany();
}

class DeviceImagePickerService implements ImagePickerService {
  DeviceImagePickerService([ImagePicker? picker])
      : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  // The picker downscales/compresses, so photos straight from a phone camera
  // (often 5-12 MB) stay small enough to upload.
  static const double _maxSide = 1920; // was 1280
  static const int _quality = 88; // was 78

  Future<PickedImage> _read(XFile f) async =>
      PickedImage(await f.readAsBytes(), f.name);

  @override
  Future<PickedImage?> pickOne() async {
    final f = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: _maxSide,
      maxHeight: _maxSide,
      imageQuality: _quality,
    );
    return f == null ? null : _read(f);
  }

  @override
  Future<List<PickedImage>> pickMany() async {
    final files = await _picker.pickMultiImage(
      maxWidth: _maxSide,
      maxHeight: _maxSide,
      imageQuality: _quality,
    );
    return [for (final f in files) await _read(f)];
  }
}
