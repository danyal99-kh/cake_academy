import 'package:cake_academy/core/errors/failures.dart';
import 'package:cake_academy/core/mock/mock_database.dart';
import 'package:cake_academy/features/courses/data/mock_course_repository.dart';
import 'package:cake_academy/features/courses/domain/course.dart';
import 'package:cake_academy/features/courses/domain/course_filter.dart';
import 'package:cake_academy/features/courses/domain/course_overview.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MockCourseRepository repo;
  late List<CourseOverview> all;
  final now = DateTime.now();

  setUp(() async {
    repo = MockCourseRepository(MockDatabase(), latency: Duration.zero);
    all = await repo.getPublishedCourses();
  });

  test('only published, non-archived courses are returned', () {
    expect(all.every((o) => o.course.isPublished && !o.course.isArchived), isTrue);
    expect(all.any((o) => o.course.slug == 'sugar-flowers'), isFalse);
  });

  test('unknown slug throws NotFoundFailure', () {
    expect(repo.getCourseBySlug('nope'), throwsA(isA<NotFoundFailure>()));
  });

  test('type filter', () {
    final r = applyCourseFilter(all, const CourseFilter(type: CourseType.online));
    expect(r, isNotEmpty);
    expect(r.every((o) => o.course.type == CourseType.online), isTrue);
  });

  test('search filter matches title', () {
    final r = applyCourseFilter(all, const CourseFilter(query: 'چیزکیک'));
    expect(r.map((o) => o.course.slug), contains('online-cheesecake'));
  });

  test('price sorting', () {
    final asc = applyCourseFilter(all, const CourseFilter(sort: CourseSort.priceLow));
    final prices = asc.map((o) => o.course.price).toList();
    expect(prices, [...prices]..sort());
    final desc = applyCourseFilter(all, const CourseFilter(sort: CourseSort.priceHigh));
    expect(desc.first.course.price, prices.last);
  });

  test('availability: open / full / closed', () {
    EnrollmentAvailability of(String slug) =>
        all.firstWhere((o) => o.course.slug == slug).availability(now);
    expect(of('basic-cake-baking'), EnrollmentAvailability.open);
    expect(of('online-wedding-cake'), EnrollmentAvailability.full);
    expect(of('mirror-glaze-modern'), EnrollmentAvailability.closed);
  });

  test('full session is not registrable but sibling session is', () {
    final o = all.firstWhere((x) => x.course.slug == 'basic-cake-baking');
    final reg = o.registrableSessions(now);
    expect(reg.length, 1);
    expect(reg.first.remaining, greaterThan(0));
  });
}
