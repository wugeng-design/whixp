import 'package:test/test.dart';
import 'package:xml/xml.dart' as xml;

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/plugins/mds/mds.dart';
import 'package:whixp/src/stanza/stanza.dart';

import 'test_base.dart';

/// Helper to find child elements by local name.
Iterable<xml.XmlElement> findChildElements(xml.XmlElement parent, String name) {
  return parent.children.whereType<xml.XmlElement>().where(
        (e) => e.localName == name,
      );
}

void main() {
  group('Message Displayed Synchronization (XEP-0490) test cases', () {
    group('MdsDisplayed', () {
      test('should extend MessageStanza', () {
        final displayed = MdsDisplayed(stanzaId: 'msg-123');
        expect(displayed, isA<MessageStanza>());
      });

      test('should have correct tag property', () {
        final displayed = MdsDisplayed(stanzaId: 'msg-123');
        expect(displayed.tag, equals('{urn:xmpp:mds:displayed:0}displayed'));
      });

      test('should generate correct XML', () {
        final displayed = MdsDisplayed(
          stanzaId: 'msg-123',
          by: JabberID('server@example.com'),
        );
        final xml = displayed.toXML();

        expect(xml.localName, equals('displayed'));
        expect(xml.getAttribute('xmlns'), equals('urn:xmpp:mds:displayed:0'));

        final stanzaIdElement = findChildElements(xml, 'stanza-id').first;
        expect(stanzaIdElement.getAttribute('id'), equals('msg-123'));
        expect(
          stanzaIdElement.getAttribute('by'),
          equals('server@example.com'),
        );
      });

      test('should parse from XML', () {
        const xmlString = '''
          <displayed xmlns="urn:xmpp:mds:displayed:0">
            <stanza-id xmlns="urn:xmpp:sid:0" id="abc-456" by="example.com"/>
          </displayed>
        ''';

        final element = parseXMLFromString(xmlString);
        final displayed = MdsDisplayed.fromXML(element);

        expect(displayed.stanzaId, equals('abc-456'));
        expect(displayed.by?.toString(), equals('example.com'));
      });

      test('should handle missing by attribute', () {
        const xmlString = '''
          <displayed xmlns="urn:xmpp:mds:displayed:0">
            <stanza-id xmlns="urn:xmpp:sid:0" id="msg-789"/>
          </displayed>
        ''';

        final element = parseXMLFromString(xmlString);
        final displayed = MdsDisplayed.fromXML(element);

        expect(displayed.stanzaId, equals('msg-789'));
        expect(displayed.by, isNull);
      });
    });

    group('MdsChatItem', () {
      test('should generate correct XML', () {
        final chatItem = MdsChatItem(
          chatJid: JabberID('juliet@example.com'),
          displayed: MdsDisplayed(stanzaId: 'msg-1'),
        );
        final xml = chatItem.toXML();

        expect(xml.localName, equals('chat'));
        expect(xml.getAttribute('jid'), equals('juliet@example.com'));
      });

      test('should parse from XML', () {
        const xmlString = '''
          <chat jid="romeo@example.com">
            <displayed xmlns="urn:xmpp:mds:displayed:0">
              <stanza-id xmlns="urn:xmpp:sid:0" id="msg-100"/>
            </displayed>
          </chat>
        ''';

        final element = parseXMLFromString(xmlString);
        final chatItem = MdsChatItem.fromXML(element);

        expect(chatItem.chatJid.toString(), equals('romeo@example.com'));
        expect(chatItem.displayed.stanzaId, equals('msg-100'));
      });
    });

    group('MdsNamespace', () {
      test('should have correct namespace values', () {
        expect(
          MdsNamespace.displayed,
          equals('urn:xmpp:mds:displayed:0'),
        );
        expect(
          MdsNamespace.serverAssist,
          equals('urn:xmpp:mds:server-assist:0'),
        );
        expect(
          MdsNamespace.pubsubNode,
          equals('urn:xmpp:mds:displayed:0'),
        );
      });
    });

    group('MdsHelper', () {
      test('should return correct node name', () {
        expect(MdsHelper.nodeName, equals('urn:xmpp:mds:displayed:0'));
      });

      test('should create item ID from JID', () {
        final jid = JabberID('user@example.com/resource');
        expect(MdsHelper.itemIdForChat(jid), equals('user@example.com'));
      });
    });

    group('MDS Server-Assist', () {
      test('MdsServerAssistEnable should generate correct XML', () {
        const enable = MdsServerAssistEnable();
        final xml = enable.toXML();

        expect(xml.localName, equals('enable'));
        expect(
          xml.getAttribute('xmlns'),
          equals('urn:xmpp:mds:server-assist:0'),
        );
      });

      test('MdsServerAssistEnabled should generate correct XML', () {
        const enabled = MdsServerAssistEnabled();
        final xml = enabled.toXML();

        expect(xml.localName, equals('enabled'));
        expect(
          xml.getAttribute('xmlns'),
          equals('urn:xmpp:mds:server-assist:0'),
        );
      });

      test('MdsServerAssistHelper.isSupported should detect feature', () {
        final features = [
          'urn:xmpp:mds:displayed:0',
          'urn:xmpp:mds:server-assist:0',
        ];
        expect(MdsServerAssistHelper.isSupported(features), isTrue);

        final noServerAssist = ['urn:xmpp:mds:displayed:0'];
        expect(MdsServerAssistHelper.isSupported(noServerAssist), isFalse);
      });

      test('MdsServerAssistHelper.createBind2InlineRequest', () {
        final request = MdsServerAssistHelper.createBind2InlineRequest();
        expect(request.localName, equals('enable'));
        expect(
          request.getAttribute('xmlns'),
          equals('urn:xmpp:mds:server-assist:0'),
        );
      });

      test('MdsServerAssistDisplayed should extend MdsDisplayed', () {
        final displayed = MdsServerAssistDisplayed(
          stanzaId: 'msg-123',
          by: JabberID('example.com'),
        );

        expect(displayed, isA<MdsDisplayed>());
        expect(displayed.stanzaId, equals('msg-123'));
      });
    });
  });
}
