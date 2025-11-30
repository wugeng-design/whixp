import 'dart:async' as async;

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/log/log.dart';
import 'package:whixp/src/plugins/roster/roster.dart';
import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/presence.dart';
import 'package:whixp/src/transport.dart';

/// Roster 操作结果
class RosterResult<T> {
  const RosterResult._({
    required this.success,
    this.data,
    this.error,
  });

  /// 成功结果
  factory RosterResult.ok(T data) => RosterResult._(success: true, data: data);

  /// 失败结果
  factory RosterResult.fail(String error) => RosterResult._(success: false, error: error);

  /// 操作是否成功
  final bool success;

  /// 成功时的数据
  final T? data;

  /// 失败时的错误信息
  final String? error;
}

/// P2-1: Roster 版本化验证结果
class RosterVersionResult {
  const RosterVersionResult({
    required this.isValid,
    required this.needsFullSync,
    this.localVersion,
    this.serverVersion,
  });

  /// 版本是否有效
  final bool isValid;

  /// 是否需要全量同步
  final bool needsFullSync;

  /// 本地版本
  final String? localVersion;

  /// 服务器版本
  final String? serverVersion;
}

/// Roster management utilities for XMPP contacts.
///
/// Provides convenient methods to manage roster (contact list) and
/// presence subscriptions.
class RosterManager {
  // P2-1 修复：本地 Roster 版本缓存
  static String? _localRosterVersion;

  /// P2-1 修复：获取当前本地 Roster 版本
  static String? get localRosterVersion => _localRosterVersion;

  /// P2-1 修复：设置本地 Roster 版本
  static set localRosterVersion(String? version) {
    _localRosterVersion = version;
  }

  /// P2-1 修复：验证 Roster 版本
  ///
  /// 比较本地版本与服务器返回的版本，决定是否需要全量同步。
  ///
  /// [serverVersion] 服务器返回的版本号
  ///
  /// 返回 [RosterVersionResult] 包含验证结果
  static RosterVersionResult validateRosterVersion(String? serverVersion) {
    // 如果服务器没有返回版本，需要全量同步
    if (serverVersion == null) {
      Log.instance.info('P2-1: 服务器未返回 Roster 版本，需要全量同步');
      return const RosterVersionResult(
        isValid: false,
        needsFullSync: true,
      );
    }

    // 如果本地没有版本，这是首次同步
    if (_localRosterVersion == null) {
      Log.instance.info('P2-1: 本地无 Roster 版本，首次同步');
      _localRosterVersion = serverVersion;
      return RosterVersionResult(
        isValid: true,
        needsFullSync: false,
        localVersion: null,
        serverVersion: serverVersion,
      );
    }

    // 版本匹配检查
    if (_localRosterVersion == serverVersion) {
      Log.instance.info('P2-1: Roster 版本匹配: $serverVersion');
      return RosterVersionResult(
        isValid: true,
        needsFullSync: false,
        localVersion: _localRosterVersion,
        serverVersion: serverVersion,
      );
    }

    // 版本不匹配，需要增量或全量同步
    Log.instance.warning(
      'P2-1: Roster 版本不匹配，本地: $_localRosterVersion, 服务器: $serverVersion',
    );
    final oldVersion = _localRosterVersion;
    _localRosterVersion = serverVersion;
    return RosterVersionResult(
      isValid: false,
      needsFullSync: true,
      localVersion: oldVersion,
      serverVersion: serverVersion,
    );
  }

  /// P2-1 修复：清除本地 Roster 版本缓存
  static void clearRosterVersion() {
    _localRosterVersion = null;
    Log.instance.info('P2-1: Roster 版本缓存已清除');
  }
  /// Adds a contact to the roster with error handling.
  ///
  /// This sends a roster set IQ to the server to add or update a contact.
  /// Note: This only adds to roster, doesn't send subscription request.
  ///
  /// [jid] - JID of the contact to add
  /// [name] - Optional display name for the contact
  /// [groups] - Optional list of groups to assign the contact to
  ///
  /// Returns a [RosterResult] indicating success or failure.
  static async.Future<RosterResult<IQ>> addToRosterSafe(
    String jid, {
    String? name,
    List<String> groups = const [],
  }) async {
    try {
      final query = RosterQuery();
      query.items.add(RosterItem(
        jid: JabberID(jid).bare,
        name: name,
        groups: groups,
      ));

      final iq = IQ(generateID: true)
        ..type = 'set'
        ..payload = query;

      final result = await iq.send();

      if (result.type == 'error') {
        final errorMsg = 'Server returned error when adding to roster';
        Log.instance.warning('RosterManager: $errorMsg');
        return RosterResult.fail(errorMsg);
      }

      return RosterResult.ok(result);
    } catch (e) {
      final errorMsg = 'Failed to add to roster: $e';
      Log.instance.error('RosterManager: $errorMsg');
      return RosterResult.fail(errorMsg);
    }
  }

