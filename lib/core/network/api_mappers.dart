import '../../app/config/app_assets.dart';
import '../../features/academy/domain/academy_settings.dart';
import '../../features/admin/domain/admin_models.dart';
import '../../features/authentication/domain/app_user.dart';
import '../../features/courses/domain/course.dart';
import '../../features/courses/domain/course_overview.dart';
import '../../features/courses/domain/course_session.dart';
import '../../features/enrollment/domain/enrollment.dart';

/// JSON <-> domain mapping for the Django API (snake_case, ISO 8601,
/// prices as integer Toman). See docs/API_CONTRACT.md.

Map<String, dynamic> asMap(dynamic v) => v as Map<String, dynamic>;

List<dynamic> resultsOf(dynamic data) =>
    data is List ? data : (data as Map<String, dynamic>)['results'] as List<dynamic>;

DateTime _dt(dynamic v) => DateTime.parse(v as String).toLocal();
DateTime? _dtOrNull(dynamic v) => v == null ? null : _dt(v);
String _iso(DateTime d) => d.toUtc().toIso8601String();
List<String> _strings(dynamic v) => (v as List<dynamic>).cast<String>();

// ---------- enums ----------
CourseType courseTypeFromApi(String v) => switch (v) {
      'online' => CourseType.online,
      'in_person' => CourseType.inPerson,
      _ => throw FormatException('Unknown course type: $v'),
    };

String courseTypeToApi(CourseType t) =>
    t == CourseType.online ? 'online' : 'in_person';

EnrollmentStatus enrollmentStatusFromApi(String v) => switch (v) {
      'pending_payment' => EnrollmentStatus.pendingPayment,
      'pending_review' => EnrollmentStatus.pendingReview,
      'confirmed' => EnrollmentStatus.confirmed,
      'rejected' => EnrollmentStatus.rejected,
      'expired' => EnrollmentStatus.expired,
      _ => throw FormatException('Unknown enrollment status: $v'),
    };

String enrollmentStatusToApi(EnrollmentStatus s) => switch (s) {
      EnrollmentStatus.pendingPayment => 'pending_payment',
      EnrollmentStatus.pendingReview => 'pending_review',
      EnrollmentStatus.confirmed => 'confirmed',
      EnrollmentStatus.rejected => 'rejected',
      EnrollmentStatus.expired => 'expired',
    };

// ---------- user ----------
AppUser userFromJson(dynamic data) {
  final j = asMap(data);
  return AppUser(
    id: j['id'].toString(),
    firstName: j['first_name'] as String,
    lastName: j['last_name'] as String,
    mobile: j['mobile'] as String,
    role: UserRole.values.byName(j['role'] as String),
  );
}

// ---------- courses / sessions ----------
Course courseFromJson(dynamic data) {
  final j = asMap(data);
  return Course(
    id: j['id'].toString(),
    slug: j['slug'] as String,
    title: j['title'] as String,
    summary: j['summary'] as String,
    description: j['description'] as String,
    coverImage: j['cover_image'] as String,
    gallery: _strings(j['gallery']),
    type: courseTypeFromApi(j['type'] as String),
    level: CourseLevel.values.byName(j['level'] as String),
    category: CourseCategory.values.byName(j['category'] as String),
    price: j['price'] as int,
    durationLabel: j['duration_label'] as String,
    instructorName: j['instructor_name'] as String,
    objectives: _strings(j['objectives']),
    equipment: _strings(j['equipment']),
    createdAt: _dt(j['created_at']),
    isPublished: j['is_published'] as bool,
    isArchived: j['is_archived'] as bool,
  );
}

/// Create/update payload (server owns id and created_at).
Map<String, dynamic> courseToJson(Course c) => {
      'slug': c.slug,
      'title': c.title,
      'summary': c.summary,
      'description': c.description,
      'cover_image': c.coverImage,
      'gallery': c.gallery,
      'type': courseTypeToApi(c.type),
      'level': c.level.name,
      'category': c.category.name,
      'price': c.price,
      'duration_label': c.durationLabel,
      'instructor_name': c.instructorName,
      'objectives': c.objectives,
      'equipment': c.equipment,
      'is_published': c.isPublished,
    };

CourseSession sessionFromJson(dynamic data) {
  final j = asMap(data);
  return CourseSession(
    id: j['id'].toString(),
    courseId: j['course_id'].toString(),
    title: j['title'] as String,
    capacity: j['capacity'] as int,
    reservedCount: j['reserved_count'] as int,
    registrationOpensAt: _dt(j['registration_opens_at']),
    registrationClosesAt: _dt(j['registration_closes_at']),
    startDate: _dt(j['start_date']),
    endDate: _dt(j['end_date']),
    location: j['location'] as String?,
    meetings: [
      for (final m in (j['meetings'] as List<dynamic>? ?? const []))
        MeetingTime(
          start: _dt(asMap(m)['start']),
          end: _dt(asMap(m)['end']),
        ),
    ],
    registrationOpen: j['registration_open'] as bool,
  );
}

