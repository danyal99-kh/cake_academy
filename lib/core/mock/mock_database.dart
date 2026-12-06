import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/academy/domain/academy_settings.dart';
import '../../features/admin/domain/admin_models.dart';
import '../../features/authentication/domain/app_user.dart';
import '../../features/courses/data/mock_course_data.dart';
import '../../features/courses/domain/course.dart';
import '../../features/courses/domain/course_session.dart';
import '../../features/enrollment/domain/enrollment.dart';
import '../errors/failures.dart';

typedef Clock = DateTime Function();

/// Single in-memory source of truth for MOCK mode, shared by the course,
/// enrollment, settings (and later admin) repositories so capacity, statuses
/// and settings stay consistent across student and admin views.
///
/// Seat usage is DERIVED: seeded reservations + active enrollments. Expiry is
/// evaluated lazily against [Clock]. Enrollments persist in SharedPreferences.
/// The real backend must enforce all of this with transactions/row locking.
class MockDatabase {
  MockDatabase({SharedPreferences? prefs, Clock? clock, Random? random})
      : _prefs = prefs,
        _clock = clock ?? DateTime.now,
        _random = random ?? Random.secure() {
    final now = _clock();
    courses = MockCourseData.courses(now);
    _baseSessions = MockCourseData.sessions(now);
    settings = AcademySettings.placeholder();
    _loadCatalog();
    _loadSettings();
    _loadEnrollments();
  }

  static const reservationDuration = Duration(hours: 6);
  static const reviewDuration = Duration(hours: 24);
  static const _enrollmentsKey = 'mock_enrollments_v1';
  static const _catalogKey = 'mock_catalog_v1';
  static const _settingsKey = 'mock_settings_v1';

  final SharedPreferences? _prefs;
  final Clock _clock;
  final Random _random;

  late List<Course> courses;
  late List<CourseSession> _baseSessions;
  late AcademySettings settings;
  final List<Enrollment> _enrollments = [];

  DateTime now() => _clock();

  // ---------- persistence ----------
  void _loadEnrollments() {
    final raw = _prefs?.getString(_enrollmentsKey);
    if (raw == null) return;
    final list = jsonDecode(raw) as List<dynamic>;
    _enrollments.addAll(
      list.map((e) => Enrollment.fromJson(e as Map<String, dynamic>)),
    );
  }

  void _save() {
    _prefs?.setString(
      _enrollmentsKey,
      jsonEncode(_enrollments.map((e) => e.toJson()).toList()),
    );
  }

  // ---------- expiry rules ----------
  /// 6h without a receipt report, or 24h without review => EXPIRED.
  void evaluateExpirations() {
    final now = _clock();
    var changed = false;
    for (var i = 0; i < _enrollments.length; i++) {
      final e = _enrollments[i];
      if (e.status == EnrollmentStatus.pendingPayment &&
          !now.isBefore(e.reservationExpiresAt)) {
        _enrollments[i] = e.copyWith(
          status: EnrollmentStatus.expired,
          events: [
            ...e.events,
            EnrollmentEvent(
              at: e.reservationExpiresAt,
              status: EnrollmentStatus.expired,
              message:
                  'فیش در مهلت ۶ ساعته ارسال نشد؛ رزرو لغو و ظرفیت آزاد شد.',
            ),
          ],
        );
        changed = true;
      } else if (e.status == EnrollmentStatus.pendingReview &&
          e.reviewExpiresAt != null &&
          !now.isBefore(e.reviewExpiresAt!)) {
        _enrollments[i] = e.copyWith(
          status: EnrollmentStatus.expired,
          events: [
            ...e.events,
            EnrollmentEvent(
              at: e.reviewExpiresAt!,
              status: EnrollmentStatus.expired,
              message:
                  'بررسی در مهلت ۲۴ ساعته انجام نشد؛ رزرو لغو و ظرفیت آزاد شد.',
            ),
          ],
        );
        changed = true;
      }
    }
    if (changed) _save();
  }

  // ---------- sessions (capacity derived) ----------
  int _activeCount(String sessionId) => _enrollments
      .where((e) => e.sessionId == sessionId && e.status.isActive)
      .length;

  List<CourseSession> sessions() {
    evaluateExpirations();
    return [
      for (final s in _baseSessions)
        s.copyWith(reservedCount: s.reservedCount + _activeCount(s.id)),
    ];
  }

  // ---------- enrollments ----------
  List<Enrollment> allEnrollments() {
    evaluateExpirations();
    return List.unmodifiable(_enrollments);
  }

