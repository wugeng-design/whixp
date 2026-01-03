#!/usr/bin/env dart

/// WebSocket E2E 连接测试 (使用 UnifiedTransport)
///
/// 测试流程：
/// 1. 业务登录 (1@a.com / 999999) → 获取 accessToken + bareJid (user8@domain)
/// 2. 获取 IM Token
/// 3. WebSocket 连接 (wss://light.walkinlight.ai/im/ws)
/// 4. RFC 7395 <open/> framing
/// 5. SASL PLAIN 认证 (用 IM Token，失败则用密码)
/// 6. 绑定资源
///
/// 使用方法:
///   dart run tool/websocket_e2e_test.dart
///   dart run tool/websocket_e2e_test.dart --email 1@a.com --password 999999

import 'dart:async';
import 'dart:convert';
import 'dart:io';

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

Future<void> main(List<String> args) async {
  // 业务登录账号
  String email = '1@a.com';
  String password = '999999';

  // 解析参数
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--email' && i + 1 < args.length) {
      email = args[++i];
    } else if (args[i] == '--password' && i + 1 < args.length) {
      password = args[++i];
    }
  }

  print('');
  print('${C.bold}═══════════════════════════════════════════════════════════${C.reset}');
  print('${C.bold}${C.cyan}  WebSocket E2E 连接测试 (UnifiedTransport)${C.reset}');
  print('${C.bold}═══════════════════════════════════════════════════════════${C.reset}');
  print('');
  print('${C.bold}配置:${C.reset}');
  print('  WebSocket: $_prodWsUrl');
  print('  业务账号: $email');
  print('');

  try {
    // Step 1: 业务登录
    print('${C.blue}Step 1: 业务登录${C.reset}');
    final sw1 = Stopwatch()..start();
    final loginResult = await businessLogin(_prodApi, email, password);
    sw1.stop();
    final bareJid = loginResult['bareJid']!;
    print('  ${C.green}✓${C.reset} bareJid: $bareJid (${sw1.elapsedMilliseconds}ms)');

    // Step 2: 获取 IM Token
    print('${C.blue}Step 2: 获取 IM Token${C.reset}');
    final sw2 = Stopwatch()..start();
    final imToken = await getImToken(_prodApi, loginResult['accessToken']!);
    sw2.stop();
    print('  ${C.green}✓${C.reset} token 已获取 (${sw2.elapsedMilliseconds}ms)');

    // Step 3: WebSocket 连接测试
    print('${C.blue}Step 3: WebSocket XMPP 连接${C.reset}');
    print('  使用 bareJid: $bareJid');
    final sw3 = Stopwatch()..start();

    bool success = false;
    String? errorMsg;

    // 先用 IM Token 尝试
    try {
      print('  尝试 IM Token 认证...');
      await testWebSocketConnection(
        wsUrl: _prodWsUrl,
        bareJid: bareJid,
        token: imToken,
        domain: _prodDomain,
      );
      success = true;
    } catch (e) {
      print('  ${C.yellow}IM Token 认证失败: $e${C.reset}');
      errorMsg = e.toString();

      // 用密码重试
      print('  尝试密码认证...');
      try {
        await testWebSocketConnection(
          wsUrl: _prodWsUrl,
          bareJid: bareJid,
          token: password,
          domain: _prodDomain,
        );
        success = true;
      } catch (e2) {
        errorMsg = 'Token: $errorMsg, Password: $e2';
      }
    }

    sw3.stop();

    if (success) {
      print('  ${C.green}✓${C.reset} 连接成功 (${sw3.elapsedMilliseconds}ms)');

      // 总结
      final total = sw1.elapsedMilliseconds + sw2.elapsedMilliseconds + sw3.elapsedMilliseconds;
      print('');
      print('${C.bold}═══════════════════════════════════════════════════════════${C.reset}');
      print('${C.green}${C.bold}  测试通过！总耗时: ${total}ms${C.reset}');
      print('${C.bold}═══════════════════════════════════════════════════════════${C.reset}');
    } else {
      throw Exception(errorMsg);
    }
  } catch (e, stack) {
    print('${C.red}错误: $e${C.reset}');
    print('${C.dim}$stack${C.reset}');
    exit(1);
  }
}

