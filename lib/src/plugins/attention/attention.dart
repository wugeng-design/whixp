/// Attention Plugin (XEP-0224)
///
/// Provides support for getting the attention of another user.
/// This is similar to "nudge" or "buzz" features in other IM clients.
///
/// Example usage:
/// ```dart
/// // Send attention request
/// final message = Message(to: JabberID('user@example.com'));
/// message.type = messageTypeHeadline;
/// message.addChild(AttentionStanza().toXML());
/// message.send();
/// ```
///
/// See: https://xmpp.org/extensions/xep-0224.html
library;

import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

/// Namespace for XEP-0224 Attention
class AttentionNamespace {
  /// Main attention namespace
  static const String attention = 'urn:xmpp:attention:0';
}

/// Represents an attention request.
///
/// Used to get the attention of another user (like "nudge" or "buzz").
///
/// Example XML:
/// ```xml
/// <message to='user@example.com' type='headline'>
///   <attention xmlns='urn:xmpp:attention:0'/>
///   <body>Pay attention!</body>
/// </message>
/// ```
class AttentionStanza extends MessageStanza {
  /// Constructs an [AttentionStanza].
  const AttentionStanza();

  /// Constructs an [AttentionStanza] from XML.
  factory AttentionStanza.fromXML(xml.XmlElement node) {
    // Attention element has no content, just presence indicates attention
    return const AttentionStanza();
  }

  @override
  xml.XmlElement toXML() {
    return WhixpUtils.xmlElement(
      name,
      namespace: AttentionNamespace.attention,
    );
  }

  @override
  String get name => 'attention';

  @override
  String get tag => '{${AttentionNamespace.attention}}attention';

  @override
  String toString() => 'AttentionStanza()';
}
