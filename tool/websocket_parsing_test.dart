#!/usr/bin/env dart

/// WebSocket 数据解析测试
///
/// 验证 whixp 的 XMLParser 能正确解析 WebSocket 传输的 XMPP stanzas
///
/// 测试内容：
/// 1. StreamFeatures 解析
/// 2. SASL Success/Failure 解析
/// 3. IQ (bind response) 解析
/// 4. Message 发送和接收解析
/// 5. Presence 解析
///
/// 使用方法:
///   dart run tool/websocket_parsing_test.dart

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:whixp/src/parser.dart';
import 'package:whixp/src/plugins/features.dart';
import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/mixins.dart';
import 'package:whixp/src/stanza/presence.dart';
import 'package:whixp/src/transport/transport.dart';
import 'package:whixp/src/stream.dart';
import 'package:xml/xml.dart' as xml;

// 颜色输出
class C {
  static const reset = '\x1B[0m';
  static const green = '\x1B[32m';
  static const red = '\x1B[31m';
  static const cyan = '\x1B[36m';
  static const yellow = '\x1B[33m';
  static const blue = '\x1B[34m';
  static const bold = '\x1B[1m';
  static const dim = '\x1B[2m';
}

// 环境配置
const _prodApi = 'https://light.walkinlight.ai';
const _prodWsUrl = 'wss://light.walkinlight.ai/im/ws';
const _prodDomain = 'lightim.walkinlight.ai';

// 解析统计
class ParseStats {
  int streamFeatures = 0;
  int saslSuccess = 0;
  int iqStanzas = 0;
  int messageStanzas = 0;
  int presenceStanzas = 0;
  int parseErrors = 0;
  final List<String> errors = [];
}

Future<void> main(List<String> args) async {
  String email = '1@a.com';
  String password = '999999';

  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--email' && i + 1 < args.length) {
      email = args[++i];
    } else if (args[i] == '--password' && i + 1 < args.length) {
      password = args[++i];
    }
  }

  print('');
  print('${C.bold}═══════════════════════════════════════════════════════════${C.reset}');
  print('${C.bold}${C.cyan}  WebSocket 数据解析测试 (XMLParser)${C.reset}');
  print('${C.bold}═══════════════════════════════════════════════════════════${C.reset}');
  print('');

  try {
    // Step 1: 业务登录
    print('${C.blue}Step 1: 业务登录${C.reset}');
    final loginResult = await businessLogin(_prodApi, email, password);
    final bareJid = loginResult['bareJid']!;
    print('  ${C.green}✓${C.reset} bareJid: $bareJid');

    // Step 2: 获取 IM Token
    print('${C.blue}Step 2: 获取 IM Token${C.reset}');
    final imToken = await getImToken(_prodApi, loginResult['accessToken']!);
    print('  ${C.green}✓${C.reset} token 已获取');

    // Step 3: WebSocket 连接和解析测试
    print('${C.blue}Step 3: WebSocket XMPP 解析测试${C.reset}');
    final stats = await testWebSocketParsing(
      wsUrl: _prodWsUrl,
      bareJid: bareJid,
      token: imToken,
      domain: _prodDomain,
    );

    // 打印统计
    print('');
    print('${C.bold}═══════════════════════════════════════════════════════════${C.reset}');
    print('${C.bold}${C.cyan}  解析统计${C.reset}');
    print('${C.bold}═══════════════════════════════════════════════════════════${C.reset}');
    print('');
    print('  StreamFeatures: ${stats.streamFeatures}');
    print('  SASL Success:   ${stats.saslSuccess}');
    print('  IQ Stanzas:     ${stats.iqStanzas}');
    print('  Messages:       ${stats.messageStanzas}');
    print('  Presence:       ${stats.presenceStanzas}');
    print('  Parse Errors:   ${stats.parseErrors}');

    if (stats.errors.isNotEmpty) {
      print('');
      print('${C.red}解析错误:${C.reset}');
      for (final error in stats.errors) {
        print('  - $error');
      }
    }

    print('');
    if (stats.parseErrors == 0) {
      print('${C.green}${C.bold}  ✓ 所有 stanza 解析成功！${C.reset}');
    } else {
      print('${C.yellow}${C.bold}  ⚠ 有 ${stats.parseErrors} 个解析错误${C.reset}');
    }
    print('${C.bold}═══════════════════════════════════════════════════════════${C.reset}');

  } catch (e, stack) {
    print('${C.red}错误: $e${C.reset}');
    print('${C.dim}$stack${C.reset}');
    exit(1);
  }
}

