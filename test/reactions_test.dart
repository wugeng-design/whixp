import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import 'package:whixp/src/plugins/reactions/reactions.dart';
import 'package:whixp/src/stanza/stanza.dart';

import 'test_base.dart';

/// Helper to find child elements by local name.
Iterable<xml.XmlElement> findChildElements(xml.XmlElement parent, String name) {
  return parent.children.whereType<xml.XmlElement>().where(
        (e) => e.localName == name,
      );
}

/// Helper to get inner text from an element.
String getInnerText(xml.XmlElement element) {
  return element.children
      .whereType<xml.XmlText>()
      .map((t) => t.value)
      .join();
}

void main() {
  group('Message Reactions (XEP-0444) test cases', () {
    group('ReactionsStanza', () {
      test('should extend MessageStanza', () {
        final reactions = ReactionsStanza(id: 'msg-123', reactions: ['👍']);
        expect(reactions, isA<MessageStanza>());
      });

      test('should have correct tag property', () {
        final reactions = ReactionsStanza(id: 'msg-123', reactions: ['👍']);
        expect(reactions.tag, equals('{urn:xmpp:reactions:0}reactions'));
      });

      test('should generate correct XML with reactions', () {
        final reactions = ReactionsStanza(
          id: 'msg-123',
          reactions: ['👍', '❤️', '😂'],
        );
        final xml = reactions.toXML();

        expect(xml.localName, equals('reactions'));
        expect(xml.getAttribute('xmlns'), equals('urn:xmpp:reactions:0'));
        expect(xml.getAttribute('id'), equals('msg-123'));

        final reactionElements = findChildElements(xml, 'reaction').toList();
        expect(reactionElements.length, equals(3));
        expect(getInnerText(reactionElements[0]), equals('👍'));
        expect(getInnerText(reactionElements[1]), equals('❤️'));
        expect(getInnerText(reactionElements[2]), equals('😂'));
      });

      test('should generate empty reactions for removal', () {
        final reactions = ReactionsStanza.removeAll('msg-456');
        final xml = reactions.toXML();

        expect(xml.getAttribute('id'), equals('msg-456'));
        expect(findChildElements(xml, 'reaction'), isEmpty);
        expect(reactions.isRemoval, isTrue);
      });

      test('should parse from XML', () {
        const xmlString = '''
          <reactions id="msg-789" xmlns="urn:xmpp:reactions:0">
            <reaction>👍</reaction>
            <reaction>🎉</reaction>
          </reactions>
        ''';

        final element = parseXMLFromString(xmlString);
        final reactions = ReactionsStanza.fromXML(element);

        expect(reactions.id, equals('msg-789'));
        expect(reactions.reactions, equals(['👍', '🎉']));
        expect(reactions.count, equals(2));
      });

      test('hasReaction should check for specific emoji', () {
        final reactions = ReactionsStanza(
          id: 'msg-1',
          reactions: ['👍', '❤️'],
        );

        expect(reactions.hasReaction('👍'), isTrue);
        expect(reactions.hasReaction('❤️'), isTrue);
        expect(reactions.hasReaction('😂'), isFalse);
      });

      test('factory react should create with reactions', () {
        final reactions = ReactionsStanza.react(
          messageId: 'msg-2',
          emojis: ['🔥', '💯'],
        );

        expect(reactions.id, equals('msg-2'));
        expect(reactions.reactions, equals(['🔥', '💯']));
      });
    });

    group('Reaction', () {
      test('should create from string', () {
        const reaction = Reaction('👍');
        expect(reaction.emoji, equals('👍'));
      });

      test('should parse from XML', () {
        const xmlString = '<reaction>❤️</reaction>';
        final element = parseXMLFromString(xmlString);
        final reaction = Reaction.fromXML(element);

        expect(reaction.emoji, equals('❤️'));
      });

      test('should convert to XML', () {
        const reaction = Reaction('😂');
        final xml = reaction.toXML();

        expect(xml.localName, equals('reaction'));
        expect(getInnerText(xml), equals('😂'));
      });
    });

    group('ReactionsRestrictions', () {
      test('default restrictions should have no limits', () {
        const restrictions = ReactionsRestrictions.none;

        expect(restrictions.maxReactionsPerUser, isNull);
        expect(restrictions.allowedEmojis, isNull);
        expect(restrictions.isWithinLimit(100), isTrue);
        expect(restrictions.isEmojiAllowed('🎮'), isTrue);
      });

      test('should enforce max reactions limit', () {
        const restrictions = ReactionsRestrictions(
          maxReactionsPerUser: 5,
        );

        expect(restrictions.isWithinLimit(3), isTrue);
        expect(restrictions.isWithinLimit(5), isTrue);
        expect(restrictions.isWithinLimit(6), isFalse);
      });

      test('should enforce allowed emojis list', () {
        const restrictions = ReactionsRestrictions(
          allowedEmojis: ['👍', '👎', '❤️'],
        );

        expect(restrictions.isEmojiAllowed('👍'), isTrue);
        expect(restrictions.isEmojiAllowed('❤️'), isTrue);
        expect(restrictions.isEmojiAllowed('😂'), isFalse);
        expect(restrictions.isEmojiAllowed('🔥'), isFalse);
      });

      test('validate should return valid for compliant reactions', () {
        const restrictions = ReactionsRestrictions(
          maxReactionsPerUser: 3,
          allowedEmojis: ['👍', '👎', '❤️'],
        );

        final result = restrictions.validate(['👍', '❤️']);
        expect(result.isValid, isTrue);
        expect(result.violations, isEmpty);
      });

      test('validate should detect too many reactions', () {
        const restrictions = ReactionsRestrictions(
          maxReactionsPerUser: 2,
        );

        final result = restrictions.validate(['👍', '❤️', '😂']);
        expect(result.isValid, isFalse);
        expect(result.violations, contains(contains('Too many reactions')));
      });

      test('validate should detect disallowed emojis', () {
        const restrictions = ReactionsRestrictions(
          allowedEmojis: ['👍', '👎'],
        );

        final result = restrictions.validate(['👍', '🔥']);
        expect(result.isValid, isFalse);
        expect(result.violations, contains(contains('not allowed')));
      });

      test('validate should detect multiple violations', () {
        const restrictions = ReactionsRestrictions(
          maxReactionsPerUser: 2,
          allowedEmojis: ['👍', '👎'],
        );

        final result = restrictions.validate(['👍', '👎', '❤️', '🔥']);
        expect(result.isValid, isFalse);
        expect(result.violations.length, greaterThanOrEqualTo(2));
      });

      test('should parse from data form fields', () {
        final fields = {
          'max-reactions-per-user': '20',
        };

        final restrictions = ReactionsRestrictions.fromDataForm(fields);
        expect(restrictions.maxReactionsPerUser, equals(20));
      });

      test('should parse allowed emojis from comma-separated string', () {
        final fields = {
          'allowed-emojis': '👍, 👎, ❤️',
        };

        final restrictions = ReactionsRestrictions.fromDataForm(fields);
        expect(restrictions.allowedEmojis, equals(['👍', '👎', '❤️']));
      });

      test('should handle invalid max reactions value', () {
        final fields = {
          'max-reactions-per-user': 'invalid',
        };

        final restrictions = ReactionsRestrictions.fromDataForm(fields);
        expect(restrictions.maxReactionsPerUser, isNull);
      });
    });

    group('ReactionsValidationResult', () {
      test('valid result should have isValid true', () {
        const result = ReactionsValidationResult(isValid: true);
        expect(result.isValid, isTrue);
        expect(result.violations, isEmpty);
      });

      test('invalid result should have violations', () {
        const result = ReactionsValidationResult(
          isValid: false,
          violations: ['Error 1', 'Error 2'],
        );
        expect(result.isValid, isFalse);
        expect(result.violations.length, equals(2));
      });
    });

    group('ReactionsNamespace', () {
      test('should have correct namespace value', () {
        expect(
          ReactionsNamespace.reactions,
          equals('urn:xmpp:reactions:0'),
        );
      });
    });
  });
}
