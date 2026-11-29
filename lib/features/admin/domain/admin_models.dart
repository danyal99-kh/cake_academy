import '../../courses/domain/course.dart';

class AdminStats {
  const AdminStats({
    required this.totalCourses,
    required this.publishedCourses,
    required this.activeSessions,
    required this.totalStudents,
    required this.pendingReview,
    required this.pendingPayment,
    required this.confirmed,
    required this.expiringReservations,
  });

  final int totalCourses;
  final int publishedCourses;
  final int activeSessions;
  final int totalStudents;

  /// Receipts reported by students, waiting for the admin.
  final int pendingReview;

  /// Reserved, receipt not yet reported.
  final int pendingPayment;
  final int confirmed;

  /// Active reservations/reviews that expire within 2 hours.
  final int expiringReservations;
}

class ActivityItem {
  const ActivityItem({
    required this.at,
    required this.message,
    required this.enrollmentId,
    required this.studentName,
    required this.courseTitle,
  });

  final DateTime at;
  final String message;
  final String enrollmentId;
  final String studentName;
  final String courseTitle;
}

class AdminCourseItem {
  const AdminCourseItem({
    required this.course,
    required this.sessionCount,
    required this.enrollmentCount,
  });

  final Course course;
  final int sessionCount;
  final int enrollmentCount;
}

class DashboardData {
  const DashboardData({required this.stats, required this.activity});
  final AdminStats stats;
  final List<ActivityItem> activity;
}
