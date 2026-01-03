import 'package:test/test.dart';

import 'package:whixp/src/utils/src/validation.dart';

void main() {
  group('XmppValidation test cases', () {
    group('Stanza ID Validation', () {
      test('valid stanza IDs should pass', () {
        expect(XmppValidation.isValidStanzaId('msg-123'), isTrue);
        expect(XmppValidation.isValidStanzaId('abc_def'), isTrue);
        expect(XmppValidation.isValidStanzaId('a1b2c3'), isTrue);
        expect(XmppValidation.isValidStanzaId('id.with.dots'), isTrue);
      });

      test('empty stanza ID should fail', () {
        final result = XmppValidation.validateStanzaId('');
        expect(result.isValid, isFalse);
        expect(result.error, contains('empty'));
      });

      test('null stanza ID should fail', () {
        final result = XmppValidation.validateStanzaId(null);
        expect(result.isValid, isFalse);
        expect(result.error, contains('empty'));
      });

      test('stanza ID with whitespace should fail', () {
        final result = XmppValidation.validateStanzaId('msg 123');
        expect(result.isValid, isFalse);
        expect(result.error, contains('whitespace'));
      });

      test('stanza ID with tabs should fail', () {
        final result = XmppValidation.validateStanzaId('msg\t123');
        expect(result.isValid, isFalse);
        expect(result.error, contains('whitespace'));
      });

      test('very long stanza ID should fail', () {
        final longId = 'a' * 256;
        final result = XmppValidation.validateStanzaId(longId);
        expect(result.isValid, isFalse);
        expect(result.error, contains('too long'));
      });

      test('stanza ID with 255 chars should pass', () {
        final maxId = 'a' * 255;
        expect(XmppValidation.isValidStanzaId(maxId), isTrue);
      });

      test('stanza ID with XML unsafe chars should fail', () {
        expect(XmppValidation.isValidStanzaId('msg<123'), isFalse);
        expect(XmppValidation.isValidStanzaId('msg>123'), isFalse);
        expect(XmppValidation.isValidStanzaId('msg&123'), isFalse);
        expect(XmppValidation.isValidStanzaId('msg"123'), isFalse);
      });

      test('assertValidStanzaId should throw for invalid ID', () {
        expect(
          () => XmppValidation.assertValidStanzaId(''),
          throwsArgumentError,
        );
      });

      test('assertValidStanzaId should not throw for valid ID', () {
        expect(
          () => XmppValidation.assertValidStanzaId('valid-id'),
          returnsNormally,
        );
      });
    });

    group('JID Validation', () {
      test('valid JIDs should pass', () {
        expect(XmppValidation.isValidJid('user@example.com'), isTrue);
        expect(XmppValidation.isValidJid('user@example.com/resource'), isTrue);
        expect(XmppValidation.isValidJid('example.com'), isTrue);
        expect(XmppValidation.isValidJid('user@xmpp.org'), isTrue);
      });

      test('empty JID should fail', () {
        final result = XmppValidation.validateJid('');
        expect(result.isValid, isFalse);
        expect(result.error, contains('empty'));
      });

      test('null JID should fail', () {
        final result = XmppValidation.validateJid(null);
        expect(result.isValid, isFalse);
      });

      test('JID with spaces should fail', () {
        final result = XmppValidation.validateJid('user @example.com');
        expect(result.isValid, isFalse);
        expect(result.error, contains('Invalid JID'));
      });

      test('JID with angle brackets should fail', () {
        final result = XmppValidation.validateJid('user<script>@example.com');
        expect(result.isValid, isFalse);
      });

      test('very long JID should fail', () {
        final longJid = 'a' * 3072 + '@example.com';
        final result = XmppValidation.validateJid(longJid);
        expect(result.isValid, isFalse);
        expect(result.error, contains('too long'));
      });
    });

    group('Emoji Validation', () {
      test('common emojis should pass', () {
        expect(XmppValidation.isValidEmoji('👍'), isTrue);
        expect(XmppValidation.isValidEmoji('❤️'), isTrue);
        expect(XmppValidation.isValidEmoji('😂'), isTrue);
        expect(XmppValidation.isValidEmoji('🎉'), isTrue);
        expect(XmppValidation.isValidEmoji('🔥'), isTrue);
      });

      test('empty emoji should fail', () {
        final result = XmppValidation.validateEmoji('');
        expect(result.isValid, isFalse);
        expect(result.error, contains('empty'));
      });

      test('null emoji should fail', () {
        final result = XmppValidation.validateEmoji(null);
        expect(result.isValid, isFalse);
      });

      test('ASCII emoticons should pass', () {
        expect(XmppValidation.isValidEmoji(':)'), isTrue);
        expect(XmppValidation.isValidEmoji('<3'), isTrue);
        expect(XmppValidation.isValidEmoji(':D'), isTrue);
      });

      test('emoji sequences should pass', () {
        // Family emoji with ZWJ
        expect(XmppValidation.isValidEmoji('👨‍👩‍👧'), isTrue);
        // Flag emoji
        expect(XmppValidation.isValidEmoji('🇺🇸'), isTrue);
      });
    });

    group('XML Text Validation', () {
      test('normal text should pass', () {
        expect(XmppValidation.isValidXmlText('Hello, World!'), isTrue);
        expect(XmppValidation.isValidXmlText('Unicode: 你好'), isTrue);
        expect(XmppValidation.isValidXmlText('Emoji: 👍'), isTrue);
      });

      test('null text should pass', () {
        expect(XmppValidation.isValidXmlText(null), isTrue);
      });

      test('text with allowed control chars should pass', () {
        expect(XmppValidation.isValidXmlText('Line1\nLine2'), isTrue);
        expect(XmppValidation.isValidXmlText('Tab\there'), isTrue);
        expect(XmppValidation.isValidXmlText('Return\rhere'), isTrue);
      });

      test('text with null byte should fail', () {
        final result = XmppValidation.validateXmlText('null\x00here');
        expect(result.isValid, isFalse);
        expect(result.error, contains('control character'));
      });

      test('text with other control chars should fail', () {
        // Bell character (0x07)
        expect(XmppValidation.isValidXmlText('bell\x07here'), isFalse);
        // Form feed (0x0C)
        expect(XmppValidation.isValidXmlText('ff\x0Chere'), isFalse);
      });
    });

    group('Message ID Validation', () {
      test('should use same rules as stanza ID', () {
        expect(XmppValidation.isValidMessageId('msg-123'), isTrue);
        expect(XmppValidation.isValidMessageId(''), isFalse);
        expect(XmppValidation.isValidMessageId('has space'), isFalse);
      });
    });

    group('Namespace Validation', () {
      test('valid XMPP namespaces should pass', () {
        expect(XmppValidation.isValidNamespace('urn:xmpp:mds:displayed:0'), isTrue);
        expect(XmppValidation.isValidNamespace('urn:ietf:params:xml:ns:xmpp-sasl'), isTrue);
        expect(XmppValidation.isValidNamespace('http://jabber.org/protocol/muc'), isTrue);
        expect(XmppValidation.isValidNamespace('jabber:iq:roster'), isTrue);
      });

      test('empty namespace should fail', () {
        final result = XmppValidation.validateNamespace('');
        expect(result.isValid, isFalse);
        expect(result.error, contains('empty'));
      });

      test('null namespace should fail', () {
        final result = XmppValidation.validateNamespace(null);
        expect(result.isValid, isFalse);
      });

      test('namespace with spaces should fail', () {
        final result = XmppValidation.validateNamespace('urn:xmpp:mds displayed:0');
        expect(result.isValid, isFalse);
        expect(result.error, contains('spaces'));
      });

      test('custom namespace should pass', () {
        // Custom namespaces are allowed, just unusual
        expect(XmppValidation.isValidNamespace('custom:namespace'), isTrue);
      });
    });

    group('ValidationResult', () {
      test('valid result should have correct properties', () {
        const result = ValidationResult.valid();
        expect(result.isValid, isTrue);
        expect(result.error, isNull);
        expect(result.toString(), contains('valid'));
      });

      test('invalid result should have error message', () {
        const result = ValidationResult.invalid('Something went wrong');
        expect(result.isValid, isFalse);
        expect(result.error, equals('Something went wrong'));
        expect(result.toString(), contains('invalid'));
        expect(result.toString(), contains('Something went wrong'));
      });
    });
  });
}
