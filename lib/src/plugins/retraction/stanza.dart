part of 'retraction.dart';

/// Retract stanza for message retraction (XEP-0424).
///
/// Used to retract (withdraw) a previously sent message.
class RetractionStanza extends MessageStanza {
  const RetractionStanza(this.messageId);

  /// The ID of the message being retracted.
  final String messageId;

  /// Parses a retraction stanza from an XML element.
  factory RetractionStanza.fromXML(xml.XmlElement node) {
    final id = node.getAttribute('id') ?? '';
    return RetractionStanza(id);
  }

  @override
  xml.XmlElement toXML() => WhixpUtils.xmlElement(
        name,
        namespace: WhixpUtils.getNamespace('RETRACT'),
        attributes: {'id': messageId},
      );

  @override
  String get name => 'retract';

  @override
  String get tag => '{${WhixpUtils.getNamespace('RETRACT')}}retract';
}

/// Fallback stanza for clients that don't support retraction (XEP-0428).
class FallbackStanza extends MessageStanza {
  const FallbackStanza();

  /// Parses a fallback stanza from an XML element.
  factory FallbackStanza.fromXML(xml.XmlElement node) {
    return const FallbackStanza();
  }

  @override
  xml.XmlElement toXML() => WhixpUtils.xmlElement(
        name,
        namespace: WhixpUtils.getNamespace('FALLBACK'),
      );

  @override
  String get name => 'fallback';

  @override
  String get tag => '{${WhixpUtils.getNamespace('FALLBACK')}}fallback';
}

/// Private aliases for backward compatibility.
typedef _RetractStanza = RetractionStanza;
typedef _FallbackStanza = FallbackStanza;
