import 'package:test/test.dart';

import 'package:whixp/src/plugins/markers/markers.dart';

import 'test_base.dart';

void main() {
  group('Chat Markers (XEP-0333) stanza test cases', () {
    group('MarkerType', () {
      test('all marker types exist', () {
        expect(MarkerType.markable.name, equals('markable'));
        expect(MarkerType.received.name, equals('received'));
        expect(MarkerType.displayed.name, equals('displayed'));
        expect(MarkerType.acknowledged.name, equals('acknowledged'));
      });
    });

    group('MarkerStanza', () {
      test('generate markable marker', () {
        final marker = const MarkerStanza(MarkerType.markable);
        final xml = marker.toXMLString();

        expect(xml, contains('markable'));
        expect(xml, contains('urn:xmpp:chat-markers:0'));
        expect(xml, isNot(contains('id=')));
      });

      test('generate received marker', () {
        final marker = const MarkerStanza(MarkerType.received, 'msg-123');
        final xml = marker.toXMLString();

        expect(xml, contains('received'));
        expect(xml, contains('id="msg-123"'));
      });

      test('generate displayed marker', () {
        final marker = const MarkerStanza(MarkerType.displayed, 'msg-456');
        final xml = marker.toXMLString();

        expect(xml, contains('displayed'));
        expect(xml, contains('id="msg-456"'));
      });

      test('generate acknowledged marker', () {
        final marker = const MarkerStanza(MarkerType.acknowledged, 'msg-789');
        final xml = marker.toXMLString();

        expect(xml, contains('acknowledged'));
        expect(xml, contains('id="msg-789"'));
      });

      test('parse markable marker', () {
        const xml = '<markable xmlns="urn:xmpp:chat-markers:0"/>';

        final marker = MarkerStanza.fromXML(parseXMLFromString(xml));
        expect(marker.type, equals(MarkerType.markable));
        expect(marker.messageId, isNull);
      });

      test('parse received marker', () {
        const xml = '<received xmlns="urn:xmpp:chat-markers:0" id="msg-abc"/>';

        final marker = MarkerStanza.fromXML(parseXMLFromString(xml));
        expect(marker.type, equals(MarkerType.received));
        expect(marker.messageId, equals('msg-abc'));
      });

      test('parse displayed marker', () {
        const xml = '<displayed xmlns="urn:xmpp:chat-markers:0" id="msg-def"/>';

        final marker = MarkerStanza.fromXML(parseXMLFromString(xml));
        expect(marker.type, equals(MarkerType.displayed));
        expect(marker.messageId, equals('msg-def'));
      });

      test('parse acknowledged marker', () {
        const xml = '<acknowledged xmlns="urn:xmpp:chat-markers:0" id="msg-ghi"/>';

        final marker = MarkerStanza.fromXML(parseXMLFromString(xml));
        expect(marker.type, equals(MarkerType.acknowledged));
        expect(marker.messageId, equals('msg-ghi'));
      });

      test('parse unknown marker defaults to markable', () {
        const xml = '<unknown xmlns="urn:xmpp:chat-markers:0"/>';

        final marker = MarkerStanza.fromXML(parseXMLFromString(xml));
        expect(marker.type, equals(MarkerType.markable));
      });
    });

    group('Marker roundtrip', () {
      test('markable roundtrip', () {
        final original = const MarkerStanza(MarkerType.markable);
        final xml = original.toXML();
        final parsed = MarkerStanza.fromXML(xml);

        expect(parsed.type, equals(original.type));
        expect(parsed.messageId, equals(original.messageId));
      });

      test('displayed roundtrip', () {
        final original = const MarkerStanza(MarkerType.displayed, 'roundtrip-id');
        final xml = original.toXML();
        final parsed = MarkerStanza.fromXML(xml);

        expect(parsed.type, equals(original.type));
        expect(parsed.messageId, equals(original.messageId));
      });
    });
  });
}
