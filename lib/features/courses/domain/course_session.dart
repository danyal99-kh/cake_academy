import 'dart:math' as math;

class MeetingTime {
  const MeetingTime({required this.start, required this.end});
  final DateTime start;
  final DateTime end;

  Map<String, dynamic> toJson() => {
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
      };

  factory MeetingTime.fromJson(Map<String, dynamic> j) => MeetingTime(
        start: DateTime.parse(j['start'] as String),
        end: DateTime.parse(j['end'] as String),
      );
}

/// A scheduled offering (cohort) of a course. Capacity lives here.
/// NOTE: the backend is the final authority on capacity.
class CourseSession {
  const CourseSession({
    required this.id,
    required this.courseId,
    required this.title,
    required this.capacity,
    required this.reservedCount,
    required this.registrationOpensAt,
    required this.registrationClosesAt,
    required this.startDate,
    required this.endDate,
    this.location,
    this.meetings = const [],
    this.registrationOpen = true,
  });

  final String id;
  final String courseId;
  final String title;
  final int capacity;

  /// Seats held by active reservations + confirmed enrollments.
  final int reservedCount;
  final DateTime registrationOpensAt;
  final DateTime registrationClosesAt;
  final DateTime startDate;
  final DateTime endDate;
  final String? location;
  final List<MeetingTime> meetings;

  /// Admin toggle (open/close registration).
  final bool registrationOpen;

  CourseSession copyWith({
    String? id,
    String? courseId,
    String? title,
    int? capacity,
    int? reservedCount,
    DateTime? registrationOpensAt,
    DateTime? registrationClosesAt,
    DateTime? startDate,
    DateTime? endDate,
    String? location,
    bool clearLocation = false,
    List<MeetingTime>? meetings,
    bool? registrationOpen,
  }) =>
      CourseSession(
        id: id ?? this.id,
        courseId: courseId ?? this.courseId,
        title: title ?? this.title,
        capacity: capacity ?? this.capacity,
        reservedCount: reservedCount ?? this.reservedCount,
        registrationOpensAt: registrationOpensAt ?? this.registrationOpensAt,
        registrationClosesAt: registrationClosesAt ?? this.registrationClosesAt,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        location: clearLocation ? null : (location ?? this.location),
        meetings: meetings ?? this.meetings,
        registrationOpen: registrationOpen ?? this.registrationOpen,
      );

  int get remaining => math.max(0, capacity - reservedCount);

  bool isRegistrationWindowOpen(DateTime now) =>
      registrationOpen &&
      !now.isBefore(registrationOpensAt) &&
      now.isBefore(registrationClosesAt);

  bool isRegistrable(DateTime now) =>
      isRegistrationWindowOpen(now) && remaining > 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'courseId': courseId,
        'title': title,
        'capacity': capacity,
        'reservedCount': reservedCount,
        'registrationOpensAt': registrationOpensAt.toIso8601String(),
        'registrationClosesAt': registrationClosesAt.toIso8601String(),
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        'location': location,
        'meetings': meetings.map((m) => m.toJson()).toList(),
        'registrationOpen': registrationOpen,
      };

  factory CourseSession.fromJson(Map<String, dynamic> j) => CourseSession(
        id: j['id'] as String,
        courseId: j['courseId'] as String,
        title: j['title'] as String,
        capacity: j['capacity'] as int,
        reservedCount: j['reservedCount'] as int,
        registrationOpensAt: DateTime.parse(j['registrationOpensAt'] as String),
        registrationClosesAt: DateTime.parse(j['registrationClosesAt'] as String),
        startDate: DateTime.parse(j['startDate'] as String),
        endDate: DateTime.parse(j['endDate'] as String),
        location: j['location'] as String?,
        meetings: (j['meetings'] as List<dynamic>)
            .map((m) => MeetingTime.fromJson(m as Map<String, dynamic>))
            .toList(),
        registrationOpen: j['registrationOpen'] as bool,
      );
}