/// 业务登录
Future<Map<String, String>> businessLogin(String apiBaseUrl, String email, String password) async {
  final client = HttpClient()
    ..badCertificateCallback = (cert, host, port) => true;

  final uri = Uri.parse('$apiBaseUrl/api/v1/auth/login');
  final request = await client.postUrl(uri);
  request.headers.set('Content-Type', 'application/json');
  request.write(jsonEncode({'email': email, 'password': password}));

  final response = await request.close();
  final body = await response.transform(utf8.decoder).join();

  if (response.statusCode != 200) {
    throw Exception('HTTP ${response.statusCode}: $body');
  }

  final json = jsonDecode(body) as Map<String, dynamic>;
  if (json['code'] != 0 && json['code'] != 200) {
    throw Exception(json['msg'] ?? 'Login failed');
  }

  final data = json['data'] as Map<String, dynamic>;
  final user = data['user'] as Map<String, dynamic>;

  return {
    'accessToken': data['accessToken'] as String,
    'bareJid': user['bareJid'] as String,
  };
}

/// 获取 IM Token
Future<String> getImToken(String apiBaseUrl, String accessToken) async {
  final client = HttpClient()
    ..badCertificateCallback = (cert, host, port) => true;

  final uri = Uri.parse('$apiBaseUrl/api/v1/auth/im-token');
  final request = await client.postUrl(uri);
  request.headers.set('Content-Type', 'application/json');
  request.headers.set('Authorization', 'Bearer $accessToken');

  final response = await request.close();
  final body = await response.transform(utf8.decoder).join();

  if (response.statusCode != 200) {
    throw Exception('HTTP ${response.statusCode}: $body');
  }

  final json = jsonDecode(body) as Map<String, dynamic>;
  if (json['code'] != 0 && json['code'] != 200) {
    throw Exception(json['msg'] ?? 'Get IM token failed');
  }

  final data = json['data'] as Map<String, dynamic>;
  return data['token'] as String;
}

/// XML 辅助函数：检查是否有指定名称的子元素
bool _hasChild(xml.XmlElement element, String name) {
  return element.children
      .whereType<xml.XmlElement>()
      .any((child) => child.localName == name);
}

/// XML 辅助函数：查找指定名称的子元素
xml.XmlElement? _findChild(xml.XmlElement element, String name) {
  return element.children
      .whereType<xml.XmlElement>()
      .where((child) => child.localName == name)
      .firstOrNull;
}

