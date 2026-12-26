import 'package:cosutudy/models/announcement.dart';
import 'package:cosutudy/providers/announcement_provider.dart';
import 'package:cosutudy/services/announcement_exceptions.dart';
import 'package:cosutudy/services/announcement_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sends a fixed list instead of talking to Firestore, so the provider's
/// logic can be tested without a network.
class _FakeAnnouncementService extends Fake implements AnnouncementService {
  _FakeAnnouncementService(this.items);
  final List<Announcement> items;

  @override
  Stream<AnnouncementFeed> watchAnnouncements() =>
      Stream.value((items: items, fromCache: false));
}

Announcement _announcement(
  String id, {
  required String creatorId,
  List<String> participantIds = const [],
  int capacity = 4,
}) => Announcement(
  id: id,
  type: AnnouncementType.studySession,
  courseCode: 'CS310',
  title: 'Test $id',
  description: '',
  capacity: capacity,
  participantIds: participantIds,
  creatorId: creatorId,
  creatorName: 'Test',
  creatorPhotoUrl: '',
);

Future<AnnouncementProvider> _providerWith(List<Announcement> items) async {
  final provider = AnnouncementProvider(
    service: _FakeAnnouncementService(items),
  );
  await Future<void>.delayed(Duration.zero); // let the stream deliver
  return provider;
}

void main() {
  // 'me' created a; joined b; is not in c.
  final items = [
    _announcement('a', creatorId: 'me', participantIds: ['me', 'other']),
    _announcement('b', creatorId: 'other', participantIds: ['other', 'me']),
    _announcement('c', creatorId: 'other', participantIds: ['other']),
  ];

  test('createdBy returns only the announcements the user created', () async {
    final provider = await _providerWith(items);
    expect(provider.createdBy('me').map((a) => a.id), ['a']);
  });

  test(
    'joinedBy returns joined announcements but not the user\'s own',
    () async {
      final provider = await _providerWith(items);
      expect(provider.joinedBy('me').map((a) => a.id), ['b']);
    },
  );

  test('a user with no activity gets empty lists', () async {
    final provider = await _providerWith(items);
    expect(provider.createdBy('nobody'), isEmpty);
    expect(provider.joinedBy('nobody'), isEmpty);
  });

  test('isFull is true once participants reach capacity', () {
    final full = _announcement(
      'd',
      creatorId: 'x',
      participantIds: ['x', 'y'],
      capacity: 2,
    );
    final notFull = _announcement(
      'e',
      creatorId: 'x',
      participantIds: ['x'],
      capacity: 2,
    );
    expect(full.isFull, isTrue);
    expect(notFull.isFull, isFalse);
  });

  test('friendlyErrorMessage turns errors into user messages', () {
    expect(
      friendlyErrorMessage(const AnnouncementFullException()),
      'This announcement is full.',
    );
    expect(
      friendlyErrorMessage(Exception('unknown')),
      'Something went wrong. Please try again.',
    );
  });
}
