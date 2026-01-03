/// FAST Authentication (XEP-0484)
///
/// Fast Authentication Streamlining Tokens - enables quick reconnection
/// using server-issued tokens instead of full SASL authentication.
///
/// Key features:
/// - Reduces connection latency on reconnection
/// - Token-based authentication (like session tokens)
/// - Works with SASL2 inline negotiation
/// - Automatic token rotation for security
///
/// Flow:
/// 1. During initial SASL2 auth, request a FAST token
/// 2. Server issues token in success response
/// 3. On reconnect, use HT-* mechanism with the token
/// 4. Server may issue new token (rotation)
///
/// Example:
/// ```xml
/// <!-- Initial authentication - request token -->
/// <authenticate xmlns='urn:xmpp:sasl:2' mechanism='SCRAM-SHA-256'>
///   <initial-response>...</initial-response>
///   <request-token xmlns='urn:xmpp:fast:0' mechanism='HT-SHA-256-ENDP'/>
/// </authenticate>
///
/// <!-- Server issues token -->
/// <success xmlns='urn:xmpp:sasl:2'>
///   <token xmlns='urn:xmpp:fast:0'
///          token='base64_token'
///          expiry='2024-01-01T00:00:00Z'/>
/// </success>
///
/// <!-- Fast reconnection -->
/// <authenticate xmlns='urn:xmpp:sasl:2' mechanism='HT-SHA-256-ENDP'>
///   <initial-response>base64_token_auth</initial-response>
///   <fast xmlns='urn:xmpp:fast:0'/>
/// </authenticate>
/// ```
///
/// See: https://xmpp.org/extensions/xep-0484.html
library;

import 'dart:convert';

import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

// =============================================================================
// FAST Namespace
// =============================================================================

/// FAST namespace
const String fastNamespace = 'urn:xmpp:fast:0';

// =============================================================================
// FAST Mechanisms
// =============================================================================

/// FAST authentication mechanisms.
///
/// HT (Hashed Token) mechanisms for fast reconnection.
class FastMechanisms {
  FastMechanisms._();

  /// HT-SHA-256-ENDP - Token bound to TLS endpoint
  static const String htSha256Endp = 'HT-SHA-256-ENDP';

  /// HT-SHA-256-EXPR - Token bound to TLS exporter
  static const String htSha256Expr = 'HT-SHA-256-EXPR';

  /// HT-SHA-256-NONE - Token not bound to TLS
  static const String htSha256None = 'HT-SHA-256-NONE';

  /// All supported mechanisms in preference order.
  static const List<String> all = [
    htSha256Endp,
    htSha256Expr,
    htSha256None,
  ];

  /// Check if a mechanism is a FAST/HT mechanism.
  static bool isFastMechanism(String mechanism) =>
      mechanism.startsWith('HT-');
}

// =============================================================================
// FAST Feature (advertised in SASL2 inline features)
// =============================================================================

/// FAST feature advertised by server.
class FastFeature extends Stanza {
  /// Constructs a [FastFeature].
  FastFeature({
    this.mechanisms = const [],
    this.tls0rtt = false,
  });

  /// Available FAST mechanisms.
  final List<String> mechanisms;

  /// Whether TLS 0-RTT is supported.
  final bool tls0rtt;

  /// Check if a mechanism is available.
  bool hasMechanism(String mechanism) => mechanisms.contains(mechanism);

  /// Get the best available mechanism.
  String? get bestMechanism {
    for (final preferred in FastMechanisms.all) {
      if (mechanisms.contains(preferred)) {
        return preferred;
      }
    }
    return mechanisms.firstOrNull;
  }

  /// Constructs from XML.
  factory FastFeature.fromXML(xml.XmlElement node) {
    final mechanisms = <String>[];
    var tls0rtt = false;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'mechanism') {
        mechanisms.add(child.innerText.trim());
      } else if (child.localName == 'tls-0rtt') {
        tls0rtt = true;
      }
    }

    return FastFeature(mechanisms: mechanisms, tls0rtt: tls0rtt);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('fast', namespace: fastNamespace);

    for (final mech in mechanisms) {
      final mechElement = xml.XmlElement(xml.XmlName('mechanism'));
      mechElement.children.add(xml.XmlText(mech));
      element.children.add(mechElement);
    }

    if (tls0rtt) {
      element.children.add(xml.XmlElement(xml.XmlName('tls-0rtt')));
    }

    return element;
  }

  @override
  String get name => 'fast';

  @override
  String toString() => 'FastFeature(mechanisms: $mechanisms, tls0rtt: $tls0rtt)';
}

// =============================================================================
// Token Request (sent in SASL2 authenticate)
// =============================================================================

/// Request for a FAST token during SASL2 authentication.
class FastTokenRequest extends Stanza {
  /// Constructs a [FastTokenRequest].
  const FastTokenRequest({
    required this.mechanism,
  });

  /// The FAST mechanism to use for the token.
  final String mechanism;