/// 业务登录
Future<Map<String, String>> businessLogin(String apiBaseUrl, String email, String password) async {
  final client = HttpClient()..badCertificateCallback = (cert, host, port) => true;
  final uri = Uri.parse('$apiBaseUrl/api/v1/auth/login');
  final request = await client.postUrl(uri);
  request.headers.set('Content-Type', 'application/json');
  request.write(jsonEncode({'email': email, 'password': password}));

  final response = await request.close();
  final body = await response.transform(utf8.decoder).join();

  if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');

  final json = jsonDecode(body) as Map<String, dynamic>;
  if (json['code'] != 0 && json['code'] != 200) throw Exception(json['msg']);

  final data = json['data'] as Map<String, dynamic>;
  final user = data['user'] as Map<String, dynamic>;

  return {
    'accessToken': data['accessToken'] as String,
    'bareJid': user['bareJid'] as String,
  };
}

/// 获取 IM Token
Future<String> getImToken(String apiBaseUrl, String accessToken) async {
  final client = HttpClient()..badCertificateCallback = (cert, host, port) => true;
  final uri = Uri.parse('$apiBaseUrl/api/v1/auth/im-token');
  final request = await client.postUrl(uri);
  request.headers.set('Content-Type', 'application/json');
  request.headers.set('Authorization', 'Bearer $accessToken');

  final response = await request.close();
  final body = await response.transform(utf8.decoder).join();

  if (response.statusCode != 200) throw Exception('HTTP ${response.statusCode}');

  final json = jsonDecode(body) as Map<String, dynamic>;
  if (json['code'] != 0 && json['code'] != 200) throw Exception(json['msg']);

  return (json['data'] as Map<String, dynamic>)['token'] as String;
}

/// 使用 XMLParser 解析 stanza
Packet? tryParseStanza(xml.XmlElement element, ParseStats stats) {
  try {
    // 添加默认命名空间（WebSocket 可能不带 xmlns）
    String? ns = element.namespaceUri ?? element.getAttribute('xmlns');

    // 根据元素名推断命名空间
    if (ns == null) {
      switch (element.localName) {
        case 'message':
        case 'presence':
        case 'iq':
          ns = 'jabber:client';
          break;
        case 'features':
          ns = 'http://etherx.jabber.org/streams';
          break;
        case 'success':
        case 'failure':
        case 'challenge':
          ns = 'urn:ietf:params:xml:ns:xmpp-sasl';
          break;
      }
    }

    final packet = XMLParser.nextPacket(element, namespace: ns);

    // 统计
    if (packet is StreamFeatures) {
      stats.streamFeatures++;
      print('    ${C.green}✓${C.reset} StreamFeatures 解析成功');
      final mechs = packet.mechanisms?.list.join(', ') ?? 'none';
      print('      - SASL mechanisms: $mechs');
      print('      - Bind available: ${packet.bind != null}');
      print('      - StartTLS: ${packet.doesStartTLS} (required: ${packet.tlsRequired})');
    } else if (packet is SASLSuccess) {
      stats.saslSuccess++;
      print('    ${C.green}✓${C.reset} SASLSuccess 解析成功');
    } else if (packet is IQ) {
      stats.iqStanzas++;
      print('    ${C.green}✓${C.reset} IQ 解析成功');
      print('      - id: ${packet.id}, type: ${packet.type}');
      print('      - from: ${packet.from}, to: ${packet.to}');
    } else if (packet is Message) {
      stats.messageStanzas++;
      print('    ${C.green}✓${C.reset} Message 解析成功');
      print('      - id: ${packet.id}, type: ${packet.type}');
      print('      - from: ${packet.from}, to: ${packet.to}');
      print('      - body: ${packet.body}');
    } else if (packet is Presence) {
      stats.presenceStanzas++;
      print('    ${C.green}✓${C.reset} Presence 解析成功');
      print('      - from: ${packet.from}, to: ${packet.to}');
      print('      - type: ${packet.type}, show: ${packet.show}');
    } else {
      print('    ${C.cyan}ℹ${C.reset} 其他 Packet: ${packet.runtimeType}');
    }

    return packet;
  } catch (e) {
    stats.parseErrors++;
    stats.errors.add('${element.localName}: $e');
    print('    ${C.red}✗${C.reset} 解析失败: ${element.localName} - $e');
    return null;
  }
}

