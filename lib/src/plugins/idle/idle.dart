/// Idle Plugin (XEP-0319)
///
/// Provides support for communicating the last user interaction time.
/// This helps other users know how long ago a contact was active.
///
/// Example usage:
/// ```dart
/// // Include idle time in presence
/// final presence = Presence();
/// presence.addChild(IdleStanza(since: DateTime.now().subtract(Duration(minutes: 5))).toXML());
/// presence.send();
/// ```
///
/// See: https://xmpp.org/extensions/xep-0319.html
library;

import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

/// Namespace for XEP-0319 Last User Interaction in Presence
class IdleNamespace {
  /// Main idle namespace
  static const String idle = 'urn:xmpp:idle:1';
}

/// Represents an idle indication.
///
/// Used to communicate when the user was last active.
///
/// Example XML:
/// ```xml
/// <presence>
///   <idle xmlns='urn:xmpp:idle:1' since='2024-01-01T12:00:00Z'/>
/// </presence>
/// ```
class IdleStanza extends PresenceStanza {
  /// Constructs an [IdleStanza].
  ///
  /// [since] - The timestamp of the last user interaction
  IdleStanza({required this.since});

  /// The timestamp of the last user interaction.
  final DateTime since;

  /// Constructs an [IdleStanza] from XML.
  factory IdleStanza.fromXML(xml.XmlElement node) {
    final sinceStr = node.getAttribute('since');
    DateTime since;

    if (sinceStr != null && sinceStr.isNotEmpty) {
      try {
        since = DateTime.parse(sinceStr);
      } catch (_) {
        since = DateTime.now();
      }
    } else {
      since = DateTime.now();
    }

    return IdleStanza(since: since);
  }

  /// Creates an IdleStanza with the current time as the last interaction.
  factory IdleStanza.now() => IdleStanza(since: DateTime.now());

  /// Creates an IdleStanza indicating idle for a specific duration.
  factory IdleStanza.idleFor(Duration duration) {
    return IdleStanza(since: DateTime.now().subtract(duration));
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement(
      name,
      namespace: IdleNamespace.idle,
    );
    element.setAttribute('since', since.toUtc().toIso8601String());
    return element;
  }

  @override
  String get name => 'idle';

  @override
  String get tag => '{${IdleNamespace.idle}}idle';

  /// Returns the duration since the last user interaction.
  Duration get idleDuration => DateTime.now().difference(since);

  /// Returns true if the user has been idle for more than the specified duration.
  bool isIdleFor(Duration duration) => idleDuration >= duration;

  /// Returns a human-readable description of the idle time.
  String get idleDescription {
    final duration = idleDuration;
    if (duration.inDays > 0) {
      return '${duration.inDays} day(s) ago';
    } else if (duration.inHours > 0) {
      return '${duration.inHours} hour(s) ago';
    } else if (duration.inMinutes > 0) {
      return '${duration.inMinutes} minute(s) ago';
    } else {
      return 'Just now';
    }
  }

  @override
  String toString() => 'IdleStanza(since: $since, idle: $idleDescription)';
}
