import 'dart:async' as async;

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/plugins/roster/roster.dart';
import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/presence.dart';
import 'package:whixp/src/transport.dart';

/// Roster management utilities for XMPP contacts.
///
/// Provides convenient methods to manage roster (contact list) and
/// presence subscriptions.
class RosterManager {
  /// Adds a contact to the roster.
  ///
  /// This sends a roster set IQ to the server to add or update a contact.
  /// Note: This only adds to roster, doesn't send subscription request.
  ///
  /// [jid] - JID of the contact to add
  /// [name] - Optional display name for the contact
  /// [groups] - Optional list of groups to assign the contact to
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

  /// Removes a contact from the roster.
  ///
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

  /// Retrieves the current roster from the server.
  ///
  /// Returns a RosterQuery containing all roster items.
  static async.Future<RosterQuery?> getRoster() async {
    final query = RosterQuery();

    final iq = IQ(generateID: true)
      ..type = 'get'
      ..payload = query;

    final result = await iq.send();
    if (result.type == 'result' && result.payload is RosterQuery) {
      return result.payload as RosterQuery;
    }
    return null;
  }
}
