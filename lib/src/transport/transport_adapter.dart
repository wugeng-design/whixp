/// Transport Layer Adapter Interface
///
/// Abstracts the underlying network transport, supporting:
/// - TCP Socket (existing)
/// - WebSocket (RFC 7395)
/// - Future: BOSH, etc.
///
/// Design Document: arise_edx/openspec/changes/im-unified-architecture/design.md § 2.1.2
library;

import 'dart:async';

/// Transport connection state
enum TransportState {
  /// Initial state, not connected
  disconnected,

  /// Resolving server address (DNS lookup)
  pickingAddress,

  /// Establishing connection
  connecting,

  /// TLS handshake successful
  tlsSuccess,

  /// Connected and ready
  connected,

  /// Attempting to reconnect
  reconnecting,

  /// Connection terminated normally
  terminated,

  /// Connection killed (forced close)
  killed,

  /// Connection failed
  connectionFailure,
}

/// Transport layer adapter interface
///
/// Implementations:
/// - [TcpTransport] - TCP socket (existing behavior)
/// - [WebSocketTransport] - WebSocket RFC 7395 (new)
abstract class TransportAdapter {
  /// Connection state stream
  ///
  /// Emits [TransportState] changes for connection lifecycle monitoring
  Stream<TransportState> get stateStream;

  /// Raw data stream
  ///
  /// Emits raw XML strings received from server
  Stream<String> get dataStream;

  /// Whether currently connected
  bool get isConnected;

  /// Whether using secure connection (TLS/WSS)
  bool get isSecure;

  /// Connect to server
  ///
  /// [host] Server hostname or IP
  /// [port] Server port
  /// [secure] Use TLS/WSS (default: true)
  Future<void> connect({
    required String host,
    required int port,
    bool secure = true,
  });

  /// Disconnect from server
  Future<void> disconnect();

  /// Send raw data
  ///
  /// [data] Raw XML string to send
  void send(String data);

  /// Upgrade to TLS (STARTTLS)
  ///
  /// Only needed for TCP. WebSocket uses WSS from start.
  /// Default implementation does nothing.
  Future<void> upgradeToTls() async {}

  /// Release resources
  void dispose();
}
