import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/academy/presentation/about_page.dart';
import '../../features/academy/presentation/contact_page.dart';
import '../../features/admin/presentation/admin_course_form_page.dart';
import '../../features/admin/presentation/admin_courses_page.dart';
import '../../features/admin/presentation/admin_dashboard_page.dart';
import '../../features/admin/presentation/admin_enrollment_detail_page.dart';
import '../../features/admin/presentation/admin_enrollments_page.dart';
import '../../features/admin/presentation/admin_sessions_page.dart';
import '../../features/admin/presentation/admin_settings_page.dart';
import '../../features/authentication/domain/app_user.dart';
import '../../features/authentication/presentation/auth_providers.dart';
import '../../features/authentication/presentation/login_page.dart';
import '../../features/authentication/presentation/register_page.dart';
import '../../features/courses/presentation/course_details_page.dart';
import '../../features/courses/presentation/courses_page.dart';
import '../../features/enrollment/presentation/enroll_page.dart';
import '../../features/enrollment/presentation/enrollment_success_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/student/presentation/student_dashboard_page.dart';
import '../../features/student/presentation/student_enrollment_detail_page.dart';
import '../../features/student/presentation/student_enrollments_page.dart';
import '../../features/student/presentation/student_profile_page.dart';
import '../../shared/widgets/loading_page.dart';
import '../../shared/widgets/not_found_page.dart';
import 'app_routes.dart';
import 'auth_guard.dart';

/// Phase 5: every route is a real page. Guards are UX only; the backend
/// must enforce authorization.
final appRouterProvider = Provider<GoRouter>((ref) {
  // Re-run redirects whenever the signed-in user changes.
  final refresh = ValueNotifier<int>(0);
  ref.listen<AsyncValue<AppUser?>>(
    authControllerProvider,
    (_, __) => refresh.value++,
  );
  ref.onDispose(refresh.dispose);

  return GoRouter(
    initialLocation: AppRoutes.home,
    refreshListenable: refresh,
    redirect: (context, state) => authRedirect(
      auth: ref.read(authControllerProvider),
      uri: state.uri,
    ),
    errorBuilder: (context, state) => const NotFoundPage(),
    routes: [
      // Public
      GoRoute(path: AppRoutes.home, builder: (c, s) => const HomePage()),
      GoRoute(
        path: AppRoutes.courses,
        builder: (c, s) => CoursesPage(initialCategory: s.uri.queryParameters['category']),
      ),
      GoRoute(
        path: '/courses/:slug',
        builder: (c, s) => CourseDetailsPage(
          slug: s.pathParameters['slug']!,
          initialSessionId: s.uri.queryParameters['session'],
        ),
      ),
      GoRoute(
        path: '/courses/:slug/enroll',
        builder: (c, s) => EnrollPage(
          slug: s.pathParameters['slug']!,
          initialSessionId: s.uri.queryParameters['session'],
        ),
      ),
      GoRoute(path: AppRoutes.about, builder: (c, s) => const AboutPage()),
      GoRoute(path: AppRoutes.contact, builder: (c, s) => const ContactPage()),
      GoRoute(path: AppRoutes.loading, builder: (c, s) => const LoadingPage()),
      GoRoute(
        path: AppRoutes.login,
        builder: (c, s) => LoginPage(redirect: s.uri.queryParameters['redirect']),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (c, s) => RegisterPage(redirect: s.uri.queryParameters['redirect']),
      ),

      // Student
      GoRoute(
        path: AppRoutes.studentDashboard,
        builder: (c, s) => const StudentDashboardPage(),
      ),
      GoRoute(
        path: AppRoutes.studentEnrollments,
        builder: (c, s) => const StudentEnrollmentsPage(),
      ),
      GoRoute(
        path: '/student/enrollments/:id',
        builder: (c, s) => StudentEnrollmentDetailPage(enrollmentId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/student/enrollments/:id/success',
        builder: (c, s) => EnrollmentSuccessPage(enrollmentId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.studentProfile,
        builder: (c, s) => const StudentProfilePage(),
      ),

      // Admin
      GoRoute(
        path: AppRoutes.adminDashboard,
        builder: (c, s) => const AdminDashboardPage(),
      ),
      GoRoute(
        path: AppRoutes.adminCourses,
        builder: (c, s) => const AdminCoursesPage(),
      ),
      GoRoute(
        path: AppRoutes.adminCourseCreate,
        builder: (c, s) => const AdminCourseFormPage(),
      ),
      GoRoute(
        path: '/admin/courses/:id/edit',
        builder: (c, s) => AdminCourseFormPage(courseId: s.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.adminSessions,
        builder: (c, s) => const AdminSessionsPage(),
      ),
      GoRoute(
        path: AppRoutes.adminEnrollments,
        builder: (c, s) => AdminEnrollmentsPage(initialStatus: s.uri.queryParameters['status']),
      ),
      GoRoute(
        path: '/admin/enrollments/:id',
        builder: (c, s) => AdminEnrollmentDetailPage(enrollmentId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.adminSettings,
        builder: (c, s) => const AdminSettingsPage(),
      ),
    ],
  );
});
