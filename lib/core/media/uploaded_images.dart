import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../storage/preferences_provider.dart';

/// MOCK mode only: uploaded images live in the browser (SharedPreferences) and
/// are referenced as `mock-upload://<id>`. In remote mode the server returns
/// normal https URLs and none of this is used.
const kMockUploadScheme = 'mock-upload://';
const kMockImageKeyPrefix = 'mock_img_';

String? mockUploadId(String source) =>
    source.startsWith(kMockUploadScheme)
        ? source.substring(kMockUploadScheme.length)
        : null;

Uint8List? loadMockImage(SharedPreferences prefs, String id) {
  final raw = prefs.getString('$kMockImageKeyPrefix$id');
  if (raw == null) return null;
  try {
    return base64Decode(raw);
  } on FormatException {
    return null;
  }
}

/// Decoded once per image id, then cached by Riverpod.
final uploadedImageProvider = Provider.family<Uint8List?, String>(
  (ref, id) => loadMockImage(ref.watch(sharedPreferencesProvider), id),
);
