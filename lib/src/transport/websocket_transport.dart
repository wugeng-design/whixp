/// WebSocket Transport Implementation (RFC 7395)
///
/// Implements XMPP over WebSocket as defined in RFC 7395.
///
/// Key features:
/// - Uses WSS (WebSocket Secure) for encryption
/// - Each message is a complete XML stanza
/// - Subprotocol: 'xmpp'
/// - Can traverse firewalls (port 443)
///
/// Design Document: arise_edx/openspec/changes/im-unified-architecture/design.md § 2.1.2
///
/// Test Results (2025-01-03):
/// - TCP port 6222: Timeout (30s+) from China to overseas
/// - WSS port 443: Success (~4s)
library;

import 'dart:async';
import 'dart:io';

import 'transport_adapter.dart';

/// WebSocket transport for XMPP (RFC 7395)
///
/// Usage:
/// ```dart
/// final transport = WebSocketTransport();
/// await transport.connect(
///   host: 'xmpp.example.com',
///   port: 443,
///   secure: true,
/// );
/// transport.send('<open .../>');
/// ```
class WebSocketTransport implements TransportAdapter {
  WebSocket? _socket;

  final _stateController = StreamController<TransportState>.broadcast();
  final _dataController = StreamController<String>.broadcast();

  bool _isConnected = false;
  bool _isSecure = false;
  bool _isDisposed = false;

  /// Optional callback to handle bad certificates (self-signed)
  final bool Function(X509Certificate)? onBadCertificate;

  /// WebSocket path (default: /ws)
  final String path;

  WebSocketTransport({
    this.onBadCertificate,
    this.path = '/ws',
  });

  @override
  Stream<TransportState> get stateStream => _stateController.stream;

  @override
  Stream<String> get dataStream => _dataController.stream;

  @override
  bool get isConnected => _isConnected;

  @override
  bool get isSecure => _isSecure;

  @override
  Future<void> connect({
    required String host,
    required int port,
    bool secure = true,
  }) async {
    if (_isDisposed) {
      throw StateError('WebSocketTransport has been disposed');
    }

    _emitState(TransportState.connecting);

    try {
      final scheme = secure ? 'wss' : 'ws';
      final url = '$scheme://$host:$port$path';

      // Create HttpClient for custom certificate handling
      final httpClient = HttpClient();
      if (onBadCertificate != null) {
        httpClient.badCertificateCallback =
            (cert, host, port) => onBadCertificate!(cert);
      }

      // Connect with XMPP subprotocol
      _socket = await WebSocket.connect(
        url,
        protocols: ['xmpp'], // RFC 7395 requires 'xmpp' subprotocol
        customClient: httpClient,
      );

      _isConnected = true;
      _isSecure = secure;
      _emitState(TransportState.connected);

      // Listen for incoming data
      _socket!.listen(
        (data) {
          if (data is String && !_isDisposed) {
            _dataController.add(data);
          }
        },
        onError: (error) {
          _handleError(error);
        },
        onDone: () {
          _handleDisconnect();
        },
        cancelOnError: false,
      );
    } catch (e) {
      _isConnected = false;
      _emitState(TransportState.connectionFailure);
      rethrow;
    }
  }

  @override
  Future<void> disconnect() async {
    if (_socket != null) {
      _emitState(TransportState.disconnected);
      await _socket!.close();
      _socket = null;
      _isConnected = false;
    }
  }

  @override
  void send(String data) {
    if (!_isConnected || _socket == null) {
      throw StateError('Not connected');
    }
    _socket!.add(data);
  }

  @override
  Future<void> upgradeToTls() async {
    // WebSocket doesn't need STARTTLS - uses WSS from the start
    // This is a no-op for WebSocket transport
  }

  @override
  void dispose() {
    _isDisposed = true;
    _socket?.close();
    _socket = null;
    _isConnected = false;
    _stateController.close();
    _dataController.close();
  }

  void _emitState(TransportState state) {
    if (!_isDisposed && !_stateController.isClosed) {
      _stateController.add(state);
    }
  }

  void _handleError(dynamic error) {
    if (_isDisposed) return;
    _isConnected = false;
    _emitState(TransportState.connectionFailure);
  }

  void _handleDisconnect() {
    if (_isDisposed) return;
    _isConnected = false;
    _emitState(TransportState.disconnected);
  }
}
