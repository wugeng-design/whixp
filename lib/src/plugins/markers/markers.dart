/// Chat Markers (XEP-0333)
///
/// This extension provides a mechanism for indicating that a message
/// has been received, displayed, or acknowledged.
///
/// ### Example usage:
/// ```dart
/// // Request marker on a message
/// final message = Message(body: 'Hello')
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..makeMarkable;
///
/// // Send displayed marker
/// final displayed = Message()
///   ..to = 'sender@example.com'
///   ..makeDisplayed('original-message-id');
/// ```
///
/// See https://xmpp.org/extensions/xep-0333.html
library;

import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Chat marker types as defined in XEP-0333.
enum MarkerType {
  /// Message requests a marker (markable element present).
  markable,

  /// Message has been received by the recipient's client.
  received,

  /// Message has been displayed to the user.
  displayed,

  /// Message has been acknowledged by the user.
  acknowledged,
}

/// Information about a chat marker.
class MarkerInfo {
  const MarkerInfo({required this.type, this.messageId});

  /// The type of marker.
  final MarkerType type;

  /// The ID of the message being marked (null for markable).
  final String? messageId;
}

/// Utility class for parsing chat marker elements from XML.
class MarkerParser {
  const MarkerParser();

  static const _markerNames = {
    'markable': MarkerType.markable,
    'received': MarkerType.received,
    'displayed': MarkerType.displayed,
    'acknowledged': MarkerType.acknowledged,
  };

  /// Extracts the chat marker from a message element.
  ///
  /// Returns null if no chat marker is present.
  static MarkerInfo? extractMarker(xml.XmlElement element) {
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (_markerNames.containsKey(child.localName) &&
          child.getAttribute('xmlns') == WhixpUtils.getNamespace('MARKERS')) {
        final type = _markerNames[child.localName]!;
        final messageId = child.getAttribute('id');
        return MarkerInfo(type: type, messageId: messageId);
      }
    }
    return null;
  }

  /// Checks if a message is markable (requests marker feedback).
  static bool isMarkable(xml.XmlElement element) {
    final marker = extractMarker(element);
    return marker?.type == MarkerType.markable;
  }

  /// Checks if a message contains a chat marker notification.
  static bool hasMarker(xml.XmlElement element) {
    return extractMarker(element) != null;
  }

  /// Extracts the message ID from a marker element.
  ///
  /// Returns null if no marker or no id attribute.
  static String? extractMarkerId(xml.XmlElement element) {
    return extractMarker(element)?.messageId;
  }
}

extension Markable on Message {
  /// An entity interested to know if the recipient has displayed a message
  /// attaches a <markable/> element qualified by dedicated namespace to the
  /// message.
  ///
  /// ### Example:
  /// ```xml
  /// <message to='vsevex@capulet.lit' from='alyosha@montegue.lit/mobile' id='message-id'>
  ///   <body>Zdarova.</body>
  ///   <markable xmlns='urn:xmpp:chat-markers:0'/>
  /// </message>
  /// ```
  ///
  Message get makeMarkable {
    addPayload(_MarkerStanza());
    return this;
  }

  /// To let the sender know a message has been displayed an entity sends a
  /// message with a <displayed/> element. The <displayed/> element must have a
  /// [messageID] attribute that copies the value from the 'message-id' attribute
  /// of the message it refers to.
  ///
  /// ### Example:
  /// ```xml
  /// <message to='vsevex@localhost' from='alyosha@localhost/desktop'>
  ///   <displayed xmlns='urn:xmpp:chat-markers:0' id='some-message-id'/>
  /// </message>
  /// ```
  Message makeDisplayed(String messageID) {
    addPayload(_DisplayedStanza(messageID));
    return this;
  }
}
