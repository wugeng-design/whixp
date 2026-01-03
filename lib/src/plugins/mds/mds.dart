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
class MdsDisplayed extends MessageStanza {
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
  String get tag => '{${MdsNamespace.displayed}}displayed';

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

// =============================================================================
// MDS Server-Assist Mode (XEP-0490 Section 4.2)
// =============================================================================

/// Server-Assist mode for MDS.
///
/// When server-assist is enabled, clients send `<displayed>` markers
/// directly in messages instead of publishing to PubSub. The server
/// handles synchronization automatically.
///
/// Server-assist can be enabled via:
/// 1. SASL2/Bind2 inline negotiation
/// 2. Direct IQ request
///
/// Example enable request:
/// ```xml
/// <iq type='set' id='enable-mds'>
///   <enable xmlns='urn:xmpp:mds:server-assist:0'/>
/// </iq>
/// ```
///
/// Example inline with Bind2:
/// ```xml
/// <bind xmlns='urn:xmpp:bind:0'>
///   <enable xmlns='urn:xmpp:mds:server-assist:0'/>
/// </bind>
/// ```
class MdsServerAssist extends Stanza {
  /// Constructs an [MdsServerAssist].
  const MdsServerAssist();

  /// Constructs from XML.
  factory MdsServerAssist.fromXML(xml.XmlElement node) {
    return const MdsServerAssist();
  }

  @override
  xml.XmlElement toXML() {
    return WhixpUtils.xmlElement(
      name,
      namespace: MdsNamespace.serverAssist,
    );
  }

  @override
  String get name => 'enable';

  @override
  String toString() => 'MdsServerAssist()';
}

/// Request to enable MDS server-assist mode.
///
/// Can be sent as inline request with SASL2/Bind2 or as separate IQ.
class MdsServerAssistEnable extends Stanza {
  /// Constructs an [MdsServerAssistEnable].
  const MdsServerAssistEnable();

  /// Creates XML element for inline Bind2 request.
  xml.XmlElement toInlineXML() {
    return WhixpUtils.xmlElement(
      'enable',
      namespace: MdsNamespace.serverAssist,
    );
  }

  @override
  xml.XmlElement toXML() => toInlineXML();

  @override
  String get name => 'enable';
}

/// Response indicating MDS server-assist is enabled.
class MdsServerAssistEnabled extends Stanza {
  /// Constructs an [MdsServerAssistEnabled].
  const MdsServerAssistEnabled();

  /// Constructs from XML.
  factory MdsServerAssistEnabled.fromXML(xml.XmlElement node) {
    return const MdsServerAssistEnabled();
  }

  @override
  xml.XmlElement toXML() {
    return WhixpUtils.xmlElement(
      name,
      namespace: MdsNamespace.serverAssist,
    );
  }

  @override
  String get name => 'enabled';

  @override
  String toString() => 'MdsServerAssistEnabled()';
}

/// Helper for checking MDS server-assist support.
class MdsServerAssistHelper {
  MdsServerAssistHelper._();

  /// Check if server supports server-assist mode via disco features.
  static bool isSupported(List<String> features) {
    return features.contains(MdsNamespace.serverAssist);
  }

  /// Create inline request for Bind2 negotiation.
  static xml.XmlElement createBind2InlineRequest() {
    return const MdsServerAssistEnable().toInlineXML();
  }

  /// Check if server-assist was enabled in Bind2 response.
  static bool isEnabledInResponse(List<xml.XmlElement> inlineResults) {
    return inlineResults.any(
      (e) =>
          e.localName == 'enabled' &&
          e.getAttribute('xmlns') == MdsNamespace.serverAssist,
    );
  }
}

/// Displayed marker for server-assist mode.
///
/// In server-assist mode, the `<displayed>` element is sent directly
/// in a message to the chat partner, and the server automatically
/// handles synchronization across devices.
///
/// Example:
/// ```xml
/// <message to='juliet@example.com' type='chat'>
///   <displayed xmlns='urn:xmpp:mds:displayed:0'>
///     <stanza-id xmlns='urn:xmpp:sid:0' id='msg-123' by='example.com'/>
///   </displayed>
/// </message>
/// ```
class MdsServerAssistDisplayed extends MdsDisplayed {
  /// Constructs an [MdsServerAssistDisplayed].
  MdsServerAssistDisplayed({
    required super.stanzaId,
    super.by,
  });

  /// Constructs from [MdsDisplayed].
  factory MdsServerAssistDisplayed.from(MdsDisplayed displayed) {
    return MdsServerAssistDisplayed(
      stanzaId: displayed.stanzaId,
      by: displayed.by,
    );
  }

  @override
  String toString() =>
      'MdsServerAssistDisplayed(stanzaId: $stanzaId, by: $by)';
}
