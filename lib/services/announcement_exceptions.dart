import 'package:firebase_core/firebase_core.dart';

/// An error from joining or leaving an announcement.
/// [message] is written for the user and can be shown as is.
class AnnouncementActionException implements Exception {
  const AnnouncementActionException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AnnouncementNotFoundException extends AnnouncementActionException {
  const AnnouncementNotFoundException()
      : super('This announcement no longer exists.');
}

class AlreadyJoinedException extends AnnouncementActionException {
  const AlreadyJoinedException()
      : super('You have already joined this announcement.');
}

class AnnouncementFullException extends AnnouncementActionException {
  const AnnouncementFullException() : super('This announcement is full.');
}

class NotJoinedException extends AnnouncementActionException {
  const NotJoinedException()
      : super('You are not a participant of this announcement.');
}

class CreatorCannotLeaveException extends AnnouncementActionException {
  const CreatorCannotLeaveException()
      : super('You created this announcement, so you cannot leave it.');
}

/// Turns any error into a short message for a SnackBar.
String friendlyErrorMessage(Object error) {
  if (error is AnnouncementActionException) return error.message;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You do not have permission to do this.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'No connection. Please try again.';
    }
  }
  return 'Something went wrong. Please try again.';
}