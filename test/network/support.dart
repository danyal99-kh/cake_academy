import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// Scriptable HTTP adapter: no real network in tests.
class FakeAdapter implements HttpClientAdapter {
  FakeAdapter(this.handler);

  final ResponseBody Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  int count(String method, String pathEnd) => requests
      .where((r) => r.method == method && r.uri.path.endsWith(pathEnd))
      .length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonResponse(
  Object? body, {
  int status = 200,
  Map<String, String> headers = const {},
}) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        for (final e in headers.entries) e.key: [e.value],
      },
    );

// ---------- JSON fixtures (API contract shapes) ----------
Map<String, dynamic> userJson({String role = 'student'}) => {
      'id': 7,
      'first_name': 'سارا',
      'last_name': 'احمدی',
      'mobile': '09121112233',
      'role': role,
    };

Map<String, dynamic> courseJson({String slug = 'basic-cake-baking'}) => {
      'id': 'c1',
      'slug': slug,
      'title': 'کیک‌پزی از صفر تا صد',
      'summary': 'خلاصه',
      'description': 'توضیحات',
      'cover_image': 'https://cdn.example.com/c1.jpg',
      'gallery': ['https://cdn.example.com/c1.jpg'],
      'type': 'in_person',
      'level': 'beginner',
      'category': 'baking',
      'price': 4800000,
      'duration_label': '8 جلسه',
      'instructor_name': 'مربی',
      'objectives': ['الف', 'ب'],
      'equipment': ['پیش‌بند'],
      'created_at': '2026-05-01T08:00:00Z',
      'is_published': true,
      'is_archived': false,
    };

Map<String, dynamic> sessionJson() => {
      'id': 's1',
      'course_id': 'c1',
      'title': 'گروه صبح',
      'capacity': 12,
      'reserved_count': 7,
      'registration_opens_at': '2026-05-20T00:00:00Z',
      'registration_closes_at': '2026-06-10T20:00:00Z',
      'start_date': '2026-06-12T06:30:00Z',
      'end_date': '2026-08-01T09:30:00Z',
      'location': 'تهران (نمونه)',
      'meetings': [
        {'start': '2026-06-12T06:30:00Z', 'end': '2026-06-12T09:30:00Z'},
      ],
      'registration_open': true,
    };

Map<String, dynamic> enrollmentJson({String status = 'pending_payment'}) => {
      'id': 'e1',
      'tracking_code': 'CK-7H3KQ9',
      'student_id': 7,
      'student_name': 'سارا احمدی',
      'student_mobile': '09121112233',
      'course_id': 'c1',
      'course_slug': 'basic-cake-baking',
      'course_title': 'کیک‌پزی از صفر تا صد',
      'course_type': 'in_person',
      'session_id': 's1',
      'session_title': 'گروه صبح',
      'session_start': '2026-06-12T06:30:00Z',
      'session_location': 'تهران (نمونه)',
      'price': 4800000,
      'created_at': '2026-06-01T06:30:00Z',
      'reservation_expires_at': '2026-06-01T12:30:00Z',
      'review_expires_at': null,
      'status': status,
      'events': [
        {
          'at': '2026-06-01T06:30:00Z',
          'message': 'درخواست ثبت شد',
          'status': 'pending_payment',
        },
      ],
    };

Map<String, dynamic> settingsJson() => {
      'name': 'کیک سروه',
      'description': 'توضیحات',
      'phone': '09120000000',
      'telegram_username': '@academy_username',
      'bank_card_number': '1234 1234 1234 1234',
      'cardholder_name': 'نام آزمایشی',
      'address': 'نشانی',
      'instagram': '',
      'telegram_channel': '',
    };
