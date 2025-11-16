import 'dart:async' as async;

import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/stanza.dart';

import 'package:xml/xml.dart' as xml;

/// Private Storage Query tag for registration
const String privateStorageQueryTag = '{jabber:iq:private}query';

/// Bookmark Storage (XEP-0048) manager.
///
/// Provides methods to store and retrieve bookmarks for conference rooms
/// from the server using Private XML Storage.
class BookmarksManager {
  /// Private XML Storage namespace
  static const String privateNamespace = 'jabber:iq:private';

  /// Bookmark storage namespace
  static const String bookmarkNamespace = 'storage:bookmarks';

  /// Represents a conference room bookmark.
  static ConferenceBookmark conferenceBookmark({
    required String jid,
    String? name,
    String? nick,
    String? password,
    bool autojoin = false,
  }) {
    return ConferenceBookmark(
      jid: jid,
      name: name,
      nick: nick,
      password: password,
      autojoin: autojoin,
    );
  }

  /// Retrieves all bookmarks from the server.
  static async.Future<List<ConferenceBookmark>> getBookmarks() async {
    final iq = IQ(generateID: true)
      ..type = 'get'
      ..payload = PrivateStorageQuery();

    final result = await iq.send();

    if (result.type != 'result') {
      return [];
    }

    final bookmarks = <ConferenceBookmark>[];

    // Parse the result XML
    final xmlElement = result.toXML();
    final queryElements = xmlElement.findAllElements('query');

    for (final query in queryElements) {
      if (query.getAttribute('xmlns') == privateNamespace) {
        final storageElements = query.findAllElements('storage');
        for (final storage in storageElements) {
          if (storage.getAttribute('xmlns') == bookmarkNamespace) {
            final conferenceElements = storage.findAllElements('conference');
            for (final conf in conferenceElements) {
              bookmarks.add(ConferenceBookmark.fromXML(conf));
            }
          }
        }
      }
    }

    return bookmarks;
  }

  /// Saves bookmarks to the server.
  ///
  /// This replaces all existing bookmarks with the provided list.
  static async.Future<IQ> setBookmarks(
    List<ConferenceBookmark> bookmarks,
  ) async {
    final iq = IQ(generateID: true)
      ..type = 'set'
      ..payload = PrivateStorageQuery(bookmarks: bookmarks);

    return await iq.send();
  }

  /// Adds a single bookmark to the server.
  ///
  /// This retrieves existing bookmarks, adds the new one, and saves back.
  static async.Future<IQ> addBookmark(ConferenceBookmark bookmark) async {
    final existing = await getBookmarks();

    // Remove any existing bookmark for the same JID (compare bare JID)
    final bookmarkBare = _toBareJid(bookmark.jid);
    existing.removeWhere((b) => _toBareJid(b.jid) == bookmarkBare);

    // Add the new bookmark
    existing.add(bookmark);

    return await setBookmarks(existing);
  }

  /// Removes a bookmark by JID.
  static async.Future<IQ> removeBookmark(String jid) async {
    final existing = await getBookmarks();

    final bareJid = _toBareJid(jid);
    existing.removeWhere((b) => _toBareJid(b.jid) == bareJid);

    return await setBookmarks(existing);
  }

  /// Extract bare JID (remove resource part)
  static String _toBareJid(String jid) {
    return jid.contains('/') ? jid.split('/')[0] : jid;
  }
}

/// Represents a conference room bookmark.
class ConferenceBookmark {
  ConferenceBookmark({
    required this.jid,
    this.name,
    this.nick,
    this.password,
    this.autojoin = false,
  });

  /// JID of the conference room
  final String jid;

  /// Display name of the room
  final String? name;

  /// Nickname to use in the room
  final String? nick;

  /// Password for the room (if required)
  final String? password;

  /// Whether to automatically join on login
  final bool autojoin;

  /// Parse from XML element
  factory ConferenceBookmark.fromXML(xml.XmlElement node) {
    String jid = node.getAttribute('jid') ?? '';
    String? name = node.getAttribute('name');
    bool autojoin = node.getAttribute('autojoin') == 'true' ||
        node.getAttribute('autojoin') == '1';
    String? nick;
    String? password;

    for (final child in node.children) {
      if (child is xml.XmlElement) {
        if (child.localName == 'nick') {
          nick = child.innerText;
        } else if (child.localName == 'password') {
          password = child.innerText;
        }
      }
    }

    return ConferenceBookmark(
      jid: jid,
      name: name,
      nick: nick,
      password: password,
      autojoin: autojoin,
    );
  }

  /// Convert to XML element
  xml.XmlElement toXML() {
    final builder = xml.XmlBuilder();
    builder.element('conference', nest: () {
      builder.attribute('jid', jid);
      if (name != null) {
        builder.attribute('name', name!);
      }
      builder.attribute('autojoin', autojoin ? 'true' : 'false');
      if (nick != null) {
        builder.element('nick', nest: nick);
      }
      if (password != null) {
        builder.element('password', nest: password);
      }
    });
    return builder.buildDocument().rootElement;
  }

  @override
  String toString() =>
      'ConferenceBookmark(jid: $jid, name: $name, nick: $nick, autojoin: $autojoin)';
}

/// Private XML Storage query for bookmarks.
class PrivateStorageQuery extends IQStanza {
  PrivateStorageQuery({this.bookmarks});

  final List<ConferenceBookmark>? bookmarks;

  /// Constructs from XML node
  factory PrivateStorageQuery.fromXML(xml.XmlElement node) {
    final bookmarks = <ConferenceBookmark>[];

    // Parse storage element
    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'storage' &&
          child.getAttribute('xmlns') == BookmarksManager.bookmarkNamespace) {
        // Parse conference bookmarks
        for (final conf in child.children.whereType<xml.XmlElement>()) {
          if (conf.localName == 'conference') {
            final jid = conf.getAttribute('jid') ?? '';
            final name = conf.getAttribute('name');
            final autojoin = conf.getAttribute('autojoin') == 'true';
            String? nick;
            String? password;

            for (final confChild in conf.children.whereType<xml.XmlElement>()) {
              if (confChild.localName == 'nick') {
                nick = confChild.innerText;
              } else if (confChild.localName == 'password') {
                password = confChild.innerText;
              }
            }

            if (jid.isNotEmpty) {
              bookmarks.add(ConferenceBookmark(
                jid: jid,
                name: name,
                nick: nick,
                autojoin: autojoin,
                password: password,
              ));
            }
          }
        }
      }
    }

    return PrivateStorageQuery(bookmarks: bookmarks);
  }

  @override
  xml.XmlElement toXML() {
    final builder = xml.XmlBuilder();
    builder.element(
      'query',
      namespace: BookmarksManager.privateNamespace,
      namespaces: {
        BookmarksManager.privateNamespace: null, // 默认命名空间
      },
      nest: () {
        // 手动构建 storage 元素，因为它有不同的命名空间
        // 使用 xml() 方法直接插入 XML 字符串
        final storageXml = StringBuffer('<storage xmlns="${BookmarksManager.bookmarkNamespace}">');
        if (bookmarks != null) {
          for (final bookmark in bookmarks!) {
            storageXml.write(bookmark.toXML().toXmlString());
          }
        }
        storageXml.write('</storage>');
        builder.xml(storageXml.toString());
      },
    );
    return builder.buildDocument().rootElement;
  }

  @override
  String get name => 'query';

  @override
  String get namespace => BookmarksManager.privateNamespace;

  @override
  String get tag => '{$namespace}$name';
}