/// 测试 WebSocket XMPP 连接
Future<void> testWebSocketConnection({
  required String wsUrl,
  required String bareJid,
  required String token,
  required String domain,
}) async {
  // 解析 URL
  final uri = Uri.parse(wsUrl);
  final host = uri.host;
  final port = uri.port != 0 ? uri.port : 443;
  final path = uri.path.isNotEmpty ? uri.path : '/ws';

  print('    连接到 $host:$port$path...');

  // 创建 WebSocket 传输
  final transport = UnifiedTransport.webSocket(
    path: path,
    onBadCertificate: (cert) => true,
  );

  final completer = Completer<void>();
  var phase = 'connecting';
  StreamSubscription<List<StreamObject>>? objectSub;
  StreamSubscription<TransportState>? stateSub;

  // 监听状态变化
  stateSub = transport.stateStream.listen((state) {
    print('    ${C.dim}[State] $state${C.reset}');

    if (state == TransportState.connected) {
      // 发送 RFC 7395 <open/> 元素
      phase = 'stream_open';
      final openStanza = transport.formatStreamOpen(to: domain);
      print('    ${C.dim}[SEND] $openStanza${C.reset}');
      transport.send(openStanza);
    } else if (state == TransportState.connectionFailure) {
      if (!completer.isCompleted) {
        completer.completeError('Connection failed');
      }
    }
  });

  // 监听解析后的对象
  objectSub = transport.objectStream.listen((objects) {
    for (final obj in objects) {
      print('    ${C.dim}[RECV] $obj${C.reset}');

      if (obj is StreamHeader) {
        // 收到 <open/> 响应，等待 stream:features
        phase = 'features';
        print('    收到 stream open，等待 features...');
      } else if (obj is StreamElement) {
        final element = obj.element;
        final name = element.localName;

        if (name == 'features' || name == 'stream:features') {
          // 检查是否需要 SASL
          final hasMechanisms = _hasChild(element, 'mechanisms');
          if (hasMechanisms) {
            phase = 'sasl';
            print('    收到 features，开始 SASL PLAIN 认证...');

            // 构造 SASL PLAIN 认证
            final authData = '\x00$bareJid\x00$token';
            final authBase64 = base64Encode(utf8.encode(authData));
            final authStanza =
                '<auth xmlns="urn:ietf:params:xml:ns:xmpp-sasl" mechanism="PLAIN">$authBase64</auth>';
            print('    ${C.dim}[SEND] <auth ...>***</auth>${C.reset}');
            transport.send(authStanza);
          } else if (_hasChild(element, 'bind')) {
            // SASL 成功后的 features，需要 bind
            phase = 'bind';
            print('    收到 bind features，进行资源绑定...');

            final bindStanza =
                '<iq type="set" id="bind_1"><bind xmlns="urn:ietf:params:xml:ns:xmpp-bind"><resource>whixp_test</resource></bind></iq>';
            print('    ${C.dim}[SEND] $bindStanza${C.reset}');
            transport.send(bindStanza);
          }
        } else if (name == 'success') {
          // SASL 认证成功
          print('    ${C.green}SASL 认证成功！${C.reset}');
          phase = 'restart_stream';

          // 重新发送 <open/>
          transport.resetParser();
          final openStanza = transport.formatStreamOpen(to: domain);
          print('    ${C.dim}[SEND] (restart) $openStanza${C.reset}');
          transport.send(openStanza);
        } else if (name == 'failure') {
          print('    ${C.red}SASL 认证失败${C.reset}');
          if (!completer.isCompleted) {
            completer.completeError('SASL auth failed: ${element.toXmlString()}');
          }
        } else if (name == 'iq') {
          // 检查 bind 响应
          final type = element.getAttribute('type');
          final bind = _findChild(element, 'bind');
          if (type == 'result' && bind != null) {
            final jidElement = _findChild(bind, 'jid');
            final jid = jidElement?.innerText;
            print('    ${C.green}资源绑定成功！Full JID: $jid${C.reset}');

            // 测试完成
            if (!completer.isCompleted) {
              completer.complete();
            }
          } else if (type == 'error') {
            if (!completer.isCompleted) {
              completer.completeError('Bind failed: ${element.toXmlString()}');
            }
          }
        }
      } else if (obj is StreamFooter) {
        print('    收到 stream close');
        if (!completer.isCompleted) {
          completer.completeError('Stream closed unexpectedly');
        }
      }
    }
  }, onError: (Object e) {
    print('    ${C.red}Parser error: $e${C.reset}');
    if (!completer.isCompleted) {
      completer.completeError(e);
    }
  });

  try {
    // 连接
    await transport.connect(host: host, port: port, secure: true);

    // 等待完成或超时
    await completer.future.timeout(Duration(seconds: 30));
  } finally {
    objectSub?.cancel();
    stateSub?.cancel();
    try {
      // 发送关闭
      transport.send(transport.formatStreamClose());
      await Future.delayed(Duration(milliseconds: 100));
    } catch (_) {}
    transport.dispose();
  }
}
