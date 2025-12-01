import 'package:test/test.dart';

import 'package:whixp/src/plugins/ping/ping.dart';

import 'test_base.dart';

void main() {
  group('XMPP Ping (XEP-0199) stanza test cases', () {
    group('PingStanza', () {
      test('create ping stanza', () {
        const stanza = PingStanza();

        expect(stanza.name, equals('ping'));
      });

      test('generate XML', () {
        const stanza = PingStanza();
        final xml = stanza.toXML().toXmlString();

        expect(xml, contains('ping'));
        expect(xml, contains('urn:xmpp:ping'));
      });

      test('parse from XML', () {
        const xml = '<ping xmlns="urn:xmpp:ping"/>';

        final stanza = PingStanza.fromXML(parseXMLFromString(xml));
        expect(stanza.name, equals('ping'));
      });

      test('namespace is correct', () {
        const stanza = PingStanza();
        expect(stanza.namespace, equals('urn:xmpp:ping'));
      });
    });

    group('PingManager', () {
      test('createServerPing creates correct IQ', () {
        final iq = PingManager.createServerPing('example.com');

        expect(iq.type, equals('get'));
        expect(iq.to?.toString(), equals('example.com'));
        expect(iq.id, isNotEmpty);

        final xml = iq.toXMLString();
        expect(xml, contains('ping'));
        expect(xml, contains('urn:xmpp:ping'));
      });

      test('createUserPing creates correct IQ', () {
        final iq = PingManager.createUserPing('user@example.com/resource');

        expect(iq.type, equals('get'));
        expect(iq.to?.toString(), equals('user@example.com/resource'));
        expect(iq.id, isNotEmpty);

        final xml = iq.toXMLString();
        expect(xml, contains('ping'));
      });

      test('createServerPing generates unique IDs', () {
        final iq1 = PingManager.createServerPing('example.com');
        final iq2 = PingManager.createServerPing('example.com');

        expect(iq1.id, isNot(equals(iq2.id)));
      });
    });

    group('Roundtrip', () {
      test('ping stanza roundtrip', () {
        const original = PingStanza();
        final xml = original.toXML();

        final parsed = PingStanza.fromXML(xml);
        expect(parsed.name, equals(original.name));
        expect(parsed.namespace, equals(original.namespace));
      });
    });
  });
}
