import 'package:shared_preferences/shared_preferences.dart';
import '../models/announcement.dart';

/// Saves and restores the Home filter. null = "All".
class FilterService {
  static const _key = 'homeFilter';

  Future<AnnouncementType?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return AnnouncementType.values.asNameMap()[prefs.getString(_key)];
    } catch (_) {
      return null;
    }
  }

  Future<void> save(AnnouncementType? type) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, type?.name ?? 'all');
  }
}