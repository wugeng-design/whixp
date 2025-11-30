/// Message Retraction (XEP-0424)
///
/// This extension allows messages to be retracted (deleted/recalled).
///
/// ### Example usage:
/// ```dart
/// final message = Message()
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..makeRetraction('msg-id-to-retract');
/// ```
///
/// See https://xmpp.org/extensions/xep-0424.html
library;

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Extension on [Message] for XEP-0424 Message Retraction.
extension Retraction on Message {
  /// Marks this message as a retraction of another message.
  ///
  /// [messageId] The ID of the message being retracted.
  /// [fallbackBody] Optional fallback text for clients that don't support retraction.
  Message makeRetraction(String messageId, {String fallbackBody = 'This message has been retracted'}) {
    addPayload(_RetractStanza(messageId));
    addPayload(const _FallbackStanza());
    // Add fallback body - this is handled by setting the body property
    // The caller should set body = fallbackBody after calling this
    return this;
  }

  /// Creates a complete retraction message with fallback.
  ///
  /// This is a convenience method that sets up the complete retraction.
  static Message createRetraction({
    required String messageId,
    required String to,
    String type = 'chat',
    String fallbackBody = 'This message has been retracted',
  }) {
    final message = Message(body: fallbackBody)
      ..to = JabberID(to)
      ..type = type;
    message.addPayload(_RetractStanza(messageId));
    message.addPayload(const _FallbackStanza());
    return message;
  }
}

/// Utility class for parsing retraction elements from XML.
class RetractionParser {
  const RetractionParser();

  /// Extracts the retracted message ID from a retraction element.
  ///
  /// Returns null if no retract element is present.
  static String? extractRetractionId(xml.XmlElement element) {
    // Check for <retract> element (XEP-0424)
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'retract' &&
          child.getAttribute('xmlns') == WhixpUtils.getNamespace('RETRACT')) {
        return child.getAttribute('id');
      }
      // Also check for apply-to/moderated pattern (XEP-0425)
      if (child.localName == 'apply-to') {
        for (final subChild in child.children.whereType<xml.XmlElement>()) {
          if (subChild.localName == 'moderated') {
            for (final modChild in subChild.children.whereType<xml.XmlElement>()) {
              if (modChild.localName == 'retract') {
                return child.getAttribute('id');
              }
            }
          }
        }
      }
    }
    return null;
  }

  /// Checks if a message is a retraction.
  static bool isRetraction(xml.XmlElement element) {
    return extractRetractionId(element) != null;
  }

  /// Checks if a message has a fallback indication.
  static bool hasFallback(xml.XmlElement element) {
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'fallback' &&
          child.getAttribute('xmlns') == WhixpUtils.getNamespace('FALLBACK')) {
        return true;
      }
    }
    return false;
  }
}
