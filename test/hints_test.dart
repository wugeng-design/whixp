import 'package:test/test.dart';

import 'package:whixp/src/plugins/hints/hints.dart';
import 'package:whixp/src/stanza/message.dart';

import 'test_base.dart';

void main() {
  group('Message Processing Hints (XEP-0334) stanza test cases', () {
    group('HintType enum', () {
      test('all hint types exist', () {
        expect(HintType.noStore.name, equals('noStore'));
        expect(HintType.noPermanentStore.name, equals('noPermanentStore'));
        expect(HintType.noCopy.name, equals('noCopy'));
        expect(HintType.store.name, equals('store'));
      });
    });

    group('Hints extension on Message', () {
      test('addNoStore adds no-store element', () {
        final message = Message(body: 'typing...')..addNoStore;
        final xml = message.toXMLString();

        expect(xml, contains('no-store'));
        expect(xml, contains('urn:xmpp:hints'));
      });

      test('addNoPermanentStore adds no-permanent-store element', () {
        final message = Message(body: 'temp message')..addNoPermanentStore;
        final xml = message.toXMLString();

        expect(xml, contains('no-permanent-store'));
        expect(xml, contains('urn:xmpp:hints'));
      });

      test('addNoCopy adds no-copy element', () {
        final message = Message(body: 'private')..addNoCopy;
        final xml = message.toXMLString();

        expect(xml, contains('no-copy'));
        expect(xml, contains('urn:xmpp:hints'));
      });

      test('addStore adds store element', () {
        final message = Message(body: 'Important!')..addStore;
        final xml = message.toXMLString();

        expect(xml, contains('store'));
        expect(xml, contains('urn:xmpp:hints'));
      });

      test('addHint with specific type', () {
        final message = Message(body: 'test')..addHint(HintType.noStore);
        final xml = message.toXMLString();

        expect(xml, contains('no-store'));
      });

      test('multiple hints can be added', () {
        final message = Message(body: 'test')
          ..addNoStore
          ..addNoCopy;
        final xml = message.toXMLString();

        expect(xml, contains('no-store'));
        expect(xml, contains('no-copy'));
      });
    });

    group('HintParser', () {
      test('extract no-store hint', () {
        const xml = '<message>'
            '<body>typing...</body>'
            '<no-store xmlns="urn:xmpp:hints"/>'
            '</message>';

        final hints = HintParser.extractHints(parseXMLFromString(xml));
        expect(hints, contains(HintType.noStore));
        expect(hints.length, equals(1));
      });

      test('extract multiple hints', () {
        const xml = '<message>'
            '<body>test</body>'
            '<no-store xmlns="urn:xmpp:hints"/>'
            '<no-copy xmlns="urn:xmpp:hints"/>'
            '</message>';

        final hints = HintParser.extractHints(parseXMLFromString(xml));
        expect(hints, contains(HintType.noStore));
        expect(hints, contains(HintType.noCopy));
        expect(hints.length, equals(2));
      });

      test('extract store hint', () {
        const xml = '<message>'
            '<body>Important!</body>'
            '<store xmlns="urn:xmpp:hints"/>'
            '</message>';

        final hints = HintParser.extractHints(parseXMLFromString(xml));
        expect(hints, contains(HintType.store));
      });

      test('return empty list when no hints', () {
        const xml = '<message><body>Normal message</body></message>';

        final hints = HintParser.extractHints(parseXMLFromString(xml));
        expect(hints, isEmpty);
      });

      test('hasHint returns true for present hint', () {
        const xml = '<message>'
            '<no-store xmlns="urn:xmpp:hints"/>'
            '</message>';

        expect(
          HintParser.hasHint(parseXMLFromString(xml), HintType.noStore),
          isTrue,
        );
      });

      test('hasHint returns false for absent hint', () {
        const xml = '<message>'
            '<no-store xmlns="urn:xmpp:hints"/>'
            '</message>';

        expect(
          HintParser.hasHint(parseXMLFromString(xml), HintType.store),
          isFalse,
        );
      });

      test('hasHint returns false for message without hints', () {
        const xml = '<message><body>Hello</body></message>';

        expect(
          HintParser.hasHint(parseXMLFromString(xml), HintType.noStore),
          isFalse,
        );
      });
    });

    group('Roundtrip', () {
      test('noStore hint roundtrip', () {
        final message = Message(body: 'test')..addNoStore;
        final xml = message.toXMLString();

        final hints = HintParser.extractHints(parseXMLFromString(xml));
        expect(hints, contains(HintType.noStore));
      });

      test('store hint roundtrip', () {
        final message = Message(body: 'test')..addStore;
        final xml = message.toXMLString();

        final hints = HintParser.extractHints(parseXMLFromString(xml));
        expect(hints, contains(HintType.store));
      });

      test('multiple hints roundtrip', () {
        final message = Message(body: 'test')
          ..addNoStore
          ..addNoCopy
          ..addNoPermanentStore;
        final xml = message.toXMLString();

        final hints = HintParser.extractHints(parseXMLFromString(xml));
        expect(hints.length, equals(3));
        expect(hints, contains(HintType.noStore));
        expect(hints, contains(HintType.noCopy));
        expect(hints, contains(HintType.noPermanentStore));
      });
    });
  });
}
