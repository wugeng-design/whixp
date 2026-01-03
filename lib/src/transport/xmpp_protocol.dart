/// XMPP Protocol Adapter
///
/// Handles the protocol differences between TCP and WebSocket:
/// - TCP: `<stream:stream>` ... `</stream:stream>`
/// - WebSocket (RFC 7395): `<open>` ... `<close>`
///
/// Design Document: arise_edx/openspec/changes/im-unified-architecture/design.md § 2.1.2
library;

/// XMPP stream protocol adapter
///
/// Implementations:
/// - [TcpXmppProtocol] - Standard XMPP stream
/// - [WebSocketXmppProtocol] - RFC 7395 framing
abstract class XmppProtocol {
  /// Format stream open stanza
  ///
  /// [to] Target domain
  /// [from] Source JID (optional)
  /// [version] XMPP version (default: 1.0)
  String formatStreamOpen({
    required String to,
    String? from,
    String version = '1.0',
  });

  /// Format stream close stanza
  String formatStreamClose();

  /// Check if data contains stream open response
  bool isStreamOpen(String data);

  /// Check if data contains stream close
  bool isStreamClose(String data);

  /// Parse stream ID from open response
  String? parseStreamId(String data);
}

/// TCP XMPP Protocol Implementation
///
/// Uses standard XMPP stream format:
/// ```xml
/// <stream:stream to='domain' xmlns='jabber:client'
///   xmlns:stream='http://etherx.jabber.org/streams' version='1.0'>
/// ...
/// </stream:stream>
/// ```
class TcpXmppProtocol implements XmppProtocol {
  @override
  String formatStreamOpen({
    required String to,
    String? from,
    String version = '1.0',
  }) {
    final fromAttr = from != null ? " from='$from'" : '';
    return "<stream:stream to='$to'$fromAttr "
        "version='$version' "
        "xmlns='jabber:client' "
        "xmlns:stream='http://etherx.jabber.org/streams'>";
  }

  @override
  String formatStreamClose() => '</stream:stream>';

  @override
  bool isStreamOpen(String data) =>
      data.contains('<stream:stream') || data.contains('<stream:features');

  @override
  bool isStreamClose(String data) => data.contains('</stream:stream>');

  @override
  String? parseStreamId(String data) {
    final match = RegExp(r"id='([^']+)'").firstMatch(data);
    return match?.group(1);
  }
}

/// WebSocket XMPP Protocol Implementation (RFC 7395)
///
/// Uses XMPP framing format:
/// ```xml
/// <open to='domain' xmlns='urn:ietf:params:xml:ns:xmpp-framing' version='1.0'/>
/// ...
/// <close xmlns='urn:ietf:params:xml:ns:xmpp-framing'/>
/// ```
///
/// Key differences from TCP:
/// - Uses `<open>` / `<close>` instead of `<stream:stream>`
/// - Each message is a complete XML document (no streaming parser needed)
/// - No STARTTLS - security via WSS
class WebSocketXmppProtocol implements XmppProtocol {
  /// RFC 7395 namespace for XMPP framing
  static const String framingNs = 'urn:ietf:params:xml:ns:xmpp-framing';

  @override
  String formatStreamOpen({
    required String to,
    String? from,
    String version = '1.0',
  }) {
    final fromAttr = from != null ? " from='$from'" : '';
    return "<open to='$to'$fromAttr "
        "version='$version' "
        "xmlns='$framingNs'/>";
  }

  @override
  String formatStreamClose() => "<close xmlns='$framingNs'/>";

  @override
  bool isStreamOpen(String data) =>
      data.contains('<open ') || data.contains('<stream:features');

  @override
  bool isStreamClose(String data) =>
      data.contains('<close ') || data.contains('<close/>');

  @override
  String? parseStreamId(String data) {
    final match = RegExp(r"id='([^']+)'").firstMatch(data);
    return match?.group(1);
  }
}
