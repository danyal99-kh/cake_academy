import '../../../app/config/app_assets.dart';
import '../../../core/constants/academy_info.dart';
import '../domain/course.dart';
import '../domain/course_session.dart';

/// Realistic Persian MOCK data, generated relative to [now] so sessions
/// are always in the future. Replace/wipe when the Django API is connected.
class MockCourseData {
  MockCourseData._();

  static Course _course({
    required String id,
    required String slug,
    required String title,
    required String summary,
    required String description,
    required CourseType type,
    required CourseLevel level,
    required CourseCategory category,
    required int price,
    required String duration,
    required List<String> objectives,
    required List<String> equipment,
    required DateTime createdAt,
    bool published = true,
  }) =>
      Course(
        id: id,
        slug: slug,
        title: title,
        summary: summary,
        description: description,
        coverImage: AppAssets.course(slug),
        gallery: AppAssets.courseGallery(slug),
        type: type,
        level: level,
        category: category,
        price: price,
        durationLabel: duration,
        instructorName: AcademyInfo.instructorName,
        objectives: objectives,
        equipment: equipment,
        createdAt: createdAt,
        isPublished: published,
      );

  static List<Course> courses(DateTime now) => [
        _course(
          id: 'c1',
          slug: 'basic-cake-baking',
          title: 'کیک‌پزی از صفر تا صد',
          summary: 'اصول پخت کیک اسفنجی، کیک روغنی و کرم‌ها؛ مناسب کسانی که از پایه شروع می‌کنند.',
          description:
              'در این دوره حضوری، از شناخت مواد اولیه و تنظیم فر تا پخت کیک‌های اسفنجی و روغنی و ساخت کرم‌های پایه را قدم‌به‌قدم و عملی تمرین می‌کنید. هر جلسه بخش نظری کوتاه و بخش اصلی آن کار عملی با راهنمایی مستقیم مربی است تا اشتباه‌های رایج را همان‌جا اصلاح کنید.',
          type: CourseType.inPerson,
          level: CourseLevel.beginner,
          category: CourseCategory.baking,
          price: 4800000,
          duration: '8 جلسه، هر جلسه 3 ساعت',
          objectives: [
            'شناخت مواد اولیه و نقش هرکدام در بافت کیک',
            'پخت کیک اسفنجی و روغنی با بافت یکنواخت',
            'ساخت کرم‌های پایه (خامه‌ای، پاتیسری، گاناش)',
            'برش، مونتاژ و نگهداری درست کیک',
            'رفع مشکلات رایج مثل فرورفتگی و خشکی',
          ],
          equipment: ['پیش‌بند', 'ظرف و قالب (فهرست در جلسه اول اعلام می‌شود)', 'دفترچه یادداشت'],
          createdAt: now.subtract(const Duration(days: 40)),
        ),
        _course(
          id: 'c2',
          slug: 'butter-cream-decoration',
          title: 'تزئین کیک با خامه و باترکریم',
          summary: 'تکنیک‌های روکش، دوی و گل‌سازی با باترکریم برای کیک‌های مناسبتی.',
          description:
              'این دوره روی تزئین تمرکز دارد: روکش صاف، دوی‌های مختلف، رنگ‌آمیزی باترکریم و گل‌سازی. در پایان چند کیک کامل را برای نمونه‌کار خودتان تزئین می‌کنید.',
          type: CourseType.inPerson,
          level: CourseLevel.intermediate,
          category: CourseCategory.decoration,
          price: 6500000,
          duration: '6 جلسه، هر جلسه 4 ساعت',
          objectives: [
            'ساخت باترکریم پایدار و رنگ‌آمیزی آن',
            'روکش صاف و لبه‌های تیز',
            'کار با انواع دوی و ساخت گل',
            'طراحی کیک برای مناسبت‌های مختلف',
          ],
          equipment: ['پیش‌بند', 'کیک پخته‌شده (ساده)', 'دفترچه طراحی'],
          createdAt: now.subtract(const Duration(days: 30)),
        ),
        _course(
          id: 'c3',
          slug: 'fondant-sculpting',
          title: 'فوندانت و مجسمه‌سازی شیرینی',
          summary: 'پوشش فوندانت، ساخت فیگور و جزئیات هنری برای کیک‌های سفارشی.',
          description:
              'دوره پیشرفته‌ای برای کسانی که با پایه‌های کیک‌پزی آشنا هستند. پوشش بی‌نقص فوندانت، ساخت فیگور، گل‌های شکری و کیک‌های سه‌بعدی را یاد می‌گیرید.',
          type: CourseType.inPerson,
          level: CourseLevel.advanced,
          category: CourseCategory.fondant,
          price: 9200000,
          duration: '6 جلسه، هر جلسه 4 ساعت',
          objectives: [
            'پوشش فوندانت بدون چین و ترک',
            'ساخت فیگورهای کوچک و بزرگ',
            'رنگ‌آمیزی و جزئیات با ابزار تخصصی',
            'اصول استحکام در کیک‌های چندطبقه',
          ],
          equipment: ['پیش‌بند', 'ابزار فوندانت (فهرست در جلسه اول)', 'دستکش یک‌بارمصرف'],
          createdAt: now.subtract(const Duration(days: 20)),
        ),
        _course(
          id: 'c4',
          slug: 'online-cheesecake',
          title: 'چیزکیک‌های حرفه‌ای (آنلاین)',
          summary: 'انواع چیزکیک بیکد و پخته با فیلم‌های ضبط‌شده و پشتیبانی تلگرام.',
          description:
              'ویدیوهای ضبط‌شده این دوره از طریق کانال خصوصی تلگرام در اختیار شما قرار می‌گیرد؛ هر زمان که بخواهید می‌توانید آن‌ها را ببینید و سؤال‌هایتان را در تلگرام بپرسید.',
          type: CourseType.online,
          level: CourseLevel.beginner,
          category: CourseCategory.dessert,
          price: 1800000,
          duration: '8 جلسه ضبط‌شده',
          objectives: [
            'چیزکیک نیویورکی و بیکد',
            'ساخت کف، فیلینگ و رویه',
            'جلوگیری از ترک خوردن و نشت',
            'تزئین و برش تمیز',
          ],
          equipment: ['فر', 'قالب فنری', 'همزن برقی'],
          createdAt: now.subtract(const Duration(days: 12)),
        ),
        _course(
          id: 'c5',
          slug: 'online-wedding-cake',
          title: 'کیک عروسی طبقاتی (آنلاین)',
          summary: 'طراحی، ساخت و تزئین کیک چندطبقه با آموزش ویدیویی گام‌به‌گام.',
          description:
              'از محاسبه اندازه طبقه‌ها تا مونتاژ و حمل، همه چیز در ویدیوها توضیح داده می‌شود. دسترسی به محتوا پس از تأیید پرداخت از طریق تلگرام فعال می‌شود.',
          type: CourseType.online,
          level: CourseLevel.advanced,
          category: CourseCategory.decoration,
          price: 3900000,
          duration: '10 جلسه ضبط‌شده',
          objectives: [
            'محاسبه اندازه و تعداد طبقه‌ها',
            'ساخت ساختار پایدار با دوول و بُرد',
            'تزئین هماهنگ با تم مراسم',
            'اصول حمل و نصب در محل',
          ],
          equipment: ['قالب‌های هم‌اندازه', 'دوول و بُرد کیک', 'ابزار تزئین پایه'],
          createdAt: now.subtract(const Duration(days: 8)),
        ),
        _course(
          id: 'c6',
          slug: 'online-cupcake-macaron',
          title: 'کاپ‌کیک و ماکارون (آنلاین)',
          summary: 'ساخت کاپ‌کیک‌های خوش‌ظاهر و ماکارون با پوسته صاف و پایه کامل.',
          description:
              'کاپ‌کیک و ماکارون دو شیرینی پرطرفدار برای فروش و پذیرایی‌اند. در این دوره ویدیویی، فرمول‌ها، تکنیک مرنگ و نکات پخت را قدم‌به‌قدم می‌بینید.',
          type: CourseType.online,
          level: CourseLevel.intermediate,
          category: CourseCategory.dessert,
          price: 2400000,
          duration: '7 جلسه ضبط‌شده',
          objectives: [
            'خمیر کاپ‌کیک و فراستینگ‌های متنوع',
            'تکنیک مرنگ و ماکارونیج',
            'پایه و پوسته صاف در ماکارون',
            'پرکردن و بسته‌بندی',
          ],
          equipment: ['ترازوی دیجیتال', 'کیسه قنادی', 'فر'],
          createdAt: now.subtract(const Duration(days: 5)),
        ),
        _course(
          id: 'c7',
          slug: 'mirror-glaze-modern',
          title: 'میرور گلیز و کیک‌های مدرن',
          summary: 'موس‌کیک، گلیز آینه‌ای و طراحی کیک‌های امروزی.',
          description:
              'ساخت موس‌کیک چندلایه، گلیز آینه‌ای و طراحی ظاهر مدرن. این دوره در حال حاضر ثبت‌نام فعال ندارد؛ با ما در تماس باشید تا از دوره بعدی باخبر شوید.',
          type: CourseType.inPerson,
          level: CourseLevel.intermediate,
          category: CourseCategory.decoration,
          price: 7300000,
          duration: '5 جلسه، هر جلسه 4 ساعت',
          objectives: [
            'ساخت موس و لایه‌بندی',
            'تنظیم دمای گلیز آینه‌ای',
            'قالب‌گیری و خارج‌کردن بدون نقص',
          ],
          equipment: ['پیش‌بند', 'ترمومتر شیرینی‌پزی'],
          createdAt: now.subtract(const Duration(days: 60)),
        ),
        _course(
          id: 'c8',
          slug: 'sugar-flowers',
          title: 'گل‌های شکری (پیش‌نویس)',
          summary: 'این دوره هنوز منتشر نشده است.',
          description: 'پیش‌نویس دوره برای تست مدیریت.',
          type: CourseType.inPerson,
          level: CourseLevel.advanced,
          category: CourseCategory.fondant,
          price: 8000000,
          duration: '4 جلسه',
          objectives: ['در حال تدوین'],
          equipment: ['در حال تدوین'],
          createdAt: now,
          published: false,
        ),
      ];

