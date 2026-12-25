import 'package:cosutudy/services/preferences_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const prefs = PreferencesService();
  const filters = {'all', 'studySession', 'projectTeam'};

  group('readInt', () {
    test('returns the saved value', () async {
      SharedPreferences.setMockInitialValues({});
      await prefs.writeInt('tab', 1);
      expect(await prefs.readInt('tab', fallback: 0, min: 0, max: 1), 1);
    });

    test('returns the fallback when nothing is saved', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await prefs.readInt('tab', fallback: 0), 0);
    });

    test('returns the fallback for a value of the wrong type', () async {
      SharedPreferences.setMockInitialValues({'tab': 'joined'});
      expect(await prefs.readInt('tab', fallback: 0), 0);
    });

    test('returns the fallback for a value out of range', () async {
      SharedPreferences.setMockInitialValues({'tab': 5});
      expect(await prefs.readInt('tab', fallback: 0, min: 0, max: 1), 0);
    });
  });

  group('readString', () {
    test('returns an allowed saved value', () async {
      SharedPreferences.setMockInitialValues({'filter': 'projectTeam'});
      expect(
        await prefs.readString('filter', fallback: 'all', allowed: filters),
        'projectTeam',
      );
    });

    test('returns the fallback for a value that is not allowed', () async {
      SharedPreferences.setMockInitialValues({'filter': 'oldFilter'});
      expect(
        await prefs.readString('filter', fallback: 'all', allowed: filters),
        'all',
      );
    });
  });

  test('remove deletes the saved value', () async {
    SharedPreferences.setMockInitialValues({'tab': 1});
    await prefs.remove('tab');
    expect(await prefs.readInt('tab', fallback: 0), 0);
  });
}
