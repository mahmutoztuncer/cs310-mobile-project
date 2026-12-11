import 'package:cloud_firestore/cloud_firestore.dart';

enum AnnouncementType { studySession, projectTeam }

/// One announcement in the `announcements` collection in Firestore.
///
/// Firestore document layout:
/// ```
/// announcements/{id}
///   type:            'studySession' | 'projectTeam'
///   courseCode:      String
///   title:           String
///   description:     String
///   capacity:        int
///   participantIds:  List<String>   (user IDs; the creator is the first one)
///   location:        String?        (study sessions only)
///   dateTime:        Timestamp?     (study sessions only)
///   creatorId:       String         (Firebase Auth uid of the creator)
///   creatorName:     String
///   creatorPhotoUrl: String
///   createdAt:       Timestamp
/// ```
class Announcement {
  final String id;
  final AnnouncementType type;
  final String courseCode;
  final String title;
  final String description;
  final int capacity;
  final List<String> participantIds;
  final String? location; // study sessions only
  final DateTime? dateTime; // study sessions only
  final String creatorId;
  final String creatorName;
  final String creatorPhotoUrl;
  final DateTime? createdAt;

  const Announcement({
    required this.id,
    required this.type,
    required this.courseCode,
    required this.title,
    required this.description,
    required this.capacity,
    this.participantIds = const [],
    this.location,
    this.dateTime,
    this.creatorId = '',
    required this.creatorName,
    required this.creatorPhotoUrl,
    this.createdAt,
  });

  /// Number of people in the announcement, including the creator.
  int get joinedCount => participantIds.length;

  bool get isFull => joinedCount >= capacity;

  bool hasJoined(String uid) => participantIds.contains(uid);

  /// Builds an [Announcement] from a Firestore document's data.
  ///
  /// Missing, null or wrongly typed fields fall back to safe defaults,
  /// so a broken document never crashes the app.
  factory Announcement.fromMap(String id, Map<String, dynamic>? map) {
    final data = map ?? const <String, dynamic>{};
    return Announcement(
      id: id,
      type: _typeFromString(data['type']),
      courseCode: _string(data['courseCode']),
      title: _string(data['title'], fallback: 'Untitled'),
      description: _string(data['description']),
      capacity: _int(data['capacity'], fallback: 2),
      participantIds: _stringList(data['participantIds']),
      location: _nullableString(data['location']),
      dateTime: _date(data['dateTime']),
      creatorId: _string(data['creatorId']),
      creatorName: _string(data['creatorName'], fallback: 'Unknown'),
      creatorPhotoUrl: _string(data['creatorPhotoUrl']),
      createdAt: _date(data['createdAt']),
    );
  }

  /// Converts this announcement to a map that can be written to Firestore.
  /// The document id is not included because Firestore stores it separately.
  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'courseCode': courseCode,
      'title': title,
      'description': description,
      'capacity': capacity,
      'participantIds': participantIds,
      'location': location,
      'dateTime': dateTime == null ? null : Timestamp.fromDate(dateTime!),
      'creatorId': creatorId,
      'creatorName': creatorName,
      'creatorPhotoUrl': creatorPhotoUrl,
      // New documents get the server time; existing ones keep their value.
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
    };
  }

  Announcement copyWith({
    String? id,
    AnnouncementType? type,
    String? courseCode,
    String? title,
    String? description,
    int? capacity,
    List<String>? participantIds,
    String? location,
    DateTime? dateTime,
    String? creatorId,
    String? creatorName,
    String? creatorPhotoUrl,
    DateTime? createdAt,
  }) {
    return Announcement(
      id: id ?? this.id,
      type: type ?? this.type,
      courseCode: courseCode ?? this.courseCode,
      title: title ?? this.title,
      description: description ?? this.description,
      capacity: capacity ?? this.capacity,
      participantIds: participantIds ?? this.participantIds,
      location: location ?? this.location,
      dateTime: dateTime ?? this.dateTime,
      creatorId: creatorId ?? this.creatorId,
      creatorName: creatorName ?? this.creatorName,
      creatorPhotoUrl: creatorPhotoUrl ?? this.creatorPhotoUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ---- safe parsing helpers ----------------------------------------------

  static AnnouncementType _typeFromString(Object? value) {
    return AnnouncementType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => AnnouncementType.studySession,
    );
  }

  static String _string(Object? value, {String fallback = ''}) {
    if (value is String && value.trim().isNotEmpty) return value;
    return fallback;
  }

  static String? _nullableString(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value;
    return null;
  }

  static int _int(Object? value, {required int fallback}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static List<String> _stringList(Object? value) {
    if (value is List) return value.whereType<String>().toList();
    return const [];
  }

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value);
    return null;
  }
}

