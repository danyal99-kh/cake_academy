import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config/app_config.dart';
import '../../../core/mock/mock_providers.dart';
import '../../../core/network/network_providers.dart';
import '../../academy/presentation/academy_providers.dart';
import '../../authentication/presentation/auth_providers.dart';
import '../../courses/domain/course.dart';
import '../../courses/domain/course_session.dart';
import '../../courses/presentation/providers/course_providers.dart';
import '../../enrollment/domain/enrollment.dart';
import '../../enrollment/presentation/enrollment_providers.dart';
import '../data/mock_admin_repository.dart';
import '../data/remote_admin_repository.dart';
import '../domain/admin_models.dart';
import '../domain/admin_repository.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  if (AppConfig.isMock) {
    return MockAdminRepository(
      ref.watch(mockDatabaseProvider),
      studentCount: () => ref.read(authRepositoryProvider).countStudents(),
    );
  }
  return RemoteAdminRepository(ref.watch(dioProvider));
});

final adminDashboardProvider = FutureProvider<DashboardData>(
  (ref) => ref.watch(adminRepositoryProvider).getDashboard(),
);

final adminCoursesProvider = FutureProvider<List<AdminCourseItem>>(
  (ref) => ref.watch(adminRepositoryProvider).getCourses(),
);

final adminCourseProvider = FutureProvider.family<Course, String>(
  (ref, id) => ref.watch(adminRepositoryProvider).getCourse(id),
);

final adminSessionsProvider = FutureProvider<List<CourseSession>>(
  (ref) => ref.watch(adminRepositoryProvider).getSessions(),
);

final adminEnrollmentsProvider = FutureProvider<List<Enrollment>>(
  (ref) => ref.watch(adminRepositoryProvider).getEnrollments(),
);

final adminEnrollmentProvider = FutureProvider.family<Enrollment, String>(
  (ref, id) => ref.watch(adminRepositoryProvider).getEnrollment(id),
);

/// Re-read everything affected by an admin change (also the public site).
void refreshAdminData(WidgetRef ref) {
  ref.invalidate(adminDashboardProvider);
  ref.invalidate(adminCoursesProvider);
  ref.invalidate(adminCourseProvider);
  ref.invalidate(adminSessionsProvider);
  ref.invalidate(adminEnrollmentsProvider);
  ref.invalidate(adminEnrollmentProvider);
  ref.invalidate(courseOverviewsProvider);
  ref.invalidate(courseOverviewProvider);
  ref.invalidate(myEnrollmentsProvider);
  ref.invalidate(enrollmentProvider);
  ref.invalidate(academySettingsProvider);
}
