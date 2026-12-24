import 'package:cosutudy/models/announcement.dart';
import 'package:cosutudy/services/filter_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('saved filter is restored', () async {
    SharedPreferences.setMockInitialValues({});
    await FilterService().save(AnnouncementType.projectTeam);
    expect(await FilterService().load(), AnnouncementType.projectTeam);
  });

  test('invalid saved filter falls back to All', () async {
    SharedPreferences.setMockInitialValues({'homeFilter': 5});///fake value koyuyor
    expect(await FilterService().load(), isNull);
  });
}

///tests if saved filter is restored-açıp kapanınca filtre kalıyor mu
///invalid saved filter falls back to "All"