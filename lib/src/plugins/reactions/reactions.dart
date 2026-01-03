/// Message Reactions Plugin (XEP-0444)
///
/// Provides support for emoji reactions to messages.
///
/// Example usage:
/// ```dart
/// // Send reactions to a message
/// final reactions = ReactionsStanza(
///   id: 'original-message-id',
///   reactions: ['👍', '❤️'],
/// );
/// message.addPayload(reactions);
///
/// // Remove all reactions
/// final emptyReactions = ReactionsStanza(
///   id: 'original-message-id',
///   reactions: [],
/// );
/// ```
///
/// See: https://xmpp.org/extensions/xep-0444.html
library;

import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

/// Namespace for XEP-0444 Message Reactions
class ReactionsNamespace {
  /// Main reactions namespace
  static const String reactions = 'urn:xmpp:reactions:0';
}

/// Represents a collection of reactions to a message.
///
/// This stanza is used to send emoji reactions to a specific message
/// identified by its stanza ID.
///
/// Example XML:
/// ```xml
/// <reactions id="message-id" xmlns="urn:xmpp:reactions:0">
///   <reaction>👍</reaction>
///   <reaction>❤️</reaction>
/// </reactions>
/// ```
class ReactionsStanza extends MessageStanza {
  /// Constructs a [ReactionsStanza].
  ///
  /// [id] - The stanza ID of the message being reacted to
  /// [reactions] - List of emoji reactions (empty list removes all reactions)
  ReactionsStanza({
    required this.id,
    this.reactions = const [],
  });

  /// The stanza ID of the message being reacted to.
  final String id;

  /// List of emoji reactions.
  /// An empty list indicates removal of all reactions.
  final List<String> reactions;

  /// Constructs a [ReactionsStanza] from XML.
  factory ReactionsStanza.fromXML(xml.XmlElement node) {
    final id = node.getAttribute('id') ?? '';

    final reactions = <String>[];
    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'reaction') {
        final text = child.innerText.trim();
        if (text.isNotEmpty) {
          reactions.add(text);
        }
      }
    }

    return ReactionsStanza(id: id, reactions: reactions);
  }

  /// Creates a reactions stanza to add reactions to a message.
  factory ReactionsStanza.react({
    required String messageId,
    required List<String> emojis,
  }) {
    return ReactionsStanza(id: messageId, reactions: emojis);
  }

  /// Creates a reactions stanza to remove all reactions from a message.
  factory ReactionsStanza.removeAll(String messageId) {
    return ReactionsStanza(id: messageId, reactions: []);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      name,
      namespace: ReactionsNamespace.reactions,
    );
    element.setAttribute('id', id);

    for (final reaction in reactions) {
      final reactionElement = xml.XmlElement(xml.XmlName('reaction'));
      reactionElement.children.add(xml.XmlText(reaction));
      element.children.add(reactionElement);
    }

    return element;
  }

  @override
  String get name => 'reactions';

  @override
  String get tag => '{${ReactionsNamespace.reactions}}reactions';

  /// Checks if this is a reaction removal (empty reactions list).
  bool get isRemoval => reactions.isEmpty;

  /// Checks if this reactions stanza contains a specific emoji.
  bool hasReaction(String emoji) => reactions.contains(emoji);

  /// Returns the count of reactions.
  int get count => reactions.length;

  @override
  String toString() => 'ReactionsStanza(id: $id, reactions: $reactions)';
}

/// Represents a single reaction element.
///
/// Used internally for parsing individual reaction elements.
class Reaction {
  /// The emoji character(s) for this reaction.
  final String emoji;

  /// Constructs a [Reaction].
  const Reaction(this.emoji);

  /// Constructs a [Reaction] from XML.
  factory Reaction.fromXML(xml.XmlElement node) {
    return Reaction(node.innerText.trim());
  }

  /// Converts to XML element.
  xml.XmlElement toXML() {
    final element = xml.XmlElement(xml.XmlName('reaction'));
    element.children.add(xml.XmlText(emoji));
    return element;
  }

  @override
  String toString() => 'Reaction($emoji)';
}
