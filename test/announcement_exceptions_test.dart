import 'package:cosutudy/services/announcement_exceptions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

FirebaseException _firestoreError(String code) =>
    FirebaseException(plugin: 'cloud_firestore', code: code);

void main() {
  group('friendlyErrorMessage', () {
    test('shows our own exceptions as they are', () {
      expect(
        friendlyErrorMessage(const AnnouncementFullException()),
        'This announcement is full.',
      );
      expect(
        friendlyErrorMessage(const CreatorCannotLeaveException()),
        'You created this announcement, so you cannot leave it.',
      );
    });

    test('explains a permission error', () {
      expect(
        friendlyErrorMessage(_firestoreError('permission-denied')),
        'You do not have permission to do this.',
      );
    });

    test('treats unavailable and deadline-exceeded as no connection', () {
      for (final code in ['unavailable', 'deadline-exceeded']) {
        expect(
          friendlyErrorMessage(_firestoreError(code)),
          'No connection. Please try again.',
        );
      }
    });

    test('falls back to a general message for anything else', () {
      expect(
        friendlyErrorMessage(_firestoreError('internal')),
        'Something went wrong. Please try again.',
      );
      expect(
        friendlyErrorMessage(StateError('unexpected')),
        'Something went wrong. Please try again.',
      );
    });
  });
}