  List<Enrollment> enrollmentsFor(String studentId) {
    evaluateExpirations();
    final list = _enrollments.where((e) => e.studentId == studentId).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  int _indexOf(String id, {String? studentId}) {
    final i = _enrollments.indexWhere(
      (e) => e.id == id && (studentId == null || e.studentId == studentId),
    );
    if (i < 0) throw const NotFoundFailure('ثبت‌نام پیدا نشد.');
    return i;
  }

  Enrollment enrollmentById(String id, {String? studentId}) {
    evaluateExpirations();
    return _enrollments[_indexOf(id, studentId: studentId)];
  }

  String _newTrackingCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    String code;
    do {
      final body = List.generate(
        6,
        (_) => alphabet[_random.nextInt(alphabet.length)],
      ).join();
      code = 'CK-$body';
    } while (_enrollments.any((e) => e.trackingCode == code));
    return code;
  }

  Enrollment createEnrollment({
    required AppUser student,
    required String courseSlug,
    required String sessionId,
  }) {
    evaluateExpirations();
    final now = _clock();

    final course = courses
        .where((c) => c.slug == courseSlug && c.isPublished && !c.isArchived)
        .firstOrNull;
    if (course == null) throw const NotFoundFailure('این دوره پیدا نشد.');

    final session = sessions()
        .where((s) => s.id == sessionId && s.courseId == course.id)
        .firstOrNull;
    if (session == null) {
      throw const NotFoundFailure('گروه انتخاب‌شده پیدا نشد.');
    }

    final duplicate = _enrollments
        .where((e) =>
            e.studentId == student.id &&
            e.sessionId == sessionId &&
            e.status.isActive)
        .firstOrNull;
    if (duplicate != null) throw DuplicateEnrollmentFailure(duplicate.id);

    if (!session.isRegistrationWindowOpen(now)) {
      throw const ValidationFailure('ثبت‌نام این گروه بسته است.');
    }
    if (session.remaining <= 0) throw const CapacityFailure();

    final enrollment = Enrollment(
      id: 'e-${now.microsecondsSinceEpoch}-${_enrollments.length}',
      trackingCode: _newTrackingCode(),
      studentId: student.id,
      studentName: student.fullName,
      studentMobile: student.mobile,
      courseId: course.id,
      courseSlug: course.slug,
      courseTitle: course.title,
      courseType: course.type,
      sessionId: session.id,
      sessionTitle: session.title,
      sessionStart: session.startDate,
      sessionLocation: session.location,
      price: course.price,
      createdAt: now,
      reservationExpiresAt: now.add(reservationDuration),
      status: EnrollmentStatus.pendingPayment,
      events: [
        EnrollmentEvent(
          at: now,
          status: EnrollmentStatus.pendingPayment,
          message: 'درخواست ثبت‌نام ثبت شد و ظرفیت به‌مدت ۶ ساعت رزرو شد.',
        ),
      ],
    );
    _enrollments.add(enrollment);
    _save();
    return enrollment;
  }

  /// Student reports the receipt was sent: PENDING_PAYMENT -> PENDING_REVIEW.
  /// Never approves payment.
  Enrollment reportPayment({
    required String studentId,
    required String enrollmentId,
  }) {
    evaluateExpirations();
    final i = _indexOf(enrollmentId, studentId: studentId);
    final e = _enrollments[i];
    switch (e.status) {
      case EnrollmentStatus.pendingReview:
        return e; // idempotent
      case EnrollmentStatus.pendingPayment:
        final now = _clock();
        final updated = e.copyWith(
          status: EnrollmentStatus.pendingReview,
          reviewExpiresAt: now.add(reviewDuration),
          events: [
            ...e.events,
            EnrollmentEvent(
              at: now,
              status: EnrollmentStatus.pendingReview,
              message: 'ارسال فیش اعلام شد؛ در انتظار بررسی آموزشگاه.',
            ),
          ],
        );
        _enrollments[i] = updated;
        _save();
        return updated;
      case EnrollmentStatus.expired:
        throw const ConflictFailure(
            'مهلت این ثبت‌نام به پایان رسیده است. دوباره ثبت‌نام کنید.');
      case EnrollmentStatus.confirmed:
      case EnrollmentStatus.rejected:
        throw const ConflictFailure(
            'در وضعیت فعلی امکان ارسال فیش وجود ندارد.');
    }
  }

  Enrollment _review(String id, EnrollmentStatus target, String message) {
    evaluateExpirations();
    final i = _indexOf(id);
    final e = _enrollments[i];
    if (e.status != EnrollmentStatus.pendingReview) {
      throw ConflictFailure(
        e.status == EnrollmentStatus.expired
            ? 'مهلت بررسی این ثبت‌نام تمام شده است.'
            : 'این ثبت‌نام در وضعیت قابل بررسی نیست.',
      );
    }
    final updated = e.copyWith(
      status: target,
      events: [
        ...e.events,
        EnrollmentEvent(at: _clock(), status: target, message: message),
      ],
    );
    _enrollments[i] = updated;
    _save();
    return updated;
  }

