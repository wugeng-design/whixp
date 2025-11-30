/// Message Replies (XEP-0461)
///
/// This extension allows messages to be marked as replies to other messages.
///
/// ### Example usage:
/// ```dart
/// final message = Message(body: 'I agree!')
///   ..to = 'user@example.com'
///   ..type = 'chat'
///   ..makeReply(toMessageId: 'original-msg-id', toJid: 'sender@example.com');
/// ```
///
/// See https://xmpp.org/extensions/xep-0461.html
library;

import 'package:whixp/src/stanza/message.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Extension on [Message] for XEP-0461 Message Replies.
extension Replies on Message {
  /// Marks this message as a reply to another message.
  ///
  /// [toMessageId] The ID of the message being replied to.
  /// [toJid] Optional JID of the sender of the original message.
  Message makeReply({required String toMessageId, String? toJid}) {
    addPayload(_ReplyStanza(toMessageId: toMessageId, toJid: toJid));
    return this;
  }
}

/// Utility class for parsing reply elements from XML.
class ReplyParser {
  const ReplyParser();

  /// Extracts reply information from a message element.
  ///
  /// Returns null if no reply element is present.
  static ReplyInfo? extractReply(xml.XmlElement element) {
    for (final child in element.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'reply' &&
          child.getAttribute('xmlns') == WhixpUtils.getNamespace('REPLIES')) {
        final messageId = child.getAttribute('id');  // XEP-0461: id = message ID
        final senderJid = child.getAttribute('to');  // XEP-0461: to = sender JID
        if (messageId != null) {
          return ReplyInfo(toMessageId: messageId, toJid: senderJid);
        }
      }
    }
    return null;
  }
}

/// Information about a message reply.
class ReplyInfo {
  const ReplyInfo({required this.toMessageId, this.toJid});

  final String toMessageId;
  final String? toJid;
}
