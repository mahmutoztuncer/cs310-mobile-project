import 'package:cosutudy/models/announcement.dart';
import 'package:cosutudy/providers/announcement_provider.dart';
import 'package:cosutudy/providers/auth_provider.dart';
import 'package:cosutudy/screens/my_announcements_screen.dart';
import 'package:cosutudy/services/announcement_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account_test_app.dart';

// The test user's uid is its email (see account_test_app.dart).
const _me = 'test@sabanciuniv.edu';

/// Returns a fixed list instead of reading Firestore. [deleteReachesServer]
/// is what deleteAnnouncement reports: false means the device is offline.
class _FakeAnnouncementService extends Fake implements AnnouncementService {
  _FakeAnnouncementService(this.items, {this.deleteReachesServer = true});

  final List<Announcement> items;
  final bool deleteReachesServer;

  @override
  Stream<List<Announcement>> watchAnnouncements() => Stream.value(items);

  @override
  Future<bool> deleteAnnouncement(String id) async => deleteReachesServer;
}

/// Opens My Announcements, signed in as the test user.
Future<void> _openMyAnnouncements(
    WidgetTester tester,
    _FakeAnnouncementService service,
    ) async {
  SharedPreferences.setMockInitialValues({});
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(restoredTestAccount()),
        ),
        ChangeNotifierProvider(
          create: (_) => AnnouncementProvider(service: service),
        ),
      ],
      child: const MaterialApp(home: MyAnnouncementsScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('An empty Created tab shows a message instead of a list', (
      tester,
      ) async {
    await _openMyAnnouncements(tester, _FakeAnnouncementService([]));

    expect(find.text('Created (0)'), findsOneWidget);
    expect(
      find.textContaining("You haven't created any announcements yet"),
      findsOneWidget,
    );
  });
}