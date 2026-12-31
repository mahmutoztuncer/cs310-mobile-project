import 'package:cosutudy/models/announcement.dart';
import 'package:cosutudy/providers/announcement_provider.dart';
import 'package:cosutudy/providers/auth_provider.dart';
import 'package:cosutudy/screens/details_screen.dart';
import 'package:cosutudy/services/announcement_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'account_test_app.dart';

/// Returns a fixed list instead of reading Firestore.
class _FakeAnnouncementService extends Fake implements AnnouncementService {
  _FakeAnnouncementService(this.items);

  final List<Announcement> items;

  @override
  Stream<AnnouncementFeed> watchAnnouncements() =>
      Stream.value((items: items, fromCache: false));
}

Announcement _announcement({
  required String creatorId,
  required List<String> participantIds,
  required int capacity,
}) => Announcement(
  id: 'a1',
  type: AnnouncementType.projectTeam,
  courseCode: 'CS310',
  title: 'Demo team',
  description: 'Looking for teammates for the term project.',
  capacity: capacity,
  participantIds: participantIds,
  creatorId: creatorId,
  creatorName: 'Other Student',
  creatorPhotoUrl: '',
);

/// Opens Details for [a], signed in as the test user from
/// account_test_app.dart.
Future<void> _openDetails(WidgetTester tester, Announcement a) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(restoredTestAccount()),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              AnnouncementProvider(service: _FakeAnnouncementService([a])),
        ),
      ],
      child: MaterialApp(
        onGenerateRoute: (_) => MaterialPageRoute(
          settings: RouteSettings(arguments: a),
          builder: (_) => const DetailsScreen(),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('A full announcement shows a disabled Full button', (
    tester,
  ) async {
    await _openDetails(
      tester,
      _announcement(
        creatorId: 'other',
        participantIds: ['other', 'someone'],
        capacity: 2,
      ),
    );

    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Full'),
    );
    expect(button.onPressed, isNull);
    expect(find.text('Join'), findsNothing);
  });

  testWidgets('The creator sees Edit instead of Join', (tester) async {
    // The test user's uid is its email (see account_test_app.dart).
    const me = 'test@sabanciuniv.edu';
    await _openDetails(
      tester,
      _announcement(creatorId: me, participantIds: [me], capacity: 4),
    );

    expect(find.text('Edit announcement'), findsOneWidget);
    expect(find.text('Join'), findsNothing);
    expect(find.text('Leave'), findsNothing);
  });
}