  /// Admin: PENDING_REVIEW -> CONFIRMED (capacity stays consumed).
  Enrollment approve(String id) => _review(
        id,
        EnrollmentStatus.confirmed,
        'پرداخت تأیید شد و ثبت‌نام قطعی شد.',
      );

  /// Admin: PENDING_REVIEW -> REJECTED (capacity is released).
  Enrollment reject(String id) => _review(
        id,
        EnrollmentStatus.rejected,
        'پرداخت تأیید نشد؛ رزرو لغو و ظرفیت آزاد شد.',
      );

  // ---------- catalog + settings persistence ----------
  /// The seeded catalog is regenerated relative to "now" until the admin
  /// edits something; from then on the edited catalog is persisted.
  void _loadCatalog() {
    final raw = _prefs?.getString(_catalogKey);
    if (raw == null) return;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    courses = (map['courses'] as List<dynamic>)
        .map((e) => Course.fromJson(e as Map<String, dynamic>))
        .toList();
    _baseSessions = (map['sessions'] as List<dynamic>)
        .map((e) => CourseSession.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  void _saveCatalog() {
    _prefs?.setString(
      _catalogKey,
      jsonEncode({
        'courses': courses.map((c) => c.toJson()).toList(),
        'sessions': _baseSessions.map((s) => s.toJson()).toList(),
      }),
    );
  }

  void _loadSettings() {
    final raw = _prefs?.getString(_settingsKey);
    if (raw == null) return;
    settings =
        AcademySettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  AcademySettings updateSettings(AcademySettings value) {
    settings = value;
    _prefs?.setString(_settingsKey, jsonEncode(value.toJson()));
    return value;
  }

  // ---------- admin: courses ----------
  int _courseIndex(String id) {
    final i = courses.indexWhere((c) => c.id == id);
    if (i < 0) throw const NotFoundFailure('دوره پیدا نشد.');
    return i;
  }

  Course saveCourse(Course c) {
    if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(c.slug)) {
      throw const ValidationFailure(
          'نشانی (slug) فقط شامل حروف کوچک انگلیسی، عدد و خط تیره باشد.');
    }
    if (c.title.trim().isEmpty) {
      throw const ValidationFailure('عنوان دوره را وارد کنید.');
    }
    if (c.price < 0) throw const ValidationFailure('قیمت نمی‌تواند منفی باشد.');
    if (courses.any((x) => x.slug == c.slug && x.id != c.id)) {
      throw const ConflictFailure('این نشانی (slug) قبلاً استفاده شده است.');
    }
    if (c.id.isEmpty) {
      final created = c.copyWith(
        id: 'c-${_clock().microsecondsSinceEpoch}',
        createdAt: _clock(),
        isArchived: false,
      );
      courses.add(created);
      _saveCatalog();
      return created;
    }
    final i = _courseIndex(c.id);
    courses[i] = c;
    _saveCatalog();
    return c;
  }

  Course setCoursePublished(String id, bool published) {
    final i = _courseIndex(id);
    if (published && courses[i].isArchived) {
      throw const ValidationFailure(
          'دوره آرشیوشده را ابتدا از آرشیو خارج کنید.');
    }
    courses[i] = courses[i].copyWith(isPublished: published);
    _saveCatalog();
    return courses[i];
  }

  /// Archiving also unpublishes. Courses are never physically deleted.
  Course setCourseArchived(String id, bool archived) {
    final i = _courseIndex(id);
    courses[i] = courses[i].copyWith(
      isArchived: archived,
      isPublished: archived ? false : courses[i].isPublished,
    );
    _saveCatalog();
    return courses[i];
  }

  /// Only courses without enrollments can be deleted; sessions go with them.
  /// Courses with enrollments are deleted only when [force] is true
  /// (the UI asks the admin to confirm first). Sessions and enrollments go too.
  void deleteCourse(String id, {bool force = false}) {
    final i = _courseIndex(id);
    if (enrollmentCountForCourse(id) > 0 && !force) {
      throw const ConflictFailure(
          'این دوره ثبت‌نام دارد. آیا از حذف آن مطمئن هستید؟');
    }
    courses.removeAt(i);
    _baseSessions.removeWhere((s) => s.courseId == id);
    _enrollments.removeWhere((e) => e.courseId == id);
    _save();
    _saveCatalog();
  }

  int enrollmentCountForCourse(String courseId) =>
      _enrollments.where((e) => e.courseId == courseId).length;

  int sessionCountForCourse(String courseId) =>
      _baseSessions.where((s) => s.courseId == courseId).length;

  // ---------- admin: sessions ----------
  CourseSession _withDerived(CourseSession base) =>
      base.copyWith(reservedCount: base.reservedCount + _activeCount(base.id));

  CourseSession saveSession(CourseSession s) {
    evaluateExpirations();
    if (!courses.any((c) => c.id == s.courseId)) {
      throw const NotFoundFailure('دوره انتخاب‌شده پیدا نشد.');
    }
    if (s.title.trim().isEmpty) {
      throw const ValidationFailure('عنوان گروه را وارد کنید.');
    }
    if (s.capacity < 1) {
      throw const ValidationFailure('ظرفیت باید حداقل ۱ باشد.');
    }
    if (!s.registrationClosesAt.isAfter(s.registrationOpensAt)) {
      throw const ValidationFailure('پایان ثبت‌نام باید بعد از شروع آن باشد.');
    }
    if (s.endDate.isBefore(s.startDate)) {
      throw const ValidationFailure('تاریخ پایان باید بعد از تاریخ شروع باشد.');
    }
    for (final m in s.meetings) {
      if (!m.end.isAfter(m.start)) {
        throw const ValidationFailure(
            'ساعت پایان هر جلسه باید بعد از شروع آن باشد.');
      }
    }

    if (s.id.isEmpty) {
      final created = s.copyWith(
        id: 's-${_clock().microsecondsSinceEpoch}',
        reservedCount: 0,
      );
      _baseSessions.add(created);
      _saveCatalog();
      return created;
    }

    final i = _baseSessions.indexWhere((x) => x.id == s.id);
    if (i < 0) throw const NotFoundFailure('گروه پیدا نشد.');
    final old = _baseSessions[i];
    final used = old.reservedCount + _activeCount(old.id);
    if (s.capacity < used) {
      throw ValidationFailure(
          'ظرفیت نمی‌تواند کمتر از تعداد رزروهای فعلی ($used) باشد.');
    }
    if (s.courseId != old.courseId &&
        _enrollments.any((e) => e.sessionId == old.id)) {
      throw const ValidationFailure(
          'دوره گروهی که ثبت‌نام دارد قابل تغییر نیست.');
    }
    _baseSessions[i] = s.copyWith(reservedCount: old.reservedCount);
    _saveCatalog();
    return _withDerived(_baseSessions[i]);
  }

  CourseSession setRegistrationOpen(String id, bool open) {
    final i = _baseSessions.indexWhere((x) => x.id == id);
    if (i < 0) throw const NotFoundFailure('گروه پیدا نشد.');
    _baseSessions[i] = _baseSessions[i].copyWith(registrationOpen: open);
    _saveCatalog();
    return _withDerived(_baseSessions[i]);
  }

  // ---------- admin: stats + activity ----------
  AdminStats stats() {
    evaluateExpirations();
    final now = _clock();
    final soon = now.add(const Duration(hours: 2));
    final publishedIds = courses
        .where((c) => c.isPublished && !c.isArchived)
        .map((c) => c.id)
        .toSet();

    bool expiringSoon(Enrollment e) {
      final t = e.status == EnrollmentStatus.pendingPayment
          ? e.reservationExpiresAt
          : (e.status == EnrollmentStatus.pendingReview
              ? e.reviewExpiresAt
              : null);
      return t != null && t.isAfter(now) && !t.isAfter(soon);
    }

    int count(EnrollmentStatus st) =>
        _enrollments.where((e) => e.status == st).length;

    return AdminStats(
      totalCourses: courses.length,
      publishedCourses: publishedIds.length,
      activeSessions: _baseSessions
          .where((s) =>
              publishedIds.contains(s.courseId) &&
              s.isRegistrationWindowOpen(now))
          .length,
      totalStudents: 0, // filled by the repository from the user table
      pendingReview: count(EnrollmentStatus.pendingReview),
      pendingPayment: count(EnrollmentStatus.pendingPayment),
      confirmed: count(EnrollmentStatus.confirmed),
      expiringReservations: _enrollments.where(expiringSoon).length,
    );
  }

  List<ActivityItem> recentActivity({int limit = 8}) {
    evaluateExpirations();
    final items = <ActivityItem>[
      for (final e in _enrollments)
        for (final ev in e.events)
          ActivityItem(
            at: ev.at,
            message: ev.message,
            enrollmentId: e.id,
            studentName: e.studentName,
            courseTitle: e.courseTitle,
          ),
    ]..sort((a, b) => b.at.compareTo(a.at));
    return items.take(limit).toList();
  }
}
