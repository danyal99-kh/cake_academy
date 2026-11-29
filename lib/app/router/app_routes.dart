class AppRoutes {
  AppRoutes._();

  // Public
  static const home = '/';
  static const courses = '/courses';
  static String courseDetails(String slug) => '/courses/$slug';
  static const about = '/about';
  static const contact = '/contact';
  static const login = '/login';
  static const register = '/register';

  /// Login that returns to [target] afterwards (keeps selected course/session).
  static String loginRedirect(String target) =>
      Uri(path: '/login', queryParameters: {'redirect': target}).toString();

  static String registerRedirect(String? redirect) => Uri(
        path: '/register',
        queryParameters: redirect == null ? null : {'redirect': redirect},
      ).toString();

  static const loading = '/loading';

  /// Enrollment entry (auth required). Built in Phase 4.
  static String enroll(String slug, {String? sessionId}) => Uri(
        path: '/courses/$slug/enroll',
        queryParameters: sessionId == null ? null : {'session': sessionId},
      ).toString();

  static String coursesByCategory(String category) =>
      Uri(path: '/courses', queryParameters: {'category': category}).toString();

  // Student
  static const studentDashboard = '/student/dashboard';
  static const studentEnrollments = '/student/enrollments';
  static String studentEnrollment(String id) => '/student/enrollments/$id';
  static String enrollmentSuccess(String id) =>
      '/student/enrollments/$id/success';
  static const studentProfile = '/student/profile';

  // Admin
  static const adminDashboard = '/admin/dashboard';
  static const adminCourses = '/admin/courses';
  static const adminCourseCreate = '/admin/courses/create';
  static String adminCourseEdit(String id) => '/admin/courses/$id/edit';
  static String adminEnrollmentsFiltered(String status) =>
      Uri(path: '/admin/enrollments', queryParameters: {'status': status}).toString();
  static const adminSessions = '/admin/sessions';
  static const adminEnrollments = '/admin/enrollments';
  static String adminEnrollmentsByStatus(String status) => Uri(
        path: '/admin/enrollments',
        queryParameters: {'status': status},
      ).toString();
  static String adminEnrollment(String id) => '/admin/enrollments/$id';
  static const adminSettings = '/admin/settings';
}
