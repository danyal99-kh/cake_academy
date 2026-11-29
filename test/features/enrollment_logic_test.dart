import 'package:cake_academy/core/errors/failures.dart';
import 'package:cake_academy/core/mock/mock_database.dart';
import 'package:cake_academy/features/authentication/domain/app_user.dart';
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

  // basic-cake-baking: s1 capacity 12 (7 seeded) => 5 free; s2 is full.
  int reserved(String sessionId) =>
      db.sessions().firstWhere((s) => s.id == sessionId).reservedCount;

  Enrollment enroll(int i, {String slug = 'basic-cake-baking', String session = 's1'}) =>
      db.createEnrollment(student: student(i), courseSlug: slug, sessionId: session);

  setUp(() {
    now = DateTime(2026, 6, 1, 10);
    db = MockDatabase(clock: () => now);
  });

  test('creates a PENDING_PAYMENT enrollment with a 6h reservation', () {
    final e = enroll(1);
    expect(e.status, EnrollmentStatus.pendingPayment);
    expect(e.reservationExpiresAt, now.add(const Duration(hours: 6)));
    expect(e.trackingCode, matches(RegExp(r'^CK-[A-Z2-9]{6}$')));
    expect(reserved('s1'), 8);
  });

  test('duplicate active enrollment for the same session is rejected', () {
    final first = enroll(1);
    expect(
      () => enroll(1),
      throwsA(isA<DuplicateEnrollmentFailure>()
          .having((f) => f.existingEnrollmentId, 'id', first.id)),
    );
  });

  test('capacity is enforced and never goes negative', () {
    for (var i = 1; i <= 5; i++) {
      enroll(i);
    }
    expect(reserved('s1'), 12);
    expect(() => enroll(6), throwsA(isA<CapacityFailure>()));
    expect(reserved('s1'), 12);
  });

  test('full or closed sessions cannot be booked', () {
    expect(() => enroll(1, session: 's2'), throwsA(isA<CapacityFailure>()));
    expect(
      () => enroll(1, slug: 'mirror-glaze-modern', session: 's9'),
      throwsA(isA<ValidationFailure>()),
    );
  });

  test('no receipt report within 6h => EXPIRED and capacity released', () {
    final e = enroll(1);
    now = now.add(const Duration(hours: 5, minutes: 59));
    expect(db.enrollmentById(e.id).status, EnrollmentStatus.pendingPayment);
    expect(reserved('s1'), 8);

    now = now.add(const Duration(minutes: 2));
    final expired = db.enrollmentById(e.id);
    expect(expired.status, EnrollmentStatus.expired);
    expect(reserved('s1'), 7);
    expect(expired.events.last.status, EnrollmentStatus.expired);

    // The student can enroll again after expiry.
    expect(enroll(1).status, EnrollmentStatus.pendingPayment);
  });

  test('reporting payment moves to PENDING_REVIEW and never approves', () {
    final e = enroll(1);
    now = now.add(const Duration(hours: 1));
    final r = db.reportPayment(studentId: 'st1', enrollmentId: e.id);
    expect(r.status, EnrollmentStatus.pendingReview);
    expect(r.status, isNot(EnrollmentStatus.confirmed));
    expect(r.reviewExpiresAt, now.add(const Duration(hours: 24)));
    expect(reserved('s1'), 8);

    // The 6h reservation timer no longer applies once reported.
    now = now.add(const Duration(hours: 10));
    expect(db.enrollmentById(e.id).status, EnrollmentStatus.pendingReview);
  });

  test('reporting payment after the 6h window fails', () {
    final e = enroll(1);
    now = now.add(const Duration(hours: 7));
    expect(
      () => db.reportPayment(studentId: 'st1', enrollmentId: e.id),
      throwsA(isA<ConflictFailure>()),
    );
    expect(db.enrollmentById(e.id).status, EnrollmentStatus.expired);
  });

  test('review not done within 24h => EXPIRED and capacity released', () {
    final e = enroll(1);
    db.reportPayment(studentId: 'st1', enrollmentId: e.id);
    now = now.add(const Duration(hours: 23));
    expect(db.enrollmentById(e.id).status, EnrollmentStatus.pendingReview);
    now = now.add(const Duration(hours: 2));
    expect(db.enrollmentById(e.id).status, EnrollmentStatus.expired);
    expect(reserved('s1'), 7);
  });

  test('approve => CONFIRMED keeps the seat; reject => REJECTED releases it', () {
    final a = enroll(1);
    final b = enroll(2);
    db.reportPayment(studentId: 'st1', enrollmentId: a.id);
    db.reportPayment(studentId: 'st2', enrollmentId: b.id);
    expect(reserved('s1'), 9);

    expect(db.approve(a.id).status, EnrollmentStatus.confirmed);
    expect(reserved('s1'), 9);

    expect(db.reject(b.id).status, EnrollmentStatus.rejected);
    expect(reserved('s1'), 8);

    // A rejected student may try again.
    expect(enroll(2).status, EnrollmentStatus.pendingPayment);
  });

  test('admin cannot approve or reject an unreported enrollment', () {
    final e = enroll(1);
    expect(() => db.approve(e.id), throwsA(isA<ConflictFailure>()));
    expect(() => db.reject(e.id), throwsA(isA<ConflictFailure>()));
  });

  test('students cannot read or modify other students enrollments', () {
    final e = enroll(1);
    expect(() => db.enrollmentById(e.id, studentId: 'st2'),
        throwsA(isA<NotFoundFailure>()));
    expect(() => db.reportPayment(studentId: 'st2', enrollmentId: e.id),
        throwsA(isA<NotFoundFailure>()));
  });

  test('tracking codes are unique', () {
    // online-cupcake-macaron s8: capacity 50, 12 seeded => 38 free.
    final codes = <String>{};
    for (var i = 1; i <= 30; i++) {
      codes.add(enroll(i, slug: 'online-cupcake-macaron', session: 's8').trackingCode);
    }
    expect(codes.length, 30);
  });

  test('enrollments persist across database instances', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db1 = MockDatabase(prefs: prefs, clock: () => now);
    final e = db1.createEnrollment(
      student: student(1),
      courseSlug: 'basic-cake-baking',
      sessionId: 's1',
    );
    final db2 = MockDatabase(prefs: prefs, clock: () => now);
    final loaded = db2.enrollmentsFor('st1');
    expect(loaded.single.id, e.id);
    expect(loaded.single.trackingCode, e.trackingCode);
    expect(db2.sessions().firstWhere((s) => s.id == 's1').reservedCount, 8);
  });
}
