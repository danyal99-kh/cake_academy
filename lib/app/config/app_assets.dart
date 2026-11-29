/// Central place for every image used by the app.
/// Values may be asset paths (assets/images/...) or http(s) URLs.
/// Replace them with your own photos; AppImage shows a fallback on failure.
class AppAssets {
  AppAssets._();

  static const String heroCake = 'assets/images/hero_cake.jpg';
  static const String aboutAcademy = 'assets/images/about_academy.jpg';
  static const String instructor = 'assets/images/instructor.jpg';
  static const String workshop = 'assets/images/workshop.jpg';

  /// Course cover: assets/images/courses/<slug>.jpg
  static String course(String slug) => 'assets/images/courses/$slug.jpg';

  /// Gallery: <slug>.jpg, <slug>-2.jpg, <slug>-3.jpg ...
  static List<String> courseGallery(String slug, [int count = 3]) => [
        course(slug),
        for (var i = 2; i <= count; i++) 'assets/images/courses/$slug-$i.jpg',
      ];
}
