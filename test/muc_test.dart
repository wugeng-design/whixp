import 'package:test/test.dart';

import 'package:whixp/src/plugins/plugins.dart';

import 'test_base.dart';

void main() {
  group('MUC (XEP-0045) stanza test cases', () {
    group('MucUserX', () {
      test('parse presence with affiliation and role', () {
        const xml = '<x xmlns="http://jabber.org/protocol/muc#user">'
            '<item affiliation="member" role="participant" jid="user@example.com/resource"/>'
            '<status code="110"/>'
            '</x>';

        final muc = MucUserX.fromXML(parseXMLFromString(xml));
        expect(muc.affiliation, equals(MucAffiliation.member));
        expect(muc.role, equals(MucRole.participant));
        expect(muc.realJid, equals('user@example.com/resource'));
        expect(muc.isSelfPresence, isTrue);
      });

      test('parse room creation status', () {
        const xml = '<x xmlns="http://jabber.org/protocol/muc#user">'
            '<item affiliation="owner" role="moderator"/>'
            '<status code="110"/>'
            '<status code="201"/>'
            '</x>';

        final muc = MucUserX.fromXML(parseXMLFromString(xml));
        expect(muc.isRoomCreated, isTrue);
        expect(muc.affiliation, equals(MucAffiliation.owner));
        expect(muc.role, equals(MucRole.moderator));
      });

      test('parse kick notification', () {
        const xml = '<x xmlns="http://jabber.org/protocol/muc#user">'
            '<item affiliation="none" role="none">'
            '<reason>Disruptive behavior</reason>'
            '</item>'
            '<status code="307"/>'
            '</x>';

        final muc = MucUserX.fromXML(parseXMLFromString(xml));
        expect(muc.isKicked, isTrue);
        expect(muc.items.first.reason, equals('Disruptive behavior'));
      });

      test('parse ban notification', () {
        const xml = '<x xmlns="http://jabber.org/protocol/muc#user">'
            '<item affiliation="outcast" role="none"/>'
            '<status code="301"/>'
            '</x>';

        final muc = MucUserX.fromXML(parseXMLFromString(xml));
        expect(muc.isBanned, isTrue);
        expect(muc.affiliation, equals(MucAffiliation.outcast));
      });

      test('generate join presence with password', () {
        final muc = MucUserX(password: 'secret123');
        final xml = muc.toXMLString();

        expect(xml, contains('http://jabber.org/protocol/muc#user'));
        expect(xml, contains('<password>secret123</password>'));
      });

      test('parse and generate invitation', () {
        const xml = '<x xmlns="http://jabber.org/protocol/muc#user">'
            '<invite to="friend@example.com">'
            '<reason>Join our chat!</reason>'
            '</invite>'
            '</x>';

        final muc = MucUserX.fromXML(parseXMLFromString(xml));
        expect(muc.invite, isNotNull);
        expect(muc.invite!.to, equals('friend@example.com'));
        expect(muc.invite!.reason, equals('Join our chat!'));
      });

      test('parse decline', () {
        const xml = '<x xmlns="http://jabber.org/protocol/muc#user">'
            '<decline to="inviter@example.com">'
            '<reason>Sorry, busy right now</reason>'
            '</decline>'
            '</x>';

        final muc = MucUserX.fromXML(parseXMLFromString(xml));
        expect(muc.decline, isNotNull);
        expect(muc.decline!.to, equals('inviter@example.com'));
        expect(muc.decline!.reason, equals('Sorry, busy right now'));
      });

      test('parse room destruction', () {
        const xml = '<x xmlns="http://jabber.org/protocol/muc#user">'
            '<destroy jid="newroom@conference.example.com">'
            '<reason>Room is being moved</reason>'
            '</destroy>'
            '</x>';

        final muc = MucUserX.fromXML(parseXMLFromString(xml));
        expect(muc.destroy, isNotNull);
        expect(muc.destroy!.jid, equals('newroom@conference.example.com'));
        expect(muc.destroy!.reason, equals('Room is being moved'));
      });
    });

    group('MucX (basic join)', () {
      test('generate simple join presence', () {
        final muc = MucX();
        final xml = muc.toXMLString();

        expect(xml, contains('http://jabber.org/protocol/muc'));
        expect(xml, isNot(contains('muc#user')));
      });

      test('generate join with password', () {
        final muc = MucX(password: 'roompass');
        final xml = muc.toXMLString();

        expect(xml, contains('<password>roompass</password>'));
      });

      test('generate join with history request', () {
        final muc = MucX(
          history: MucHistory(maxStanzas: 50, seconds: 3600),
        );
        final xml = muc.toXMLString();

        expect(xml, contains('history'));
        expect(xml, contains('maxstanzas="50"'));
        expect(xml, contains('seconds="3600"'));
      });

      test('parse join with history', () {
        const xml = '<x xmlns="http://jabber.org/protocol/muc">'
            '<history maxstanzas="100" since="2024-01-01T00:00:00Z"/>'
            '</x>';

        final muc = MucX.fromXML(parseXMLFromString(xml));
        expect(muc.history, isNotNull);
        expect(muc.history!.maxStanzas, equals(100));
        expect(muc.history!.since, isNotNull);
      });
    });

    group('MucItem', () {
      test('parse all attributes', () {
        const xml = '<item affiliation="admin" role="moderator" '
            'jid="user@example.com" nick="Admin"/>';

        final item = MucItem.fromXML(parseXMLFromString(xml));
        expect(item.affiliation, equals(MucAffiliation.admin));
        expect(item.role, equals(MucRole.moderator));
        expect(item.jid, equals('user@example.com'));
        expect(item.nick, equals('Admin'));
      });

      test('generate attributes map', () {
        final item = MucItem(
          affiliation: MucAffiliation.member,
          role: MucRole.participant,
          nick: 'TestUser',
        );
        final attrs = item.toAttributes();

        expect(attrs['affiliation'], equals('member'));
        expect(attrs['role'], equals('participant'));
        expect(attrs['nick'], equals('TestUser'));
      });
    });

    group('MucHistory', () {
      test('parse all history options', () {
        const xml = '<history maxchars="1000" maxstanzas="50" '
            'seconds="3600" since="2024-06-01T12:00:00Z"/>';

        final history = MucHistory.fromXML(parseXMLFromString(xml));
        expect(history.maxChars, equals(1000));
        expect(history.maxStanzas, equals(50));
        expect(history.seconds, equals(3600));
        expect(history.since, isNotNull);
      });

      test('generate attributes', () {
        final history = MucHistory(
          maxStanzas: 25,
          since: DateTime.utc(2024, 1, 1),
        );
        final attrs = history.toAttributes();

        expect(attrs['maxstanzas'], equals('25'));
        expect(attrs['since'], contains('2024-01-01'));
      });
    });

    group('MucAffiliation', () {
      test('parse all affiliation types', () {
        expect(MucAffiliation.fromString('owner'), equals(MucAffiliation.owner));
        expect(MucAffiliation.fromString('admin'), equals(MucAffiliation.admin));
        expect(MucAffiliation.fromString('member'), equals(MucAffiliation.member));
        expect(MucAffiliation.fromString('outcast'), equals(MucAffiliation.outcast));
        expect(MucAffiliation.fromString('none'), equals(MucAffiliation.none));
      });

      test('affiliation values', () {
        expect(MucAffiliation.owner.value, equals('owner'));
        expect(MucAffiliation.admin.value, equals('admin'));
      });
    });

    group('MucRole', () {
      test('parse all role types', () {
        expect(MucRole.fromString('moderator'), equals(MucRole.moderator));
        expect(MucRole.fromString('participant'), equals(MucRole.participant));
        expect(MucRole.fromString('visitor'), equals(MucRole.visitor));
        expect(MucRole.fromString('none'), equals(MucRole.none));
      });

      test('role values', () {
        expect(MucRole.moderator.value, equals('moderator'));
        expect(MucRole.participant.value, equals('participant'));
      });
    });
  });
}
