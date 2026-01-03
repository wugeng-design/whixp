import 'dart:async' as async;

import 'package:whixp/src/exception.dart';
import 'package:whixp/src/handler/handler.dart';
import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/log/log.dart';
import 'package:whixp/src/plugins/features.dart';
import 'package:whixp/src/plugins/starttls.dart';
import 'package:whixp/src/session.dart';
import 'package:whixp/src/stanza/mixins.dart';
import 'package:whixp/src/whixp.dart';

class Whixp extends WhixpBase {
  /// Client class for [Whixp].
  ///
  /// Extends [WhixpBase] class and represents an XMPP client with additional
  /// functionalities.
  ///
  /// [jabberID] associated with the client. This is a required parameter and
  /// should be a valid [JabberID]. Alongside the [jabberID] the [password] for
  /// authenticating the client.
  ///
  /// [host] is a server's host address. This parameter is optional and defaults
  /// to the value defined in the [WhixpBase].
  ///
  /// [port] is the port number for the server. This parameter is optional and
  /// defaults to the value defined in the [WhixpBase].
  ///
  /// [language] is a default language to use in stanza communication. Defaults
  /// to `en`.
  ///
  /// Timeout for establishing the connection (in milliseconds) is represented
  /// by the [connectionTimeout] parameter. Defaults to `2000`.
  ///
  /// If [pingKeepAlive] is true, then socket periodically sends a
  /// whitespace character over the wire to keep the connection alive.
  ///
  /// [pingKeepAliveInterval] indicates the default interval between keepalive
  /// signals when [pingKeepAlive] is enabled. Represents in seconds. Defaults
  /// to `300`.
  ///
  /// If [useIPv6] is set to `true`, attempts to use IPv6 when connecting.
  ///
  /// [useTLS] is the DirectTLS activator. Defaults to `false`.
  ///
  /// [disableStartTLS] defines whether the client will later call StartTLS or
  /// not.
  ///
  /// When connecting to the server, there can be StartTLS handshaking and
  /// when the client and server try to handshake, we need to upgrade our
  /// connection. This flag disables that handshaking and forbids establishing
  /// a TLS connection on the client side. Defaults to `false`.
  ///
  /// [endSessionOnDisconnect] controls if the session can be considered ended
  /// if the connection is terminated. Defaults to `true`.
  ///
  /// [logger] is a [Log] instance to print out various log messages properly.
  ///
  /// [context] is a [SecurityContext] instance that is responsible for
  /// certificate exchange.
  ///
  /// [onBadCertificateCallback] passes [X509Certificate] instance when
  /// returning boolean value which indicates to proceed on bad certificate or
  /// not.
  ///
  /// If [reconnectionPolicy] is defined, then [Whixp] tries to reconnect
  /// whenever there is an error (internal, network, etc.). Defaults to `null`.
  ///
  /// ### Example:
  /// ```dart
  /// final whixp = Whixp('vsevex@localhost', 'passwd');
  /// whixp.connect();
  /// ```
  Whixp({
    super.jabberID,
    String? password,
    super.host,
    super.port,
    super.connectionTimeout,
    super.useIPv6,
    super.useTLS,
    super.disableStartTLS,
    super.pingKeepAlive,
    super.pingKeepAliveInterval,
    super.logger,
    super.context,
    super.onBadCertificateCallback,
    super.internalDatabasePath,
    super.endSessionOnDisconnect,
    super.reconnectionPolicy,
    super.websocketUrl,
    String language = 'en',
  }) {
    _language = language;

    /// Automatically calls the setup callback to configure the XMPP client.
    _setup();

    if (password?.isNotEmpty ?? false) {
      credentials.addAll({'password': password});
    }
  }

