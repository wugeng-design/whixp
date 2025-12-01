import 'package:test/test.dart';

import 'package:whixp/src/plugins/oob/oob.dart';
import 'package:whixp/src/stanza/message.dart';

import 'test_base.dart';

void main() {
  group('Out of Band Data (XEP-0066) stanza test cases', () {
    group('OobData', () {
      test('create with url only', () {
        final oob = OobData(url: 'https://example.com/file.jpg');

        expect(oob.url, equals('https://example.com/file.jpg'));
        expect(oob.desc, isNull);
      });

      test('create with url and description', () {
        final oob = OobData(
          url: 'https://example.com/photo.jpg',
          desc: 'My vacation photo',
        );

        expect(oob.url, equals('https://example.com/photo.jpg'));
        expect(oob.desc, equals('My vacation photo'));
      });

      test('toString representation', () {
        final oob = OobData(url: 'https://example.com/file.jpg', desc: 'test');

        expect(oob.toString(), contains('url'));
        expect(oob.toString(), contains('desc'));
      });
    });

    group('OobParser', () {
      test('extract OOB from message', () {
        const xml = '<message>'
            '<body>https://example.com/image.png</body>'
            '<x xmlns="jabber:x:oob">'
            '<url>https://example.com/image.png</url>'
            '<desc>Screenshot</desc>'
            '</x>'
            '</message>';

        final oob = OobParser.extractOob(parseXMLFromString(xml));
        expect(oob, isNotNull);
        expect(oob!.url, equals('https://example.com/image.png'));
        expect(oob.desc, equals('Screenshot'));
      });

      test('extract OOB without description', () {
        const xml = '<message>'
            '<x xmlns="jabber:x:oob">'
            '<url>https://example.com/file.pdf</url>'
            '</x>'
            '</message>';

        final oob = OobParser.extractOob(parseXMLFromString(xml));
        expect(oob, isNotNull);
        expect(oob!.url, equals('https://example.com/file.pdf'));
        expect(oob.desc, isNull);
      });

      test('return null when no OOB element', () {
        const xml = '<message><body>Plain text</body></message>';

        final oob = OobParser.extractOob(parseXMLFromString(xml));
        expect(oob, isNull);
      });

      test('hasOob returns true when OOB present', () {
        const xml = '<message>'
            '<x xmlns="jabber:x:oob"><url>https://example.com/f.jpg</url></x>'
            '</message>';

        expect(OobParser.hasOob(parseXMLFromString(xml)), isTrue);
      });

      test('hasOob returns false when no OOB', () {
        const xml = '<message><body>Hello</body></message>';

        expect(OobParser.hasOob(parseXMLFromString(xml)), isFalse);
      });
    });

    group('Oob extension on Message', () {
      test('makeOob adds OOB element', () {
        final message = Message()..makeOob(url: 'https://example.com/img.jpg');
        final xml = message.toXMLString();

        expect(xml, contains('jabber:x:oob'));
        expect(xml, contains('https://example.com/img.jpg'));
      });

      test('makeOob with description', () {
        final message = Message()
          ..makeOob(url: 'https://example.com/doc.pdf', desc: 'Document');
        final xml = message.toXMLString();

        expect(xml, contains('Document'));
      });

      test('createMediaMessage creates complete message', () {
        final message = Oob.createMediaMessage(
          url: 'https://example.com/video.mp4',
          to: 'user@example.com',
          desc: 'Video message',
          fallbackBody: 'Check out this video',
        );

        expect(message.body, equals('Check out this video'));
        expect(message.to?.toString(), contains('user@example.com'));
        expect(message.toXMLString(), contains('jabber:x:oob'));
      });
    });
  });
}
