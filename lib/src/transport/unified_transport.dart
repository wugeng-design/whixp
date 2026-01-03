/// Unified Transport Layer
///
/// Combines TransportAdapter and XmppStreamParser to provide a unified
/// interface for XMPP communication over different transport types.
///
/// This class is the entry point for the refactored transport architecture,
/// allowing seamless switching between TCP and WebSocket transports.
///
/// ## Architecture
///
/// ```
/// ┌─────────────────────────────────────────────────┐
/// │              UnifiedTransport                    │
/// │  ┌─────────────────┐  ┌──────────────────────┐  │
/// │  │ TransportAdapter │  │  XmppStreamParser    │  │
/// │  │ (TCP/WebSocket)  │─▶│  (Tcp/WebSocket)     │  │
/// │  └─────────────────┘  └──────────────────────┘  │
/// │           │                      │              │
/// │           ▼                      ▼              │
/// │      Raw Data              StreamObject         │
/// └─────────────────────────────────────────────────┘
/// ```
///
/// ## Usage
///
/// ```dart
/// // For TCP
/// final transport = UnifiedTransport.tcp();
///
/// // For WebSocket
/// final transport = UnifiedTransport.webSocket(path: '/ws');
///
/// // Connect and use
/// await transport.connect(host: 'xmpp.example.com', port: 5222);
/// transport.objectStream.listen((objects) {
///   for (final obj in objects) {
///     // Handle StreamObject
///   }
/// });
/// transport.send('<iq type="get">...</iq>');
/// ```
library;

import 'dart:async';
import 'dart:io';

import 'package:whixp/src/parser/parser.dart';
import 'package:whixp/src/transport/tcp_transport.dart';
import 'package:whixp/src/transport/transport_adapter.dart';
import 'package:whixp/src/transport/websocket_transport.dart';
import 'package:whixp/src/transport/xmpp_protocol.dart';

/// Transport type selection
enum TransportType {
  /// TCP socket (STARTTLS)
  tcp,

  /// WebSocket (RFC 7395)
  webSocket,
}

/// Unified transport combining network layer and stream parsing
///
/// Provides a single interface for both TCP and WebSocket XMPP transports.
class UnifiedTransport {
  UnifiedTransport._({
    required TransportAdapter adapter,
    required XmppStreamParser parser,
    required XmppProtocol protocol,
  })  : _adapter = adapter,
        _parser = parser,
        _protocol = protocol {
    _initialize();
  }

  /// Create TCP transport
  ///
  /// Uses TCP socket with optional STARTTLS upgrade.
  factory UnifiedTransport.tcp({
    bool Function(X509Certificate)? onBadCertificate,
    Duration connectionTimeout = const Duration(seconds: 30),
  }) {
    return UnifiedTransport._(
      adapter: TcpTransport(
        onBadCertificate: onBadCertificate,
        connectionTimeout: connectionTimeout,
      ),
      parser: TcpStreamParser(),
      protocol: TcpXmppProtocol(),
    );
  }

  /// Create WebSocket transport
  ///
  /// Uses WebSocket with WSS (RFC 7395).
  factory UnifiedTransport.webSocket({
    String path = '/ws',
    bool Function(X509Certificate)? onBadCertificate,
  }) {
    return UnifiedTransport._(
      adapter: WebSocketTransport(
        path: path,
        onBadCertificate: onBadCertificate,
      ),
      parser: WebSocketStreamParser(),
      protocol: WebSocketXmppProtocol(),
    );
  }

  final TransportAdapter _adapter;
  final XmppStreamParser _parser;
  final XmppProtocol _protocol;

  StreamSubscription<String>? _dataSubscription;
  bool _disposed = false;

  void _initialize() {
    // Forward raw data from adapter to parser
    _dataSubscription = _adapter.dataStream.listen((data) {
      if (!_disposed) {
        _parser.addData(data);
      }
    });
  }

  // ===== Adapter delegation =====

  /// Connection state stream
  Stream<TransportState> get stateStream => _adapter.stateStream;

  /// Whether currently connected
  bool get isConnected => _adapter.isConnected;

  /// Whether using secure connection
  bool get isSecure => _adapter.isSecure;

  /// Connect to server
  Future<void> connect({
    required String host,
    required int port,
    bool secure = true,
  }) =>
      _adapter.connect(host: host, port: port, secure: secure);

  /// Disconnect from server
  Future<void> disconnect() => _adapter.disconnect();

  /// Send raw data
  void send(String data) => _adapter.send(data);

  /// Upgrade to TLS (TCP only)
  Future<void> upgradeToTls() => _adapter.upgradeToTls();

  // ===== Parser delegation =====

  /// Stream of parsed XMPP objects
  ///
  /// Emits [StreamHeader], [StreamElement], [StreamFooter] objects.
  Stream<List<StreamObject>> get objectStream => _parser.stream;

  /// Reset parser state (after stream restart)
  void resetParser() => _parser.reset();

  // ===== Protocol helpers =====

  /// Get the protocol adapter for this transport
  XmppProtocol get protocol => _protocol;

  /// Format stream open stanza
  String formatStreamOpen({
    required String to,
    String? from,
    String? version,
    String? language,
  }) =>
      _protocol.formatStreamOpen(
        to: to,
        from: from,
        version: version,
        language: language,
      );

  /// Format stream close stanza
  String formatStreamClose() => _protocol.formatStreamClose();

  // ===== Lifecycle =====

  /// Release all resources
  void dispose() {
    _disposed = true;
    _dataSubscription?.cancel();
    _parser.dispose();
    _adapter.dispose();
  }
}