  static List<MeetingTime> _weekly(
    DateTime firstDay, {
    required int count,
    required int hour,
    int hours = 3,
  }) =>
      List.generate(count, (i) {
        final start =
            DateTime(firstDay.year, firstDay.month, firstDay.day + i * 7, hour);
        return MeetingTime(start: start, end: start.add(Duration(hours: hours)));
      });

  static CourseSession _inPerson({
    required String id,
    required String courseId,
    required String title,
    required int capacity,
    required int reserved,
    required DateTime today,
    required int startInDays,
    required int meetingsCount,
    required int hour,
    int hours = 3,
    bool registrationOpen = true,
  }) {
    final first = DateTime(today.year, today.month, today.day + startInDays);
    final meetings =
        _weekly(first, count: meetingsCount, hour: hour, hours: hours);
    return CourseSession(
      id: id,
      courseId: courseId,
      title: title,
      capacity: capacity,
      reservedCount: reserved,
      registrationOpensAt: today.subtract(const Duration(days: 10)),
      registrationClosesAt: first.subtract(const Duration(days: 1)),
      startDate: meetings.first.start,
      endDate: meetings.last.end,
      location: AcademyInfo.address,
      meetings: meetings,
      registrationOpen: registrationOpen,
    );
  }

  static CourseSession _online({
    required String id,
    required String courseId,
    required String title,
    required int capacity,
    required int reserved,
    required DateTime today,
    required int startInDays,
    int durationDays = 60,
  }) {
    final start = DateTime(today.year, today.month, today.day + startInDays);
    return CourseSession(
      id: id,
      courseId: courseId,
      title: title,
      capacity: capacity,
      reservedCount: reserved,
      registrationOpensAt: today.subtract(const Duration(days: 10)),
      registrationClosesAt: start.add(const Duration(days: 14)),
      startDate: start,
      endDate: start.add(Duration(days: durationDays)),
    );
  }