final List<Announcement> sampleAnnouncements = [
  Announcement(
    id: '1',
    type: AnnouncementType.studySession,
    courseCode: 'CS310',
    title: 'Flutter widgets review',
    description: 'Going over layout widgets before the midterm.',
    capacity: 4,
    participantIds: const ['u-ceylin', 'u-2'],
    location: 'IC Library',
    dateTime: DateTime(2026, 11, 20, 14, 0),
    creatorName: 'Ceylin Yüksel',
    creatorPhotoUrl: 'https://i.pravatar.cc/100?img=47',
  ),
  const Announcement(
    id: '2',
    type: AnnouncementType.projectTeam,
    courseCode: 'CS308',
    title: 'Looking for 2 teammates',
    description: 'Online store project, React + Node.',
    capacity: 6,
    participantIds: ['u-kerem', 'u-2', 'u-3', 'u-4'],
    creatorName: 'Kerem Mısırlıoğlu',
    creatorPhotoUrl: 'https://i.pravatar.cc/100?img=12',
  ),
  Announcement(
    id: '3',
    type: AnnouncementType.studySession,
    courseCode: 'MATH201',
    title: 'Linear algebra problem session',
    description: 'Solving past exam questions together.',
    capacity: 5,
    participantIds: const ['u-ilgin'],
    location: 'FENS G032',
    dateTime: DateTime(2026, 11, 21, 18, 30),
    creatorName: 'Ilgın Emci',
    creatorPhotoUrl: 'https://i.pravatar.cc/100?img=32',
  ),
  // Created by the demo user (Ayşe Yılmaz), shown in My Announcements.
  Announcement(
    id: 'my-1',
    type: AnnouncementType.studySession,
    courseCode: 'CS301',
    title: 'Dynamic programming practice',
    description: 'Working through DP problems from the problem sets.',
    capacity: 3,
    participantIds: const ['u-ayse'],
    location: 'IC Library',
    dateTime: DateTime(2026, 11, 23, 16, 0),
    creatorName: 'Ayşe Yılmaz',
    creatorPhotoUrl: 'https://i.pravatar.cc/100?img=5',
  ),
  const Announcement(
    id: 'my-2',
    type: AnnouncementType.projectTeam,
    courseCode: 'CS310',
    title: 'Need 1 more teammate',
    description: 'Flutter app project, the UI is mostly done.',
    capacity: 5,
    participantIds: ['u-ayse', 'u-2', 'u-3', 'u-4'],
    creatorName: 'Ayşe Yılmaz',
    creatorPhotoUrl: 'https://i.pravatar.cc/100?img=5',
  ),
  Announcement(
    id: 'my-3',
    type: AnnouncementType.studySession,
    courseCode: 'MATH204',
    title: 'Quiz prep',
    description: 'Reviewing the weekly topics before the quiz.',
    capacity: 6,
    participantIds: const ['u-ayse', 'u-2'],
    location: 'FENS L045',
    dateTime: DateTime(2026, 11, 24, 19, 0),
    creatorName: 'Ayşe Yılmaz',
    creatorPhotoUrl: 'https://i.pravatar.cc/100?img=5',
  ),
];
