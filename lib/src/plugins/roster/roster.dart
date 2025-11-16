import 'package:whixp/src/_static.dart';
import 'package:whixp/src/exception.dart';
import 'package:whixp/src/stanza/stanza.dart';

import 'package:xml/xml.dart' as xml;

/// Roster namespace
const String rosterNamespace = 'jabber:iq:roster';

/// Represents a roster item (contact) in XMPP.
class RosterItem {
  RosterItem({
    required this.jid,
    this.name,
    this.subscription,
    this.ask,
    this.groups = const [],
  });

  /// JID of the contact
  final String jid;

  /// Display name of the contact
  final String? name;

  /// Subscription state: none, to, from, both, remove
  final String? subscription;

  /// Pending subscription request: subscribe
  final String? ask;

  /// Groups the contact belongs to
  final List<String> groups;

  /// Creates a roster item from an XML element.
  factory RosterItem.fromXML(xml.XmlElement node) {
    String jid = '';
    String? name;
    String? subscription;
    String? ask;
    final groups = <String>[];

    for (final attribute in node.attributes) {
      switch (attribute.localName) {
        case 'jid':
          jid = attribute.value;
        case 'name':
          name = attribute.value;
        case 'subscription':
          subscription = attribute.value;
        case 'ask':
          ask = attribute.value;
      }
    }

    for (final child in node.children) {
      if (child is xml.XmlElement && child.localName == 'group') {
        groups.add(child.innerText);
      }
    }

    return RosterItem(
      jid: jid,
      name: name,
      subscription: subscription,
      ask: ask,
      groups: groups,
    );
  }

  @override
  String toString() =>
      'RosterItem(jid: $jid, name: $name, subscription: $subscription, groups: $groups)';
}

/// Represents an XMPP roster query stanza (XEP-0144: Roster Item Exchange).
///
/// Roster queries are used for managing the user's contact list.
class RosterQuery extends IQStanza {
  static const String _name = 'query';

  /// Constructs a roster query.
  RosterQuery({this.ver});

  /// Roster version (for roster versioning support)
  final String? ver;

  /// List of roster items
  final items = <RosterItem>[];

  /// Constructs a roster query from an XML element node.
  ///
  /// Throws [WhixpInternalException] if the provided XML node is invalid.
  factory RosterQuery.fromXML(xml.XmlElement node) {
    if (node.localName != _name) {
      throw WhixpInternalException.invalidNode(node.localName, _name);
    }

    String? ver;
    for (final attribute in node.attributes) {
      if (attribute.localName == 'ver') {
        ver = attribute.value;
      }
    }

    final query = RosterQuery(ver: ver);

    for (final child in node.children) {
      if (child is xml.XmlElement && child.localName == 'item') {
        query.items.add(RosterItem.fromXML(child));
      }
    }

    return query;
  }

  @override
  String get tag => rosterQueryTag;

  @override
  String get namespace => rosterNamespace;

  @override
  String get name => _name;

  @override
  xml.XmlElement toXML() {
    final builder = xml.XmlBuilder();
    builder.element(
      'query',
      namespace: rosterNamespace,
      namespaces: {rosterNamespace: null}, // 声明命名空间
      nest: () {
        if (ver case final v?) {
          builder.attribute('ver', v);
        }
        for (final item in items) {
          builder.element('item', nest: () {
            builder.attribute('jid', item.jid);
            if (item.name case final n?) {
              builder.attribute('name', n);
            }
            if (item.subscription case final s?) {
              builder.attribute('subscription', s);
            }
            if (item.ask case final a?) {
              builder.attribute('ask', a);
            }
            for (final group in item.groups) {
              builder.element('group', nest: group);
            }
          });
        }
      },
    );
    return builder.buildDocument().rootElement;
  }

  @override
  String toString() => 'RosterQuery(ver: $ver, items: $items)';
}
