import '../../../app/config/app_assets.dart';
import '../../../core/constants/academy_info.dart';

/// Editable academy settings. Defaults are PLACEHOLDERS (never real payment data).
/// The four site images are references: an asset path (default), an https URL
/// (server upload) or `mock-upload://id` (mock upload).
class AcademySettings {
  const AcademySettings({
    required this.name,
    required this.description,
    required this.phone,
    required this.telegramUsername,
    required this.bankCardNumber,
    required this.cardholderName,
    required this.address,
    required this.instagram,
    required this.telegramChannel,
    this.heroImage = AppAssets.heroCake,
    this.aboutImage = AppAssets.aboutAcademy,
    this.instructorImage = AppAssets.instructor,
    this.workshopImage = AppAssets.workshop,
  });

  final String name;
  final String description;
  final String phone;
  final String telegramUsername;
  final String bankCardNumber;
  final String cardholderName;
  final String address;
  final String instagram;
  final String telegramChannel;

  /// Home page hero photo.
  final String heroImage;

  /// "Academy introduction" photo on the home page.
  final String aboutImage;

  /// Instructor portrait on the home page.
  final String instructorImage;

  /// Workshop photo on the About page.
  final String workshopImage;

  factory AcademySettings.placeholder() => const AcademySettings(
        name: AcademyInfo.name,
        description: 'آموزش اصولی کیک‌پزی و تزئین کیک، حضوری و آنلاین.',
        phone: AcademyInfo.phone,
        telegramUsername: AcademyInfo.telegramUsername,
        bankCardNumber: '0000 0000 0000 0000',
        cardholderName: 'نام صاحب کارت (نمونه)',
        address: AcademyInfo.address,
        instagram: AcademyInfo.instagram,
        telegramChannel: '',
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'description': description,
        'phone': phone,
        'telegramUsername': telegramUsername,
        'bankCardNumber': bankCardNumber,
        'cardholderName': cardholderName,
        'address': address,
        'instagram': instagram,
        'telegramChannel': telegramChannel,
        'heroImage': heroImage,
        'aboutImage': aboutImage,
        'instructorImage': instructorImage,
        'workshopImage': workshopImage,
      };

  /// Older saved settings have no image fields: fall back to the defaults.
  factory AcademySettings.fromJson(Map<String, dynamic> j) => AcademySettings(
        name: j['name'] as String,
        description: j['description'] as String,
        phone: j['phone'] as String,
        telegramUsername: j['telegramUsername'] as String,
        bankCardNumber: j['bankCardNumber'] as String,
        cardholderName: j['cardholderName'] as String,
        address: j['address'] as String,
        instagram: j['instagram'] as String,
        telegramChannel: j['telegramChannel'] as String,
        heroImage: (j['heroImage'] as String?) ?? AppAssets.heroCake,
        aboutImage: (j['aboutImage'] as String?) ?? AppAssets.aboutAcademy,
        instructorImage: (j['instructorImage'] as String?) ?? AppAssets.instructor,
        workshopImage: (j['workshopImage'] as String?) ?? AppAssets.workshop,
      );

  /// True while the bank card is still the all-zero placeholder.
  bool get isPaymentPlaceholder =>
      bankCardNumber.replaceAll(RegExp(r'\D'), '').replaceAll('0', '').isEmpty;

  AcademySettings copyWith({
    String? name,
    String? description,
    String? phone,
    String? telegramUsername,
    String? bankCardNumber,
    String? cardholderName,
    String? address,
    String? instagram,
    String? telegramChannel,
    String? heroImage,
    String? aboutImage,
    String? instructorImage,
    String? workshopImage,
  }) =>
      AcademySettings(
        name: name ?? this.name,
        description: description ?? this.description,
        phone: phone ?? this.phone,
        telegramUsername: telegramUsername ?? this.telegramUsername,
        bankCardNumber: bankCardNumber ?? this.bankCardNumber,
        cardholderName: cardholderName ?? this.cardholderName,
        address: address ?? this.address,
        instagram: instagram ?? this.instagram,
        telegramChannel: telegramChannel ?? this.telegramChannel,
        heroImage: heroImage ?? this.heroImage,
        aboutImage: aboutImage ?? this.aboutImage,
        instructorImage: instructorImage ?? this.instructorImage,
        workshopImage: workshopImage ?? this.workshopImage,
      );
}
