/// Message Moderation Plugin (XEP-0425)
///
/// Provides support for moderating messages in MUC rooms.
/// Allows room moderators to retract messages sent by other participants.
///
/// Example usage:
/// ```dart
/// // Request moderation of a message
/// final iq = IQ(type: iqTypeSet, to: roomJid, generateID: true);
/// iq.payload = ModerateRequest(
///   id: 'message-id-to-moderate',
///   reason: 'Spam content',
/// );
/// await iq.send();
/// ```
///
/// See: https://xmpp.org/extensions/xep-0425.html
library;

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

/// Namespace for XEP-0425 Message Moderation
class ModerationNamespace {
  /// Main moderation namespace (version 1)
  static const String moderation = 'urn:xmpp:message-moderate:1';

  /// Legacy moderation namespace (version 0)
  static const String moderationLegacy = 'urn:xmpp:message-moderate:0';
}

/// Represents a moderation request to retract a message.
///
/// Sent by a moderator to request retraction of a specific message.
///
/// Example XML:
/// ```xml
/// <iq type='set' to='room@muc.example.com' id='mod1'>
///   <moderate xmlns='urn:xmpp:message-moderate:1' id='message-id'>
///     <retract xmlns='urn:xmpp:message-retract:1'/>
///     <reason>Spam</reason>
///   </moderate>
/// </iq>
/// ```
class ModerateRequest extends IQStanza {
  /// Constructs a [ModerateRequest].
  ///
  /// [id] - The stanza ID of the message to moderate
  /// [reason] - Optional reason for moderation
  ModerateRequest({
    required this.id,
    this.reason,
  });

  /// The stanza ID of the message to moderate.
  final String id;

  /// Optional reason for the moderation.
  final String? reason;

  /// Constructs a [ModerateRequest] from XML.
  factory ModerateRequest.fromXML(xml.XmlElement node) {
    final id = node.getAttribute('id') ?? '';
    String? reason;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'reason') {
        reason = child.innerText.trim();
      }
    }

    return ModerateRequest(id: id, reason: reason);
  }

  @override
  String get namespace => ModerationNamespace.moderation;

  @override
  String get tag => '{${ModerationNamespace.moderation}}moderate';

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      'moderate',
      namespace: ModerationNamespace.moderation,
    );
    element.setAttribute('id', id);

    // Add retract element (XEP-0424)
    final retract = WhixpUtils.xmlElement(
      'retract',
      namespace: 'urn:xmpp:message-retract:1',
    );
    element.children.add(retract);

    // Add reason if provided
    if (reason != null && reason!.isNotEmpty) {
      final reasonElement = xml.XmlElement(xml.XmlName('reason'));
      reasonElement.children.add(xml.XmlText(reason!));
      element.children.add(reasonElement);
    }

    return element;
  }

  @override
  String get name => 'moderate';

  @override
  String toString() => 'ModerateRequest(id: $id, reason: $reason)';
}

/// Represents a moderated message notification.
///
/// Received when a message has been moderated (retracted by a moderator).
///
/// Example XML:
/// ```xml
/// <message type='groupchat' from='room@muc.example.com'>
///   <moderated xmlns='urn:xmpp:message-moderate:1' by='moderator@example.com'>
///     <retract xmlns='urn:xmpp:message-retract:1'/>
///     <reason>Spam</reason>
///   </moderated>
/// </message>
/// ```
class ModeratedStanza extends MessageStanza {
  /// Constructs a [ModeratedStanza].
  ModeratedStanza({
    this.by,
    this.reason,
    this.occupantId,
  });

  /// The JID of the moderator who performed the moderation.
  final JabberID? by;

  /// Optional reason for the moderation.
  final String? reason;

  /// Optional occupant ID of the moderator.
  final String? occupantId;

  /// Constructs a [ModeratedStanza] from XML.
  factory ModeratedStanza.fromXML(xml.XmlElement node) {
    final byStr = node.getAttribute('by');
    JabberID? by;
    if (byStr != null && byStr.isNotEmpty) {
      by = JabberID(byStr);
    }

    String? reason;
    String? occupantId;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'reason') {
        reason = child.innerText.trim();
      } else if (child.localName == 'occupant-id') {
        occupantId = child.getAttribute('id');
      }
    }

    return ModeratedStanza(
      by: by,
      reason: reason,
      occupantId: occupantId,
    );
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      name,
      namespace: ModerationNamespace.moderation,
    );

    if (by != null) {
      element.setAttribute('by', by.toString());
    }

    // Add retract element
    final retract = WhixpUtils.xmlElement(
      'retract',
      namespace: 'urn:xmpp:message-retract:1',
    );
    element.children.add(retract);

    // Add reason if provided
    if (reason != null && reason!.isNotEmpty) {
      final reasonElement = xml.XmlElement(xml.XmlName('reason'));
      reasonElement.children.add(xml.XmlText(reason!));
      element.children.add(reasonElement);
    }

    return element;
  }

  @override
  String get name => 'moderated';

  @override
  String get tag => '{${ModerationNamespace.moderation}}moderated';

  @override
  String toString() => 'ModeratedStanza(by: $by, reason: $reason)';
}
