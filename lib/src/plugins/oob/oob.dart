/// Out of Band Data (XEP-0066)
///
/// This extension allows sharing URLs/files in messages using out-of-band data.
///
/// ### Example usage:
/// ```dart
/// final message = Message()
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..makeOob(url: 'https://example.com/file.jpg', desc: 'My photo');
/// ```
///
/// See https://xmpp.org/extensions/xep-0066.html
library;

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/stanza.dart' show MessageStanza;
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Extension on [Message] for XEP-0066 Out of Band Data.
extension Oob on Message {
  /// Adds OOB (Out of Band) data to this message for file/URL sharing.
  ///
  /// [url] The URL of the shared content (required).
  /// [desc] Optional description (usually filename).
  Message makeOob({
    required String url,
    String? desc,
  }) {
    addPayload(_OobStanza(url: url, desc: desc));
    return this;
  }

  /// Creates a complete media message with OOB data.
  ///
  /// This is a convenience method that sets up a media message with fallback body.
  static Message createMediaMessage({
    required String url,
    required String to,
    String? desc,
    String? fallbackBody,
    String type = 'chat',
  }) {
    final message = Message(body: fallbackBody ?? url)
      ..to = JabberID(to)
      ..type = type;
    message.addPayload(_OobStanza(url: url, desc: desc));
    return message;
  }
}

/// Utility class for parsing OOB elements from XML.
class OobParser {
  const OobParser();

  /// Extracts OOB data from a message element.
  ///
  /// Returns null if no OOB element is present.
  static OobData? extractOob(xml.XmlElement element) {
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'x' &&
          child.getAttribute('xmlns') == WhixpUtils.getNamespace('OOB')) {
        String? url;
        String? desc;

        for (final oobChild in child.children.whereType<xml.XmlElement>()) {
          switch (oobChild.localName) {
            case 'url':
              url = oobChild.innerText;
            case 'desc':
              desc = oobChild.innerText;
          }
        }

        if (url != null) {
          return OobData(url: url, desc: desc);
        }
      }
    }
    return null;
  }

  /// Checks if a message contains OOB data.
  static bool hasOob(xml.XmlElement element) {
    return extractOob(element) != null;
  }
}

/// Represents OOB data extracted from a message.
class OobData {
  const OobData({
    required this.url,
    this.desc,
  });

  /// The URL of the shared content.
  final String url;

  /// Optional description.
  final String? desc;

  @override
  String toString() => 'OobData(url: $url, desc: $desc)';
}
