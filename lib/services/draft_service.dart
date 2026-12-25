import 'dart:convert';

import '../models/announcement.dart';
import 'preferences_service.dart';

/// The unfinished Create Announcement form, as the user typed it.
class AnnouncementDraft {
  const AnnouncementDraft({
    this.type = AnnouncementType.studySession,
    this.courseCode = '',
    this.title = '',
    this.description = '',
    this.location = '',
    this.capacity = '',
    this.dateTime,
  });

  final AnnouncementType type;
  final String courseCode;
  final String title;
  final String description;
  final String location;
  final String capacity;
  final DateTime? dateTime;

  bool get isEmpty =>
      [courseCode, title, description, location, capacity]
          .every((text) => text.trim().isEmpty) &&
      dateTime == null;
}

/// Saves and restores the draft. Each user has a separate key, so another
/// user on the same device never sees it.
class DraftService {
  const DraftService({this.preferences = const PreferencesService()});

  final PreferencesService preferences;

  String _key(String uid) => 'createDraft_$uid';

  /// Returns null if there is no draft or the saved value is invalid.
  Future<AnnouncementDraft?> load(String uid) async {
    final raw = await preferences.readString(_key(uid), fallback: '');
    try {
      final data = jsonDecode(raw);
      if (data is! Map<String, dynamic>) return null;
      String text(String field) {
        final value = data[field];
        return value is String ? value : '';
      }

      return AnnouncementDraft(
        type: AnnouncementType.values.asNameMap()[text('type')] ??
            AnnouncementType.studySession,
        courseCode: text('courseCode'),
        title: text('title'),
        description: text('description'),
        location: text('location'),
        capacity: text('capacity'),
        dateTime: DateTime.tryParse(text('dateTime')),
      );
    } on FormatException {
      return null;
    }
  }

  Future<void> save(String uid, AnnouncementDraft draft) async {
    if (draft.isEmpty) return clear(uid);
    await preferences.writeString(
      _key(uid),
      jsonEncode({
        'type': draft.type.name,
        'courseCode': draft.courseCode,
        'title': draft.title,
        'description': draft.description,
        'location': draft.location,
        'capacity': draft.capacity,
        'dateTime': draft.dateTime?.toIso8601String(),
      }),
    );
  }

  Future<void> clear(String uid) async {
    await preferences.remove(_key(uid));
  }
}
