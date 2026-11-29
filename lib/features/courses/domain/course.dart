enum CourseType {
  online('آنلاین'),
  inPerson('حضوری');

  const CourseType(this.label);
  final String label;
}

enum CourseLevel {
  beginner('مقدماتی'),
  intermediate('متوسط'),
  advanced('پیشرفته');

  const CourseLevel(this.label);
  final String label;
}

enum CourseCategory {
  baking('کیک‌پزی', 'اصول پخت، خمیر و فرمول‌بندی'),
  decoration('تزئین و دکور', 'خامه، باترکریم و طراحی ظاهر کیک'),
  fondant('فوندانت و مجسمه‌سازی', 'پوشش، فیگور و جزئیات هنری'),
  dessert('دسر و شیرینی', 'چیزکیک، کاپ‌کیک، ماکارون و ...');

  const CourseCategory(this.label, this.description);
  final String label;
  final String description;
}

class Course {
  const Course({
    required this.id,
    required this.slug,
    required this.title,
    required this.summary,
    required this.description,
    required this.coverImage,
    required this.gallery,
    required this.type,
    required this.level,
    required this.category,
    required this.price,
    required this.durationLabel,
    required this.instructorName,
    required this.objectives,
    required this.equipment,
    required this.createdAt,
    this.isPublished = true,
    this.isArchived = false,
  });

  final String id;
  final String slug;
  final String title;
  final String summary;
  final String description;
  final String coverImage;
  final List<String> gallery;
  final CourseType type;
  final CourseLevel level;
  final CourseCategory category;

  /// Price in Toman.
  final int price;
  final String durationLabel;
  final String instructorName;
  final List<String> objectives;
  final List<String> equipment;
  final DateTime createdAt;
  final bool isPublished;
  final bool isArchived;

  Course copyWith({
    String? id,
    String? slug,
    String? title,
    String? summary,
    String? description,
    String? coverImage,
    List<String>? gallery,
    CourseType? type,
    CourseLevel? level,
    CourseCategory? category,
    int? price,
    String? durationLabel,
    String? instructorName,
    List<String>? objectives,
    List<String>? equipment,
    DateTime? createdAt,
    bool? isPublished,
    bool? isArchived,
  }) =>
      Course(
        id: id ?? this.id,
        slug: slug ?? this.slug,
        title: title ?? this.title,
        summary: summary ?? this.summary,
        description: description ?? this.description,
        coverImage: coverImage ?? this.coverImage,
        gallery: gallery ?? this.gallery,
        type: type ?? this.type,
        level: level ?? this.level,
        category: category ?? this.category,
        price: price ?? this.price,
        durationLabel: durationLabel ?? this.durationLabel,
        instructorName: instructorName ?? this.instructorName,
        objectives: objectives ?? this.objectives,
        equipment: equipment ?? this.equipment,
        createdAt: createdAt ?? this.createdAt,
        isPublished: isPublished ?? this.isPublished,
        isArchived: isArchived ?? this.isArchived,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'slug': slug,
        'title': title,
        'summary': summary,
        'description': description,
        'coverImage': coverImage,
        'gallery': gallery,
        'type': type.name,
        'level': level.name,
        'category': category.name,
        'price': price,
        'durationLabel': durationLabel,
        'instructorName': instructorName,
        'objectives': objectives,
        'equipment': equipment,
        'createdAt': createdAt.toIso8601String(),
        'isPublished': isPublished,
        'isArchived': isArchived,
      };

  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: j['id'] as String,
        slug: j['slug'] as String,
        title: j['title'] as String,
        summary: j['summary'] as String,
        description: j['description'] as String,
        coverImage: j['coverImage'] as String,
        gallery: (j['gallery'] as List<dynamic>).cast<String>(),
        type: CourseType.values.byName(j['type'] as String),
        level: CourseLevel.values.byName(j['level'] as String),
        category: CourseCategory.values.byName(j['category'] as String),
        price: j['price'] as int,
        durationLabel: j['durationLabel'] as String,
        instructorName: j['instructorName'] as String,
        objectives: (j['objectives'] as List<dynamic>).cast<String>(),
        equipment: (j['equipment'] as List<dynamic>).cast<String>(),
        createdAt: DateTime.parse(j['createdAt'] as String),
        isPublished: j['isPublished'] as bool,
        isArchived: j['isArchived'] as bool,
      );
}
