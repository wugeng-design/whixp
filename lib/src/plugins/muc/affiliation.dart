part of 'muc.dart';

/// MUC room affiliation.
///
/// Affiliations are long-term associations with a room:
/// - owner: Room owner (highest privileges)
/// - admin: Room administrator
/// - member: Room member (can join members-only rooms)
/// - outcast: Banned from the room
/// - none: No affiliation
enum MucAffiliation {
  owner('owner'),
  admin('admin'),
  member('member'),
  outcast('outcast'),
  none('none');

  const MucAffiliation(this.value);

  final String value;

  static MucAffiliation fromString(String value) {
    switch (value) {
      case 'owner':
        return MucAffiliation.owner;
      case 'admin':
        return MucAffiliation.admin;
      case 'member':
        return MucAffiliation.member;
      case 'outcast':
        return MucAffiliation.outcast;
      default:
        return MucAffiliation.none;
    }
  }

  /// Check if this affiliation can modify room configuration
  bool get canConfigure => this == owner;

  /// Check if this affiliation can grant/revoke moderator
  bool get canGrantModerator => this == owner || this == admin;

  /// Check if this affiliation can kick users
  bool get canKick => this == owner || this == admin;

  /// Check if this affiliation can ban users
  bool get canBan => this == owner || this == admin;

  /// Check if this affiliation is banned
  bool get isBanned => this == outcast;
}
