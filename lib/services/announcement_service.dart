import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/announcement.dart';
import 'announcement_exceptions.dart';

/// The announcement list, plus whether it came from the device cache.
typedef AnnouncementFeed = ({List<Announcement> items, bool fromCache});

/// All Firestore access for announcements goes through this class.
/// Widgets never call Firestore directly; they use AnnouncementProvider,
/// which uses this service.
class AnnouncementService {
  AnnouncementService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  /// How long a delete waits for the server. Online it usually answers
  /// in well under a second. Offline, Firestore removes the document on
  /// the device at once but only completes the Future when the server
  /// answers, so after this we tell the user it will finish later.
  static const _serverTimeout = Duration(seconds: 3);

  CollectionReference<Map<String, dynamic>> get _collection =>
      _db.collection('announcements');

  /// Live list of all announcements, newest first.
  /// Emits again whenever any announcement is added, changed or deleted,
  /// so every screen that listens updates without a manual refresh.
  Stream<AnnouncementFeed> watchAnnouncements() {
    return _collection
        .orderBy('createdAt', descending: true)

        .snapshots(includeMetadataChanges: true)
        .map((snapshot) => (
    items: snapshot.docs
        .map((doc) => Announcement.fromMap(doc.id, doc.data()))
        .toList(),
    fromCache: snapshot.metadata.isFromCache,
    ));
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

  /// Adds [uid] to the announcement's participants.
  ///
  /// Runs in a transaction: Firestore reads the latest document, we check
  /// that the user has not joined yet and that there is a free place, and
  /// the write only succeeds if nobody changed the document in between.
  /// Otherwise Firestore retries with fresh data. This stops two people
  /// from taking the last place at the same time.
  Future<void> joinAnnouncement(String id, String uid) {
    final ref = _collection.doc(id);
    return _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      if (!snapshot.exists) throw const AnnouncementNotFoundException();
      final announcement = Announcement.fromMap(snapshot.id, snapshot.data());
      if (announcement.hasJoined(uid)) throw const AlreadyJoinedException();
      if (announcement.isFull) throw const AnnouncementFullException();
      tx.update(ref, {
        'participantIds': FieldValue.arrayUnion([uid]),
      });
    });
  }

  /// Removes [uid] from the announcement's participants, in a transaction
  /// for the same reason as [joinAnnouncement]. The creator cannot leave.
  Future<void> leaveAnnouncement(String id, String uid) {
    final ref = _collection.doc(id);
    return _db.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      if (!snapshot.exists) throw const AnnouncementNotFoundException();
      final announcement = Announcement.fromMap(snapshot.id, snapshot.data());
      if (announcement.creatorId == uid) {
        throw const CreatorCannotLeaveException();
      }
      if (!announcement.hasJoined(uid)) throw const NotJoinedException();
      tx.update(ref, {
        'participantIds': FieldValue.arrayRemove([uid]),
      });
    });
  }

  /// Deletes an announcement document. Participants are stored inside
  /// the document (participantIds), so nothing else needs to be removed.
  ///
  /// Returns true once the server has confirmed the delete, or false if
  /// it did not answer in time (offline): the delete is then kept on the
  /// device and sent when the connection is back.
  Future<bool> deleteAnnouncement(String id) => _collection
      .doc(id)
      .delete()
      .then((_) => true)
      .timeout(_serverTimeout, onTimeout: () => false);
}
