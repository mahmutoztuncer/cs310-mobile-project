import 'package:cosutudy/models/announcement.dart';
import 'package:cosutudy/services/draft_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const service = DraftService();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('saved draft is read back', () async {
    final date = DateTime(2027, 1, 3, 14, 30);
    await service.save(
      'user1',
      AnnouncementDraft(
        type: AnnouncementType.projectTeam,
        courseCode: 'CS310',
        title: 'Flutter team',
        dateTime: date,
      ),
    );

    final draft = await service.load('user1');

    expect(draft?.type, AnnouncementType.projectTeam);
    expect(draft?.courseCode, 'CS310');
    expect(draft?.title, 'Flutter team');
    expect(draft?.description, '');
    expect(draft?.dateTime, date);
  });

  test('another user does not see the draft', () async {
    await service.save('user1', const AnnouncementDraft(title: 'Private'));

    expect(await service.load('user2'), isNull);
  });

  test('invalid saved data returns no draft', () async {
    SharedPreferences.setMockInitialValues({'createDraft_user1': '{broken'});

    expect(await service.load('user1'), isNull);
  });
}