/// 测试 WebSocket XMPP 解析
Future<ParseStats> testWebSocketParsing({
  required String wsUrl,
  required String bareJid,
  required String token,
  required String domain,
}) async {
  final uri = Uri.parse(wsUrl);
  final host = uri.host;
  final port = uri.port != 0 ? uri.port : 443;
  final path = uri.path.isNotEmpty ? uri.path : '/ws';

  print('    连接到 $host:$port$path...');

  final transport = UnifiedTransport.webSocket(
    path: path,
    onBadCertificate: (cert) => true,
  );

  final stats = ParseStats();
  final completer = Completer<void>();
  var phase = 'connecting';
  String? fullJid;
  StreamSubscription<List<StreamObject>>? objectSub;
  StreamSubscription<TransportState>? stateSub;

  stateSub = transport.stateStream.listen((state) {
    if (state == TransportState.connected) {
      phase = 'stream_open';
      transport.send(transport.formatStreamOpen(to: domain));
    } else if (state == TransportState.connectionFailure) {
      if (!completer.isCompleted) completer.completeError('Connection failed');
    }
  });

  objectSub = transport.objectStream.listen((objects) {
    for (final obj in objects) {
      if (obj is StreamHeader) {
        print('  ${C.dim}[StreamHeader] 收到流开启${C.reset}');
      } else if (obj is StreamElement) {
        final element = obj.element;
        final name = element.localName;

        print('  ${C.dim}[StreamElement] <$name>${C.reset}');

        // 使用 XMLParser 解析
        final packet = tryParseStanza(element, stats);

        // 协议流程处理
        if (packet is StreamFeatures) {
          final hasMechanisms = packet.mechanisms != null && packet.mechanisms!.list.isNotEmpty;
          if (hasMechanisms && phase != 'authenticated') {
            phase = 'sasl';
            final authData = '\x00$bareJid\x00$token';
            final authBase64 = base64Encode(utf8.encode(authData));
            transport.send(
                '<auth xmlns="urn:ietf:params:xml:ns:xmpp-sasl" mechanism="PLAIN">$authBase64</auth>');
          } else if (packet.bind != null && phase == 'authenticated') {
            phase = 'bind';
            transport.send(
                '<iq type="set" id="bind_1"><bind xmlns="urn:ietf:params:xml:ns:xmpp-bind"><resource>parse_test</resource></bind></iq>');
          }
        } else if (packet is SASLSuccess) {
          phase = 'authenticated';
          transport.resetParser();
          transport.send(transport.formatStreamOpen(to: domain));
        } else if (packet is IQ && packet.type == 'result' && phase == 'bind') {
          // 解析绑定的 JID
          final bindElement = _findChild(element, 'bind');
          final jidElement = bindElement != null ? _findChild(bindElement, 'jid') : null;
          fullJid = jidElement?.innerText;
          print('    ${C.cyan}Full JID: $fullJid${C.reset}');

          // 绑定成功后发送 presence
          phase = 'presence';
          transport.send('<presence/>');
        } else if (packet is Presence && phase == 'presence') {
          // 收到 presence 回应后发送测试消息
          phase = 'message';
          // 发送一条消息给自己
          final msgId = 'test_${DateTime.now().millisecondsSinceEpoch}';
          transport.send(
              '<message to="$bareJid" type="chat" id="$msgId"><body>解析测试消息</body></message>');

          // 等待一会儿然后完成
          Future.delayed(Duration(seconds: 2), () {
            if (!completer.isCompleted) completer.complete();
          });
        }
      } else if (obj is StreamFooter) {
        print('  ${C.dim}[StreamFooter] 流关闭${C.reset}');
        if (!completer.isCompleted) completer.completeError('Stream closed');
      }
    }
  }, onError: (Object e) {
    if (!completer.isCompleted) completer.completeError(e);
  });

  try {
    await transport.connect(host: host, port: port, secure: true);
    await completer.future.timeout(Duration(seconds: 30));
  } finally {
    objectSub?.cancel();
    stateSub?.cancel();
    try {
      transport.send(transport.formatStreamClose());
      await Future.delayed(Duration(milliseconds: 100));
    } catch (_) {}
    transport.dispose();
  }

  return stats;
}

/// XML 辅助函数
xml.XmlElement? _findChild(xml.XmlElement element, String name) {
  return element.children
      .whereType<xml.XmlElement>()
      .where((child) => child.localName == name)
      .firstOrNull;
}
