/// TCP Transport Implementation
///
/// Implements XMPP over TCP socket with STARTTLS support.
///
/// Key features:
/// - Direct TCP socket connection
/// - STARTTLS upgrade for encryption
/// - DNS SRV record lookup
/// - Reconnection support
///
/// Design Document: arise_edx/openspec/changes/im-unified-architecture/design.md § 2.1.2
library;

import 'dart:async';
import 'dart:io';

import 'package:connecta/connecta.dart';

import 'package:whixp/src/transport/transport_adapter.dart';
import 'package:whixp/src/utils/utils.dart';

/// TCP transport for XMPP
///
/// Usage:
/// ```dart
/// final transport = TcpTransport();
/// await transport.connect(
///   host: 'xmpp.example.com',
///   port: 5222,
///   secure: false, // Will use STARTTLS
/// );
/// transport.send('<stream:stream ...>');
/// ```
class TcpTransport implements TransportAdapter {
  TcpTransport({
    this.onBadCertificate,
    this.connectionTimeout = const Duration(seconds: 30),
  });

  /// Connecta instance for socket management
  Connecta? _connecta;

  final _stateController = StreamController<TransportState>.broadcast();
  final _dataController = StreamController<String>.broadcast();

  bool _isConnected = false;
  bool _isSecure = false;
  bool _isDisposed = false;

  /// Current host (for reconnection)
  String? _currentHost;

  /// Current port (for reconnection)
  int? _currentPort;

  /// Optional callback to handle bad certificates (self-signed)
  final bool Function(X509Certificate)? onBadCertificate;

  /// Connection timeout
  final Duration connectionTimeout;

  /// Socket listener for callbacks
  late ConnectaListener _socketListener;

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
    bool secure = false, // TCP typically starts unencrypted, then STARTTLS
  }) async {
    if (_isDisposed) {
      throw StateError('TcpTransport has been disposed');
    }

    _currentHost = host;
    _currentPort = port;

    _emitState(TransportState.connecting);

    try {
      // Set up socket listener
      _socketListener = ConnectaListener(
        onData: _handleData,
        onDone: _handleDisconnect,
        onError: (error, trace) => _handleError(error),
        combineWhile: _shouldCombine,
      );

      // Determine connection type based on secure flag
      final connectionType = secure ? ConnectionType.tls : ConnectionType.tcp;

      // Create Connecta instance
      _connecta = Connecta(
        ConnectaToolkit(
          hostname: host,
          port: port,
          timeout: connectionTimeout.inMilliseconds,
          connectionType: connectionType,
          onBadCertificateCallback: onBadCertificate,
          supportedProtocols: ['TLSv1.2', 'TLSv1.3'],
        ),
      );

      // Start connection
      await _connecta!.createTask(_socketListener);

      _isConnected = true;
      _isSecure = secure;

      if (secure) {
        _emitState(TransportState.tlsSuccess);
      }
      _emitState(TransportState.connected);
    } catch (e) {
      _isConnected = false;
      _emitState(TransportState.connectionFailure);
      rethrow;
    }
  }

  @override
  Future<void> disconnect() async {
    _emitState(TransportState.disconnected);
    _connecta?.destroy();
    _connecta = null;
    _isConnected = false;
  }

  @override
  void send(String data) {
    if (!_isConnected || _connecta == null) {
      throw StateError('Not connected');
    }
    final raw = WhixpUtils.utf8Encode(data);
    _connecta!.send(raw);
  }

  @override
  Future<void> upgradeToTls() async {
    if (_connecta == null) {
      throw StateError('Not connected');
    }

    if (_isSecure) {
      // Already secure, no-op
      return;
    }

    try {
      await _connecta!.upgradeConnection(listener: _socketListener);
      _isSecure = true;
      _emitState(TransportState.tlsSuccess);
    } catch (e) {
      _emitState(TransportState.connectionFailure);
      rethrow;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _connecta?.destroy();
    _connecta = null;
    _isConnected = false;
    _stateController.close();
    _dataController.close();
  }

  /// Handle incoming data from socket
  void _handleData(List<int> bytes) {
    if (_isDisposed) return;
    final data = WhixpUtils.unicode(bytes);
    _dataController.add(data);
  }

  /// Determine if data should be combined (wait for complete stanza)
  bool _shouldCombine(List<int> bytes) {
    const stanzaEnds = <String>{'</iq>', '</message>', '</presence>'};
    final data = WhixpUtils.unicode(bytes);

    for (final ending in stanzaEnds) {
      if (data.endsWith(ending)) return true;
    }

    return false;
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
