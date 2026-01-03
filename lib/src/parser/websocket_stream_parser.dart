/// WebSocket Stream Parser (RFC 7395)
///
/// Parses XMPP messages from WebSocket frames. Unlike TCP streaming, each
/// WebSocket message is a complete XML document, making parsing simpler.
///
/// ## Key Differences from TCP
///
/// | Aspect | TCP | WebSocket |
/// |--------|-----|-----------|
/// | Data framing | Arbitrary boundaries | Complete XML per frame |
/// | Stream open | `<stream:stream>` | `<open xmlns="...framing"/>` |
/// | Stream close | `</stream:stream>` | `<close xmlns="...framing"/>` |
/// | Parsing mode | Streaming (state machine) | Per-message (direct parse) |
///
/// ## RFC 7395 Framing Namespace
///
/// WebSocket uses `urn:ietf:params:xml:ns:xmpp-framing` for `<open>` and `<close>`.
///
/// ## Usage
///
/// ```dart
/// final parser = WebSocketStreamParser();
///
/// parser.stream.listen((objects) {
///   for (final obj in objects) {
///     if (obj is StreamElement) {
///       handleStanza(obj.element);
///     } else if (obj is StreamHeader) {
///       handleStreamOpen(obj.attributes);
///     }
///   }
/// });
///
/// // Each WebSocket message is a complete XML
/// parser.addData('<open to="example.com" xmlns="urn:ietf:params:xml:ns:xmpp-framing"/>');
/// parser.addData('<message to="user@example.com"><body>Hello</body></message>');
/// ```
library;

import 'dart:async';

import 'package:whixp/src/parser/xmpp_stream_parser.dart';
import 'package:xml/xml.dart' as xml;

/// RFC 7395 framing namespace
const String xmppFramingNs = 'urn:ietf:params:xml:ns:xmpp-framing';

/// WebSocket stream parser for XMPP (RFC 7395)
///
/// Each WebSocket message is a complete XML document, so we can parse
/// directly without a streaming state machine.
class WebSocketStreamParser implements XmppStreamParser {
  final _controller = StreamController<List<StreamObject>>.broadcast();
  bool _disposed = false;

  @override
  Stream<List<StreamObject>> get stream => _controller.stream;

  @override
  void addData(String data) {
    if (_disposed) return;

    final trimmed = data.trim();
    if (trimmed.isEmpty) return;

    try {
      final objects = _parseMessage(trimmed);
      if (objects.isNotEmpty) {
        _controller.add(objects);
      }
    } catch (e) {
      // Log parsing error but don't crash
      // The caller should handle malformed XML gracefully
      _controller.addError(
        FormatException('Failed to parse WebSocket message: $e', data),
      );
    }
  }

  /// Parse a single WebSocket message
  ///
  /// Returns a list of [StreamObject]s extracted from the message.
  List<StreamObject> _parseMessage(String data) {
    final objects = <StreamObject>[];

    // Try to parse as complete XML document
    final doc = xml.XmlDocument.parse(data);
    final root = doc.rootElement;

    // Check for framing elements (RFC 7395)
    if (_isOpenElement(root)) {
      objects.add(_parseOpen(root));
    } else if (_isCloseElement(root)) {
      objects.add(StreamFooter());
    } else {
      // Regular stanza (message, presence, iq, stream:features, etc.)
      objects.add(StreamElement(root));
    }

    return objects;
  }

  /// Check if element is an `<open>` framing element
  bool _isOpenElement(xml.XmlElement element) {
    return element.localName == 'open' &&
        (element.namespaceUri == xmppFramingNs ||
            element.getAttribute('xmlns') == xmppFramingNs);
  }

  /// Check if element is a `<close>` framing element
  bool _isCloseElement(xml.XmlElement element) {
    return element.localName == 'close' &&
        (element.namespaceUri == xmppFramingNs ||
            element.getAttribute('xmlns') == xmppFramingNs);
  }

  /// Parse `<open>` element into [StreamHeader]
  ///
  /// Extracts attributes like 'from', 'id', 'version' from the open element.
  StreamHeader _parseOpen(xml.XmlElement element) {
    final attributes = <String, String>{};

    for (final attr in element.attributes) {
      // Skip xmlns attribute
      if (attr.name.local == 'xmlns') continue;
      attributes[attr.name.local] = attr.value;
    }

    return StreamHeader(attributes);
  }

  @override
  void reset() {
    // WebSocket parser is stateless, no need to reset
    // Each message is independently parsed
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.close();
  }
}