Map<String, dynamic> sessionToJson(CourseSession s) => {
      'course_id': s.courseId,
      'title': s.title,
      'capacity': s.capacity,
      'registration_opens_at': _iso(s.registrationOpensAt),
      'registration_closes_at': _iso(s.registrationClosesAt),
      'start_date': _iso(s.startDate),
      'end_date': _iso(s.endDate),
      'location': s.location,
      'meetings': [
        for (final m in s.meetings)
          {'start': _iso(m.start), 'end': _iso(m.end)},
      ],
      'registration_open': s.registrationOpen,
    };

CourseOverview overviewFromJson(dynamic data) {
  final j = asMap(data);
  return CourseOverview(
    course: courseFromJson(j['course']),
    sessions: [
      for (final s in (j['sessions'] as List<dynamic>)) sessionFromJson(s),
    ],
  );
}

// ---------- enrollments ----------
Enrollment enrollmentFromJson(dynamic data) {
  final j = asMap(data);
  return Enrollment(
    id: j['id'].toString(),
    trackingCode: j['tracking_code'] as String,
    studentId: j['student_id'].toString(),
    studentName: j['student_name'] as String,
    studentMobile: j['student_mobile'] as String,
    courseId: j['course_id'].toString(),
    courseSlug: j['course_slug'] as String,
    courseTitle: j['course_title'] as String,
    courseType: courseTypeFromApi(j['course_type'] as String),
    sessionId: j['session_id'].toString(),
    sessionTitle: j['session_title'] as String,
    sessionStart: _dt(j['session_start']),
    sessionLocation: j['session_location'] as String?,
    price: j['price'] as int,
    createdAt: _dt(j['created_at']),
    reservationExpiresAt: _dt(j['reservation_expires_at']),
    reviewExpiresAt: _dtOrNull(j['review_expires_at']),
    status: enrollmentStatusFromApi(j['status'] as String),
    events: [
      for (final e in (j['events'] as List<dynamic>? ?? const []))
        EnrollmentEvent(
          at: _dt(asMap(e)['at']),
          message: asMap(e)['message'] as String,
          status: asMap(e)['status'] == null
              ? null
              : enrollmentStatusFromApi(asMap(e)['status'] as String),
        ),
    ],
  );
}

// ---------- settings ----------
AcademySettings settingsFromJson(dynamic data) {
  final j = asMap(data);
  return AcademySettings(
    name: j['name'] as String,
    description: j['description'] as String,
    phone: j['phone'] as String,
    telegramUsername: j['telegram_username'] as String,
    bankCardNumber: j['bank_card_number'] as String,
    cardholderName: j['cardholder_name'] as String,
    address: j['address'] as String,
    instagram: (j['instagram'] as String?) ?? '',
    telegramChannel: (j['telegram_channel'] as String?) ?? '',
    heroImage: (j['hero_image'] as String?) ?? AppAssets.heroCake,
    aboutImage: (j['about_image'] as String?) ?? AppAssets.aboutAcademy,
    instructorImage: (j['instructor_image'] as String?) ?? AppAssets.instructor,
    workshopImage: (j['workshop_image'] as String?) ?? AppAssets.workshop,
  );
}

Map<String, dynamic> settingsToJson(AcademySettings s) => {
      'name': s.name,
      'description': s.description,
      'phone': s.phone,
      'telegram_username': s.telegramUsername,
      'bank_card_number': s.bankCardNumber,
      'cardholder_name': s.cardholderName,
      'address': s.address,
      'instagram': s.instagram,
      'telegram_channel': s.telegramChannel,
      'hero_image': s.heroImage,
      'about_image': s.aboutImage,
      'instructor_image': s.instructorImage,
      'workshop_image': s.workshopImage,
    };

// ---------- admin ----------
DashboardData dashboardFromJson(dynamic data) {
  final j = asMap(data);
  final s = asMap(j['stats']);
  return DashboardData(
    stats: AdminStats(
      totalCourses: s['total_courses'] as int,
      publishedCourses: s['published_courses'] as int,
      activeSessions: s['active_sessions'] as int,
      totalStudents: s['total_students'] as int,
      pendingReview: s['pending_review'] as int,
      pendingPayment: s['pending_payment'] as int,
      confirmed: s['confirmed'] as int,
      expiringReservations: s['expiring_reservations'] as int,
    ),
    activity: [
      for (final a in (j['activity'] as List<dynamic>))
        ActivityItem(
          at: _dt(asMap(a)['at']),
          message: asMap(a)['message'] as String,
          enrollmentId: asMap(a)['enrollment_id'].toString(),
          studentName: asMap(a)['student_name'] as String,
          courseTitle: asMap(a)['course_title'] as String,
        ),
    ],
  );
}

AdminCourseItem adminCourseItemFromJson(dynamic data) {
  final j = asMap(data);
  return AdminCourseItem(
    course: courseFromJson(j['course']),
    sessionCount: j['session_count'] as int,
    enrollmentCount: j['enrollment_count'] as int,
  );
}
