part of 'hints.dart';

/// Hint stanza for message processing hints (XEP-0334).
///
/// Provides hints to servers about how to handle the message.
class HintStanza extends MessageStanza {
  const HintStanza(this.hint);

  /// The hint type.
  final HintType hint;

  /// Parses a hint stanza from an XML element.
  factory HintStanza.fromXML(xml.XmlElement node) {
    final hint = switch (node.localName) {
      'no-store' => HintType.noStore,
      'no-permanent-store' => HintType.noPermanentStore,
      'no-copy' => HintType.noCopy,
      'store' => HintType.store,
      _ => HintType.store,
    };
    return HintStanza(hint);
  }

  @override
  xml.XmlElement toXML() => WhixpUtils.xmlElement(
        name,
        namespace: WhixpUtils.getNamespace('HINTS'),
      );

  @override
  String get name {
    switch (hint) {
      case HintType.noStore:
        return 'no-store';
      case HintType.noPermanentStore:
        return 'no-permanent-store';
      case HintType.noCopy:
        return 'no-copy';
      case HintType.store:
        return 'store';
    }
  }

  @override
  String get tag => '{${WhixpUtils.getNamespace('HINTS')}}$name';
}

/// Private alias for backward compatibility.
typedef _HintStanza = HintStanza;
