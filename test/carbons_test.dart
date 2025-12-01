import 'package:test/test.dart';

import 'package:whixp/src/plugins/carbons/carbons.dart';

import 'test_base.dart';

void main() {
  group('Message Carbons (XEP-0280) stanza test cases', () {
    group('CarbonsEnable', () {
      test('generate enable stanza', () {
        final enable = const CarbonsEnable();
        final xml = enable.toXMLString();

        expect(xml, contains('enable'));
        expect(xml, contains('urn:xmpp:carbons:2'));
      });

      test('name property', () {
        expect(const CarbonsEnable().name, equals('enable'));
      });
    });

    group('CarbonsDisable', () {
      test('generate disable stanza', () {
        final disable = const CarbonsDisable();
        final xml = disable.toXMLString();

        expect(xml, contains('disable'));
        expect(xml, contains('urn:xmpp:carbons:2'));
      });

      test('name property', () {
        expect(const CarbonsDisable().name, equals('disable'));
      });
    });

    group('CarbonsSent', () {
      test('parse sent carbon', () {
        const xml = '<sent xmlns="urn:xmpp:carbons:2">'
            '<forwarded xmlns="urn:xmpp:forward:0">'
            '<message from="me@example.com" to="contact@example.com">'
            '<body>Hello</body>'
            '</message>'
            '</forwarded>'
            '</sent>';

        final sent = CarbonsSent.fromXML(parseXMLFromString(xml));
        expect(sent.name, equals('sent'));
        expect(sent.originalElement, isNotNull);
      });

      test('generate empty sent', () {
        final sent = const CarbonsSent();
        final xml = sent.toXMLString();

        expect(xml, contains('sent'));
        expect(xml, contains('urn:xmpp:carbons:2'));
      });
    });

    group('CarbonsReceived', () {
      test('parse received carbon', () {
        const xml = '<received xmlns="urn:xmpp:carbons:2">'
            '<forwarded xmlns="urn:xmpp:forward:0">'
            '<message from="contact@example.com" to="me@example.com">'
            '<body>Hi there</body>'
            '</message>'
            '</forwarded>'
            '</received>';

        final received = CarbonsReceived.fromXML(parseXMLFromString(xml));
        expect(received.name, equals('received'));
        expect(received.originalElement, isNotNull);
      });

      test('generate empty received', () {
        final received = const CarbonsReceived();
        final xml = received.toXMLString();

        expect(xml, contains('received'));
        expect(xml, contains('urn:xmpp:carbons:2'));
      });
    });

    group('Namespace', () {
      test('correct namespace', () {
        expect(Carbons.namespace, equals('urn:xmpp:carbons:2'));
      });
    });
  });
}
