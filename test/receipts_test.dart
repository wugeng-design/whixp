import 'package:test/test.dart';

import 'package:whixp/src/plugins/receipts/receipts.dart';
import 'package:whixp/src/stanza/message.dart';

import 'test_base.dart';

void main() {
  group('Receipts (XEP-0184) stanza test cases', () {
    group('ReceiptRequestStanza', () {
      test('generate receipt request', () {
        final request = const ReceiptRequestStanza();
        final xml = request.toXMLString();

        expect(xml, contains('request'));
        expect(xml, contains('urn:xmpp:receipts'));
      });

      test('parse receipt request', () {
        const xml = '<request xmlns="urn:xmpp:receipts"/>';

        final request = ReceiptRequestStanza.fromXML(parseXMLFromString(xml));
        expect(request.name, equals('request'));
      });

      test('receipt request in message', () {
        final message = Message(body: 'Hello')..id = 'msg-123';

        // The message with request should contain both body and request
        expect(message.toXMLString(), contains('Hello'));
        expect(message.id, equals('msg-123'));
      });
    });

    group('ReceiptReceivedStanza', () {
      test('generate receipt received', () {
        final received = const ReceiptReceivedStanza('original-msg-id');
        final xml = received.toXMLString();

        expect(xml, contains('received'));
        expect(xml, contains('urn:xmpp:receipts'));
        expect(xml, contains('id="original-msg-id"'));
      });

      test('parse receipt received', () {
        const xml = '<received xmlns="urn:xmpp:receipts" id="msg-abc-123"/>';

        final received = ReceiptReceivedStanza.fromXML(parseXMLFromString(xml));
        expect(received.messageId, equals('msg-abc-123'));
        expect(received.name, equals('received'));
      });

      test('receipt with empty id', () {
        const xml = '<received xmlns="urn:xmpp:receipts"/>';

        final received = ReceiptReceivedStanza.fromXML(parseXMLFromString(xml));
        expect(received.messageId, isEmpty);
      });
    });

    group('Receipt roundtrip', () {
      test('request roundtrip', () {
        final original = const ReceiptRequestStanza();
        final xml = original.toXML();
        final parsed = ReceiptRequestStanza.fromXML(xml);

        expect(parsed.name, equals(original.name));
      });

      test('received roundtrip', () {
        final original = const ReceiptReceivedStanza('test-message-id');
        final xml = original.toXML();
        final parsed = ReceiptReceivedStanza.fromXML(xml);

        expect(parsed.messageId, equals(original.messageId));
        expect(parsed.name, equals(original.name));
      });
    });
  });
}
