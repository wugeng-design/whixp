part of 'muc.dart';

/// MUC room role.
///
/// Roles are temporary positions in a room:
/// - moderator: Can kick participants, grant/revoke voice
/// - participant: Can send messages to the room
/// - visitor: Can only receive messages (no voice)
/// - none: Not in the room
enum MucRole {
  moderator('moderator'),
  participant('participant'),
  visitor('visitor'),
  none('none');

  const MucRole(this.value);

  final String value;

  static MucRole fromString(String value) {
    switch (value) {
      case 'moderator':
        return MucRole.moderator;
      case 'participant':
        return MucRole.participant;
      case 'visitor':
        return MucRole.visitor;
      default:
        return MucRole.none;
    }
  }

  /// Check if this role can send messages
  bool get canSendMessages => this == moderator || this == participant;

  /// Check if this role can kick participants
  bool get canKick => this == moderator;

  /// Check if this role can grant/revoke voice
  bool get canGrantVoice => this == moderator;

  /// Check if this role can change room subject
  bool get canChangeSubject => this == moderator;
}
