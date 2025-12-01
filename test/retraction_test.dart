import 'package:test/test.dart';

import 'package:whixp/src/plugins/retraction/retraction.dart';
import 'package:whixp/src/stanza/message.dart';

import 'test_base.dart';

void main() {
  group('Message Retraction (XEP-0424) stanza test cases', () {
    group('RetractionStanza', () {
      test('create with message ID', () {
        final stanza = RetractionStanza('msg-to-retract-123');

        expect(stanza.messageId, equals('msg-to-retract-123'));
        expect(stanza.name, equals('retract'));
      });

      test('generate XML', () {
        final stanza = RetractionStanza('original-msg-id');
        final xml = stanza.toXML().toXmlString();

        expect(xml, contains('retract'));
        expect(xml, contains('id="original-msg-id"'));
        expect(xml, contains('urn:xmpp:message-retract:1'));
      });

      test('parse from XML', () {
        const xml = '<retract xmlns="urn:xmpp:message-retract:1" id="msg-abc"/>';

        final stanza = RetractionStanza.fromXML(parseXMLFromString(xml));
        expect(stanza.messageId, equals('msg-abc'));
      });
    });

    group('FallbackStanza', () {
      test('generate XML', () {
        const stanza = FallbackStanza();
        final xml = stanza.toXML().toXmlString();

        expect(xml, contains('fallback'));
        expect(xml, contains('urn:xmpp:fallback:0'));
      });

      test('name property', () {
        expect(const FallbackStanza().name, equals('fallback'));
      });
    });

    group('Retraction extension on Message', () {
      test('makeRetraction adds retract element', () {
        final message = Message(body: 'This message has been retracted')
          ..makeRetraction('original-msg-id');
        final xml = message.toXMLString();

        expect(xml, contains('retract'));
        expect(xml, contains('id="original-msg-id"'));
      });

      test('createRetraction static method', () {
        final message = Retraction.createRetraction(
          messageId: 'msg-to-retract',
          to: 'user@example.com',
          type: 'chat',
          fallbackBody: 'Message withdrawn',
        );

        expect(message.body, equals('Message withdrawn'));
        expect(message.to?.toString(), contains('user@example.com'));
        expect(message.toXMLString(), contains('retract'));
        expect(message.toXMLString(), contains('fallback'));
      });
    });

    group('RetractionParser', () {
      test('extract retraction ID', () {
        const xml = '<message>'
            '<body>This message has been retracted</body>'
            '<retract xmlns="urn:xmpp:message-retract:1" id="original-msg-123"/>'
            '<fallback xmlns="urn:xmpp:fallback:0"/>'
            '</message>';

        final id = RetractionParser.extractRetractionId(parseXMLFromString(xml));
        expect(id, equals('original-msg-123'));
      });

      test('return null when no retract element', () {
        const xml = '<message><body>Normal message</body></message>';

        final id = RetractionParser.extractRetractionId(parseXMLFromString(xml));
        expect(id, isNull);
      });

      test('isRetraction returns true for retraction', () {
        const xml = '<message>'
            '<retract xmlns="urn:xmpp:message-retract:1" id="msg-id"/>'
            '</message>';

        expect(RetractionParser.isRetraction(parseXMLFromString(xml)), isTrue);
      });

      test('isRetraction returns false for normal message', () {
        const xml = '<message><body>Hello</body></message>';

        expect(RetractionParser.isRetraction(parseXMLFromString(xml)), isFalse);
      });

      test('hasFallback returns true when fallback present', () {
        const xml = '<message>'
            '<fallback xmlns="urn:xmpp:fallback:0"/>'
            '</message>';

        expect(RetractionParser.hasFallback(parseXMLFromString(xml)), isTrue);
      });

      test('hasFallback returns false when no fallback', () {
        const xml = '<message><body>Hello</body></message>';

        expect(RetractionParser.hasFallback(parseXMLFromString(xml)), isFalse);
      });
    });

    group('Roundtrip', () {
      test('retraction roundtrip', () {
        final message = Retraction.createRetraction(
          messageId: 'test-msg-id',
          to: 'receiver@example.com',
        );
        final xml = message.toXMLString();

        final extractedId = RetractionParser.extractRetractionId(
          parseXMLFromString(xml),
        );
        expect(extractedId, equals('test-msg-id'));
      });
    });
  });
}
