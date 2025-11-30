/// Entity Capabilities (XEP-0115)
///
/// This extension provides entity capabilities for optimizing service discovery
/// through capability hashing and caching.
///
/// ### Example usage:
/// ```dart
/// // Add caps to presence
/// final presence = Presence()
///   ..addPayload(CapsStanza(
///     hash: 'sha-1',
///     node: 'https://example.com/client',
///     ver: 'QgayPKawpkPSDYmwT/WM94uAlu0=',
///   ));
///
/// // Parse caps from presence
/// final caps = CapsParser.extractCaps(presenceElement);
/// if (caps != null) {
///   print('Node: ${caps.node}, Ver: ${caps.ver}');
/// }
///
/// // Generate verification string
/// final ver = CapsVerifier.generateVerificationString(
///   identities: [
///     CapsIdentity(category: 'client', type: 'pc', name: 'MyClient'),
///   ],
///   features: ['http://jabber.org/protocol/disco#info', 'urn:xmpp:ping'],
/// );
/// ```
///
/// See https://xmpp.org/extensions/xep-0115.html
library;

import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

final String _namespace = WhixpUtils.getNamespace('CAPS');

/// Represents an Entity Capabilities stanza (XEP-0115).
///
/// Added to presence stanzas to advertise capabilities.
class CapsStanza extends PresenceStanza {
  static const String _name = 'c';

  /// Constructs a caps stanza.
  ///
  /// [hash] The hash algorithm used (typically 'sha-1').
  /// [node] A URI identifying the software/version.
  /// [ver] The verification string (base64 encoded hash).
  /// [ext] Optional legacy extensions (deprecated).
  CapsStanza({
    required this.hash,
    required this.node,
    required this.ver,
    this.ext,
  });

  /// The hash algorithm (e.g., 'sha-1', 'sha-256').
  final String hash;

  /// The node URI identifying the software.
  final String node;

  /// The verification string (base64 encoded hash of capabilities).
  final String ver;

  /// Legacy extensions (deprecated in XEP-0115 1.4+).
  final String? ext;

  /// Constructs from XML element.
  factory CapsStanza.fromXML(xml.XmlElement node) {
    return CapsStanza(
      hash: node.getAttribute('hash') ?? 'sha-1',
      node: node.getAttribute('node') ?? '',
      ver: node.getAttribute('ver') ?? '',
      ext: node.getAttribute('ext'),
    );
  }

  @override
  xml.XmlElement toXML() {
    final attrs = <String, String>{
      'xmlns': _namespace,
      'hash': hash,
      'node': node,
      'ver': ver,
    };
    if (ext != null) {
      attrs['ext'] = ext!;
    }

    final builder = WhixpUtils.makeGenerator();
    builder.element(_name, attributes: attrs);
    return builder.buildDocument().rootElement;
  }

  @override
  String get name => _name;

  @override
  String get tag => capsTag;

  @override
  String toString() => 'CapsStanza(hash: $hash, node: $node, ver: $ver)';
}

/// Data class representing parsed entity capabilities.
class CapsData {
  const CapsData({
    required this.hash,
    required this.node,
    required this.ver,
    this.ext,
  });

  final String hash;
  final String node;
  final String ver;
  final String? ext;

  /// The full node for disco#info query (node#ver).
  String get discoNode => '$node#$ver';

  @override
  String toString() => 'CapsData(hash: $hash, node: $node, ver: $ver)';
}

/// Utility class for parsing entity capabilities from presence.
class CapsParser {
  const CapsParser._();

  /// Extracts caps data from a presence element.
  ///
  /// Returns null if no caps element is present.
  static CapsData? extractCaps(xml.XmlElement element) {
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'c' &&
          child.getAttribute('xmlns') == _namespace) {
        final hash = child.getAttribute('hash');
        final node = child.getAttribute('node');
        final ver = child.getAttribute('ver');

        if (hash != null && node != null && ver != null) {
          return CapsData(
            hash: hash,
            node: node,
            ver: ver,
            ext: child.getAttribute('ext'),
          );
        }
      }
    }
    return null;
  }

  /// Checks if a presence element contains caps.
  static bool hasCaps(xml.XmlElement element) {
    return extractCaps(element) != null;
  }
}

/// Identity for verification string generation.
class CapsIdentity {
  const CapsIdentity({
    required this.category,
    required this.type,
    this.name,
    this.lang,
  });

  final String category;
  final String type;
  final String? name;
  final String? lang;

  /// Returns the identity string for verification (category/type/lang/name).
  String toVerificationString() {
    return '$category/$type/${lang ?? ''}/${name ?? ''}';
  }
}

/// Utility class for generating and verifying capability hashes.
class CapsVerifier {
  const CapsVerifier._();

  /// Generates the verification string (ver attribute) for XEP-0115.
  ///
  /// [identities] List of disco#info identities.
  /// [features] List of disco#info feature namespaces.
  /// [hashAlgorithm] The hash algorithm to use (default: 'sha-1').
  ///
  /// Returns base64 encoded hash.
  static String generateVerificationString({
    required List<CapsIdentity> identities,
    required List<String> features,
    String hashAlgorithm = 'sha-1',
  }) {
    // Sort identities by category, type, lang, name
    final sortedIdentities = List<CapsIdentity>.from(identities)
      ..sort((a, b) {
        int cmp = a.category.compareTo(b.category);
        if (cmp != 0) return cmp;
        cmp = a.type.compareTo(b.type);
        if (cmp != 0) return cmp;
        cmp = (a.lang ?? '').compareTo(b.lang ?? '');
        if (cmp != 0) return cmp;
        return (a.name ?? '').compareTo(b.name ?? '');
      });

    // Sort features alphabetically
    final sortedFeatures = List<String>.from(features)..sort();

    // Build the S string
    final buffer = StringBuffer();

    // Add identities
    for (final identity in sortedIdentities) {
      buffer.write(identity.toVerificationString());
      buffer.write('<');
    }

    // Add features
    for (final feature in sortedFeatures) {
      buffer.write(feature);
      buffer.write('<');
    }

    // Note: XEP-0115 also supports form data, but that's rarely used
    // and adds significant complexity. Omitting for simplicity.

    final s = buffer.toString();

    // Hash the string
    final bytes = utf8.encode(s);
    List<int> hashBytes;

    switch (hashAlgorithm) {
      case 'sha-1':
        hashBytes = sha1.convert(bytes).bytes;
      case 'sha-256':
        hashBytes = sha256.convert(bytes).bytes;
      default:
        hashBytes = sha1.convert(bytes).bytes;
    }

    // Base64 encode
    return base64.encode(hashBytes);
  }

  /// Verifies a caps verification string against expected identities/features.
  ///
  /// Returns true if the verification string matches.
  static bool verify({
    required String ver,
    required List<CapsIdentity> identities,
    required List<String> features,
    String hashAlgorithm = 'sha-1',
  }) {
    final expected = generateVerificationString(
      identities: identities,
      features: features,
      hashAlgorithm: hashAlgorithm,
    );
    return ver == expected;
  }
}
