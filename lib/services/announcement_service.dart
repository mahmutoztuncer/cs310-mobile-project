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

  /// Adds a new document; Firestore generates the id.
  Future<void> createAnnouncement(Announcement announcement) =>
      _collection.add(announcement.toMap());

  /// Updates only the fields the form can edit, so participants,
  /// owner and creation time stay as they are.
  Future<void> updateAnnouncement(Announcement announcement) {
    final data = announcement.toMap()
      ..remove('participantIds')
      ..remove('creatorId')
      ..remove('creatorName')
      ..remove('creatorPhotoUrl')
      ..remove('createdAt');
    return _collection.doc(announcement.id).update(data);
  }

  /// Deletes an announcement document. Participants are stored inside
  /// the document (participantIds), so nothing else needs to be removed.
  Future<void> deleteAnnouncement(String id) => _collection.doc(id).delete();
}