  /// Create request for best available mechanism.
  factory FastTokenRequest.bestAvailable(FastFeature feature) {
    final mechanism = feature.bestMechanism;
    if (mechanism == null) {
      throw StateError('No FAST mechanisms available');
    }
    return FastTokenRequest(mechanism: mechanism);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('request-token', namespace: fastNamespace);
    element.setAttribute('mechanism', mechanism);
    return element;
  }

  @override
  String get name => 'request-token';
}

// =============================================================================
// Token (issued by server in SASL2 success)
// =============================================================================

/// FAST token issued by server.
class FastToken extends Stanza {
  /// Constructs a [FastToken].
  FastToken({
    required this.token,
    required this.expiry,
  });

  /// The token value (base64 encoded).
  final String token;

  /// When the token expires.
  final DateTime expiry;

  /// Get decoded token bytes.
  List<int> get decodedToken => base64Decode(token);

  /// Check if token is expired.
  bool get isExpired => DateTime.now().isAfter(expiry);

  /// Check if token will expire soon (within 1 hour).
  bool get expiresSoon =>
      DateTime.now().add(const Duration(hours: 1)).isAfter(expiry);

  /// Constructs from XML.
  factory FastToken.fromXML(xml.XmlElement node) {
    final token = node.getAttribute('token') ?? '';
    final expiryStr = node.getAttribute('expiry') ?? '';

    DateTime expiry;
    try {
      expiry = DateTime.parse(expiryStr);
    } catch (_) {
      // Default to 24 hours from now if parsing fails
      expiry = DateTime.now().add(const Duration(hours: 24));
    }

    return FastToken(token: token, expiry: expiry);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('token', namespace: fastNamespace);
    element.setAttribute('token', token);
    element.setAttribute('expiry', expiry.toUtc().toIso8601String());
    return element;
  }

  @override
  String get name => 'token';

  @override
  String toString() => 'FastToken(expires: $expiry, expired: $isExpired)';
}

// =============================================================================
// FAST Indicator (sent in SASL2 authenticate for fast auth)
// =============================================================================

/// Indicates this is a FAST authentication attempt.
///
/// Sent in SASL2 authenticate when using a FAST token.
class FastIndicator extends Stanza {
  /// Constructs a [FastIndicator].
  FastIndicator({
    this.count,
    this.invalidate = false,
  });

  /// Number of tokens to invalidate (for rotation).
  final int? count;

  /// Request to invalidate all tokens.
  final bool invalidate;

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('fast', namespace: fastNamespace);

    if (count != null) {
      element.setAttribute('count', count.toString());
    }

    if (invalidate) {
      element.setAttribute('invalidate', 'true');
    }

    return element;
  }

  @override
  String get name => 'fast';
}

// =============================================================================
// Token Rotation (for clients to manage tokens)
// =============================================================================

/// Helper for managing FAST tokens.
class FastTokenManager {
  /// Constructs a [FastTokenManager].
  FastTokenManager();

  /// Current token.
  FastToken? _token;

  /// Mechanism used for current token.
  String? _mechanism;

  /// Get current token (null if none or expired).
  FastToken? get token => (_token != null && !_token!.isExpired) ? _token : null;

  /// Get mechanism for current token.
  String? get mechanism => token != null ? _mechanism : null;

  /// Check if we have a valid token for fast auth.
  bool get canUseFastAuth => token != null;

  /// Store a new token.
  void setToken(FastToken token, String mechanism) {
    _token = token;
    _mechanism = mechanism;
  }

  /// Clear stored token.
  void clearToken() {
    _token = null;
    _mechanism = null;
  }

  /// Create SASL2 initial response for FAST authentication.
  ///
  /// Format: initiator-first-message (base64 of token + nonce)
  String createInitialResponse() {
    if (_token == null) {
      throw StateError('No FAST token available');
    }
    // The actual format depends on the HT mechanism
    // This is a simplified version - real implementation would
    // need to handle TLS channel binding
    return _token!.token;
  }
}

// =============================================================================
// Helper for building SASL2 + FAST authentication
// =============================================================================

/// Builds SASL2 authenticate requests with FAST support.
class FastAuthBuilder {
  FastAuthBuilder._();

  /// Create inline elements for initial auth requesting a FAST token.
  static List<xml.XmlElement> requestTokenInline(FastFeature feature) {
    final mechanism = feature.bestMechanism;
    if (mechanism == null) {
      return [];
    }

    return [FastTokenRequest(mechanism: mechanism).toXML()];
  }

  /// Create inline elements for FAST reconnection.
  static List<xml.XmlElement> fastReconnectInline({
    int? invalidateCount,
    bool invalidateAll = false,
  }) {
    return [
      FastIndicator(
        count: invalidateCount,
        invalidate: invalidateAll,
      ).toXML(),
    ];
  }

  /// Extract FAST token from SASL2 success response.
  static FastToken? extractToken(List<xml.XmlElement> inlineResults) {
    for (final element in inlineResults) {
      if (element.localName == 'token' &&
          element.getAttribute('xmlns') == fastNamespace) {
        return FastToken.fromXML(element);
      }
    }
    return null;
  }
}
