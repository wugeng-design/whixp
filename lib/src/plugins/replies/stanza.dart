part of 'replies.dart';

/// Reply stanza for message replies (XEP-0461).
///
/// Indicates this message is a reply to another message.
class ReplyStanza extends MessageStanza {
  const ReplyStanza({required this.toMessageId, this.toJid});

  /// The ID of the message being replied to.
  final String toMessageId;

  /// The JID of the original sender (optional).
  final String? toJid;

  /// Parses a reply stanza from an XML element.
  factory ReplyStanza.fromXML(xml.XmlElement node) {
    final id = node.getAttribute('id') ?? '';
    final to = node.getAttribute('to');
    return ReplyStanza(toMessageId: id, toJid: to);
  }

  @override
  xml.XmlElement toXML() {
    final attributes = <String, String>{
      'xmlns': WhixpUtils.getNamespace('REPLIES'),
      'id': toMessageId,
    };
    if (toJid != null) {
      attributes['to'] = toJid!;
    }
    return WhixpUtils.xmlElement('reply', attributes: attributes);
  }

  @override
  String get name => 'reply';

  @override
  String get tag => '{${WhixpUtils.getNamespace('REPLIES')}}reply';
}

/// Private alias for backward compatibility.
typedef _ReplyStanza = ReplyStanza;
