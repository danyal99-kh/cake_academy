import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/authentication/domain/app_user.dart';
import 'app_routes.dart';

/// Only same-app absolute paths are allowed as post-login targets
/// (prevents open redirects).
String? safeRedirectTarget(String? value) {
  if (value == null || value.isEmpty) return null;
  if (!value.startsWith('/') || value.startsWith('//') || value.contains('\\')) {
    return null;
  }
  final uri = Uri.tryParse(value);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  const blocked = {AppRoutes.login, AppRoutes.register, AppRoutes.loading};
  if (blocked.contains(uri.path)) return null;
  return value;
}

String homeFor(UserRole role) => role == UserRole.admin
    ? AppRoutes.adminDashboard
    : AppRoutes.studentDashboard;

bool _isEnroll(String path) =>
    path.startsWith('/courses/') && path.endsWith('/enroll');

/// Pure redirect logic (unit-testable). Returns null to stay.
/// NOTE: client-side guards are UX only; the backend enforces authorization.
String? authRedirect({
  required AsyncValue<AppUser?> auth,
  required Uri uri,
}) {
  final loc = uri.path;

  // Initial session restore in progress.
  if (auth.isLoading && !auth.hasValue) {
    if (loc == AppRoutes.loading) return null;
    return Uri(
      path: AppRoutes.loading,
      queryParameters: {'from': uri.toString()},
    ).toString();
  }

  final user = auth.valueOrNull;

  if (loc == AppRoutes.loading) {
    return safeRedirectTarget(uri.queryParameters['from']) ?? AppRoutes.home;
  }

  final inStudent = loc.startsWith('/student');
  final inAdmin = loc.startsWith('/admin');
  final needsAuth = inStudent || inAdmin || _isEnroll(loc);

  if (user == null) {
    return needsAuth ? AppRoutes.loginRedirect(uri.toString()) : null;
  }

  if (inAdmin && !user.isAdmin) return AppRoutes.studentDashboard;
  if (inStudent && user.isAdmin) return AppRoutes.adminDashboard;

  if (loc == AppRoutes.login || loc == AppRoutes.register) {
    return safeRedirectTarget(uri.queryParameters['redirect']) ??
        homeFor(user.role);
  }
  return null;
}
