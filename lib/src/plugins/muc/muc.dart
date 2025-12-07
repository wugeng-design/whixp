import 'package:whixp/src/_static.dart';
import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/plugins/form/form.dart';
import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'affiliation.dart';
part 'role.dart';
part 'stanza.dart';
part 'admin.dart';

/// Multi-User Chat (MUC) plugin for XMPP.
///
/// Implements XEP-0045: Multi-User Chat
/// See https://xmpp.org/extensions/xep-0045.html
///
/// This plugin provides support for:
/// - Joining and leaving chat rooms
/// - Sending and receiving group messages
/// - Managing room affiliations and roles
/// - Room configuration
///
/// ### Example:
/// ```dart
/// final whixp = Whixp(...);
///
/// // Join a room
/// whixp.sendPresenceWithPayload(
///   to: JabberID('room@conference.example.com/nickname'),
///   payloads: [MucUserX()],
/// );
///
/// // Send a group message
/// whixp.sendMessage(
///   JabberID('room@conference.example.com'),
///   body: 'Hello everyone!',
///   type: MessageType.groupchat,
/// );
/// ```
class Muc {
  Muc();

  /// MUC namespace
  static const String namespace = 'http://jabber.org/protocol/muc';

  /// MUC User namespace (for presence and messages)
  static const String userNamespace = 'http://jabber.org/protocol/muc#user';

  /// MUC Owner namespace (for room configuration)
  static const String ownerNamespace = 'http://jabber.org/protocol/muc#owner';

  /// MUC Admin namespace (for room administration)
  static const String adminNamespace = 'http://jabber.org/protocol/muc#admin';

  /// Creates a MUC presence payload for joining a room.
  ///
  /// [history] - Optional history configuration
  /// [password] - Optional room password
  static MucUserX createJoinPresence({
    MucHistory? history,
    String? password,
  }) {
    return MucUserX(
      history: history,
      password: password,
    );
  }

  /// Parses a MUC presence stanza to extract user information.
  ///
  /// Returns null if the presence doesn't contain MUC information.
  static MucUserX? parsePresence(xml.XmlElement presenceNode) {
    for (final child in presenceNode.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'x' &&
          child.getAttribute('xmlns') == userNamespace) {
        return MucUserX.fromXML(child);
      }
    }
    return null;
  }

  /// Builds a room JID from room name and conference service.
  ///
  /// Example: buildRoomJid('myroom', 'conference.example.com')
  /// Returns: 'myroom@conference.example.com'
  static String buildRoomJid(String roomName, String conferenceService) {
    return '$roomName@$conferenceService';
  }

  /// Builds a full room JID with nickname (occupant JID).
  ///
  /// Example: buildOccupantJid('myroom@conference.example.com', 'john')
  /// Returns: 'myroom@conference.example.com/john'
  static String buildOccupantJid(String roomJid, String nickname) {
    return '$roomJid/$nickname';
  }

  /// Extracts room JID from occupant JID.
  ///
  /// Example: extractRoomJid('room@conference.example.com/john')
  /// Returns: 'room@conference.example.com'
  static String extractRoomJid(String occupantJid) {
    final parts = occupantJid.split('/');
    return parts.first;
  }

  /// Extracts nickname from occupant JID.
  ///
  /// Example: extractNickname('room@conference.example.com/john')
  /// Returns: 'john'
  static String? extractNickname(String occupantJid) {
    final parts = occupantJid.split('/');
    return parts.length > 1 ? parts[1] : null;
  }
}
