/// Message Delivery Receipts (XEP-0184)
///
/// This extension provides a mechanism whereby the sender of a message can
/// request notification that it has been received by the intended recipient.
///
/// ### Example usage:
/// ```dart
/// // Request a delivery receipt
/// final message = Message(body: 'Hello')
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..requestReceipt;
///
/// // Send a delivery receipt
/// final receipt = Message()
///   ..to = 'sender@example.com'
///   ..makeReceived('original-message-id');
/// ```
///
/// See https://xmpp.org/extensions/xep-0184.html
library;

import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Extension on [Message] for XEP-0184 Message Delivery Receipts.
extension Receipts on Message {
  /// Adds a <request/> element to request delivery receipt.
  ///
  /// ### Example:
  /// ```xml
  /// <message to='user@example.com' id='message-id' type='chat'>
  ///   <body>Hello</body>
  ///   <request xmlns='urn:xmpp:receipts'/>
  /// </message>
  /// ```
  Message get requestReceipt {
    addPayload(_RequestStanza());
    return this;
  }

  /// Adds a <received/> element to acknowledge message delivery.
  ///
  /// [messageID] is the id attribute of the original message being acknowledged.
  ///
  /// ### Example:
  /// ```xml
  /// <message to='sender@example.com'>
  ///   <received xmlns='urn:xmpp:receipts' id='original-message-id'/>
  /// </message>
  /// ```
  Message makeReceived(String messageID) {
    addPayload(_ReceivedStanza(messageID));
    return this;
  }
}

/// Utility class for parsing receipt elements from XML.
class ReceiptParser {
  const ReceiptParser();

  /// Checks if a message requests a delivery receipt.
  ///
  /// Returns true if the message contains a <request xmlns='urn:xmpp:receipts'/> element.
  static bool hasReceiptRequest(xml.XmlElement element) {
    final request = element.findAllElements('request').where(
          (e) => e.getAttribute('xmlns') == WhixpUtils.getNamespace('RECEIPTS'),
        );
    return request.isNotEmpty;
  }

  /// Checks if a message is a delivery receipt.
  ///
  /// Returns true if the message contains a <received xmlns='urn:xmpp:receipts'/> element.
  static bool isDeliveryReceipt(xml.XmlElement element) {
    final received = element.findAllElements('received').where(
          (e) => e.getAttribute('xmlns') == WhixpUtils.getNamespace('RECEIPTS'),
        );
    return received.isNotEmpty;
  }

  /// Extracts the original message ID from a delivery receipt.
  ///
  /// Returns null if not a delivery receipt or if id attribute is missing.
  static String? extractReceiptId(xml.XmlElement element) {
    final received = element.findAllElements('received').where(
          (e) => e.getAttribute('xmlns') == WhixpUtils.getNamespace('RECEIPTS'),
        );
    if (received.isEmpty) return null;
    return received.first.getAttribute('id');
  }
}
