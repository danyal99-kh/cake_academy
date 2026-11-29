import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/failures.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/password_hasher.dart';
import '../domain/app_user.dart';
import '../domain/authentication_repository.dart';

/// MOCK demo accounts (mock mode only). Passwords here exist only to seed
/// hashed records; they are shown on the login page in mock mode.
class MockAuthSeed {
  MockAuthSeed._();
  static const adminMobile = '09000000001';
  static const adminPassword = 'Admin12345';
  static const studentMobile = '09000000002';
  static const studentPassword = 'Student12345';
}

class _StoredUser {
  _StoredUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.mobile,
    required this.role,
    required this.salt,
    required this.hash,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String mobile;
  final UserRole role;
  final String salt;
  final String hash;

  AppUser toUser() => AppUser(
        id: id,
        firstName: firstName,
        lastName: lastName,
        mobile: mobile,
        role: role,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'mobile': mobile,
        'role': role.name,
        'salt': salt,
        'hash': hash,
      };

  factory _StoredUser.fromJson(Map<String, dynamic> j) => _StoredUser(
        id: j['id'] as String,
        firstName: j['firstName'] as String,
        lastName: j['lastName'] as String,
        mobile: j['mobile'] as String,
        role: UserRole.values.byName(j['role'] as String),
        salt: j['salt'] as String,
        hash: j['hash'] as String,
      );
}

/// Persists a fake user table in SharedPreferences (hashed passwords).
/// The session stores only the user id. NOT production security.
class MockAuthenticationRepository implements AuthenticationRepository {
  MockAuthenticationRepository(
    this._prefs, {
    this.latency = const Duration(milliseconds: 400),
  });

  final SharedPreferences _prefs;
  final Duration latency;

  static const _usersKey = 'mock_users_v1';

  /// Number of student accounts in the mock user table (admin dashboard).
  static int studentCount(SharedPreferences? prefs) {
    final raw = prefs?.getString(_usersKey);
    if (raw == null) return 1; // the seeded demo student
    return (jsonDecode(raw) as List<dynamic>)
        .where((e) => (e as Map<String, dynamic>)['role'] == UserRole.student.name)
        .length;
  }

  static const _sessionKey = 'mock_session_user_id_v1';

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  _StoredUser _seed(String id, String first, String last, String mobile,
      UserRole role, String password) {
    final salt = PasswordHasher.generateSalt();
    return _StoredUser(
      id: id,
      firstName: first,
      lastName: last,
      mobile: mobile,
      role: role,
      salt: salt,
      hash: PasswordHasher.hash(password, salt),
    );
  }

  List<_StoredUser> _loadUsers() {
    final raw = _prefs.getString(_usersKey);
    if (raw == null) {
      final seeded = [
        _seed('u-admin', 'مدیر', 'آموزشگاه', MockAuthSeed.adminMobile,
            UserRole.admin, MockAuthSeed.adminPassword),
        _seed('u-demo', 'هنرجوی', 'نمونه', MockAuthSeed.studentMobile,
            UserRole.student, MockAuthSeed.studentPassword),
      ];
      _saveUsers(seeded);
      return seeded;
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => _StoredUser.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> _saveUsers(List<_StoredUser> users) => _prefs.setString(
        _usersKey,
        jsonEncode(users.map((u) => u.toJson()).toList()),
      );

  @override
  Future<AppUser?> restoreSession() async {
    await _wait();
    final id = _prefs.getString(_sessionKey);
    if (id == null) return null;
    for (final u in _loadUsers()) {
      if (u.id == id) return u.toUser();
    }
    await _prefs.remove(_sessionKey);
    return null;
  }

  @override
  Future<AppUser> login({
    required String mobile,
    required String password,
  }) async {
    await _wait();
    final normalized = Formatters.normalizeMobile(mobile);
    for (final u in _loadUsers()) {
      if (u.mobile == normalized &&
          PasswordHasher.verify(password, u.salt, u.hash)) {
        await _prefs.setString(_sessionKey, u.id);
        return u.toUser();
      }
    }
    throw const UnauthorizedFailure('شماره موبایل یا رمز عبور اشتباه است.');
  }

  @override
  Future<AppUser> register({
    required String firstName,
    required String lastName,
    required String mobile,
    required String password,
  }) async {
    await _wait();
    final normalized = Formatters.normalizeMobile(mobile);
    if (!Formatters.isValidIranMobile(normalized)) {
      throw const ValidationFailure('شماره موبایل معتبر نیست.');
    }
    final users = _loadUsers();
    if (users.any((u) => u.mobile == normalized)) {
      throw const ConflictFailure(
          'این شماره موبایل قبلاً ثبت‌نام کرده است. وارد شوید.');
    }
    final salt = PasswordHasher.generateSalt();
    final user = _StoredUser(
      id: 'u-${DateTime.now().microsecondsSinceEpoch}',
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      mobile: normalized,
      role: UserRole.student,
      salt: salt,
      hash: PasswordHasher.hash(password, salt),
    );
    await _saveUsers([...users, user]);
    await _prefs.setString(_sessionKey, user.id);
    return user.toUser();
  }

  @override
  Future<AppUser> updateProfile({
    required String userId,
    required String firstName,
    required String lastName,
    required String mobile,
  }) async {
    await _wait();
    final normalized = Formatters.normalizeMobile(mobile);
    if (!Formatters.isValidIranMobile(normalized)) {
      throw const ValidationFailure('شماره موبایل معتبر نیست.');
    }
    final users = _loadUsers();
    final index = users.indexWhere((u) => u.id == userId);
    if (index < 0) throw const NotFoundFailure('کاربر پیدا نشد.');
    if (users.any((u) => u.id != userId && u.mobile == normalized)) {
      throw const ConflictFailure('این شماره موبایل متعلق به حساب دیگری است.');
    }
    final old = users[index];
    final updated = _StoredUser(
      id: old.id,
      firstName: firstName.trim(),
      lastName: lastName.trim(),
      mobile: normalized,
      role: old.role,
      salt: old.salt,
      hash: old.hash,
    );
    users[index] = updated;
    await _saveUsers(users);
    return updated.toUser();
  }

  @override
  Future<int> countStudents() async {
    await _wait();
    return _loadUsers().where((u) => u.role == UserRole.student).length;
  }

  @override
  Future<void> logout() async {
    await _wait();
    await _prefs.remove(_sessionKey);
  }
}
