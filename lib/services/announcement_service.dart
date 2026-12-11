import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/announcement.dart';

/// All Firestore access for announcements goes through this class.
/// Widgets never call Firestore directly; they use AnnouncementProvider,
/// which uses this service.
class AnnouncementService {
  AnnouncementService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('announcements');

  /// Live list of all announcements, newest first.
  /// Emits again whenever any announcement is added, changed or deleted,
  /// so every screen that listens updates without a manual refresh.
  Stream<List<Announcement>> watchAnnouncements() {
    return _collection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Announcement.fromMap(doc.id, doc.data()))
            .toList());
  }
}
