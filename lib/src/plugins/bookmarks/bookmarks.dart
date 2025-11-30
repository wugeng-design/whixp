import 'dart:async' as async;

import 'package:whixp/src/log/log.dart';
import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/stanza.dart';

import 'package:xml/xml.dart' as xml;

/// 书签操作结果
class BookmarkResult<T> {
  const BookmarkResult._({
    required this.success,
    this.data,
    this.error,
  });

  /// 成功结果
  factory BookmarkResult.ok(T data) => BookmarkResult._(success: true, data: data);

  /// 失败结果
  factory BookmarkResult.fail(String error) => BookmarkResult._(success: false, error: error);

  /// 操作是否成功
  final bool success;

  /// 成功时的数据
  final T? data;

  /// 失败时的错误信息
  final String? error;
}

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
  ///
  /// Returns a [BookmarkResult] containing the list of bookmarks on success,
  /// or an error message on failure.
  static async.Future<BookmarkResult<List<ConferenceBookmark>>> getBookmarksSafe() async {
    try {
      final iq = IQ(generateID: true)
        ..type = 'get'
        ..payload = PrivateStorageQuery();

      final result = await iq.send();

      if (result.type == 'error') {
        final errorMsg = 'Server returned error for bookmarks query';
        Log.instance.warning('BookmarksManager: $errorMsg');
        return BookmarkResult.fail(errorMsg);
      }

      if (result.type != 'result') {
        final errorMsg = 'Unexpected response type: ${result.type}';
        Log.instance.warning('BookmarksManager: $errorMsg');
        return BookmarkResult.fail(errorMsg);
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

      return BookmarkResult.ok(bookmarks);
    } catch (e) {
      final errorMsg = 'Failed to get bookmarks: $e';
      Log.instance.error('BookmarksManager: $errorMsg');
      return BookmarkResult.fail(errorMsg);
    }
  }

  /// Retrieves all bookmarks from the server.
  ///
  /// @deprecated Use [getBookmarksSafe] for better error handling.
  /// This method returns empty list on error for backward compatibility.
  static async.Future<List<ConferenceBookmark>> getBookmarks() async {
    final result = await getBookmarksSafe();
    return result.data ?? [];
  }

  /// Saves bookmarks to the server with error handling.
  ///
  /// This replaces all existing bookmarks with the provided list.
  /// Returns a [BookmarkResult] indicating success or failure.
  static async.Future<BookmarkResult<IQ>> setBookmarksSafe(
    List<ConferenceBookmark> bookmarks,
  ) async {
    try {
      final iq = IQ(generateID: true)
        ..type = 'set'
        ..payload = PrivateStorageQuery(bookmarks: bookmarks);

      final result = await iq.send();

      if (result.type == 'error') {
        final errorMsg = 'Server returned error when saving bookmarks';
        Log.instance.warning('BookmarksManager: $errorMsg');
        return BookmarkResult.fail(errorMsg);
      }

      return BookmarkResult.ok(result);
    } catch (e) {
      final errorMsg = 'Failed to save bookmarks: $e';
      Log.instance.error('BookmarksManager: $errorMsg');
      return BookmarkResult.fail(errorMsg);
    }
  }

  /// Saves bookmarks to the server.
  ///
  /// @deprecated Use [setBookmarksSafe] for better error handling.
  static async.Future<IQ> setBookmarks(
    List<ConferenceBookmark> bookmarks,
  ) async {
    final iq = IQ(generateID: true)
      ..type = 'set'
      ..payload = PrivateStorageQuery(bookmarks: bookmarks);

    return await iq.send();
  }

  /// Adds a single bookmark to the server with error handling.
  ///
  /// This retrieves existing bookmarks, adds the new one, and saves back.
  /// Returns a [BookmarkResult] indicating success or failure.
  static async.Future<BookmarkResult<IQ>> addBookmarkSafe(ConferenceBookmark bookmark) async {
    final getResult = await getBookmarksSafe();
    if (!getResult.success) {
      return BookmarkResult.fail('Failed to get existing bookmarks: ${getResult.error}');
    }

    final existing = getResult.data!;

    // Remove any existing bookmark for the same JID (compare bare JID)
    final bookmarkBare = _toBareJid(bookmark.jid);
    existing.removeWhere((b) => _toBareJid(b.jid) == bookmarkBare);

    // Add the new bookmark
    existing.add(bookmark);

    return await setBookmarksSafe(existing);
  }

  /// Adds a single bookmark to the server.
  ///
  /// @deprecated Use [addBookmarkSafe] for better error handling.
  static async.Future<IQ> addBookmark(ConferenceBookmark bookmark) async {
    final existing = await getBookmarks();

    // Remove any existing bookmark for the same JID (compare bare JID)
    final bookmarkBare = _toBareJid(bookmark.jid);
    existing.removeWhere((b) => _toBareJid(b.jid) == bookmarkBare);

    // Add the new bookmark
    existing.add(bookmark);

    return await setBookmarks(existing);
  }

  /// Removes a bookmark by JID with error handling.
  ///
  /// Returns a [BookmarkResult] indicating success or failure.
  static async.Future<BookmarkResult<IQ>> removeBookmarkSafe(String jid) async {
    final getResult = await getBookmarksSafe();
    if (!getResult.success) {
      return BookmarkResult.fail('Failed to get existing bookmarks: ${getResult.error}');
    }

    final existing = getResult.data!;
    final bareJid = _toBareJid(jid);
    existing.removeWhere((b) => _toBareJid(b.jid) == bareJid);

    return await setBookmarksSafe(existing);
  }

  /// Removes a bookmark by JID.
  ///
  /// @deprecated Use [removeBookmarkSafe] for better error handling.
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
    // P1-2 修复：使用 XmlBuilder 正确构建 XML，避免字符串拼接导致的 XML 注入风险
    final builder = xml.XmlBuilder();
    builder.element(
      'query',
      namespace: BookmarksManager.privateNamespace,
      namespaces: {
        BookmarksManager.privateNamespace: null, // 默认命名空间
      },
      nest: () {
        // P1-2 修复：使用 XmlBuilder 安全构建 storage 元素
        builder.element(
          'storage',
          namespace: BookmarksManager.bookmarkNamespace,
          namespaces: {
            BookmarksManager.bookmarkNamespace: null,
          },
          nest: () {
            if (bookmarks != null) {
              for (final bookmark in bookmarks!) {
                // P1-2 修复：使用 XmlBuilder 构建 conference 元素，自动转义特殊字符
                builder.element('conference', nest: () {
                  // 属性值会自动被 XmlBuilder 转义
                  builder.attribute('jid', bookmark.jid);
                  if (bookmark.name != null) {
                    builder.attribute('name', bookmark.name!);
                  }
                  builder.attribute('autojoin', bookmark.autojoin ? 'true' : 'false');
                  if (bookmark.nick != null) {
                    builder.element('nick', nest: bookmark.nick);
                  }
                  if (bookmark.password != null) {
                    builder.element('password', nest: bookmark.password);
                  }
                });
              }
            }
          },
        );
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
