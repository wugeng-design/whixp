import 'package:test/test.dart';

import 'package:whixp/src/plugins/chatstates/chatstates.dart';
import 'package:whixp/src/stanza/message.dart';

import 'test_base.dart';

void main() {
  group('Chat State Notifications (XEP-0085) stanza test cases', () {
    group('ChatStateType', () {
      test('all chat state types exist', () {
        expect(ChatStateType.active.name, equals('active'));
        expect(ChatStateType.composing.name, equals('composing'));
        expect(ChatStateType.paused.name, equals('paused'));
        expect(ChatStateType.inactive.name, equals('inactive'));
        expect(ChatStateType.gone.name, equals('gone'));
      });
    });

    group('ChatStateParser', () {
      test('extract active state', () {
        const xml = '<message>'
            '<active xmlns="http://jabber.org/protocol/chatstates"/>'
            '</message>';

        final state = ChatStateParser.extractChatState(parseXMLFromString(xml));
        expect(state, equals(ChatStateType.active));
      });

      test('extract composing state', () {
        const xml = '<message>'
            '<composing xmlns="http://jabber.org/protocol/chatstates"/>'
            '</message>';

        final state = ChatStateParser.extractChatState(parseXMLFromString(xml));
        expect(state, equals(ChatStateType.composing));
      });

      test('extract paused state', () {
        const xml = '<message>'
            '<paused xmlns="http://jabber.org/protocol/chatstates"/>'
            '</message>';

        final state = ChatStateParser.extractChatState(parseXMLFromString(xml));
        expect(state, equals(ChatStateType.paused));
      });

      test('extract inactive state', () {
        const xml = '<message>'
            '<inactive xmlns="http://jabber.org/protocol/chatstates"/>'
            '</message>';

        final state = ChatStateParser.extractChatState(parseXMLFromString(xml));
        expect(state, equals(ChatStateType.inactive));
      });

      test('extract gone state', () {
        const xml = '<message>'
            '<gone xmlns="http://jabber.org/protocol/chatstates"/>'
            '</message>';

        final state = ChatStateParser.extractChatState(parseXMLFromString(xml));
        expect(state, equals(ChatStateType.gone));
      });

      test('return null when no chat state', () {
        const xml = '<message><body>Hello</body></message>';

        final state = ChatStateParser.extractChatState(parseXMLFromString(xml));
        expect(state, isNull);
      });

      test('hasChatState returns true when state present', () {
        const xml = '<message>'
            '<composing xmlns="http://jabber.org/protocol/chatstates"/>'
            '</message>';

        expect(ChatStateParser.hasChatState(parseXMLFromString(xml)), isTrue);
      });

      test('hasChatState returns false when no state', () {
        const xml = '<message><body>Hello</body></message>';

        expect(ChatStateParser.hasChatState(parseXMLFromString(xml)), isFalse);
      });
    });

    group('ChatStates extension on Message', () {
      test('makeChatState adds state element', () {
        final message = Message()..makeChatState(ChatStateType.composing);
        final xml = message.toXMLString();

        expect(xml, contains('composing'));
        expect(xml, contains('http://jabber.org/protocol/chatstates'));
      });

      test('makeActive convenience', () {
        final message = Message()..makeActive;
        final xml = message.toXMLString();

        expect(xml, contains('active'));
      });

      test('makeComposing convenience', () {
        final message = Message()..makeComposing;
        final xml = message.toXMLString();

        expect(xml, contains('composing'));
      });

      test('makePaused convenience', () {
        final message = Message()..makePaused;
        final xml = message.toXMLString();

        expect(xml, contains('paused'));
      });

      test('makeInactive convenience', () {
        final message = Message()..makeInactive;
        final xml = message.toXMLString();

        expect(xml, contains('inactive'));
      });

      test('makeGone convenience', () {
        final message = Message()..makeGone;
        final xml = message.toXMLString();

        expect(xml, contains('gone'));
      });
    });
  });
}