  /// Adds a contact to the roster.
  ///
  /// @deprecated Use [addToRosterSafe] for better error handling.
  static async.Future<IQ> addToRoster(
    String jid, {
    String? name,
    List<String> groups = const [],
  }) async {
    final query = RosterQuery();
    query.items.add(RosterItem(
      jid: JabberID(jid).bare,
      name: name,
      groups: groups,
    ));

    final iq = IQ(generateID: true)
      ..type = 'set'
      ..payload = query;

    return await iq.send();
  }

  /// Removes a contact from the roster with error handling.
  ///
  /// [jid] - JID of the contact to remove
  ///
  /// Returns a [RosterResult] indicating success or failure.
  static async.Future<RosterResult<IQ>> removeFromRosterSafe(String jid) async {
    try {
      final query = RosterQuery();
      query.items.add(RosterItem(
        jid: JabberID(jid).bare,
        subscription: 'remove',
      ));

      final iq = IQ(generateID: true)
        ..type = 'set'
        ..payload = query;

      final result = await iq.send();

      if (result.type == 'error') {
        final errorMsg = 'Server returned error when removing from roster';
        Log.instance.warning('RosterManager: $errorMsg');
        return RosterResult.fail(errorMsg);
      }

      return RosterResult.ok(result);
    } catch (e) {
      final errorMsg = 'Failed to remove from roster: $e';
      Log.instance.error('RosterManager: $errorMsg');
      return RosterResult.fail(errorMsg);
    }
  }

  /// Removes a contact from the roster.
  ///
  /// @deprecated Use [removeFromRosterSafe] for better error handling.
  /// [jid] - JID of the contact to remove
  static async.Future<IQ> removeFromRoster(String jid) async {
    final query = RosterQuery();
    query.items.add(RosterItem(
      jid: JabberID(jid).bare,
      subscription: 'remove',
    ));

    final iq = IQ(generateID: true)
      ..type = 'set'
      ..payload = query;

    return await iq.send();
  }

  /// Sends a presence subscription request.
  ///
  /// This asks the target user to allow you to see their presence.
  ///
  /// [jid] - JID to subscribe to
  static void subscribe(String jid) {
    final presence = Presence()
      ..to = JabberID(jid)
      ..type = presenceTypeSubscribe;

    Transport.instance().send(presence);
  }

  /// Sends a presence subscribed acknowledgement.
  ///
  /// This allows the requesting user to see your presence.
  ///
  /// [jid] - JID to allow subscription from
  static void subscribed(String jid) {
    final presence = Presence()
      ..to = JabberID(jid)
      ..type = presenceTypeSubscribed;

    Transport.instance().send(presence);
  }

  /// Sends a presence unsubscribe request.
  ///
  /// This cancels your subscription to the target user's presence.
  ///
  /// [jid] - JID to unsubscribe from
  static void unsubscribe(String jid) {
    final presence = Presence()
      ..to = JabberID(jid)
      ..type = presenceTypeUnsubscribe;

    Transport.instance().send(presence);
  }

  /// Sends a presence unsubscribed acknowledgement.
  ///
  /// This cancels the requesting user's subscription to your presence.
  ///
  /// [jid] - JID to deny subscription from
  static void unsubscribed(String jid) {
    final presence = Presence()
      ..to = JabberID(jid)
      ..type = presenceTypeUnsubscribed;

    Transport.instance().send(presence);
  }

