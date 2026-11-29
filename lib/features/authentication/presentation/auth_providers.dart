import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/config/app_config.dart';
import '../../../core/network/network_providers.dart';
import '../../../core/storage/preferences_provider.dart';
import '../data/mock_authentication_repository.dart';
import '../data/remote_authentication_repository.dart';
import '../domain/app_user.dart';
import '../domain/authentication_repository.dart';

final authRepositoryProvider = Provider<AuthenticationRepository>((ref) {
  if (AppConfig.isMock) {
    return MockAuthenticationRepository(ref.watch(sharedPreferencesProvider));
  }
  return RemoteAuthenticationRepository(ref.watch(dioProvider));
});

/// Holds the signed-in user (null = signed out). Loading only during the
/// initial session restore; form submissions manage their own busy state.
class AuthController extends AsyncNotifier<AppUser?> {
  AuthenticationRepository get _repo => ref.read(authRepositoryProvider);

  @override
  Future<AppUser?> build() => _repo.restoreSession();

  Future<void> login({required String mobile, required String password}) async {
    final user = await _repo.login(mobile: mobile, password: password);
    state = AsyncData(user);
  }

  Future<void> register({
    required String firstName,
    required String lastName,
    required String mobile,
    required String password,
  }) async {
    final user = await _repo.register(
      firstName: firstName,
      lastName: lastName,
      mobile: mobile,
      password: password,
    );
    state = AsyncData(user);
  }

  /// Called after the profile was saved through the student repository.
  void setUser(AppUser user) => state = AsyncData(user);

  Future<void> logout() async {
    await _repo.logout();
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AppUser?>(AuthController.new);

final currentUserProvider = Provider<AppUser?>(
  (ref) => ref.watch(authControllerProvider).valueOrNull,
);
