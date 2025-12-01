import 'package:test/test.dart';

import 'package:whixp/src/plugins/plugins.dart';
import 'package:whixp/src/stanza/forwarded.dart';
import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/message.dart';

import 'test_base.dart';

void main() {
  group('MAM (XEP-0313) stanza test cases', () {
    group('MAMQuery', () {
      test('basic query without filter', () {
        final iq = IQ()..payload = const MAMQuery();

        check(
          iq,
          IQ.fromXML(iq.toXML()),
          '<iq><query xmlns="urn:xmpp:mam:2"/></iq>',
        );
      });

      test('query with RSM pagination', () {
        final rsm = RSMSet(max: 50, after: 'msg-id-123');
        final iq = IQ()..payload = MAMQuery(rsm: rsm);

        final parsed = IQ.fromXML(iq.toXML());
        expect(parsed.toXMLString(), contains('urn:xmpp:mam:2'));
        expect(parsed.toXMLString(), contains('max'));
        expect(parsed.toXMLString(), contains('after'));
      });

      test('query with flip-page for reverse order', () {
        final iq = IQ()..payload = const MAMQuery(flipPage: true);

        expect(iq.toXMLString(), contains('<flip-page/>'));
      });

      test('query with form filter', () {
        final form = Form(
          type: FormType.submit,
          fields: [Field(variable: 'with', values: ['user@example.com'])],
        );
        final iq = IQ()..payload = MAMQuery(form: form);

        expect(iq.toXMLString(), contains('jabber:x:data'));
        expect(iq.toXMLString(), contains('user@example.com'));
      });
    });

    group('MAMFin', () {
      test('parse complete result', () {
        const xml = '<fin xmlns="urn:xmpp:mam:2" complete="true">'
            '<set xmlns="http://jabber.org/protocol/rsm">'
            '<first>msg-001</first>'
            '<last>msg-100</last>'
            '<count>100</count>'
            '</set>'
            '</fin>';

        final fin = MAMFin.fromXML(parseXMLFromString(xml));
        expect(fin.complete, isTrue);
        expect(fin.last, isNotNull);
      });

      test('parse incomplete result', () {
        const xml = '<fin xmlns="urn:xmpp:mam:2" complete="false">'
            '<set xmlns="http://jabber.org/protocol/rsm">'
            '<last>msg-50</last>'
            '</set>'
            '</fin>';

        final fin = MAMFin.fromXML(parseXMLFromString(xml));
        expect(fin.complete, isFalse);
      });

      test('generate fin element', () {
        final rsm = RSMSet(firstItem: 'msg-001', lastItem: 'msg-100');
        final fin = MAMFin(last: rsm, complete: true);

        expect(fin.toXMLString(), contains('complete="true"'));
        expect(fin.toXMLString(), contains('urn:xmpp:mam:2'));
      });

      test('stable attribute', () {
        const xml = '<fin xmlns="urn:xmpp:mam:2" stable="true" complete="true"/>';
        final fin = MAMFin.fromXML(parseXMLFromString(xml));
        expect(fin.stable, isTrue);
      });
    });

    group('MAMMetadata', () {
      test('parse metadata response', () {
        const xml = '<metadata xmlns="urn:xmpp:mam:2">'
            '<start id="first-msg" timestamp="2024-01-01T00:00:00Z"/>'
            '<end id="last-msg" timestamp="2024-12-01T00:00:00Z"/>'
            '</metadata>';

        final metadata = MAMMetadata.fromXML(parseXMLFromString(xml));
        expect(metadata.start, isNotNull);
        expect(metadata.end, isNotNull);
      });

      test('generate metadata query', () {
        final iq = IQ()..payload = const MAMMetadata();

        expect(iq.toXMLString(), contains('metadata'));
        expect(iq.toXMLString(), contains('urn:xmpp:mam:2'));
      });
    });

    group('MAMResult', () {
      test('parse result with forwarded message', () {
        const xml = '<result xmlns="urn:xmpp:mam:2" queryid="q1" id="msg-123">'
            '<forwarded xmlns="urn:xmpp:forward:0">'
            '<delay xmlns="urn:xmpp:delay" stamp="2024-01-01T12:00:00Z"/>'
            '<message from="user@example.com" to="me@example.com">'
            '<body>Hello</body>'
            '</message>'
            '</forwarded>'
            '</result>';

        final result = MAMResult.fromXML(parseXMLFromString(xml));
        expect(result.queryID, equals('q1'));
        expect(result.id, equals('msg-123'));
        expect(result.forwarded, isNotNull);
      });

      test('generate result element', () {
        final forwarded = Forwarded(
          actual: Message(body: 'Test message'),
        );
        final result = MAMResult(
          queryID: 'query-1',
          id: 'result-1',
          forwarded: forwarded,
        );

        expect(result.toXMLString(), contains('queryid="query-1"'));
        expect(result.toXMLString(), contains('id="result-1"'));
        expect(result.toXMLString(), contains('forwarded'));
      });
    });

    group('MAM.createFilter', () {
      test('filter with date range', () {
        final filter = const MAM().createFilter(
          start: '2024-01-01T00:00:00Z',
          end: '2024-12-31T23:59:59Z',
        );

        expect(filter.toXMLString(), contains('FORM_TYPE'));
        expect(filter.toXMLString(), contains('urn:xmpp:mam:2'));
        expect(filter.toXMLString(), contains('start'));
        expect(filter.toXMLString(), contains('end'));
      });

      test('filter with JID', () {
        final filter = const MAM().createFilter(
          wth: 'contact@example.com',
        );

        expect(filter.toXMLString(), contains('<value>contact@example.com</value>'));
      });

      test('filter with message IDs', () {
        final filter = const MAM().createFilter(
          afterID: 'msg-100',
          beforeID: 'msg-200',
        );

        expect(filter.toXMLString(), contains('after-id'));
        expect(filter.toXMLString(), contains('before-id'));
      });

      test('filter with specific IDs', () {
        final filter = const MAM().createFilter(
          ids: ['msg-1', 'msg-2', 'msg-3'],
        );

        expect(filter.toXMLString(), contains('ids'));
      });

      test('filter including groupchats', () {
        final filter = const MAM().createFilter(
          includeGroupchats: true,
        );

        expect(filter.toXMLString(), contains('include-groupchat'));
        expect(filter.toXMLString(), contains('true'));
      });
    });
  });
}
