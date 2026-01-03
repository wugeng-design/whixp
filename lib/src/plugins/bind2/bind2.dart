/// Bind2 Resource Binding (XEP-0386)
///
/// Modern resource binding that works inline with SASL2 authentication.
/// Replaces the legacy IQ-based bind from RFC 6120.
///
/// Key features:
/// - Inline binding during SASL2 (no separate IQ exchange)
/// - Resource tags for categorizing clients
/// - Feature negotiation (MAM, Carbons, etc.)
/// - Faster connection establishment
///
/// Example usage with SASL2:
/// ```xml
/// <!-- In SASL2 authenticate request -->
/// <authenticate xmlns='urn:xmpp:sasl:2' mechanism='SCRAM-SHA-256'>
///   <initial-response>...</initial-response>
///   <bind xmlns='urn:xmpp:bind:0'>
///     <tag>mobile</tag>
///     <enable xmlns='urn:xmpp:carbons:2'/>
///     <enable xmlns='urn:xmpp:mam:2'/>
///   </bind>
/// </authenticate>
///
/// <!-- In SASL2 success response -->
/// <success xmlns='urn:xmpp:sasl:2'>
///   <bound xmlns='urn:xmpp:bind:0'>
///     <metadata xmlns='urn:xmpp:mam:2'>
///       <start>...</start>
///       <end>...</end>
///     </metadata>
///   </bound>
/// </success>
/// ```
///
/// See: https://xmpp.org/extensions/xep-0386.html
library;

import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

// =============================================================================
// Bind2 Namespace
// =============================================================================

/// Bind2 namespace
const String bind2Namespace = 'urn:xmpp:bind:0';

// =============================================================================
// Bind2 Feature (advertised in SASL2 inline features)
// =============================================================================

/// Bind2 feature advertised in SASL2 inline features.
///
/// Indicates server supports Bind2 and lists available inline features.
class Bind2Feature extends Stanza {
  /// Constructs a [Bind2Feature].
  Bind2Feature({
    this.inlineFeatures = const [],
  });

  /// Features that can be negotiated inline with bind.
  final List<xml.XmlElement> inlineFeatures;

  /// Check if a feature is available for inline negotiation.
  bool hasInlineFeature(String namespace) =>
      inlineFeatures.any((e) => e.getAttribute('xmlns') == namespace);

  /// Constructs from XML.
  factory Bind2Feature.fromXML(xml.XmlElement node) {
    final features = <xml.XmlElement>[];

    final inlineNode = node.findElements('inline').firstOrNull;
    if (inlineNode != null) {
      for (final child in inlineNode.children.whereType<xml.XmlElement>()) {
        features.add(child.copy());
      }
    }

    return Bind2Feature(inlineFeatures: features);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('bind', namespace: bind2Namespace);

    if (inlineFeatures.isNotEmpty) {
      final inlineElement = xml.XmlElement(xml.XmlName('inline'));
      for (final feature in inlineFeatures) {
        inlineElement.children.add(feature.copy());
      }
      element.children.add(inlineElement);
    }

    return element;
  }

  @override
  String get name => 'bind';

  @override
  String toString() => 'Bind2Feature(inline: ${inlineFeatures.length})';
}

// =============================================================================
// Bind2 Request (sent in SASL2 authenticate)
// =============================================================================

/// Bind2 request sent inline with SASL2 authentication.
class Bind2Request extends Stanza {
  /// Constructs a [Bind2Request].
  Bind2Request({
    this.tag,
    this.inlineRequests = const [],
  });

  /// Resource tag (e.g., "mobile", "desktop", "tablet").
  ///
  /// Tags help servers and other clients identify the type of client.
  /// Common tags:
  /// - "mobile" - Mobile phone client
  /// - "tablet" - Tablet client
  /// - "desktop" - Desktop client
  /// - "bot" - Automated bot
  /// - "console" - Command-line client
  final String? tag;

  /// Inline feature requests (e.g., enable MAM, Carbons).
  final List<xml.XmlElement> inlineRequests;

  /// Create a request with common features enabled.
  factory Bind2Request.withDefaults({
    String? tag,
    bool enableCarbons = true,
    bool enableMam = true,
  }) {
    final requests = <xml.XmlElement>[];

    if (enableCarbons) {
      requests.add(
        WhixpUtils.xmlElement('enable', namespace: 'urn:xmpp:carbons:2'),
      );
    }

    if (enableMam) {
      requests.add(
        WhixpUtils.xmlElement('enable', namespace: 'urn:xmpp:mam:2'),
      );
    }

    return Bind2Request(tag: tag, inlineRequests: requests);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('bind', namespace: bind2Namespace);

    if (tag != null && tag!.isNotEmpty) {
      final tagElement = xml.XmlElement(xml.XmlName('tag'));
      tagElement.children.add(xml.XmlText(tag!));
      element.children.add(tagElement);
    }

    for (final request in inlineRequests) {
      element.children.add(request.copy());
    }

    return element;
  }

  @override
  String get name => 'bind';

  @override
  String toString() => 'Bind2Request(tag: $tag, inline: ${inlineRequests.length})';
}

// =============================================================================
// Bind2 Result (returned in SASL2 success)
// =============================================================================

/// Bind2 result returned in SASL2 success response.
class Bind2Result extends Stanza {
  /// Constructs a [Bind2Result].
  Bind2Result({
    this.inlineResults = const [],
  });

  /// Results from inline feature negotiations.
  final List<xml.XmlElement> inlineResults;

  /// Get inline result by namespace.
  xml.XmlElement? getInlineResult(String namespace) =>
      inlineResults.where((e) => e.getAttribute('xmlns') == namespace).firstOrNull;

  /// Constructs from XML.
  factory Bind2Result.fromXML(xml.XmlElement node) {
    final results = <xml.XmlElement>[];

    for (final child in node.children.whereType<xml.XmlElement>()) {
      results.add(child.copy());
    }

    return Bind2Result(inlineResults: results);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('bound', namespace: bind2Namespace);

    for (final result in inlineResults) {
      element.children.add(result.copy());
    }

    return element;
  }

  @override
  String get name => 'bound';

  @override
  String toString() => 'Bind2Result(inline: ${inlineResults.length})';
}

// =============================================================================
// Common Resource Tags
// =============================================================================

/// Common resource tags for Bind2.
class Bind2Tags {
  Bind2Tags._();

  /// Mobile phone client.
  static const String mobile = 'mobile';

  /// Tablet client.
  static const String tablet = 'tablet';

  /// Desktop client.
  static const String desktop = 'desktop';

  /// Web browser client.
  static const String web = 'web';

  /// Automated bot.
  static const String bot = 'bot';

  /// Command-line/console client.
  static const String console = 'console';

  /// Development/testing client.
  static const String test = 'test';
}
