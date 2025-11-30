part of 'oob.dart';

/// OOB stanza for out-of-band data (XEP-0066).
///
/// Used to share URLs/files in messages.
class OobStanza extends MessageStanza {
  const OobStanza({required this.url, this.desc});

  /// The URL of the shared content.
  final String url;

  /// Optional description (usually filename).
  final String? desc;

  /// Parses an OOB stanza from an XML element.
  factory OobStanza.fromXML(xml.XmlElement node) {
    String? url;
    String? desc;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'url':
          url = child.innerText;
        case 'desc':
          desc = child.innerText;
      }
    }

    return OobStanza(url: url ?? '', desc: desc);
  }

  @override
  xml.XmlElement toXML() {
    final builder = WhixpUtils.makeGenerator();

    builder.element(
      name,
      attributes: {'xmlns': WhixpUtils.getNamespace('OOB')},
      nest: () {
        builder.element('url', nest: () => builder.text(url));
        if (desc != null && desc!.isNotEmpty) {
          builder.element('desc', nest: () => builder.text(desc!));
        }
      },
    );

    return builder.buildDocument().rootElement;
  }

  @override
  String get name => 'x';

  @override
  String get tag => '{${WhixpUtils.getNamespace('OOB')}}x';
}

/// Private alias for backward compatibility.
typedef _OobStanza = OobStanza;
