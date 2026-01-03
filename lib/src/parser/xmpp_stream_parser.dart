/// XMPP Stream Parser Abstraction
///
/// Provides a unified interface for parsing XMPP streams from different
/// transport types (TCP and WebSocket).
///
/// ## Design Rationale
///
/// TCP and WebSocket have different data framing:
/// - TCP: Continuous XML stream, packets can arrive split across boundaries
/// - WebSocket: Each message is a complete XML document (RFC 7395)
///
/// Both parsers output the same [StreamObject] types, allowing the upper
/// layers (Transport, Router, Plugins) to work identically regardless of
/// transport type.
///
/// ## Usage
///
/// ```dart
/// // TCP transport
/// final parser = TcpStreamParser();
///
/// // WebSocket transport
/// final parser = WebSocketStreamParser();
///
/// // Both output Stream<List<StreamObject>>
/// parser.stream.listen((objects) {
///   for (final obj in objects) {
///     if (obj is StreamElement) {
///       handleStanza(obj.element);
///     }
///   }
/// });
/// ```
library;

import 'dart:async';

import 'package:xml/xml.dart' as xml;

/// Result objects from stream parsing
///
/// These are the same types used by the existing [StreamParser] to maintain
/// compatibility with the current Transport implementation.
abstract class StreamObject {}

/// A complete XML element (stanza) from the stream
class StreamElement extends StreamObject {
  StreamElement(this.element);

  /// The parsed XML element
  final xml.XmlElement element;

  @override
  String toString() => 'StreamElement(${element.localName})';
}

/// The opening of an XMPP stream
///
/// For TCP: `<stream:stream ...>`
/// For WebSocket: `<open .../>`
class StreamHeader extends StreamObject {
  StreamHeader(this.attributes);

  /// Attributes from the stream opening element
  final Map<String, String> attributes;

  @override
  String toString() => 'StreamHeader($attributes)';
}

/// The closing of an XMPP stream
///
/// For TCP: `</stream:stream>`
/// For WebSocket: `<close/>`
class StreamFooter extends StreamObject {
  StreamFooter();

  @override
  String toString() => 'StreamFooter()';
}

/// Abstract interface for XMPP stream parsers
///
/// Implementations:
/// - [TcpStreamParser] - For TCP transport (streaming XML)
/// - [WebSocketStreamParser] - For WebSocket transport (framed XML)
abstract class XmppStreamParser {
  /// Stream of parsed objects
  ///
  /// Outputs [StreamHeader], [StreamElement], and [StreamFooter] objects
  /// in the order they are received.
  Stream<List<StreamObject>> get stream;

  /// Add raw data to the parser
  ///
  /// For TCP: May be a partial XML fragment
  /// For WebSocket: Should be a complete XML message
  void addData(String data);

  /// Reset the parser state
  ///
  /// Called when restarting the XMPP stream (e.g., after SASL authentication)
  void reset();

  /// Release parser resources
  void dispose();
}
