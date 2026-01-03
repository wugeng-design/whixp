/// XMPP Stream Parser Module
///
/// Provides stream parsing for different transport types.
///
/// ## Components
///
/// - [XmppStreamParser] - Abstract interface for stream parsers
/// - [StreamObject] - Base class for parser output
/// - [StreamHeader] - Stream opening event
/// - [StreamElement] - Complete XML stanza
/// - [StreamFooter] - Stream closing event
///
/// ## Implementations
///
/// - TCP: Uses existing [StreamParser] from `stream.dart`
/// - WebSocket: Uses [WebSocketStreamParser] (RFC 7395 framing)
library;

export 'tcp_stream_parser.dart';
export 'websocket_stream_parser.dart';
export 'xmpp_stream_parser.dart';
