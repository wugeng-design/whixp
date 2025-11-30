part of 'corrections.dart';

/// Replace stanza for message corrections (XEP-0308).
///
/// Used to correct a previously sent message.
class CorrectionStanza extends MessageStanza {
  const CorrectionStanza(this.originalId);

  /// The ID of the original message being corrected.
  final String originalId;

  /// Parses a correction stanza from an XML element.
  factory CorrectionStanza.fromXML(xml.XmlElement node) {
    final id = node.getAttribute('id') ?? '';
    return CorrectionStanza(id);
  }

  @override
  xml.XmlElement toXML() => WhixpUtils.xmlElement(
        name,
        namespace: WhixpUtils.getNamespace('CORRECTIONS'),
        attributes: {'id': originalId},
      );

  @override
  String get name => 'replace';

  @override
  String get tag => '{${WhixpUtils.getNamespace('CORRECTIONS')}}replace';
}

/// Private alias for backward compatibility.
typedef _ReplaceStanza = CorrectionStanza;
