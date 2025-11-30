/// Last Message Correction (XEP-0308)
///
/// This extension allows messages to be marked as corrections of previous messages.
///
/// ### Example usage:
/// ```dart
/// final message = Message(body: 'Corrected text')
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..makeCorrection('original-msg-id');
/// ```
///
/// See https://xmpp.org/extensions/xep-0308.html
library;

import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Extension on [Message] for XEP-0308 Last Message Correction.
extension Corrections on Message {
  /// Marks this message as a correction of a previous message.
  ///
  /// [originalId] The ID of the message being corrected.
  Message makeCorrection(String originalId) {
    addPayload(_ReplaceStanza(originalId));
    return this;
  }
}

/// Utility class for parsing correction elements from XML.
class CorrectionParser {
  const CorrectionParser();

  /// Extracts the original message ID from a correction element.
  ///
  /// Returns null if no replace element is present.
  static String? extractCorrectionId(xml.XmlElement element) {
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'replace' &&
          child.getAttribute('xmlns') == WhixpUtils.getNamespace('CORRECTIONS')) {
        return child.getAttribute('id');
      }
    }
    return null;
  }

  /// Checks if a message is a correction.
  static bool isCorrection(xml.XmlElement element) {
    return extractCorrectionId(element) != null;
  }
}
