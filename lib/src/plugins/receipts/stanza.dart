part of 'receipts.dart';

/// Request stanza for delivery receipt (XEP-0184).
///
/// This element is added to a message to request delivery receipt.
class ReceiptRequestStanza extends MessageStanza {
  const ReceiptRequestStanza();

  /// Parses a receipt request from an XML element.
  factory ReceiptRequestStanza.fromXML(xml.XmlElement node) {
    return const ReceiptRequestStanza();
  }

  @override
  xml.XmlElement toXML() => WhixpUtils.xmlElement(
        name,
        namespace: WhixpUtils.getNamespace('RECEIPTS'),
      );

  @override
  String get name => 'request';

  @override
  String get tag => '{${WhixpUtils.getNamespace('RECEIPTS')}}request';
}

/// Received stanza for delivery receipt acknowledgment (XEP-0184).
///
/// This element acknowledges that a message has been delivered.
class ReceiptReceivedStanza extends MessageStanza {
  const ReceiptReceivedStanza(this.messageId);

  /// The ID of the original message being acknowledged.
  final String messageId;

  /// Parses a receipt received from an XML element.
  factory ReceiptReceivedStanza.fromXML(xml.XmlElement node) {
    final id = node.getAttribute('id') ?? '';
    return ReceiptReceivedStanza(id);
  }

  @override
  xml.XmlElement toXML() => WhixpUtils.xmlElement(
        name,
        namespace: WhixpUtils.getNamespace('RECEIPTS'),
        attributes: <String, String>{'id': messageId},
      );

  @override
  String get name => 'received';

  @override
  String get tag => '{${WhixpUtils.getNamespace('RECEIPTS')}}received';
}

/// Private aliases for backward compatibility.
typedef _RequestStanza = ReceiptRequestStanza;
typedef _ReceivedStanza = ReceiptReceivedStanza;
