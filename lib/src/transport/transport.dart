/// Transport Layer Module
///
/// Provides abstracted network transport for XMPP connections.
///
/// ## Components
///
/// - [TransportAdapter] - Abstract interface for transport implementations
/// - [TransportState] - Connection state enum
/// - [XmppProtocol] - Protocol adapter for TCP vs WebSocket differences
/// - [TcpXmppProtocol] - Standard XMPP stream protocol
/// - [WebSocketXmppProtocol] - RFC 7395 framing protocol
/// - [WebSocketTransport] - WebSocket transport implementation
///
/// ## Usage
///
/// ```dart
/// // WebSocket transport
/// final transport = WebSocketTransport();
/// final protocol = WebSocketXmppProtocol();
///
/// await transport.connect(host: 'xmpp.example.com', port: 443);
/// transport.send(protocol.formatStreamOpen(to: 'example.com'));
/// ```
///
/// ## Design Document
///
/// See: arise_edx/openspec/changes/im-unified-architecture/design.md § 2.1.2
library;

export 'tcp_transport.dart';
export 'transport_adapter.dart';
export 'websocket_transport.dart';
export 'xmpp_protocol.dart';
