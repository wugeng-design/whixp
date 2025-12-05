import 'dart:async' as async;

import 'package:whixp/src/log/log.dart';
import 'package:whixp/src/stanza/forwarded.dart';
import 'package:whixp/src/stanza/iq.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

part 'stanza.dart';

/// Carbons 操作结果
class CarbonsResult {
  const CarbonsResult._({
    required this.success,
    this.error,
  });

  /// 成功结果
  static const ok = CarbonsResult._(success: true);

  /// 失败结果
  factory CarbonsResult.fail(String error) => CarbonsResult._(success: false, error: error);

  /// 操作是否成功
  final bool success;

  /// 失败时的错误信息
  final String? error;
}

/// Message Carbons (XEP-0280)
///
/// Allows users to maintain a shared and synchronized view of all
/// conversations across all their online clients.
///
/// For more information: <https://xmpp.org/extensions/xep-0280.html>
class Carbons {
  const Carbons();

  /// Namespace for Message Carbons
  static const String namespace = 'urn:xmpp:carbons:2';
  static const String forwardedNamespace = 'urn:xmpp:forward:0';

  /// Enables message carbons for the current session with error handling.
  ///
  /// Returns a [CarbonsResult] indicating success or failure.
  static async.Future<CarbonsResult> enableSafe() async {
    try {
      final iq = IQ(generateID: true)
        ..type = 'set'
        ..payload = const CarbonsEnable();

      final result = await iq.send();

      if (result.type == 'error') {
        final errorMsg = 'Server returned error when enabling carbons';
        Log.instance.warning('Carbons: $errorMsg');
        return CarbonsResult.fail(errorMsg);
      }

      if (result.type == 'result') {
        Log.instance.info('Carbons: Message carbons enabled successfully');
        return CarbonsResult.ok;
      }

      final errorMsg = 'Unexpected response type: ${result.type}';
      Log.instance.warning('Carbons: $errorMsg');
      return CarbonsResult.fail(errorMsg);
    } catch (e) {
      final errorMsg = 'Failed to enable carbons: $e';
      Log.instance.error('Carbons: $errorMsg');
      return CarbonsResult.fail(errorMsg);
    }
  }

  /// Enables message carbons for the current session.
  ///
  /// @deprecated Use [enableSafe] for better error handling.
  /// Returns the IQ result from the server.
  static async.Future<IQ> enable() async {
    final iq = IQ(generateID: true)
      ..type = 'set'
      ..payload = const CarbonsEnable();

    return await iq.send();
  }

  /// Disables message carbons for the current session with error handling.
  ///
  /// Returns a [CarbonsResult] indicating success or failure.
  static async.Future<CarbonsResult> disableSafe() async {
    try {
      final iq = IQ(generateID: true)
        ..type = 'set'
        ..payload = const CarbonsDisable();

      final result = await iq.send();

      if (result.type == 'error') {
        final errorMsg = 'Server returned error when disabling carbons';
        Log.instance.warning('Carbons: $errorMsg');
        return CarbonsResult.fail(errorMsg);
      }

      if (result.type == 'result') {
        Log.instance.info('Carbons: Message carbons disabled successfully');
        return CarbonsResult.ok;
      }

      final errorMsg = 'Unexpected response type: ${result.type}';
      Log.instance.warning('Carbons: $errorMsg');
      return CarbonsResult.fail(errorMsg);
    } catch (e) {
      final errorMsg = 'Failed to disable carbons: $e';
      Log.instance.error('Carbons: $errorMsg');
      return CarbonsResult.fail(errorMsg);
    }
  }

  /// Disables message carbons for the current session.
  ///
  /// @deprecated Use [disableSafe] for better error handling.
  /// Returns the IQ result from the server.
  static async.Future<IQ> disable() async {
    final iq = IQ(generateID: true)
      ..type = 'set'
      ..payload = const CarbonsDisable();

    return await iq.send();
  }

  /// Checks if a message contains a carbon copy.
  ///
  /// Returns true if the message has a <sent> or <received> carbon element.
  static bool hasCarbonCopy(xml.XmlElement element) {
    final sent = element.findAllElements('sent').where(
          (e) => e.getAttribute('xmlns') == namespace,
        );
    final received = element.findAllElements('received').where(
          (e) => e.getAttribute('xmlns') == namespace,
        );
    return sent.isNotEmpty || received.isNotEmpty;
  }

  /// Extracts the carbon type from a message.
  ///
  /// Returns 'sent' for outgoing carbons, 'received' for incoming carbons,
  /// or null if not a carbon copy.
  static String? getCarbonType(xml.XmlElement element) {
    final sent = element.findAllElements('sent').where(
          (e) => e.getAttribute('xmlns') == namespace,
        );
    if (sent.isNotEmpty) return 'sent';

    final received = element.findAllElements('received').where(
          (e) => e.getAttribute('xmlns') == namespace,
        );
    if (received.isNotEmpty) return 'received';

    return null;
  }

  /// Extracts the forwarded message from a carbon copy.
  ///
  /// Returns the inner message element, or null if not found.
  static xml.XmlElement? extractForwardedMessage(xml.XmlElement element) {
    // Look for <sent> or <received> element
    xml.XmlElement? carbonElement;

    final sent = element.findAllElements('sent').where(
          (e) => e.getAttribute('xmlns') == namespace,
        );
    if (sent.isNotEmpty) {
      carbonElement = sent.first;
    } else {
      final received = element.findAllElements('received').where(
            (e) => e.getAttribute('xmlns') == namespace,
          );
      if (received.isNotEmpty) {
        carbonElement = received.first;
      }
    }

    if (carbonElement == null) return null;

    // Look for <forwarded> element
    final forwarded = carbonElement.findAllElements('forwarded').where(
          (e) => e.getAttribute('xmlns') == forwardedNamespace,
        );
    if (forwarded.isEmpty) return null;

    // Extract the inner <message> element
    final message = forwarded.first.findElements('message');
    if (message.isEmpty) return null;

    return message.first;
  }
}
