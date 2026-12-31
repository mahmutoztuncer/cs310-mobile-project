import 'dart:async';

import 'package:cosutudy/providers/announcement_provider.dart';
import 'package:cosutudy/services/announcement_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Lets the test decide whether the data comes from the cache or the server.
class _FakeService extends Fake implements AnnouncementService {
  final controller = StreamController<AnnouncementFeed>();

  @override
  Stream<AnnouncementFeed> watchAnnouncements() => controller.stream;
}

void main() {
  test('isOffline follows whether the data came from the cache', () async {
    final service = _FakeService();
    final provider = AnnouncementProvider(service: service);
    addTearDown(provider.dispose);

    service.controller.add((items: [], fromCache: true));
    await Future<void>.delayed(Duration.zero);
    expect(provider.isOffline, isTrue);

    service.controller.add((items: [], fromCache: false));
    await Future<void>.delayed(Duration.zero);
    expect(provider.isOffline, isFalse);
  });
}