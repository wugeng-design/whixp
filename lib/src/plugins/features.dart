import 'package:whixp/src/plugins/bind.dart';
import 'package:whixp/src/plugins/mechanisms/mechanisms.dart';
import 'package:whixp/src/plugins/sm/feature.dart';
import 'package:whixp/src/plugins/starttls.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

export 'bind.dart';
export 'mechanisms/feature.dart';
export 'sm/feature.dart';
export 'starttls.dart';

/// Represents stream features stanza.
///
/// This stanza encapsulates features available in the stream negotiation phase.
class StreamFeatures extends Stanza {
  /// Constructs a [StreamFeatures] stanza.
  StreamFeatures();

  static Set<String> supported = <String>{};

  static Set<String> list = <String>{};

  /// StartTLS feature.
  StartTLS? startTLS;

  /// Bind feature.
  Bind? bind;

  /// Session feature (deprecated in RFC 6121 but still used by some servers).
  SessionFeature? session;

  /// Available mechanisms.
  SASLMechanisms? mechanisms;

  /// SM
  StreamManagement? sm;

  /// Constructs a [StreamFeatures] stanza from XML.
  factory StreamFeatures.fromXML(xml.XmlElement node) {
    final features = StreamFeatures();

    for (final child in node.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'starttls':
          final startTLS = StartTLS.fromXML(child);
          features.startTLS = startTLS;
          list.add(startTLS.name);
        case 'mechanisms':
          final mechanisms = SASLMechanisms.fromXML(child);
          features.mechanisms = mechanisms;
          list.add('mechanisms');
        case 'bind':
          final bind = Bind.fromXML(child);
          features.bind = bind;
          list.add(bind.name);
        case 'session':
          final session = SessionFeature.fromXML(child);
          features.session = session;
          list.add(session.name);
        case 'sm':
          final sm = StreamManagement();
          features.sm = sm;
          list.add('sm');
      }
    }

    return features;
  }

  @override
  xml.XmlElement toXML() {
    final features = WhixpUtils.xmlElement(name);
    if (startTLS != null) features.children.add(startTLS!.toXML().copy());
    if (mechanisms != null) features.children.add(mechanisms!.toXML().copy());
    if (bind != null) features.children.add(bind!.toXML().copy());
    if (session != null) features.children.add(session!.toXML().copy());

    return features;
  }

  /// Indicates if the stream supports StartTLS.
  bool get doesStartTLS => startTLS != null;

  /// Indicates if TLS is required.
  bool get tlsRequired => startTLS?.required ?? false;

  /// Whether stream management enabled by the server or not.
  bool get doesStreamManagement => sm != null;

  /// Whether session establishment is required by the server.
  ///
  /// Note: Session is deprecated in RFC 6121 but some servers still require it.
  bool get doesSession => session != null;

  /// Indicates if session is optional (has 'optional' child element).
  bool get sessionOptional => session?.optional ?? true;

  @override
  String get name => 'stream:features';
}

/// Represents the session feature in stream features.
///
/// Session establishment is deprecated in RFC 6121, but some servers
/// still advertise and require it for backwards compatibility.
class SessionFeature extends Stanza {
  /// Constructs a [SessionFeature] stanza.
  const SessionFeature({this.optional = true});

  /// Whether the session is optional.
  final bool optional;

  /// Constructs a [SessionFeature] stanza from XML.
  factory SessionFeature.fromXML(xml.XmlElement node) {
    bool isOptional = true;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'optional') {
        isOptional = true;
      } else if (child.localName == 'required') {
        isOptional = false;
      }
    }

    return SessionFeature(optional: isOptional);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      name,
      namespace: 'urn:ietf:params:xml:ns:xmpp-session',
    );
    if (optional) {
      element.children.add(WhixpUtils.xmlElement('optional').copy());
    }
    return element;
  }

  @override
  String get name => 'session';
}
