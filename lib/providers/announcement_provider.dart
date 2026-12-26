import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/announcement.dart';
import '../services/announcement_service.dart';

/// Shared state for the list of announcements.
///
/// Listens to Firestore through [AnnouncementService] and exposes the
/// list plus loading and error state. Home, My Announcements and Profile
/// all read from here, so a change on one screen appears on the others.
class AnnouncementProvider extends ChangeNotifier {
  AnnouncementProvider({AnnouncementService? service})
      : _service = service ?? AnnouncementService() {
    listen();
  }

  final AnnouncementService _service;
  StreamSubscription<AnnouncementFeed>? _subscription;

  List<Announcement> _announcements = [];
  bool _isLoading = true;
  String? _error;
  bool _isOffline = false;

  List<Announcement> get announcements => List.unmodifiable(_announcements);
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// True while the list comes from the device cache, so it may be out of date.
  bool get isOffline => _isOffline;

  Announcement? byId(String id) {
    for (final a in _announcements) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Announcements created by [uid] (Created tab, Profile count).
  List<Announcement> createdBy(String uid) =>
      _announcements.where((a) => a.creatorId == uid).toList();

  /// Announcements [uid] joined, without the ones they created.
  /// The creator is always in participantIds, so they are filtered out.
  List<Announcement> joinedBy(String uid) => _announcements
      .where((a) => a.hasJoined(uid) && a.creatorId != uid)
      .toList();

  /// Starts (or restarts, e.g. from a "Try again" button) listening.
  void listen() {
    _subscription?.cancel();
    _isLoading = true;
    _error = null;
    notifyListeners();

    _subscription = _service.watchAnnouncements().listen(
          (feed) {
        _announcements = feed.items;
        _isOffline = feed.fromCache;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object _) {
        _isLoading = false;
        _error = 'Could not load announcements. Check your connection.';
        notifyListeners();
      },
    );
  }
  Future<void> createAnnouncement(Announcement announcement) =>
      _service.createAnnouncement(announcement);

  Future<void> updateAnnouncement(Announcement announcement) =>
      _service.updateAnnouncement(announcement);

  // Join, leave and delete go to Firestore. The list is not changed here:
  // the Firestore stream sends the updated list, which notifies listeners.
  Future<void> joinAnnouncement(String id, String uid) =>
      _service.joinAnnouncement(id, uid);

  Future<void> leaveAnnouncement(String id, String uid) =>
      _service.leaveAnnouncement(id, uid);

  Future<void> deleteAnnouncement(String id) =>
      _service.deleteAnnouncement(id);

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
