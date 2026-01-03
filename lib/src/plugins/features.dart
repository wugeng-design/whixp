import 'package:whixp/src/plugins/bind.dart';
import 'package:whixp/src/plugins/bind2/bind2.dart';
import 'package:whixp/src/plugins/fast/fast.dart';
import 'package:whixp/src/plugins/mechanisms/mechanisms.dart';
import 'package:whixp/src/plugins/sasl2/sasl2.dart';
import 'package:whixp/src/plugins/sm/feature.dart';
import 'package:whixp/src/plugins/starttls.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

export 'bind.dart';
export 'bind2/bind2.dart';
export 'fast/fast.dart';
export 'mechanisms/feature.dart';
export 'sasl2/sasl2.dart';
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

  /// Bind feature (legacy RFC 6120).
  Bind? bind;

  /// Session feature (deprecated in RFC 6121 but still used by some servers).
  SessionFeature? session;

  /// Available mechanisms (legacy SASL).
  SASLMechanisms? mechanisms;

  /// SASL2 authentication feature (XEP-0388).
  Sasl2Feature? sasl2;

  /// Stream Management (XEP-0198).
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
        case 'authentication':
          // SASL2 (XEP-0388) - check namespace
          if (child.getAttribute('xmlns') == sasl2Namespace) {
            final sasl2 = Sasl2Feature.fromXML(child);
            features.sasl2 = sasl2;
            list.add('sasl2');
          }
      }
    }

    return features;
  }

  @override
  xml.XmlElement toXML() {
    final features = WhixpUtils.xmlElement(name);
    if (startTLS != null) features.children.add(startTLS!.toXML().copy());
    if (mechanisms != null) features.children.add(mechanisms!.toXML().copy());
    if (sasl2 != null) features.children.add(sasl2!.toXML().copy());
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

  /// Whether SASL2 (XEP-0388) is supported.
  bool get doesSasl2 => sasl2 != null;

  /// Whether Bind2 is available via SASL2 inline features.
  bool get doesBind2 =>
      sasl2?.hasInlineFeature(bind2Namespace) ?? false;

  /// Whether FAST is available via SASL2 inline features.
  bool get doesFast =>
      sasl2?.hasInlineFeature(fastNamespace) ?? false;

  /// Get FAST feature from SASL2 inline features.
  FastFeature? get fastFeature {
    final element = sasl2?.getInlineFeature(fastNamespace);
    return element != null ? FastFeature.fromXML(element) : null;
  }

  /// Get Bind2 feature from SASL2 inline features.
  Bind2Feature? get bind2Feature {
    final element = sasl2?.getInlineFeature(bind2Namespace);
    return element != null ? Bind2Feature.fromXML(element) : null;
  }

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
