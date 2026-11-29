import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config/app_config.dart';
import '../../../core/mock/mock_providers.dart';
import '../../../core/network/network_providers.dart';
import '../../authentication/presentation/auth_providers.dart';
import '../../courses/presentation/providers/course_providers.dart';
import '../../student/data/delegating_student_repository.dart';
import '../../student/domain/student_repository.dart';
import '../data/mock_enrollment_repository.dart';
import '../data/remote_enrollment_repository.dart';
import '../domain/enrollment.dart';
import '../domain/enrollment_repository.dart';

final enrollmentRepositoryProvider = Provider<EnrollmentRepository>((ref) {
  if (AppConfig.isMock) {
    return MockEnrollmentRepository(ref.watch(mockDatabaseProvider));
  }
  return RemoteEnrollmentRepository(ref.watch(dioProvider));
});

/// Student-area facade (profile + own enrollments). Works in mock and remote
/// mode because it only depends on the repository abstractions.
final studentRepositoryProvider = Provider<StudentRepository>(
  (ref) => DelegatingStudentRepository(
    ref.watch(authRepositoryProvider),
    ref.watch(enrollmentRepositoryProvider),
  ),
);

final myEnrollmentsProvider = FutureProvider<List<Enrollment>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const [];
  return ref.watch(studentRepositoryProvider).getEnrollments(user.id);
});

final enrollmentProvider = FutureProvider.family<Enrollment, String>((ref, id) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) throw StateError('not signed in');
  return ref.watch(studentRepositoryProvider).getEnrollment(user.id, id);
});

/// Call after anything that changes enrollments/capacity (create, report,
/// expiry) so every screen re-reads fresh data.
void refreshEnrollmentData(WidgetRef ref) {
  ref.invalidate(myEnrollmentsProvider);
  ref.invalidate(enrollmentProvider);
  ref.invalidate(courseOverviewsProvider);
  ref.invalidate(courseOverviewProvider);
}
