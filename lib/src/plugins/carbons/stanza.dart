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
  const CarbonsSent({this.forwarded});

  /// The forwarded message container (includes delay and inner message)
  final Forwarded? forwarded;

  /// Parse from XML element
  factory CarbonsSent.fromXML(xml.XmlElement node) {
    Forwarded? forwarded;

    // Find <forwarded> element
    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'forwarded') {
        forwarded = Forwarded.fromXML(child);
        break;
      }
    }

    return CarbonsSent(forwarded: forwarded);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      'sent',
      namespace: Carbons.namespace,
    );
    if (forwarded != null) {
      element.children.add(forwarded!.toXML().copy());
    }
    return element;
  }

  @override
  String get name => 'sent';
}

/// Received carbon wrapper.
///
/// Contains a forwarded message that was received by another resource.
class CarbonsReceived extends Stanza {
  const CarbonsReceived({this.forwarded});

  /// The forwarded message container (includes delay and inner message)
  final Forwarded? forwarded;

  /// Parse from XML element
  factory CarbonsReceived.fromXML(xml.XmlElement node) {
    Forwarded? forwarded;

    // Find <forwarded> element
    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'forwarded') {
        forwarded = Forwarded.fromXML(child);
        break;
      }
    }

    return CarbonsReceived(forwarded: forwarded);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      'received',
      namespace: Carbons.namespace,
    );
    if (forwarded != null) {
      element.children.add(forwarded!.toXML().copy());
    }
    return element;
  }

  @override
  String get name => 'received';
}
