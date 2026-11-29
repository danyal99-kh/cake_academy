import 'package:cake_academy/core/errors/failures.dart';
import 'package:cake_academy/core/network/api_client.dart';
import 'package:cake_academy/core/network/server_clock.dart';
import 'package:cake_academy/features/admin/data/remote_admin_repository.dart';
import 'package:cake_academy/features/authentication/data/remote_authentication_repository.dart';
import 'package:cake_academy/features/authentication/domain/app_user.dart';
import 'package:cake_academy/features/courses/data/remote_course_repository.dart';
import 'package:cake_academy/features/courses/domain/course_overview.dart';
import 'package:cake_academy/features/enrollment/data/remote_enrollment_repository.dart';
import 'package:cake_academy/features/enrollment/domain/enrollment.dart';
import 'package:cake_academy/features/student/data/delegating_student_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const _user = AppUser(
    id: '7', firstName: 'سارا', lastName: 'احمدی', mobile: '09121112233', role: UserRole.student);

FakeAdapter adapterFor(ResponseBody Function(RequestOptions o) routes) =>
    FakeAdapter((o) {
      if (o.uri.path.endsWith('auth/csrf/')) {
        return jsonResponse({'csrf_token': 'tok'});
      }
      return routes(o);
    });

Dio dioWith(FakeAdapter a) => createApiDio(
    baseUrl: 'http://test/api/v1/', serverClock: ServerClock(), adapterOverride: a);

