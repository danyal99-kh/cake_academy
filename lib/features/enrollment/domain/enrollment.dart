import '../../courses/domain/course.dart';

enum EnrollmentStatus {
  pendingPayment('در انتظار پرداخت', 'پرداخت نشده'),
  pendingReview('در انتظار بررسی', 'فیش فرستاده شده'),
  confirmed('ثبت‌نام قطعی', 'تایید شد'),
  rejected('رد شد', 'رد شد'),
  expired('منقضی شد', 'منقضی');

  const EnrollmentStatus(this.label, this.paymentLabel);
  final String label;
  final String paymentLabel;

  /// Active statuses hold a seat in the session.
  bool get isActive =>
      this == pendingPayment || this == pendingReview || this == confirmed;
}

class EnrollmentEvent {
  const EnrollmentEvent({required this.at, required this.message, this.status});
  final DateTime at;
  final String message;
  final EnrollmentStatus? status;

  Map<String, dynamic> toJson() => {
        'at': at.toIso8601String(),
        'message': message,
        'status': status?.name,
      };

  factory EnrollmentEvent.fromJson(Map<String, dynamic> j) => EnrollmentEvent(
        at: DateTime.parse(j['at'] as String),
        message: j['message'] as String,
        status: j['status'] == null
            ? null
            : EnrollmentStatus.values.byName(j['status'] as String),
      );
}

/// Course/session fields are snapshots taken at enrollment time.
class Enrollment {
  const Enrollment({
    required this.id,
    required this.trackingCode,
    required this.studentId,
    required this.studentName,
    required this.studentMobile,
    required this.courseId,
    required this.courseSlug,
    required this.courseTitle,
    required this.courseType,
    required this.sessionId,
    required this.sessionTitle,
    required this.sessionStart,
    required this.price,
    required this.createdAt,
    required this.reservationExpiresAt,
    required this.status,
    required this.events,
    this.sessionLocation,
    this.reviewExpiresAt,
  });

  final String id;
  final String trackingCode;
  final String studentId;
  final String studentName;
  final String studentMobile;
  final String courseId;
  final String courseSlug;
  final String courseTitle;
  final CourseType courseType;
  final String sessionId;
  final String sessionTitle;
  final DateTime sessionStart;
  final String? sessionLocation;
  final int price;
  final DateTime createdAt;
  final DateTime? reservationExpiresAt;
  final DateTime? reviewExpiresAt;
  final EnrollmentStatus status;
  final List<EnrollmentEvent> events;

  Enrollment copyWith({
    EnrollmentStatus? status,
    DateTime? reservationExpiresAt,
    DateTime? reviewExpiresAt,
    List<EnrollmentEvent>? events,
  }) =>
      Enrollment(
        id: id,
        trackingCode: trackingCode,
        studentId: studentId,
        studentName: studentName,
        studentMobile: studentMobile,
        courseId: courseId,
        courseSlug: courseSlug,
        courseTitle: courseTitle,
        courseType: courseType,
        sessionId: sessionId,
        sessionTitle: sessionTitle,
        sessionStart: sessionStart,
        sessionLocation: sessionLocation,
        price: price,
        createdAt: createdAt,
        reservationExpiresAt: reservationExpiresAt ?? this.reservationExpiresAt,
        reviewExpiresAt: reviewExpiresAt ?? this.reviewExpiresAt,
        status: status ?? this.status,
        events: events ?? this.events,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'trackingCode': trackingCode,
        'studentId': studentId,
        'studentName': studentName,
        'studentMobile': studentMobile,
        'courseId': courseId,
        'courseSlug': courseSlug,
        'courseTitle': courseTitle,
        'courseType': courseType.name,
        'sessionId': sessionId,
        'sessionTitle': sessionTitle,
        'sessionStart': sessionStart.toIso8601String(),
        'sessionLocation': sessionLocation,
        'price': price,
        'createdAt': createdAt.toIso8601String(),
        'reservationExpiresAt': reservationExpiresAt?.toIso8601String(),
        'reviewExpiresAt': reviewExpiresAt?.toIso8601String(),
        'status': status.name,
        'events': events.map((e) => e.toJson()).toList(),
      };

  factory Enrollment.fromJson(Map<String, dynamic> j) => Enrollment(
        id: j['id'] as String,
        trackingCode: j['trackingCode'] as String,
        studentId: j['studentId'] as String,
        studentName: j['studentName'] as String,
        studentMobile: j['studentMobile'] as String,
        courseId: j['courseId'] as String,
        courseSlug: j['courseSlug'] as String,
        courseTitle: j['courseTitle'] as String,
        courseType: CourseType.values.byName(j['courseType'] as String),
        sessionId: j['sessionId'] as String,
        sessionTitle: j['sessionTitle'] as String,
        sessionStart: DateTime.parse(j['sessionStart'] as String),
        sessionLocation: j['sessionLocation'] as String?,
        price: j['price'] as int,
        createdAt: DateTime.parse(j['createdAt'] as String),
        reservationExpiresAt: j['reservationExpiresAt'] == null
            ? null
            : DateTime.parse(j['reservationExpiresAt'] as String),
        reviewExpiresAt: j['reviewExpiresAt'] == null
            ? null
            : DateTime.parse(j['reviewExpiresAt'] as String),
        status: EnrollmentStatus.values.byName(j['status'] as String),
        events: (j['events'] as List<dynamic>)
            .map((e) => EnrollmentEvent.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
