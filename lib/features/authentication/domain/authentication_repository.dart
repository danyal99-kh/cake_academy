import 'app_user.dart';

/// Swap the mock for a Django JWT implementation without touching the UI.
/// Failures: [ConflictFailure] (duplicate mobile), [UnauthorizedFailure]
/// (bad credentials), [ValidationFailure], [NetworkFailure].
abstract class AuthenticationRepository {
  /// Returns the signed-in user, or null when there is no valid session.
  Future<AppUser?> restoreSession();

  Future<AppUser> login({required String mobile, required String password});

  Future<AppUser> register({
    required String firstName,
    required String lastName,
    required String mobile,
    required String password,
  });

  /// Edits the signed-in user's profile. [ConflictFailure] if the mobile
  /// belongs to another account.
  Future<AppUser> updateProfile({
    required String userId,
    required String firstName,
    required String lastName,
    required String mobile,
  });

  /// Admin only (authorization is enforced by the backend).
  Future<int> countStudents();

  Future<void> logout();
}
