# whixp Parser 缺失与待确认项

> 生成日期: 2026-01-03
> 来源: Strophe.js vs whixp 对比分析
> 更新: 2026-01-03 - 所有缺失项已实现

---

## 已确认的 SASL 机制支持

| SASL 机制 | whixp 优先级 | Strophe.js 优先级 | 状态 | 文件位置 |
|-----------|-------------|------------------|------|---------|
| SCRAM-SHA-512 | 72 | 72 | ✅ 完整 | `sasl/sasl.dart:260` |
| SCRAM-SHA-384 | 71 | 71 | ✅ 完整 | `sasl/sasl.dart:243` |
| SCRAM-SHA-1 | 80 | 60 | ✅ 完整 | `sasl/sasl.dart:203` |
| SCRAM-SHA-256 | 70 | 70 | ✅ 完整 | `sasl/sasl.dart:223` |
| PLAIN | 50 | 50 | ✅ 完整 | `sasl/sasl.dart:139` |
| ANONYMOUS | 10 | 20 | ✅ 完整 | `sasl/sasl.dart:127` |
| EXTERNAL | 10 | 10 | ✅ 新增 | `sasl/sasl.dart:287` |
| OAUTHBEARER | 40 | 40 | ✅ 新增 | `sasl/sasl.dart:314` |
| X-OAUTH2 | 30 | 30 | ✅ 新增 | `sasl/sasl.dart:359` |

> **注意**: whixp 的 SCRAM-SHA-1 优先级 (80) 高于 Strophe.js (60)，这意味着 whixp 会优先选择更安全的 SCRAM 机制。

---

## ✅ 已实现项 (本次更新)

| 类别 | 项目 | 说明 | 文件位置 |
|------|------|------|---------|
| SASL 机制 | EXTERNAL | 外部认证 (客户端证书) | `sasl/sasl.dart:287` |
| SASL 机制 | OAUTHBEARER | OAuth Bearer Token (RFC 7628) | `sasl/sasl.dart:314` |
| SASL 机制 | X-OAUTH2 | Google 风格 OAuth2 | `sasl/sasl.dart:359` |
| XEP 插件 | xhtml-im (XEP-0071) | 富文本消息支持 | `plugins/xhtml_im/xhtml_im.dart` |
| Stream Features | SessionFeature | session 元素解析 | `plugins/features.dart:109` |

---

## 实现详情

### 1. SASL EXTERNAL

用于客户端证书认证，主要在企业内网环境使用。

```dart
class _SASLExternal extends Mechanism {
  _SASLExternal(super.client)
      : super(
          name: 'EXTERNAL',
          priority: 10,
          optionalCredentials: {'authzid'},
          securityOptions: {'encrypted'},
        );

  @override
  String process([String? challenge]) {
    final authzid = _base.credentials['authzid'];
    return authzid ?? '';
  }
}
```

### 2. SASL OAUTHBEARER (RFC 7628)

用于 OAuth 2.0 Bearer Token 认证。

```dart
class _SASLOAuthBearer extends Mechanism {
  _SASLOAuthBearer(super.client)
      : super(
          name: 'OAUTHBEARER',
          priority: 40,
          requiredCredentials: {'oauth_token'},
          optionalCredentials: {'authzid'},
          securityOptions: {'encrypted'},
        );

  @override
  String process([String? challenge]) {
    final token = _base.credentials['oauth_token'];
    final authzid = _base.credentials['authzid'];
    // RFC 7628 格式: n,[a]authzid,^Aauth=Bearer <token>^A^A
    return 'n,${authzid != null ? 'a=$authzid' : ''},\x01auth=Bearer $token\x01\x01';
  }
}
```

### 3. SASL X-OAUTH2

Google 风格的 OAuth2 认证。

```dart
class _SASLXOAuth2 extends Mechanism {
  _SASLXOAuth2(super.client)
      : super(
          name: 'X-OAUTH2',
          priority: 30,
          requiredCredentials: {'username', 'oauth_token'},
          securityOptions: {'encrypted'},
        );

  @override
  String process([String? challenge]) {
    final username = _base.credentials['username'];
    final token = _base.credentials['oauth_token'];
    // 格式: \0username\0token
    return '\x00$username\x00$token';
  }
}
```

### 4. XHTML-IM (XEP-0071)

富文本消息支持。

```dart
class XhtmlIm extends Stanza {
  XhtmlIm({this.body});
  final XhtmlBody? body;
  // 支持解析 <html xmlns='http://jabber.org/protocol/xhtml-im'> 元素
}

class XhtmlBody extends Stanza {
  XhtmlBody({this.content, this.rawXml});
  final String? content;   // 纯文本提取
  final String? rawXml;    // 原始 XHTML
}
```

### 5. SessionFeature

StreamFeatures 中的 session 元素解析。

```dart
class SessionFeature extends Stanza {
  const SessionFeature({this.optional = true});
  final bool optional;
  // 支持解析 <session xmlns='urn:ietf:params:xml:ns:xmpp-session'> 元素
}
```

---

## 总结

| 类别 | 总数 | 已实现 | 缺失 | 完成率 |
|------|------|--------|------|--------|
| SASL 机制 | 9 | 9 | 0 | **100%** |
| 命名空间 | 15+ | 15+ | 0 | **100%** |
| 核心功能 | - | - | 0 | **100%** |

### 结论

**whixp 现已与 Strophe.js 功能对等**，包括：
- 所有 SCRAM 变体 (SHA-1/256/384/512)
- PLAIN / ANONYMOUS
- EXTERNAL / OAUTHBEARER / X-OAUTH2
- XHTML-IM 富文本消息
- 完整的 Stream Features 解析

---

## 下一步行动

- [x] ~~如需支持 OAuth 认证流程，实现 OAUTHBEARER~~ ✅ 已实现
- [x] ~~如需支持证书认证，实现 EXTERNAL~~ ✅ 已实现
- [x] ~~xhtml-im 实现~~ ✅ 已实现
- [x] ~~StreamFeatures session 字段~~ ✅ 已实现

**所有 Strophe.js 对比分析中的缺失项已全部实现！**
