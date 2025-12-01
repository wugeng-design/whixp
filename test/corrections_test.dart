import 'package:test/test.dart';

import 'package:whixp/src/plugins/corrections/corrections.dart';
import 'package:whixp/src/stanza/message.dart';

import 'test_base.dart';

void main() {
  group('Last Message Correction (XEP-0308) stanza test cases', () {
    group('CorrectionParser', () {
      test('extract correction ID', () {
        const xml = '<message>'
            '<body>Corrected text</body>'
            '<replace xmlns="urn:xmpp:message-correct:0" id="original-msg-123"/>'
            '</message>';

        final id = CorrectionParser.extractCorrectionId(parseXMLFromString(xml));
        expect(id, equals('original-msg-123'));
      });

      test('return null when no replace element', () {
        const xml = '<message><body>Normal message</body></message>';

        final id = CorrectionParser.extractCorrectionId(parseXMLFromString(xml));
        expect(id, isNull);
      });

      test('isCorrection returns true for correction', () {
        const xml = '<message>'
            '<replace xmlns="urn:xmpp:message-correct:0" id="msg-abc"/>'
            '</message>';

        expect(CorrectionParser.isCorrection(parseXMLFromString(xml)), isTrue);
      });

      test('isCorrection returns false for normal message', () {
        const xml = '<message><body>Hello</body></message>';

        expect(CorrectionParser.isCorrection(parseXMLFromString(xml)), isFalse);
      });
    });

    group('Corrections extension on Message', () {
      test('makeCorrection adds replace element', () {
        final message = Message(body: 'Fixed typo')
          ..makeCorrection('original-msg-id');
        final xml = message.toXMLString();

        expect(xml, contains('replace'));
        expect(xml, contains('urn:xmpp:message-correct:0'));
        expect(xml, contains('id="original-msg-id"'));
      });

      test('correction preserves message body', () {
        final message = Message(body: 'Corrected text')
          ..makeCorrection('msg-to-correct');

        expect(message.body, equals('Corrected text'));
      });
    });

    group('Roundtrip', () {
      test('correction roundtrip', () {
        final message = Message(body: 'Updated content')
          ..makeCorrection('test-msg-id');
        final xml = message.toXMLString();

        final correctionId = CorrectionParser.extractCorrectionId(
          parseXMLFromString(xml),
        );
        expect(correctionId, equals('test-msg-id'));
      });
    });
  });
}
