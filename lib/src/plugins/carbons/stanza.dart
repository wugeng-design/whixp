part of 'carbons.dart';

/// Enable stanza for Message Carbons.
///
/// Sent to server to enable carbon copies.
class CarbonsEnable extends Stanza {
  const CarbonsEnable();

  @override
  xml.XmlElement toXML() => WhixpUtils.xmlElement(
        'enable',
        namespace: Carbons.namespace,
      );

  @override
  String get name => 'enable';
}

/// Disable stanza for Message Carbons.
///
/// Sent to server to disable carbon copies.
class CarbonsDisable extends Stanza {
  const CarbonsDisable();

  @override
  xml.XmlElement toXML() => WhixpUtils.xmlElement(
        'disable',
        namespace: Carbons.namespace,
      );

  @override
  String get name => 'disable';
}

/// Sent carbon wrapper.
///
/// Contains a forwarded message that was sent by another resource.
class CarbonsSent extends Stanza {
  const CarbonsSent({this.originalElement});

  /// Original XML element containing forwarded message
  final xml.XmlElement? originalElement;

  /// Parse from XML element
  factory CarbonsSent.fromXML(xml.XmlElement node) {
    return CarbonsSent(originalElement: node.copy());
  }

  @override
  xml.XmlElement toXML() {
    if (originalElement != null) {
      return originalElement!.copy();
    }
    return WhixpUtils.xmlElement(
      'sent',
      namespace: Carbons.namespace,
    );
  }

  @override
  String get name => 'sent';
}

/// Received carbon wrapper.
///
/// Contains a forwarded message that was received by another resource.
class CarbonsReceived extends Stanza {
  const CarbonsReceived({this.originalElement});

  /// Original XML element containing forwarded message
  final xml.XmlElement? originalElement;

  /// Parse from XML element
  factory CarbonsReceived.fromXML(xml.XmlElement node) {
    return CarbonsReceived(originalElement: node.copy());
  }

  @override
  xml.XmlElement toXML() {
    if (originalElement != null) {
      return originalElement!.copy();
    }
    return WhixpUtils.xmlElement(
      'received',
      namespace: Carbons.namespace,
    );
  }

  @override
  String get name => 'received';
}
