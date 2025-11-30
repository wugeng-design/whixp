part of 'markers.dart';

/// Chat marker stanza (XEP-0333).
///
/// Represents a chat marker notification: markable, received, displayed, or acknowledged.
class MarkerStanza extends MessageStanza {
  const MarkerStanza(this.type, [this.messageId]);

  /// The type of marker.
  final MarkerType type;

  /// The ID of the message being marked (null for markable).
  final String? messageId;

  /// Parses a marker stanza from an XML element.
  factory MarkerStanza.fromXML(xml.XmlElement node) {
    final type = switch (node.localName) {
      'markable' => MarkerType.markable,
      'received' => MarkerType.received,
      'displayed' => MarkerType.displayed,
      'acknowledged' => MarkerType.acknowledged,
      _ => MarkerType.markable,
    };
    final id = node.getAttribute('id');
    return MarkerStanza(type, id);
  }

  @override
  xml.XmlElement toXML() {
    if (messageId != null) {
      return WhixpUtils.xmlElement(
        name,
        namespace: WhixpUtils.getNamespace('MARKERS'),
        attributes: <String, String>{'id': messageId!},
      );
    }
    return WhixpUtils.xmlElement(
      name,
      namespace: WhixpUtils.getNamespace('MARKERS'),
    );
  }

  @override
  String get name => type.name;

  @override
  String get tag => '{${WhixpUtils.getNamespace('MARKERS')}}${type.name}';
}

/// Private aliases for backward compatibility.
class _MarkerStanza extends MarkerStanza {
  const _MarkerStanza() : super(MarkerType.markable);
}

class _DisplayedStanza extends MarkerStanza {
  const _DisplayedStanza(String messageID)
      : super(MarkerType.displayed, messageID);
}