  static List<CourseSession> sessions(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return [
      _inPerson(id: 's1', courseId: 'c1', title: 'گروه صبح (شنبه‌ها)', capacity: 12, reserved: 7, today: today, startInDays: 12, meetingsCount: 8, hour: 10),
      _inPerson(id: 's2', courseId: 'c1', title: 'گروه عصر (سه‌شنبه‌ها)', capacity: 10, reserved: 10, today: today, startInDays: 15, meetingsCount: 8, hour: 17),
      _inPerson(id: 's3', courseId: 'c2', title: 'گروه آخر هفته (پنجشنبه‌ها)', capacity: 10, reserved: 4, today: today, startInDays: 20, meetingsCount: 6, hour: 14, hours: 4),
      _inPerson(id: 's4', courseId: 'c3', title: 'گروه اول', capacity: 8, reserved: 8, today: today, startInDays: 18, meetingsCount: 6, hour: 10, hours: 4),
      _inPerson(id: 's5', courseId: 'c3', title: 'گروه دوم', capacity: 8, reserved: 3, today: today, startInDays: 35, meetingsCount: 6, hour: 10, hours: 4),
      _online(id: 's6', courseId: 'c4', title: 'دوره آنلاین - شروع نزدیک', capacity: 40, reserved: 18, today: today, startInDays: 7),
      _online(id: 's7', courseId: 'c5', title: 'دوره آنلاین - گروه اول', capacity: 25, reserved: 25, today: today, startInDays: 10, durationDays: 75),
      _online(id: 's8', courseId: 'c6', title: 'دوره آنلاین - گروه اول', capacity: 50, reserved: 12, today: today, startInDays: 9),
      _inPerson(id: 's9', courseId: 'c7', title: 'گروه بعدی (ثبت‌نام بسته)', capacity: 8, reserved: 2, today: today, startInDays: 45, meetingsCount: 5, hour: 15, hours: 4, registrationOpen: false),
      _inPerson(id: 's10', courseId: 'c8', title: 'پیش‌نویس', capacity: 8, reserved: 0, today: today, startInDays: 60, meetingsCount: 4, hour: 10, hours: 4, registrationOpen: false),
    ];
  }
}
