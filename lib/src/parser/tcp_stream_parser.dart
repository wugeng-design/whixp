/// TCP Stream Parser Wrapper
///
/// Wraps the existing [StreamParser] to implement the [XmppStreamParser]
/// interface. This allows TCP transport to use the same interface as
/// WebSocket transport.
///
/// ## Design Note
///
/// The existing [StreamParser] uses a [StreamTransformerBase] pattern with
/// `bind()`. This wrapper adapts it to the simpler `addData()` interface
/// expected by [XmppStreamParser].
///
/// ## Re-export Types
///
/// This file re-exports the [StreamObject] types from the original
/// `stream.dart` to maintain backward compatibility:
/// - [StreamHeader]
/// - [StreamElement]
/// - [StreamFooter]
library;

import 'dart:async';

import 'package:whixp/src/parser/xmpp_stream_parser.dart' as parser;
import 'package:whixp/src/stream.dart' as legacy;

// Re-export legacy types for backward compatibility
// These are the same types, just re-exported from the original location
export 'package:whixp/src/stream.dart'
    show StreamObject, StreamHeader, StreamElement, StreamFooter;

/// TCP stream parser implementing [XmppStreamParser]
///
/// Wraps the existing [legacy.StreamParser] to provide a unified interface
/// for stream parsing across different transport types.
///
/// ## Usage
///
/// ```dart
/// final parser = TcpStreamParser();
///
/// parser.stream.listen((objects) {
///   for (final obj in objects) {
///     if (obj is StreamElement) {
///       handleStanza(obj.element);
///     }
///   }
/// });
///
/// // TCP data may arrive in fragments
/// parser.addData('<message to="user@');
/// parser.addData('example.com"><body>Hello</body></message>');
/// ```
class TcpStreamParser implements parser.XmppStreamParser {
  TcpStreamParser() {
    _initializeParser();
  }

  /// The underlying legacy stream parser
  late legacy.StreamParser _parser;

  /// Controller for input data
  late StreamController<String> _inputController;

  /// Controller for output stream objects
  final _outputController =
      StreamController<List<parser.StreamObject>>.broadcast();

  bool _disposed = false;

  void _initializeParser() {
    _parser = legacy.StreamParser();
    _inputController = StreamController<String>();

    // Bind the legacy parser to our input controller
    // The legacy parser transforms String -> List<StreamObject>
    _parser.bind(_inputController.stream).listen(
      (legacyObjects) {
        if (_disposed) return;

        // Convert legacy StreamObject to parser.StreamObject
        // Since they have the same structure, we can map directly
        final objects = legacyObjects.map(_convertObject).toList();
        _outputController.add(objects);
      },
      onError: (error) {
        if (!_disposed) {
          _outputController.addError(error);
        }
      },
    );
  }

  /// Convert legacy StreamObject to parser.StreamObject
  parser.StreamObject _convertObject(legacy.StreamObject legacyObj) {
    if (legacyObj is legacy.StreamHeader) {
      return parser.StreamHeader(legacyObj.attributes);
    } else if (legacyObj is legacy.StreamElement) {
      return parser.StreamElement(legacyObj.element);
    } else if (legacyObj is legacy.StreamFooter) {
      return parser.StreamFooter();
    } else {
      // Fallback - should never happen
      throw StateError('Unknown StreamObject type: ${legacyObj.runtimeType}');
    }
  }

  @override
  Stream<List<parser.StreamObject>> get stream => _outputController.stream;

  @override
  void addData(String data) {
    if (_disposed) return;
    _inputController.add(data);
  }

  @override
  void reset() {
    if (_disposed) return;

    // Reset the legacy parser
    _parser.reset();
  }

  @override
  void dispose() {
    _disposed = true;
    _inputController.close();
    _outputController.close();
  }
}
