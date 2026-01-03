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

import 'package:whixp/src/stream.dart' show StreamObject;

// Re-export StreamObject types from stream.dart to maintain single source
export 'package:whixp/src/stream.dart'
    show StreamElement, StreamFooter, StreamHeader, StreamObject;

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

// Note: StreamObject, StreamHeader, StreamElement, StreamFooter are
// re-exported from stream.dart above
