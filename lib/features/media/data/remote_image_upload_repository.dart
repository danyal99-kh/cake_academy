import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/api_mappers.dart';
import '../../../core/network/error_mapper.dart';
import '../domain/image_upload_repository.dart';
import '../domain/image_validation.dart';

/// `POST admin/uploads/images/` (multipart field `image`) -> `{ "url": "..." }`.
/// The client pre-checks type/size for fast feedback; the server MUST validate
/// the content again, re-encode the image and store it under a random name.
class RemoteImageUploadRepository implements ImageUploadRepository {
  RemoteImageUploadRepository(this._dio);
  final Dio _dio;

  @override
  Future<String> uploadImage({
    required Uint8List bytes,
    required String fileName,
  }) =>
      guardApi(() async {
        validateImageBytes(bytes);
        final form = FormData.fromMap({
          'image': MultipartFile.fromBytes(bytes, filename: fileName),
        });
        final r = await _dio.post<dynamic>('admin/uploads/images/', data: form);
        final url = asMap(r.data)['url'] as String;
        if (url.isEmpty) throw const FormatException('empty url');
        return url;
      });
}
