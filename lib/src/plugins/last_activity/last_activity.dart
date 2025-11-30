/// Last Activity (XEP-0012)
///
/// This extension provides a way to query the last activity time of an entity.
///
/// ### Example usage:
/// ```dart
/// // Create a last activity query
/// final iq = IQ()
///   ..type = 'get'
///   ..to = JabberID('user@example.com')
///   ..payload = LastActivityStanza();
///
/// // Parse last activity from IQ response
/// if (iq.payload is LastActivityStanza) {
///   final lastActivity = iq.payload as LastActivityStanza;
///   print('Last seen ${lastActivity.seconds} seconds ago');
///   print('Status: ${lastActivity.status}');
/// }
/// ```
///
/// See https://xmpp.org/extensions/xep-0012.html
library;

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

final String _namespace = WhixpUtils.getNamespace('LAST_ACTIVITY');

/// Represents a Last Activity stanza (XEP-0012).
///
/// Used to query or report the last activity time of an XMPP entity.
/// The seconds attribute indicates how many seconds have elapsed since
/// the entity was last active.
class LastActivityStanza extends IQStanza {
  static const String _name = 'query';

  /// Constructs a last activity stanza.
  ///
  /// [seconds] The number of seconds since last activity.
  /// [status] Optional status message (typically the last status before going offline).
  const LastActivityStanza({this.seconds, this.status});

  /// The number of seconds since last activity.
  final int? seconds;

  /// The status message (typically the last status before going offline).
  final String? status;

  /// Constructs from XML element.
  factory LastActivityStanza.fromXML(xml.XmlElement node) {
    final secondsStr = node.getAttribute('seconds');
    final seconds = secondsStr != null ? int.tryParse(secondsStr) : null;
    final status = node.innerText.isNotEmpty ? node.innerText : null;

    return LastActivityStanza(seconds: seconds, status: status);
  }

  @override
  xml.XmlElement toXML() {
    final attrs = <String, String>{'xmlns': _namespace};
    if (seconds != null) {
      attrs['seconds'] = seconds.toString();
    }

    final builder = WhixpUtils.makeGenerator();
    if (status != null && status!.isNotEmpty) {
      builder.element(_name, attributes: attrs, nest: () {
        builder.text(status!);
      });
    } else {
      builder.element(_name, attributes: attrs);
    }
    return builder.buildDocument().rootElement;
  }

  @override
  String get name => _name;

  @override
  String get namespace => _namespace;

  @override
  String get tag => lastActivityTag;

  @override
  String toString() => 'LastActivityStanza(seconds: $seconds, status: $status)';
}
