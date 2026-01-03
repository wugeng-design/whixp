/// Blocking Command Plugin (XEP-0191)
///
/// Provides support for blocking and unblocking XMPP entities.
///
/// Example usage:
/// ```dart
/// // Query block list
/// final iq = IQ(type: iqTypeGet, generateID: true);
/// iq.payload = const BlocklistQuery();
/// final result = await iq.send();
///
/// // Block a user
/// final blockIq = IQ(type: iqTypeSet, generateID: true);
/// blockIq.payload = Block(jids: [JabberID('user@example.com')]);
/// await blockIq.send();
///
/// // Unblock a user
/// final unblockIq = IQ(type: iqTypeSet, generateID: true);
/// unblockIq.payload = Unblock(jids: [JabberID('user@example.com')]);
/// await unblockIq.send();
/// ```
///
/// See: https://xmpp.org/extensions/xep-0191.html
library;

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

/// Namespace for XEP-0191 Blocking Command
class BlockingNamespace {
  /// Main blocking namespace
  static const String blocking = 'urn:xmpp:blocking';

  /// Blocking errors namespace
  static const String errors = 'urn:xmpp:blocking:errors';
}

/// Represents a blocklist query.
///
/// Used to retrieve the current list of blocked JIDs.
///
/// Example XML:
/// ```xml
/// <blocklist xmlns='urn:xmpp:blocking'/>
/// ```
class BlocklistQuery extends IQStanza {
  /// Constructs a [BlocklistQuery].
  const BlocklistQuery();

  @override
  String get namespace => BlockingNamespace.blocking;

  @override
  String get tag => '{${BlockingNamespace.blocking}}blocklist';

  @override
  xml.XmlElement toXML() {
    return WhixpUtils.xmlElement(
      'blocklist',
      namespace: BlockingNamespace.blocking,
    );
  }

  @override
  String get name => 'blocklist';
}

/// Represents a blocklist response containing blocked JIDs.
///
/// Example XML:
/// ```xml
/// <blocklist xmlns='urn:xmpp:blocking'>
///   <item jid='user1@example.com'/>
///   <item jid='user2@example.com'/>
/// </blocklist>
/// ```
class Blocklist extends IQStanza {
  /// Constructs a [Blocklist].
  Blocklist({this.items = const []});

  /// List of blocked JIDs.
  final List<JabberID> items;

  /// Constructs a [Blocklist] from XML.
  factory Blocklist.fromXML(xml.XmlElement node) {
    final items = <JabberID>[];

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'item') {
        final jid = child.getAttribute('jid');
        if (jid != null && jid.isNotEmpty) {
          items.add(JabberID(jid));
        }
      }
    }

    return Blocklist(items: items);
  }

  @override
  String get namespace => BlockingNamespace.blocking;

  @override
  String get tag => '{${BlockingNamespace.blocking}}blocklist';

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      'blocklist',
      namespace: BlockingNamespace.blocking,
    );

    for (final jid in items) {
      final item = xml.XmlElement(xml.XmlName('item'));
      item.setAttribute('jid', jid.toString());
      element.children.add(item);
    }

    return element;
  }

  @override
  String get name => 'blocklist';

  /// Returns true if the blocklist contains the specified JID.
  bool contains(JabberID jid) {
    return items.any((item) => item.bare == jid.bare);
  }

  /// Returns the number of blocked JIDs.
  int get count => items.length;

  /// Returns true if the blocklist is empty.
  bool get isEmpty => items.isEmpty;

  @override
  String toString() => 'Blocklist(${items.length} items)';
}

/// Represents a block command to add JIDs to the blocklist.
///
/// Example XML:
/// ```xml
/// <block xmlns='urn:xmpp:blocking'>
///   <item jid='user@example.com'/>
/// </block>
/// ```
class Block extends IQStanza {
  /// Constructs a [Block] command.
  Block({required this.jids});

  /// List of JIDs to block.
  final List<JabberID> jids;

  /// Constructs a [Block] command from XML.
  factory Block.fromXML(xml.XmlElement node) {
    final jids = <JabberID>[];

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'item') {
        final jid = child.getAttribute('jid');
        if (jid != null && jid.isNotEmpty) {
          jids.add(JabberID(jid));
        }
      }
    }

    return Block(jids: jids);
  }

  /// Creates a Block command for a single JID.
  factory Block.single(JabberID jid) => Block(jids: [jid]);

  @override
  String get namespace => BlockingNamespace.blocking;

  @override
  String get tag => '{${BlockingNamespace.blocking}}block';

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      'block',
      namespace: BlockingNamespace.blocking,
    );

    for (final jid in jids) {
      final item = xml.XmlElement(xml.XmlName('item'));
      item.setAttribute('jid', jid.toString());
      element.children.add(item);
    }

    return element;
  }

  @override
  String get name => 'block';

  @override
  String toString() => 'Block(${jids.join(', ')})';
}

/// Represents an unblock command to remove JIDs from the blocklist.
///
/// Example XML (unblock specific):
/// ```xml
/// <unblock xmlns='urn:xmpp:blocking'>
///   <item jid='user@example.com'/>
/// </unblock>
/// ```
///
/// Example XML (unblock all):
/// ```xml
/// <unblock xmlns='urn:xmpp:blocking'/>
/// ```
class Unblock extends IQStanza {
  /// Constructs an [Unblock] command.
  ///
  /// If [jids] is empty, all JIDs will be unblocked.
  Unblock({this.jids = const []});

  /// List of JIDs to unblock. Empty list means unblock all.
  final List<JabberID> jids;

  /// Constructs an [Unblock] command from XML.
  factory Unblock.fromXML(xml.XmlElement node) {
    final jids = <JabberID>[];

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'item') {
        final jid = child.getAttribute('jid');
        if (jid != null && jid.isNotEmpty) {
          jids.add(JabberID(jid));
        }
      }
    }

    return Unblock(jids: jids);
  }

  /// Creates an Unblock command for a single JID.
  factory Unblock.single(JabberID jid) => Unblock(jids: [jid]);

  /// Creates an Unblock command to unblock all JIDs.
  factory Unblock.all() => Unblock(jids: []);

  @override
  String get namespace => BlockingNamespace.blocking;

  @override
  String get tag => '{${BlockingNamespace.blocking}}unblock';

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      'unblock',
      namespace: BlockingNamespace.blocking,
    );

    for (final jid in jids) {
      final item = xml.XmlElement(xml.XmlName('item'));
      item.setAttribute('jid', jid.toString());
      element.children.add(item);
    }

    return element;
  }

  @override
  String get name => 'unblock';

  /// Returns true if this is an "unblock all" command.
  bool get isUnblockAll => jids.isEmpty;

  @override
  String toString() =>
      isUnblockAll ? 'Unblock(all)' : 'Unblock(${jids.join(', ')})';
}

/// Represents a blocked error.
///
/// Returned when trying to communicate with a blocked user.
class BlockedError {
  /// The namespace for blocked errors.
  static const String namespace = BlockingNamespace.errors;

  /// The error element name.
  static const String elementName = 'blocked';

  /// Checks if an XML element represents a blocked error.
  static bool isBlockedError(xml.XmlElement node) {
    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'blocked' &&
          child.namespaceUri == BlockingNamespace.errors) {
        return true;
      }
    }
    return false;
  }
}
