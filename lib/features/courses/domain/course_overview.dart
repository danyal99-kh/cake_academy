import 'course.dart';
import 'course_session.dart';

enum EnrollmentAvailability {
  open('ثبت‌نام باز است'),
  full('ظرفیت تکمیل است'),
  closed('ثبت‌نام بسته است');

  const EnrollmentAvailability(this.label);
  final String label;
}

/// A course together with its sessions; what the public UI needs.
class CourseOverview {
  const CourseOverview({required this.course, required this.sessions});

  final Course course;
  final List<CourseSession> sessions;

  List<CourseSession> openWindowSessions(DateTime now) =>
      sessions.where((s) => s.isRegistrationWindowOpen(now)).toList();

  List<CourseSession> registrableSessions(DateTime now) =>
      sessions.where((s) => s.isRegistrable(now)).toList();

  EnrollmentAvailability availability(DateTime now) {
    if (openWindowSessions(now).isEmpty) return EnrollmentAvailability.closed;
    return registrableSessions(now).isNotEmpty
        ? EnrollmentAvailability.open
        : EnrollmentAvailability.full;
  }

  int remainingCapacity(DateTime now) =>
      openWindowSessions(now).fold(0, (sum, s) => sum + s.remaining);

  DateTime? nextStart(DateTime now) {
    final upcoming = sessions
        .where((s) => !s.startDate.isBefore(now))
        .map((s) => s.startDate)
        .toList()
      ..sort();
    return upcoming.isEmpty ? null : upcoming.first;
  }
}
