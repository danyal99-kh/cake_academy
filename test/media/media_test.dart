import 'dart:convert';
import 'dart:typed_data';

import 'package:cake_academy/core/errors/failures.dart';
import 'package:cake_academy/core/media/uploaded_images.dart';
import 'package:cake_academy/core/network/api_client.dart';
import 'package:cake_academy/core/network/api_mappers.dart';
import 'package:cake_academy/core/network/server_clock.dart';
import 'package:cake_academy/features/academy/domain/academy_settings.dart';
import 'package:cake_academy/features/media/data/mock_image_upload_repository.dart';
import 'package:cake_academy/features/media/data/remote_image_upload_repository.dart';
import 'package:cake_academy/features/media/domain/image_validation.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../network/support.dart';

Uint8List jpeg() => Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 0, 0x10, 0x4A, 0x46]);
Uint8List png() =>
    Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0]);
Uint8List webp() => Uint8List.fromList(
    [0x52, 0x49, 0x46, 0x46, 1, 0, 0, 0, 0x57, 0x45, 0x42, 0x50, 0x56]);

void main() {
  group('validateImageBytes', () {
    test('accepts JPEG, PNG and WebP by content', () {
      expect(validateImageBytes(jpeg()), 'image/jpeg');
      expect(validateImageBytes(png()), 'image/png');
      expect(validateImageBytes(webp()), 'image/webp');
    });

    test('rejects empty files, SVG/text and other formats', () {
      expect(() => validateImageBytes(Uint8List(0)), throwsA(isA<ValidationFailure>()));
      expect(
        () => validateImageBytes(Uint8List.fromList(utf8.encode('<svg onload="x()"></svg>'))),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => validateImageBytes(Uint8List.fromList(utf8.encode('GIF89a......'))),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('a renamed file is judged by its bytes, not its extension', () {
      // A text file called photo.jpg is still rejected: only bytes are checked.
      expect(
        () => validateImageBytes(Uint8List.fromList(utf8.encode('not an image'))),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('rejects files over 5 MB', () {
      final big = Uint8List(kMaxImageBytes + 1)..setRange(0, 3, [0xFF, 0xD8, 0xFF]);
      expect(() => validateImageBytes(big), throwsA(isA<ValidationFailure>()));
      final ok = Uint8List(kMaxImageBytes)..setRange(0, 3, [0xFF, 0xD8, 0xFF]);
      expect(validateImageBytes(ok), 'image/jpeg');
    });
  });

  group('MockImageUploadRepository', () {
    late SharedPreferences prefs;
    late MockImageUploadRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      repo = MockImageUploadRepository(prefs, latency: Duration.zero);
    });

    test('stores the bytes and returns a mock-upload reference', () async {
      final ref = await repo.uploadImage(bytes: png(), fileName: 'a.png');
      expect(ref, startsWith(kMockUploadScheme));
      final id = mockUploadId(ref)!;
      expect(loadMockImage(prefs, id), png());
    });

    test('every upload gets a different reference', () async {
      final a = await repo.uploadImage(bytes: jpeg(), fileName: 'a.jpg');
      final b = await repo.uploadImage(bytes: jpeg(), fileName: 'a.jpg');
      expect(a, isNot(b));
    });

    test('invalid files are rejected and nothing is stored', () async {
      await expectLater(
        repo.uploadImage(bytes: Uint8List.fromList(utf8.encode('hello')), fileName: 'x.jpg'),
        throwsA(isA<ValidationFailure>()),
      );
      expect(prefs.getKeys().where((k) => k.startsWith(kMockImageKeyPrefix)), isEmpty);
    });

    test('mockUploadId only matches the mock scheme', () {
      expect(mockUploadId('mock-upload://abc'), 'abc');
      expect(mockUploadId('https://cdn.example.com/a.jpg'), isNull);
      expect(mockUploadId('assets/images/x.jpg'), isNull);
    });
  });

  group('RemoteImageUploadRepository', () {
    Dio dioWith(FakeAdapter a) => createApiDio(
        baseUrl: 'http://test/api/v1/', serverClock: ServerClock(), adapterOverride: a);

    FakeAdapter adapterFor(ResponseBody Function(RequestOptions o) routes) =>
        FakeAdapter((o) {
          if (o.uri.path.endsWith('auth/csrf/')) return jsonResponse({'csrf_token': 'tok'});
          return routes(o);
        });

    test('posts multipart field "image" and returns the server URL', () async {
      final a = adapterFor((o) => jsonResponse({'url': 'https://cdn.example.com/x.jpg'}, status: 201));
      final url = await RemoteImageUploadRepository(dioWith(a))
          .uploadImage(bytes: jpeg(), fileName: 'photo.jpg');

      expect(url, 'https://cdn.example.com/x.jpg');
      final post = a.requests.firstWhere((r) => r.method == 'POST' && r.uri.path.endsWith('/uploads/images/'));
      expect(post.uri.path, '/api/v1/admin/uploads/images/');
      final form = post.data as FormData;
      expect(form.files.single.key, 'image');
      expect(form.files.single.value.filename, 'photo.jpg');
      expect(post.headers['X-CSRFToken'], 'tok');
    });

    test('invalid files never reach the network', () async {
      final a = adapterFor((o) => jsonResponse({'url': 'x'}));
      await expectLater(
        RemoteImageUploadRepository(dioWith(a))
            .uploadImage(bytes: Uint8List.fromList(utf8.encode('nope')), fileName: 'x.jpg'),
        throwsA(isA<ValidationFailure>()),
      );
      expect(a.requests, isEmpty);
    });

    test('server limits map to Persian validation failures', () async {
      final tooLarge = adapterFor((o) => jsonResponse({}, status: 413));
      await expectLater(
        RemoteImageUploadRepository(dioWith(tooLarge)).uploadImage(bytes: jpeg(), fileName: 'a.jpg'),
        throwsA(isA<ValidationFailure>()),
      );
      final badType = adapterFor((o) => jsonResponse({'detail': 'نوع فایل مجاز نیست.'}, status: 415));
      await expectLater(
        RemoteImageUploadRepository(dioWith(badType)).uploadImage(bytes: jpeg(), fileName: 'a.jpg'),
        throwsA(isA<ValidationFailure>()
            .having((f) => f.message, 'message', 'نوع فایل مجاز نیست.')),
      );
    });

    test('forbidden for non-admin sessions; offline => NetworkFailure', () async {
      final forbidden = adapterFor((o) => jsonResponse({'detail': 'x'}, status: 403));
      await expectLater(
        RemoteImageUploadRepository(dioWith(forbidden)).uploadImage(bytes: jpeg(), fileName: 'a.jpg'),
        throwsA(isA<ForbiddenFailure>()),
      );
      final offline = FakeAdapter((o) {
        if (o.uri.path.endsWith('auth/csrf/')) return jsonResponse({'csrf_token': 'tok'});
        throw DioException.connectionError(requestOptions: o, reason: 'offline');
      });
      await expectLater(
        RemoteImageUploadRepository(dioWith(offline)).uploadImage(bytes: jpeg(), fileName: 'a.jpg'),
        throwsA(isA<NetworkFailure>()),
      );
    });
  });

  group('settings images', () {
    test('old saved settings without image fields fall back to defaults', () {
      final old = AcademySettings.placeholder().toJson()
        ..remove('heroImage')
        ..remove('aboutImage')
        ..remove('instructorImage')
        ..remove('workshopImage');
      final s = AcademySettings.fromJson(old);
      expect(s.heroImage, AcademySettings.placeholder().heroImage);
    });

    test('image references round-trip through JSON (mock and API shapes)', () {
      final s = AcademySettings.placeholder().copyWith(
        heroImage: 'mock-upload://abc',
        workshopImage: 'https://cdn.example.com/w.jpg',
      );
      expect(AcademySettings.fromJson(s.toJson()).heroImage, 'mock-upload://abc');

      final api = settingsToJson(s);
      expect(api['hero_image'], 'mock-upload://abc');
      expect(settingsFromJson(api).workshopImage, 'https://cdn.example.com/w.jpg');
      // API payload without image keys still parses.
      final bare = Map<String, dynamic>.from(api)
        ..remove('hero_image')
        ..remove('about_image')
        ..remove('instructor_image')
        ..remove('workshop_image');
      expect(settingsFromJson(bare).heroImage, AcademySettings.placeholder().heroImage);
    });
  });
}