  void _setup() {
    _reset();

    final mechanisms = FeatureMechanisms(this)..pluginInitialize();
    registerFeature(
      'starttls',
      (_) async {
        // P1-1 修复：如果 STARTTLS 已经完成，不再处理
        if (StreamFeatures.supported.contains('starttls')) {
          return false; // 返回 false 表示不处理此 feature
        }

        // P1-1 修复：正确的 STARTTLS 流程
        // 1. 发送 <starttls/> 请求给服务器
        transport.send(const StartTLS());

        // 2. 等待服务器 <proceed/> 响应，然后升级连接
        // 使用 Completer 来等待 proceed 响应
        final proceedCompleter = async.Completer<bool>();
        const handlerName = 'TLS Proceed Handler';

        // P1-1 修复：使用 Timer 确保超时清理，避免内存泄漏
        async.Timer? timeoutTimer;

        void cleanup() {
          timeoutTimer?.cancel();
          timeoutTimer = null;
          transport.removeHandler(handlerName);
        }

        // 注册 handler 监听 <proceed/> 响应
        transport.registerHandler(
          Handler(handlerName, (packet) async {
            // 检查是否是 TLSProceed 类型的包
            if (packet is TLSProceed) {
              if (!proceedCompleter.isCompleted) {
                proceedCompleter.complete(true);
              }
            }
          })..packet('proceed'),
        );

        // P1-1 修复：设置超时 Timer，确保 Completer 在超时时被 complete
        // 注意：移动网络（特别是 Android）可能需要更长的 TLS 握手时间
        // 使用可配置的超时时间（默认 30 秒），可通过构造函数 tlsHandshakeTimeout 参数调整
        final tlsTimeout = tlsHandshakeTimeout;
        timeoutTimer = async.Timer(tlsTimeout, () {
          if (!proceedCompleter.isCompleted) {
            proceedCompleter.completeError(
              async.TimeoutException('等待 <proceed/> 响应超时', tlsTimeout),
            );
          }
        });

        // 等待 proceed 响应
        try {
          await proceedCompleter.future;

          // 3. 收到 proceed 后，升级连接
          await transport.connection.startTLS();
          // 标记 STARTTLS 已完成，避免在 stream 重启后再次尝试
          StreamFeatures.supported.add('starttls');
          return true; // 返回 true 表示 feature 已处理，不会再次调用
        } finally {
          // P1-1 修复：确保在任何情况下都清理资源
          cleanup();
        }
      },
      order: 10,
    );
    registerFeature(
      'mechanisms',
      mechanisms.handleSASLAuth,
      restart: true,
      order: 50,
    );

    late String host;

    if (transport.boundJID == null) {
      host = transport.connection.configuration.host;
    } else {
      host = transport.boundJID!.host;
    }

    /// Set [streamHeader] of declared transport for initial send.
    /// Uses XmppProtocol to format correctly for TCP or WebSocket mode.
    if (transport.isWebSocket) {
      // WebSocket mode: RFC 7395 framing protocol
      transport
        ..streamHeader = transport.xmppProtocol.formatStreamOpen(to: host)
        ..streamFooter = transport.xmppProtocol.formatStreamClose();
    } else {
      // TCP mode: Standard XMPP stream
      transport
        ..streamHeader =
            "<stream:stream to='$host' xmlns:stream='$streamNamespace' xmlns='$defaultNamespace' xml:lang='$_language' version='1.0'>"
        ..streamFooter = "</stream:stream>";
    }

    final fullJID = session?.bindJID?.full ?? transport.boundJID?.full;

    transport
      ..registerHandler(
        Handler('SM Request', (packet) => session?.sendAnswer())
          ..packet('sm:request'),
      )
      ..registerHandler(
        Handler('SM Answer', (packet) => session?.handleAnswer(packet, fullJID))
          ..packet('sm:answer'),
      )
      ..addEventHandler('startSession', (_) => session?.enabledOut = true)
      ..addEventHandler('endSession', (_) => session?.clearSession())
      ..addEventHandler(
        'increaseHandled',
        (_) => session?.increaseInbound(fullJID),
      );
  }

  void _reset() {
    streamFeatureHandlers.clear();
    // 清理静态状态，确保新连接从干净状态开始
    // 这对于切换账号场景至关重要：旧连接的 starttls 标记会导致新连接跳过 TLS 握手
    StreamFeatures.supported.clear();
    StreamFeatures.list.clear();
  }

  /// Default language to use in stanza communication.
  late final String _language;

  /// Callable function that is triggered when stream is enabled.
  Future<void> _onStreamEnabled(Packet packet) async {
    if (packet is! SMEnabled) return;

    // Guard against null JID (can happen during conflict/disconnect race)
    final jid = session?.bindJID?.full ?? transport.boundJID?.full;
    if (jid == null) {
      Log.instance.warning(
        '_onStreamEnabled called but JID is null (connection may be closing)',
      );
      return;
    }

    // Guard against null SM id
    final smId = packet.id;
    if (smId == null) {
      Log.instance.warning('_onStreamEnabled: SM id is null');
      return;
    }

    await session?.saveSMState(jid, SMState(smId, 0, 0, 0));
  }

  Future<bool> _handleStreamFeatures(Packet features) async {
    if (features is! StreamFeatures) return false;
    if (transport.connection.configuration.disableStartTLS &&
        features.tlsRequired) {
      AuthenticationException.requiresTLS();
    }
    if (!transport.connection.configuration.disableStartTLS &&
        !features.tlsRequired) {
      AuthenticationException.disabledTLS();
    }

    /// Attach new [Session] manager for this connection.
    session = Session(features);
    if (StreamFeatures.supported.contains('mechanisms')) {
      /// If sm is not supported by the server, then add binding feature.
      if (!features.doesStreamManagement) {
        registerFeature('bind', (_) => session!.bind(), order: 150);
      }
      registerFeature(
        'sm',
        (_) => session!.resume(
          session?.bindJID?.full ?? transport.boundJID?.full,
          onResumeDone: () => transport
            ..removeHandler('SM Resume Handler')
            ..removeHandler('SM Enable Handler'),
          onResumeFailed: () {
            Log.instance.warning('Stream resumption failed');
            return session!.enableStreamManagement(_onStreamEnabled);
          },
        ),
        order: 100,
      );
    }

    for (final feature in streamFeatureOrder) {
      final name = feature.secondValue;

      if (StreamFeatures.list.contains(name)) {
        final handler = streamFeatureHandlers[name]!.firstValue;

        final result = await handler.call(features);

        if (result) return true;
      }
    }

    Log.instance.info('Finished processing stream features.');

    transport.emit('streamNegotiated');
    return false;
  }

  /// Connects to the XMPP server.
  ///
  /// When no address is given, a SRV lookup for the server will be attempted.
  /// If that fails, the server user in the JID will be used.
  void connect() => transport
    ..registerHandler(
      Handler('Stream Features', _handleStreamFeatures)
        ..packet('stream:features'),
    )
    ..connect();
}
