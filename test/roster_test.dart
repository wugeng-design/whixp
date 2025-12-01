import 'package:test/test.dart';

import 'package:whixp/src/plugins/roster/roster.dart';
import 'package:whixp/src/stanza/iq.dart';

import 'test_base.dart';

void main() {
  group('Roster (XEP-0144) stanza test cases', () {
    group('RosterQuery', () {
      test('generate empty roster query', () {
        final iq = IQ()..payload = RosterQuery();

        check(
          iq,
          IQ.fromXML(iq.toXML()),
          '<iq><query xmlns="jabber:iq:roster"/></iq>',
        );
      });

      test('generate roster query with version', () {
        final iq = IQ()..payload = RosterQuery(ver: 'ver123');

        expect(iq.toXMLString(), contains('ver="ver123"'));
      });

      test('parse roster response with items', () {
        const xml = '<query xmlns="jabber:iq:roster">'
            '<item jid="contact1@example.com" name="Contact 1" subscription="both">'
            '<group>Friends</group>'
            '<group>Work</group>'
            '</item>'
            '<item jid="contact2@example.com" subscription="to"/>'
            '</query>';

        final query = RosterQuery.fromXML(parseXMLFromString(xml));
        expect(query.items.length, equals(2));
        expect(query.items[0].jid, equals('contact1@example.com'));
        expect(query.items[0].name, equals('Contact 1'));
        expect(query.items[0].subscription, equals('both'));
        expect(query.items[0].groups, contains('Friends'));
        expect(query.items[0].groups, contains('Work'));
        expect(query.items[1].jid, equals('contact2@example.com'));
        expect(query.items[1].subscription, equals('to'));
      });

      test('parse roster with version', () {
        const xml = '<query xmlns="jabber:iq:roster" ver="abc123">'
            '<item jid="user@example.com" subscription="from"/>'
            '</query>';

        final query = RosterQuery.fromXML(parseXMLFromString(xml));
        expect(query.ver, equals('abc123'));
      });
    });

    group('RosterItem', () {
      test('parse all subscription types', () {
        const subscriptions = ['none', 'to', 'from', 'both', 'remove'];

        for (final sub in subscriptions) {
          final xml = '<item jid="user@example.com" subscription="$sub"/>';
          final item = RosterItem.fromXML(parseXMLFromString(xml));
          expect(item.subscription, equals(sub));
        }
      });

      test('parse pending subscription request', () {
        const xml = '<item jid="pending@example.com" subscription="none" ask="subscribe"/>';

        final item = RosterItem.fromXML(parseXMLFromString(xml));
        expect(item.jid, equals('pending@example.com'));
        expect(item.subscription, equals('none'));
        expect(item.ask, equals('subscribe'));
      });

      test('parse item with display name', () {
        const xml = '<item jid="user@example.com" name="John Doe" subscription="both"/>';

        final item = RosterItem.fromXML(parseXMLFromString(xml));
        expect(item.name, equals('John Doe'));
      });

      test('parse item with multiple groups', () {
        const xml = '<item jid="user@example.com" subscription="both">'
            '<group>Family</group>'
            '<group>Close Friends</group>'
            '<group>Colleagues</group>'
            '</item>';

        final item = RosterItem.fromXML(parseXMLFromString(xml));
        expect(item.groups.length, equals(3));
        expect(item.groups, containsAll(['Family', 'Close Friends', 'Colleagues']));
      });

      test('toString representation', () {
        final item = RosterItem(
          jid: 'test@example.com',
          name: 'Test User',
          subscription: 'both',
          groups: ['Friends'],
        );

        expect(item.toString(), contains('test@example.com'));
        expect(item.toString(), contains('Test User'));
        expect(item.toString(), contains('both'));
      });
    });

    group('Roster operations', () {
      test('add contact to roster', () {
        final query = RosterQuery();
        query.items.add(RosterItem(
          jid: 'newcontact@example.com',
          name: 'New Contact',
          groups: ['Friends'],
        ));
        final iq = IQ()..payload = query;

        expect(iq.toXMLString(), contains('newcontact@example.com'));
        expect(iq.toXMLString(), contains('New Contact'));
        expect(iq.toXMLString(), contains('Friends'));
      });

      test('remove contact from roster', () {
        final query = RosterQuery();
        query.items.add(RosterItem(
          jid: 'removed@example.com',
          subscription: 'remove',
        ));
        final iq = IQ()..payload = query;

        expect(iq.toXMLString(), contains('subscription="remove"'));
      });
    });
  });
}
