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
  StreamSubscription<List<Announcement>>? _subscription;

  List<Announcement> _announcements = [];
  bool _isLoading = true;
  String? _error;

  List<Announcement> get announcements => List.unmodifiable(_announcements);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Announcement? byId(String id) {
    for (final a in _announcements) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Starts (or restarts, e.g. from a "Try again" button) listening.
  void listen() {
    _subscription?.cancel();
    _isLoading = true;
    _error = null;
    notifyListeners();

    _subscription = _service.watchAnnouncements().listen(
      (list) {
        _announcements = list;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('AnnouncementProvider: $e');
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

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
