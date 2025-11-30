/// Message Processing Hints (XEP-0334)
///
/// This extension provides hints to entities that process stanzas on how
/// the stanza should be handled. For example, a hint can indicate that a
/// message should not be stored by the server.
///
/// ### Example usage:
/// ```dart
/// // Add no-store hint (don't archive this message)
/// final message = Message(body: 'typing...')
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..addNoStore;
///
/// // Add store hint (ensure this message is archived)
/// final message = Message(body: 'Important!')
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..addStore;
/// ```
///
/// See https://xmpp.org/extensions/xep-0334.html
library;

import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Hint types as defined in XEP-0334.
enum HintType {
  /// The message should not be stored by any entity.
  noStore,

  /// The message should not be stored permanently.
  noPermanentStore,

  /// The message should not be copied to other resources.
  noCopy,

  /// The message should be stored.
  store,
}

/// Extension on [Message] for XEP-0334 Message Processing Hints.
extension Hints on Message {
  /// Adds a hint element to the message.
  Message addHint(HintType hint) {
    addPayload(_HintStanza(hint));
    return this;
  }

  /// Adds <no-store/> hint - message should not be stored.
  ///
  /// Useful for chat states and other transient notifications.
  Message get addNoStore => addHint(HintType.noStore);

  /// Adds <no-permanent-store/> hint - message should not be stored permanently.
  Message get addNoPermanentStore => addHint(HintType.noPermanentStore);

  /// Adds <no-copy/> hint - message should not be copied to other resources.
  Message get addNoCopy => addHint(HintType.noCopy);

  /// Adds <store/> hint - message should be stored.
  ///
  /// Useful to ensure important messages are archived.
  Message get addStore => addHint(HintType.store);
}

/// Utility class for parsing hint elements from XML.
class HintParser {
  const HintParser();

  static const _hintNames = {
    'no-store': HintType.noStore,
    'no-permanent-store': HintType.noPermanentStore,
    'no-copy': HintType.noCopy,
    'store': HintType.store,
  };

  /// Extracts all hints from a message element.
  ///
  /// Returns an empty list if no hints are present.
  static List<HintType> extractHints(xml.XmlElement element) {
    final hints = <HintType>[];
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (_hintNames.containsKey(child.localName) &&
          child.getAttribute('xmlns') == WhixpUtils.getNamespace('HINTS')) {
        final hint = _hintNames[child.localName];
        if (hint != null) hints.add(hint);
      }
    }
    return hints;
  }

  /// Checks if a message has a specific hint.
  static bool hasHint(xml.XmlElement element, HintType hint) {
    return extractHints(element).contains(hint);
  }
}
