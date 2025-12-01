import 'package:test/test.dart';

import 'package:whixp/src/plugins/replies/replies.dart';
import 'package:whixp/src/stanza/message.dart';

import 'test_base.dart';

void main() {
  group('Message Replies (XEP-0461) stanza test cases', () {
    group('ReplyInfo', () {
      test('create with message ID only', () {
        final info = ReplyInfo(toMessageId: 'msg-123');

        expect(info.toMessageId, equals('msg-123'));
        expect(info.toJid, isNull);
      });

      test('create with message ID and JID', () {
        final info = ReplyInfo(
          toMessageId: 'msg-456',
          toJid: 'sender@example.com',
        );

        expect(info.toMessageId, equals('msg-456'));
        expect(info.toJid, equals('sender@example.com'));
      });
    });

    group('ReplyParser', () {
      test('extract reply with ID only', () {
        const xml = '<message>'
            '<body>I agree!</body>'
            '<reply xmlns="urn:xmpp:reply:0" id="original-msg-id"/>'
            '</message>';

        final reply = ReplyParser.extractReply(parseXMLFromString(xml));
        expect(reply, isNotNull);
        expect(reply!.toMessageId, equals('original-msg-id'));
        expect(reply.toJid, isNull);
      });

      test('extract reply with ID and to', () {
        const xml = '<message>'
            '<body>Yes, exactly</body>'
            '<reply xmlns="urn:xmpp:reply:0" id="msg-abc" to="sender@example.com"/>'
            '</message>';

        final reply = ReplyParser.extractReply(parseXMLFromString(xml));
        expect(reply, isNotNull);
        expect(reply!.toMessageId, equals('msg-abc'));
        expect(reply.toJid, equals('sender@example.com'));
      });

      test('return null when no reply element', () {
        const xml = '<message><body>Normal message</body></message>';

        final reply = ReplyParser.extractReply(parseXMLFromString(xml));
        expect(reply, isNull);
      });
    });

    group('Replies extension on Message', () {
      test('makeReply adds reply element', () {
        final message = Message(body: 'Replying here')
          ..makeReply(toMessageId: 'original-id');
        final xml = message.toXMLString();

        expect(xml, contains('reply'));
        expect(xml, contains('urn:xmpp:reply:0'));
        expect(xml, contains('id="original-id"'));
      });

      test('makeReply with JID', () {
        final message = Message(body: 'Response')
          ..makeReply(toMessageId: 'msg-id', toJid: 'user@example.com');
        final xml = message.toXMLString();

        expect(xml, contains('to="user@example.com"'));
      });

      test('reply preserves message body', () {
        final message = Message(body: 'My reply text')
          ..makeReply(toMessageId: 'some-id');

        expect(message.body, equals('My reply text'));
      });
    });

    group('Roundtrip', () {
      test('reply roundtrip', () {
        final message = Message(body: 'Test reply')
          ..makeReply(toMessageId: 'test-msg');
        final xml = message.toXMLString();

        final reply = ReplyParser.extractReply(parseXMLFromString(xml));
        expect(reply?.toMessageId, equals('test-msg'));
      });
    });
  });
}
