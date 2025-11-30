part of 'chatstates.dart';

/// Chat state notification stanza (XEP-0085).
///
/// This stanza represents a chat state notification that can be
/// parsed from XML using [fromXML] or created programmatically.
class ChatStateStanza extends MessageStanza {
  const ChatStateStanza(this.state);

  /// The chat state type.
  final ChatStateType state;

  /// Parses a chat state stanza from an XML element.
  ///
  /// The [node] should be one of: active, composing, paused, inactive, gone.
  factory ChatStateStanza.fromXML(xml.XmlElement node) {
    final state = switch (node.localName) {
      'active' => ChatStateType.active,
      'composing' => ChatStateType.composing,
      'paused' => ChatStateType.paused,
      'inactive' => ChatStateType.inactive,
      'gone' => ChatStateType.gone,
      _ => ChatStateType.active,
    };
    return ChatStateStanza(state);
  }

  @override
  xml.XmlElement toXML() => WhixpUtils.xmlElement(
        name,
        namespace: WhixpUtils.getNamespace('CHATSTATES'),
      );

  @override
  String get name => state.name;

  @override
  String get tag => '{${WhixpUtils.getNamespace('CHATSTATES')}}${state.name}';
}

/// Private alias for backward compatibility.
typedef _ChatStateStanza = ChatStateStanza;
