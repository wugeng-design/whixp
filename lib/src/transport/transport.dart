/// Transport Layer Module
///
/// Provides abstracted network transport for XMPP connections.
///
/// ## Components
///
/// - [UnifiedTransport] - Combined transport + parser (recommended entry point)
/// - [TransportAdapter] - Abstract interface for transport implementations
/// - [TcpTransport] - TCP socket transport implementation
/// - [WebSocketTransport] - WebSocket transport implementation
/// - [TransportState] - Connection state enum
/// - [XmppProtocol] - Protocol adapter for TCP vs WebSocket differences
/// - [TcpXmppProtocol] - Standard XMPP stream protocol
/// - [WebSocketXmppProtocol] - RFC 7395 framing protocol
///
/// ## Usage (Recommended)
///
/// ```dart
/// // TCP transport
/// final transport = UnifiedTransport.tcp();
///
/// // WebSocket transport
/// final transport = UnifiedTransport.webSocket();
///
/// // Connect and use
/// await transport.connect(host: 'xmpp.example.com', port: 5222);
/// transport.objectStream.listen((objects) { /* handle */ });
/// transport.send(transport.formatStreamOpen(to: 'example.com'));
/// ```
///
/// ## Design Document
///
/// See: arise_edx/openspec/changes/im-unified-architecture/design.md § 2.1.2
library;

export 'tcp_transport.dart';
export 'transport_adapter.dart';
export 'unified_transport.dart';
export 'websocket_transport.dart';
export 'xmpp_protocol.dart';
