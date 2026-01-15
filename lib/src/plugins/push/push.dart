import 'dart:async' as async;

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/plugins/form/form.dart';
import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Provides static methods to enable and disable push notifications for a
/// specific Jabber ID (JID) and node.
class Push {
  const Push();

  /// Enables push notifications for the specified [jid] and [node].
  ///
  /// If [node] is not provided, then unique one will be created.
  ///
  /// Returns a record containing the node and the IQ response, allowing
  /// the caller to verify if the server accepted the registration.
  ///
  /// Example:
  /// ```dart
  /// final (node, response) = await Push.enableNotifications(jid, node: deviceId);
  /// if (response.type == 'error') {
  ///   // Handle registration failure
  /// }
  /// ```
  static async.Future<(String node, IQ response)> enableNotifications(
    JabberID jid, {
    String? node,
    Form? payload,
  }) async {
    final nod = node ?? WhixpUtils.generateUniqueID('push');
    final iq = IQ(generateID: true)
      ..type = iqTypeSet
      ..payload = Enable(jid, nod, payload: payload);

    final response = await iq.send();

    return (nod, response);
  }

  /// Disables push notifications for the specified [jid] and optional [node].
  static async.FutureOr<IQ> disableNotifications(
    JabberID jid, {
    String? node,
  }) {
    final iq = IQ(generateID: true)
      ..type = iqTypeSet
      ..payload = Disable(jid, node: node);

    return iq.send();
  }
}
