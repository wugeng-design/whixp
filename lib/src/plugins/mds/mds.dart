/// Message Displayed Synchronization Plugin (XEP-0490)
///
/// Provides support for synchronizing displayed (read) state across
/// multiple devices. This helps keep read markers in sync when a user
/// reads messages on one device.
///
/// Example usage:
/// ```dart
/// // Publish displayed state via PubSub
/// final displayed = MdsDisplayed(stanzaId: 'msg-123', by: serverJid);
/// // Publish to user's PubSub node
/// ```
///
/// See: https://xmpp.org/extensions/xep-0490.html
library;

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

/// Namespace for XEP-0490 Message Displayed Synchronization
class MdsNamespace {
  /// Displayed namespace
  static const String displayed = 'urn:xmpp:mds:displayed:0';

  /// Server assist namespace
  static const String serverAssist = 'urn:xmpp:mds:server-assist:0';

  /// PubSub node for MDS
  static const String pubsubNode = 'urn:xmpp:mds:displayed:0';
}

/// Represents a displayed (read) marker for synchronization.
///
/// Used to sync read state across multiple devices via PubSub.
///
/// Example XML:
/// ```xml
/// <displayed xmlns='urn:xmpp:mds:displayed:0'>
///   <stanza-id xmlns='urn:xmpp:sid:0' id='msg-123' by='server@example.com'/>
/// </displayed>
/// ```
class MdsDisplayed extends Stanza {
  /// Constructs an [MdsDisplayed].
  ///
  /// [stanzaId] - The stanza ID of the last displayed message
  /// [by] - The JID that assigned the stanza ID (usually the server)
  MdsDisplayed({
    required this.stanzaId,
    this.by,
  });

  /// The stanza ID of the last displayed message.
  final String stanzaId;

  /// The JID that assigned the stanza ID.
  final JabberID? by;

  /// Constructs an [MdsDisplayed] from XML.
  factory MdsDisplayed.fromXML(xml.XmlElement node) {
    String? stanzaId;
    JabberID? by;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'stanza-id') {
        stanzaId = child.getAttribute('id');
        final byStr = child.getAttribute('by');
        if (byStr != null && byStr.isNotEmpty) {
          by = JabberID(byStr);
        }
      }
    }

    return MdsDisplayed(
      stanzaId: stanzaId ?? '',
      by: by,
    );
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      name,
      namespace: MdsNamespace.displayed,
    );

    // Add stanza-id element
    final stanzaIdElement = WhixpUtils.xmlElement(
      'stanza-id',
      namespace: 'urn:xmpp:sid:0',
    );
    stanzaIdElement.setAttribute('id', stanzaId);
    if (by != null) {
      stanzaIdElement.setAttribute('by', by.toString());
    }
    element.children.add(stanzaIdElement);

    return element;
  }

  @override
  String get name => 'displayed';

  @override
  String toString() => 'MdsDisplayed(stanzaId: $stanzaId, by: $by)';
}

/// Represents a chat JID entry for MDS.
///
/// Used in PubSub items to track displayed state per chat.
class MdsChatItem extends Stanza {
  /// Constructs an [MdsChatItem].
  ///
  /// [chatJid] - The JID of the chat (user or room)
  /// [displayed] - The displayed marker
  MdsChatItem({
    required this.chatJid,
    required this.displayed,
  });

  /// The JID of the chat.
  final JabberID chatJid;

  /// The displayed marker.
  final MdsDisplayed displayed;

  /// Constructs an [MdsChatItem] from XML.
  factory MdsChatItem.fromXML(xml.XmlElement node) {
    final chatJid = JabberID(node.getAttribute('jid') ?? '');
    MdsDisplayed? displayed;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'displayed') {
        displayed = MdsDisplayed.fromXML(child);
      }
    }

    return MdsChatItem(
      chatJid: chatJid,
      displayed: displayed ?? MdsDisplayed(stanzaId: ''),
    );
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(name);
    element.setAttribute('jid', chatJid.toString());
    element.children.add(displayed.toXML().copy());
    return element;
  }

  @override
  String get name => 'chat';

  @override
  String toString() => 'MdsChatItem(chatJid: $chatJid, displayed: $displayed)';
}

/// Helper class for MDS PubSub operations.
class MdsHelper {
  /// The PubSub node name for MDS.
  static String get nodeName => MdsNamespace.pubsubNode;

  /// Creates the item ID for a chat (uses bare JID).
  static String itemIdForChat(JabberID chatJid) => chatJid.bare;
}