  /// Adds a contact to roster and sends subscription request.
  ///
  /// This is a convenience method that:
  /// 1. Adds the contact to your roster
  /// 2. Sends a subscription request to see their presence
  ///
  /// [jid] - JID of the contact
  /// [name] - Optional display name
  /// [groups] - Optional groups
  static async.Future<IQ> addContactAndSubscribe(
    String jid, {
    String? name,
    List<String> groups = const [],
  }) async {
    final result = await addToRoster(jid, name: name, groups: groups);
    if (result.type == 'result') {
      subscribe(jid);
    }
    return result;
  }

  /// Retrieves the current roster from the server with error handling.
  ///
  /// Returns a [RosterResult] containing the RosterQuery on success.
  ///
  /// P2-1 修复：支持 Roster 版本化
  /// [withVersion] 如果为 true，会在请求中带上本地版本号
  static async.Future<RosterResult<RosterQuery>> getRosterSafe({bool withVersion = true}) async {
    try {
      // P2-1 修复：支持带版本号的查询
      final query = withVersion && _localRosterVersion != null
          ? RosterQuery(ver: _localRosterVersion)
          : RosterQuery();

      final iq = IQ(generateID: true)
        ..type = 'get'
        ..payload = query;

      final result = await iq.send();

      if (result.type == 'error') {
        final errorMsg = 'Server returned error when getting roster';
        Log.instance.warning('RosterManager: $errorMsg');
        return RosterResult.fail(errorMsg);
      }

      if (result.type == 'result' && result.payload is RosterQuery) {
        final rosterQuery = result.payload as RosterQuery;

        // P2-1 修复：验证并更新版本
        if (rosterQuery.ver != null) {
          final versionResult = validateRosterVersion(rosterQuery.ver);
          Log.instance.info(
            'P2-1: Roster 获取完成，版本验证结果: needsFullSync=${versionResult.needsFullSync}',
          );
        }

        return RosterResult.ok(rosterQuery);
      }

      return RosterResult.fail('Unexpected response or missing roster payload');
    } catch (e) {
      final errorMsg = 'Failed to get roster: $e';
      Log.instance.error('RosterManager: $errorMsg');
      return RosterResult.fail(errorMsg);
    }
  }

  /// Retrieves the current roster from the server.
  ///
  /// @deprecated Use [getRosterSafe] for better error handling.
  /// Returns a RosterQuery containing all roster items, or null on error.
  static async.Future<RosterQuery?> getRoster({bool withVersion = true}) async {
    final result = await getRosterSafe(withVersion: withVersion);
    return result.data;
  }

  /// P2-1 修复：获取 Roster 并返回版本验证结果（带错误处理）
  ///
  /// 返回一个元组，包含 RosterQuery 和版本验证结果
  static async.Future<(RosterResult<RosterQuery>, RosterVersionResult?)> getRosterWithVersionCheckSafe() async {
    try {
      final query = _localRosterVersion != null
          ? RosterQuery(ver: _localRosterVersion)
          : RosterQuery();

      final iq = IQ(generateID: true)
        ..type = 'get'
        ..payload = query;

      final result = await iq.send();

      if (result.type == 'error') {
        final errorMsg = 'Server returned error when getting roster';
        Log.instance.warning('RosterManager: $errorMsg');
        return (RosterResult<RosterQuery>.fail(errorMsg), null);
      }

      if (result.type == 'result' && result.payload is RosterQuery) {
        final rosterQuery = result.payload as RosterQuery;
        final versionResult = validateRosterVersion(rosterQuery.ver);
        return (RosterResult.ok(rosterQuery), versionResult);
      }

      return (RosterResult<RosterQuery>.fail('Unexpected response'), null);
    } catch (e) {
      final errorMsg = 'Failed to get roster with version check: $e';
      Log.instance.error('RosterManager: $errorMsg');
      return (RosterResult<RosterQuery>.fail(errorMsg), null);
    }
  }

  /// P2-1 修复：获取 Roster 并返回版本验证结果
  ///
  /// @deprecated Use [getRosterWithVersionCheckSafe] for better error handling.
  /// 返回一个元组，包含 RosterQuery 和版本验证结果
  static async.Future<(RosterQuery?, RosterVersionResult?)> getRosterWithVersionCheck() async {
    final (result, versionResult) = await getRosterWithVersionCheckSafe();
    return (result.data, versionResult);
  }
}
