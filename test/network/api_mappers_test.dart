import 'package:cake_academy/core/network/api_mappers.dart';
import 'package:cake_academy/features/authentication/domain/app_user.dart';
import 'package:cake_academy/features/courses/domain/course.dart';
import 'package:cake_academy/features/enrollment/domain/enrollment.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  test('user mapping (numeric ids become strings)', () {
    final u = userFromJson(userJson(role: 'admin'));
    expect(u.id, '7');
    expect(u.role, UserRole.admin);
    expect(u.mobile, '09121112233');
  });

  test('course mapping and payload', () {
    final c = courseFromJson(courseJson());
    expect(c.type, CourseType.inPerson);
    expect(c.price, 4800000);
    expect(c.objectives, ['الف', 'ب']);
    expect(c.createdAt.toUtc(), DateTime.utc(2026, 5, 1, 8));

    final payload = courseToJson(c);
    expect(payload['type'], 'in_person');
    expect(payload['cover_image'], c.coverImage);
    expect(payload.containsKey('id'), isFalse); // server owns ids
    expect(payload.containsKey('created_at'), isFalse);
  });

  test('session mapping with meetings and payload round trip', () {
    final s = sessionFromJson(sessionJson());
    expect(s.capacity, 12);
    expect(s.remaining, 5);
    expect(s.meetings.single.start.toUtc(), DateTime.utc(2026, 6, 12, 6, 30));

    final back = sessionToJson(s);
    expect(back['course_id'], 'c1');
    expect((back['meetings'] as List).length, 1);
    expect(back['registration_open'], isTrue);
  });

  test('enrollment mapping keeps server timestamps and status', () {
    final e = enrollmentFromJson(enrollmentJson());
    expect(e.status, EnrollmentStatus.pendingPayment);
    expect(e.trackingCode, 'CK-7H3KQ9');
    expect(e.studentId, '7');
    expect(e.reservationExpiresAt?.toUtc(), DateTime.utc(2026, 6, 1, 12, 30));
    expect(e.reviewExpiresAt, isNull);
    expect(e.events.single.status, EnrollmentStatus.pendingPayment);
  });

  test('every enrollment status round-trips', () {
    for (final s in EnrollmentStatus.values) {
      expect(enrollmentStatusFromApi(enrollmentStatusToApi(s)), s);
    }
    expect(() => enrollmentStatusFromApi('nope'), throwsFormatException);
    expect(() => courseTypeFromApi('nope'), throwsFormatException);
  });

  test('overview + list helpers', () {
    final o = overviewFromJson({
      'course': courseJson(),
      'sessions': [sessionJson()],
    });
    expect(o.sessions.length, 1);
    expect(resultsOf({'results': [1, 2]}), [1, 2]);
    expect(resultsOf([3]), [3]);
  });

  test('settings round trip', () {
    final s = settingsFromJson(settingsJson());
    expect(s.isPaymentPlaceholder, isFalse);
    expect(settingsToJson(s)['telegram_username'], '@academy_username');
  });

  test('dashboard mapping', () {
    final d = dashboardFromJson({
      'stats': {
        'total_courses': 8, 'published_courses': 7, 'active_sessions': 5,
        'total_students': 20, 'pending_review': 2, 'pending_payment': 3,
        'confirmed': 9, 'expiring_reservations': 1,
      },
      'activity': [
        {
          'at': '2026-06-01T07:00:00Z',
          'message': 'فیش اعلام شد',
          'enrollment_id': 'e1',
          'student_name': 'سارا',
          'course_title': 'دوره',
        },
      ],
    });
    expect(d.stats.pendingReview, 2);
    expect(d.activity.single.enrollmentId, 'e1');
  });
}
