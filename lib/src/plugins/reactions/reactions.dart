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

// =============================================================================
// Reactions Restrictions (Service Discovery feature)
// =============================================================================

/// Reactions restrictions advertised by server via Service Discovery.
///
/// Servers can limit the number of reactions per user and/or restrict
/// which emojis are allowed.
///
/// Example disco#info response:
/// ```xml
/// <query xmlns='http://jabber.org/protocol/disco#info'>
///   <feature var='urn:xmpp:reactions:0'/>
///   <x xmlns='jabber:x:data' type='result'>
///     <field var='FORM_TYPE' type='hidden'>
///       <value>urn:xmpp:reactions:0</value>
///     </field>
///     <field var='max-reactions-per-user'>
///       <value>20</value>
///     </field>
///   </x>
/// </query>
/// ```
class ReactionsRestrictions {
  /// Constructs [ReactionsRestrictions].
  const ReactionsRestrictions({
    this.maxReactionsPerUser,
    this.allowedEmojis,
  });

  /// Maximum number of reactions a user can add to a single message.
  /// If null, no limit is enforced.
  final int? maxReactionsPerUser;

  /// List of allowed emoji reactions.
  /// If null or empty, all emojis are allowed.
  final List<String>? allowedEmojis;

  /// Default restrictions (no limits).
  static const ReactionsRestrictions none = ReactionsRestrictions();

  /// Check if a reaction count is within limits.
  bool isWithinLimit(int count) {
    if (maxReactionsPerUser == null) return true;
    return count <= maxReactionsPerUser!;
  }

  /// Check if an emoji is allowed.
  bool isEmojiAllowed(String emoji) {
    if (allowedEmojis == null || allowedEmojis!.isEmpty) return true;
    return allowedEmojis!.contains(emoji);
  }

  /// Validate a list of reactions against restrictions.
  ///
  /// Returns a [ReactionsValidationResult] indicating whether the reactions
  /// are valid and any violations found.
  ReactionsValidationResult validate(List<String> reactions) {
    final violations = <String>[];

    // Check count limit
    if (maxReactionsPerUser != null && reactions.length > maxReactionsPerUser!) {
      violations.add(
        'Too many reactions: ${reactions.length} > $maxReactionsPerUser',
      );
    }

    // Check allowed emojis
    if (allowedEmojis != null && allowedEmojis!.isNotEmpty) {
      for (final emoji in reactions) {
        if (!allowedEmojis!.contains(emoji)) {
          violations.add('Emoji not allowed: $emoji');
        }
      }
    }

    return ReactionsValidationResult(
      isValid: violations.isEmpty,
      violations: violations,
    );
  }

  /// Parse restrictions from a disco#info data form.
  ///
  /// The form should have FORM_TYPE = 'urn:xmpp:reactions:0'.
  factory ReactionsRestrictions.fromDataForm(Map<String, dynamic> fields) {
    int? maxReactions;
    List<String>? allowedEmojis;

    // Parse max-reactions-per-user
    final maxReactionsValue = fields['max-reactions-per-user'];
    if (maxReactionsValue != null) {
      maxReactions = int.tryParse(maxReactionsValue.toString());
    }

    // Parse allowed-emojis (if present)
    final allowedValue = fields['allowed-emojis'];
    if (allowedValue is List) {
      allowedEmojis = allowedValue.cast<String>();
    } else if (allowedValue is String && allowedValue.isNotEmpty) {
      // Space or comma separated list
      allowedEmojis = allowedValue
          .split(RegExp(r'[\s,]+'))
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return ReactionsRestrictions(
      maxReactionsPerUser: maxReactions,
      allowedEmojis: allowedEmojis,
    );
  }

  @override
  String toString() =>
      'ReactionsRestrictions(max: $maxReactionsPerUser, allowed: ${allowedEmojis?.length ?? "any"})';
}

/// Result of validating reactions against restrictions.
class ReactionsValidationResult {
  /// Constructs a [ReactionsValidationResult].
  const ReactionsValidationResult({
    required this.isValid,
    this.violations = const [],
  });

  /// Whether the reactions are valid.
  final bool isValid;

  /// List of violation messages if invalid.
  final List<String> violations;

  @override
  String toString() => isValid
      ? 'ReactionsValidationResult(valid)'
      : 'ReactionsValidationResult(invalid: $violations)';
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
