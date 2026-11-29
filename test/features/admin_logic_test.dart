import 'package:cake_academy/core/errors/failures.dart';
import 'package:cake_academy/core/mock/mock_database.dart';
import 'package:cake_academy/features/authentication/domain/app_user.dart';
import 'package:cake_academy/features/courses/data/mock_course_repository.dart';
import 'package:cake_academy/features/courses/domain/course_session.dart';
import 'package:cake_academy/features/enrollment/domain/enrollment.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppUser student(int i) => AppUser(
      id: 'st$i',
      firstName: 'هنرجو$i',
      lastName: 'آزمایشی',
      mobile: '0912000${i.toString().padLeft(4, '0')}',
      role: UserRole.student,
    );

void main() {
  late DateTime now;
  late MockDatabase db;

  Enrollment enroll(int i, {String session = 's1'}) => db.createEnrollment(
      student: student(i), courseSlug: 'basic-cake-baking', sessionId: session);

  CourseSession newSession({String courseId = 'c1', int capacity = 5}) {
    final start = DateTime(now.year, now.month, now.day + 20, 10);
    return CourseSession(
      id: '',
      courseId: courseId,
      title: 'گروه جدید',
      capacity: capacity,
      reservedCount: 0,
      registrationOpensAt: DateTime(now.year, now.month, now.day),
      registrationClosesAt: DateTime(now.year, now.month, now.day + 19, 23, 59),
      startDate: start,
      endDate: start.add(const Duration(days: 30)),
      location: 'محل آزمایشی',
      meetings: [
        MeetingTime(start: start, end: start.add(const Duration(hours: 3))),
      ],
    );
  }

  setUp(() {
    now = DateTime(2026, 6, 1, 10);
    db = MockDatabase(clock: () => now);
  });

  group('courses', () {
    test('slug format and uniqueness are validated', () {
      final base = db.courses.first;
      expect(() => db.saveCourse(base.copyWith(id: '', slug: 'Bad Slug')),
          throwsA(isA<ValidationFailure>()));
      expect(() => db.saveCourse(base.copyWith(id: '', slug: base.slug)),
          throwsA(isA<ConflictFailure>()));
    });

    test('create then edit a course', () {
      final created = db.saveCourse(
          db.courses.first.copyWith(id: '', slug: 'new-course', title: 'دوره جدید'));
      expect(created.id, isNotEmpty);
      expect(db.courses.any((c) => c.id == created.id), isTrue);

      final edited = db.saveCourse(created.copyWith(title: 'عنوان ویرایش‌شده'));
      expect(edited.title, 'عنوان ویرایش‌شده');
      expect(db.courses.where((c) => c.id == created.id).length, 1);
    });

    test('publish / archive rules; archived courses disappear from the public site',
        () async {
      final repo = MockCourseRepository(db, latency: Duration.zero);
      const slug = 'basic-cake-baking';
      final id = db.courses.firstWhere((c) => c.slug == slug).id;

      db.setCoursePublished(id, false);
      expect((await repo.getPublishedCourses()).any((o) => o.course.id == id), isFalse);
      db.setCoursePublished(id, true);
      expect((await repo.getPublishedCourses()).any((o) => o.course.id == id), isTrue);

      final archived = db.setCourseArchived(id, true);
      expect(archived.isArchived, isTrue);
      expect(archived.isPublished, isFalse);
      expect(() => db.setCoursePublished(id, true), throwsA(isA<ValidationFailure>()));

      final restored = db.setCourseArchived(id, false);
      expect(restored.isArchived, isFalse);
      expect(restored.isPublished, isFalse); // comes back as a draft
    });

    test('archiving keeps enrollment history (nothing is deleted)', () {
      final e = enroll(1);
      final courseId = db.courses.firstWhere((c) => c.slug == 'basic-cake-baking').id;
      db.setCourseArchived(courseId, true);
      expect(db.courses.any((c) => c.id == courseId), isTrue);
      expect(db.enrollmentById(e.id).courseTitle, isNotEmpty);
      expect(db.enrollmentCountForCourse(courseId), 1);
    });
  });

  group('sessions', () {
    test('create session starts with zero reservations', () {
      final s = db.saveSession(newSession());
      expect(s.id, isNotEmpty);
      expect(s.reservedCount, 0);
      expect(db.sessions().any((x) => x.id == s.id), isTrue);
    });

    test('validation: capacity, registration window, dates, meetings', () {
      expect(() => db.saveSession(newSession(capacity: 0)),
          throwsA(isA<ValidationFailure>()));
      final s = newSession();
      expect(
        () => db.saveSession(s.copyWith(registrationClosesAt: s.registrationOpensAt)),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => db.saveSession(s.copyWith(endDate: s.startDate.subtract(const Duration(days: 1)))),
        throwsA(isA<ValidationFailure>()),
      );
      expect(
        () => db.saveSession(s.copyWith(meetings: [
          MeetingTime(start: s.startDate, end: s.startDate),
        ])),
        throwsA(isA<ValidationFailure>()),
      );
    });

    test('capacity cannot drop below current reservations', () {
      // s1: capacity 12, 7 seeded. One live enrollment => 8 used.
      enroll(1);
      final s1 = db.sessions().firstWhere((s) => s.id == 's1');
      expect(() => db.saveSession(s1.copyWith(capacity: 7)),
          throwsA(isA<ValidationFailure>()));
      expect(db.saveSession(s1.copyWith(capacity: 8)).capacity, 8);
      // Raising capacity frees seats for new students.
      expect(db.saveSession(s1.copyWith(capacity: 20)).remaining, 12);
    });

    test('a session with enrollments cannot move to another course', () {
      enroll(1);
      final s1 = db.sessions().firstWhere((s) => s.id == 's1');
      expect(() => db.saveSession(s1.copyWith(courseId: 'c2')),
          throwsA(isA<ValidationFailure>()));
    });

    test('closing registration blocks new enrollments; reopening allows them', () {
      db.setRegistrationOpen('s1', false);
      expect(() => enroll(1), throwsA(isA<ValidationFailure>()));
      db.setRegistrationOpen('s1', true);
      expect(enroll(1).status, EnrollmentStatus.pendingPayment);
    });
  });

  group('stats and activity', () {
    test('seed counts', () {
      final s = db.stats();
      expect(s.totalCourses, 8);
      expect(s.publishedCourses, 7);
      expect(s.activeSessions, 8);
      db.setRegistrationOpen('s1', false);
      expect(db.stats().activeSessions, 7);
    });

    test('enrollment status counters and expiring reservations', () {
      final a = enroll(1);
      enroll(2);
      db.reportPayment(studentId: 'st1', enrollmentId: a.id);

      var s = db.stats();
      expect(s.pendingReview, 1);
      expect(s.pendingPayment, 1);
      expect(s.confirmed, 0);
      expect(s.expiringReservations, 0);

      now = now.add(const Duration(hours: 4, minutes: 30)); // 90 min before 6h expiry
      expect(db.stats().expiringReservations, 1);

      db.approve(a.id);
      s = db.stats();
      expect(s.confirmed, 1);
      expect(s.pendingReview, 0);
    });

    test('recent activity is newest-first and limited', () {
      final a = enroll(1);
      now = now.add(const Duration(minutes: 5));
      db.reportPayment(studentId: 'st1', enrollmentId: a.id);
      final items = db.recentActivity(limit: 1);
      expect(items.length, 1);
      expect(items.first.enrollmentId, a.id);
      expect(items.first.message, contains('فیش'));
    });
  });

  test('catalog and settings persist across database instances', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db1 = MockDatabase(prefs: prefs, clock: () => now);
    final created = db1.saveCourse(
        db1.courses.first.copyWith(id: '', slug: 'persisted-course', title: 'ماندگار'));
    final session = db1.saveSession(newSession(courseId: created.id));
    db1.updateSettings(
        db1.settings.copyWith(name: 'نام جدید', bankCardNumber: '1234 1234 1234 1234'));

    final db2 = MockDatabase(prefs: prefs, clock: () => now);
    expect(db2.courses.any((c) => c.slug == 'persisted-course'), isTrue);
    expect(db2.sessions().any((s) => s.id == session.id), isTrue);
    expect(db2.settings.name, 'نام جدید');
    expect(db2.settings.isPaymentPlaceholder, isFalse);
  });
}
