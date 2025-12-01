import 'package:test/test.dart';

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/plugins/delay/delay.dart';

import 'test_base.dart';

void main() {
  group('Delayed Delivery (XEP-0203) stanza test cases', () {
    group('DelayStanza', () {
      test('create with all fields', () {
        final stanza = DelayStanza(
          JabberID('server.example.com'),
          '2023-06-15T14:30:00Z',
          'Offline Storage',
        );

        expect(stanza.from?.toString(), equals('server.example.com'));
        expect(stanza.stamp, equals('2023-06-15T14:30:00Z'));
        expect(stanza.text, equals('Offline Storage'));
        expect(stanza.name, equals('delay'));
      });

      test('create with minimal fields', () {
        final stanza = DelayStanza(null, '2023-06-15T14:30:00Z', null);

        expect(stanza.from, isNull);
        expect(stanza.stamp, equals('2023-06-15T14:30:00Z'));
        expect(stanza.text, isNull);
      });

      test('generate XML with all fields', () {
        final stanza = DelayStanza(
          JabberID('muc.example.com'),
          '2023-06-15T14:30:00Z',
          'MUC history',
        );
        final xml = stanza.toXML().toXmlString();

        expect(xml, contains('delay'));
        expect(xml, contains('urn:xmpp:delay'));
        expect(xml, contains('from="muc.example.com"'));
        expect(xml, contains('stamp="2023-06-15T14:30:00Z"'));
        expect(xml, contains('MUC history'));
      });

      test('generate XML with minimal fields', () {
        final stanza = DelayStanza(null, '2023-06-15T14:30:00Z', null);
        final xml = stanza.toXML().toXmlString();

        expect(xml, contains('delay'));
        expect(xml, contains('stamp="2023-06-15T14:30:00Z"'));
        expect(xml, isNot(contains('from=')));
      });

      test('parse from XML with all fields', () {
        const xml = '<delay xmlns="urn:xmpp:delay" '
            'from="example.com" '
            'stamp="2002-09-10T23:08:25Z">'
            'Offline Storage'
            '</delay>';

        final stanza = DelayStanza.fromXML(parseXMLFromString(xml));
        expect(stanza.from?.toString(), equals('example.com'));
        expect(stanza.stamp, equals('2002-09-10T23:08:25Z'));
        expect(stanza.text, equals('Offline Storage'));
      });

      test('parse from XML with minimal fields', () {
        const xml = '<delay xmlns="urn:xmpp:delay" stamp="2023-01-01T00:00:00Z"/>';

        final stanza = DelayStanza.fromXML(parseXMLFromString(xml));
        expect(stanza.from, isNull);
        expect(stanza.stamp, equals('2023-01-01T00:00:00Z'));
        expect(stanza.text, isEmpty);
      });
    });

    group('Delay utility', () {
      test('getStamp parses timestamp', () {
        final delay = Delay();
        final stanza = DelayStanza(null, '2023-06-15T14:30:00Z', null);

        final dateTime = delay.getStamp(stanza);
        expect(dateTime, isNotNull);
        expect(dateTime?.year, equals(2023));
        expect(dateTime?.month, equals(6));
        expect(dateTime?.day, equals(15));
        expect(dateTime?.hour, equals(14));
        expect(dateTime?.minute, equals(30));
      });

      test('getStamp returns null for empty stamp', () {
        final delay = Delay();
        final stanza = DelayStanza(null, '', null);

        final dateTime = delay.getStamp(stanza);
        expect(dateTime, isNull);
      });

      test('getStamp with toLocal', () {
        final delay = Delay();
        final stanza = DelayStanza(null, '2023-06-15T14:30:00Z', null);

        final dateTime = delay.getStamp(stanza, toLocal: true);
        expect(dateTime, isNotNull);
        // The time should be converted to local timezone
        expect(dateTime?.isUtc, isFalse);
      });

      test('convertToStamp formats datetime', () {
        final delay = Delay();
        final dateTime = DateTime.utc(2023, 6, 15, 14, 30, 0);

        final stamp = delay.convertToStamp(dateTime);
        expect(stamp, isNotNull);
        expect(stamp, contains('2023'));
        expect(stamp, contains('06'));
        expect(stamp, contains('15'));
      });
    });

    group('Roundtrip', () {
      test('delay roundtrip', () {
        final original = DelayStanza(
          JabberID('server.example.com'),
          '2023-06-15T14:30:00Z',
          'Test reason',
        );
        final xml = original.toXML();

        final parsed = DelayStanza.fromXML(xml);
        expect(parsed.from?.toString(), equals('server.example.com'));
        expect(parsed.stamp, equals('2023-06-15T14:30:00Z'));
        expect(parsed.text, equals('Test reason'));
      });
    });
  });
}
