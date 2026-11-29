import '../../../core/utils/formatters.dart';
import 'course.dart';
import 'course_overview.dart';

enum CourseSort {
  newest('جدیدترین'),
  priceLow('ارزان‌ترین'),
  priceHigh('گران‌ترین');

  const CourseSort(this.label);
  final String label;
}

class CourseFilter {
  const CourseFilter({
    this.query = '',
    this.type,
    this.level,
    this.category,
    this.sort = CourseSort.newest,
  });

  final String query;
  final CourseType? type;
  final CourseLevel? level;
  final CourseCategory? category;
  final CourseSort sort;

  bool get isDefault =>
      query.isEmpty &&
      type == null &&
      level == null &&
      category == null &&
      sort == CourseSort.newest;
}

List<CourseOverview> applyCourseFilter(
  List<CourseOverview> all,
  CourseFilter f,
) {
  final q = Formatters.toLatinDigits(f.query).trim().toLowerCase();
  final result = all.where((o) {
    final c = o.course;
    if (f.type != null && c.type != f.type) return false;
    if (f.level != null && c.level != f.level) return false;
    if (f.category != null && c.category != f.category) return false;
    if (q.isNotEmpty) {
      final hay =
          Formatters.toLatinDigits('${c.title} ${c.summary}').toLowerCase();
      if (!hay.contains(q)) return false;
    }
    return true;
  }).toList();

  switch (f.sort) {
    case CourseSort.newest:
      result.sort((a, b) => b.course.createdAt.compareTo(a.course.createdAt));
    case CourseSort.priceLow:
      result.sort((a, b) => a.course.price.compareTo(b.course.price));
    case CourseSort.priceHigh:
      result.sort((a, b) => b.course.price.compareTo(a.course.price));
  }
  return result;
}