void main() {
  test('courses: list and detail are parsed', () async {
    final a = adapterFor((o) {
      if (o.uri.path.endsWith('/courses/')) {
        return jsonResponse({
          'results': [
            {'course': courseJson(), 'sessions': [sessionJson()]},
          ],
        });
      }
      return jsonResponse({'course': courseJson(), 'sessions': [sessionJson()]});
    });
    final repo = RemoteCourseRepository(dioWith(a));

    final list = await repo.getPublishedCourses();
    expect(list.single.course.slug, 'basic-cake-baking');
    expect(list.single.sessions.single.remaining, 5);

    final one = await repo.getCourseBySlug('basic-cake-baking');
    expect(one.availability(DateTime.utc(2026, 6, 1)), EnrollmentAvailability.open);
    expect(a.requests.last.uri.path, '/api/v1/courses/basic-cake-baking/');
  });

  test('courses: 404 becomes NotFoundFailure', () async {
    final a = adapterFor((o) => jsonResponse({'detail': 'پیدا نشد'}, status: 404));
    expect(RemoteCourseRepository(dioWith(a)).getCourseBySlug('x'),
        throwsA(isA<NotFoundFailure>()));
  });

  test('enrollment: create sends course_slug + session_id and parses the result', () async {
    final a = adapterFor((o) => jsonResponse(enrollmentJson(), status: 201));
    final repo = RemoteEnrollmentRepository(dioWith(a));

    final e = await repo.createEnrollment(
        student: _user, courseSlug: 'basic-cake-baking', sessionId: 's1');
    expect(e.status, EnrollmentStatus.pendingPayment);

    final post = a.requests.firstWhere((r) => r.uri.path.endsWith('/enrollments/'));
    expect(post.data, {'course_slug': 'basic-cake-baking', 'session_id': 's1'});
    expect(post.headers['X-CSRFToken'], 'tok');
  });

  test('enrollment: duplicate and capacity errors are typed', () async {
    var capacity = false;
    final a = adapterFor((o) => capacity
        ? jsonResponse({'code': 'capacity_full', 'detail': 'ظرفیت تکمیل است.'}, status: 409)
        : jsonResponse({'code': 'duplicate_enrollment', 'enrollment_id': 'e5'}, status: 409));
    final repo = RemoteEnrollmentRepository(dioWith(a));

    expect(
      repo.createEnrollment(student: _user, courseSlug: 's', sessionId: '1'),
      throwsA(isA<DuplicateEnrollmentFailure>()
          .having((f) => f.existingEnrollmentId, 'id', 'e5')),
    );
    capacity = true;
    expect(
      repo.createEnrollment(student: _user, courseSlug: 's', sessionId: '1'),
      throwsA(isA<CapacityFailure>()),
    );
  });

  test('enrollment: mine/detail/report-payment endpoints', () async {
    final a = adapterFor((o) {
      if (o.uri.path.endsWith('/mine/')) {
        return jsonResponse({'results': [enrollmentJson()]});
      }
      if (o.uri.path.endsWith('/report-payment/')) {
        return jsonResponse(enrollmentJson(status: 'pending_review'));
      }
      return jsonResponse(enrollmentJson());
    });
    final repo = RemoteEnrollmentRepository(dioWith(a));

    expect((await repo.getMyEnrollments('7')).length, 1);
    expect((await repo.getMyEnrollment('7', 'e1')).id, 'e1');
    final reported = await repo.reportPayment('7', 'e1');
    expect(reported.status, EnrollmentStatus.pendingReview);
    expect(a.requests.last.method, 'POST');
    expect(a.requests.last.uri.path, '/api/v1/enrollments/e1/report-payment/');
  });

  test('auth: restoreSession returns null on 401, user on 200', () async {
    var signedIn = false;
    final a = adapterFor((o) => signedIn
        ? jsonResponse(userJson())
        : jsonResponse({'detail': 'no'}, status: 401));
    final repo = RemoteAuthenticationRepository(dioWith(a));

    expect(await repo.restoreSession(), isNull);
    signedIn = true;
    expect((await repo.restoreSession())?.firstName, 'سارا');
  });

  test('auth: login normalizes the mobile; bad credentials => Unauthorized', () async {
    var ok = true;
    final a = adapterFor((o) => ok
        ? jsonResponse(userJson())
        : jsonResponse({'detail': 'شماره موبایل یا رمز عبور اشتباه است.'}, status: 401));
    final repo = RemoteAuthenticationRepository(dioWith(a));

    await repo.login(mobile: '۰۹۱۲۱۱۱۲۲۳۳', password: 'Passw0rd!');
    final post = a.requests.firstWhere((r) => r.uri.path.endsWith('/auth/login/'));
    expect(post.data, {'mobile': '09121112233', 'password': 'Passw0rd!'});

    ok = false;
    expect(repo.login(mobile: '09121112233', password: 'bad'),
        throwsA(isA<UnauthorizedFailure>()));
  });

  test('auth: register conflict and profile update', () async {
    final a = adapterFor((o) {
      if (o.uri.path.endsWith('/auth/register/')) {
        return jsonResponse({'detail': 'این شماره قبلاً ثبت شده است.'}, status: 409);
      }
      return jsonResponse(userJson());
    });
    final repo = RemoteAuthenticationRepository(dioWith(a));

    expect(
      repo.register(firstName: 'الف', lastName: 'ب', mobile: '09121112233', password: 'Passw0rd!'),
      throwsA(isA<ConflictFailure>()),
    );
    final u = await repo.updateProfile(
        userId: '7', firstName: 'سارا', lastName: 'احمدی', mobile: '09121112233');
    expect(u.id, '7');
    expect(a.requests.last.method, 'PATCH');
  });

  test('admin: create uses POST, update uses PUT, publish/approve endpoints', () async {
    final a = adapterFor((o) {
      if (o.uri.path.contains('/enrollments/')) {
        return jsonResponse(enrollmentJson(status: 'confirmed'));
      }
      if (o.uri.path.contains('/sessions/')) return jsonResponse(sessionJson());
      return jsonResponse(courseJson());
    });
    final repo = RemoteAdminRepository(dioWith(a));
    final course = (await repo.getCourse('c1'));

    await repo.saveCourse(course.copyWith(id: ''));
    expect(a.requests.last.method, 'POST');
    expect(a.requests.last.uri.path, '/api/v1/admin/courses/');

    await repo.saveCourse(course);
    expect(a.requests.last.method, 'PUT');
    expect(a.requests.last.uri.path, '/api/v1/admin/courses/c1/');

    await repo.setCoursePublished('c1', true);
    expect(a.requests.last.data, {'published': true});

    await repo.setCourseArchived('c1', true);
    expect(a.requests.last.uri.path, '/api/v1/admin/courses/c1/archive/');

    await repo.setRegistrationOpen('s1', false);
    expect(a.requests.last.data, {'open': false});

    final approved = await repo.approveEnrollment('e1');
    expect(approved.status, EnrollmentStatus.confirmed);
    expect(a.requests.last.uri.path, '/api/v1/admin/enrollments/e1/approve/');
  });

  test('admin: 403 for a non-admin session', () async {
    final a = adapterFor((o) => jsonResponse({'detail': 'دسترسی ندارید.'}, status: 403));
    expect(RemoteAdminRepository(dioWith(a)).getDashboard(), throwsA(isA<ForbiddenFailure>()));
  });

  test('network failure surfaces as NetworkFailure', () async {
    final a = FakeAdapter((o) => throw DioException.connectionError(
        requestOptions: o, reason: 'offline'));
    expect(RemoteCourseRepository(dioWith(a)).getPublishedCourses(),
        throwsA(isA<NetworkFailure>()));
  });

  test('student facade delegates to the auth and enrollment repositories', () async {
    final a = adapterFor((o) {
      if (o.uri.path.endsWith('/mine/')) {
        return jsonResponse({'results': [enrollmentJson()]});
      }
      if (o.uri.path.endsWith('/report-payment/')) {
        return jsonResponse(enrollmentJson(status: 'pending_review'));
      }
      return jsonResponse(userJson());
    });
    final dio = dioWith(a);
    final student = DelegatingStudentRepository(
        RemoteAuthenticationRepository(dio), RemoteEnrollmentRepository(dio));

    expect((await student.getEnrollments('7')).length, 1);
    expect((await student.reportPayment('7', 'e1')).status, EnrollmentStatus.pendingReview);
    expect((await student.updateProfile(
            userId: '7', firstName: 'سارا', lastName: 'احمدی', mobile: '09121112233'))
        .id, '7');
  });
}
