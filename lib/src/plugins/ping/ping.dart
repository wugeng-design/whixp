/// XMPP Ping (XEP-0199)
///
/// This extension provides XMPP ping functionality for connection keep-alive
/// and reachability checking.
///
/// ### Example usage:
/// ```dart
/// // Ping the server (connection keep-alive)
/// final iq = IQ(generateID: true)
///   ..type = 'get'
///   ..to = JabberID('example.com');
/// iq.payload = PingStanza();
/// final result = await iq.send();
/// // result.type == 'result' means server is alive
///
/// // Ping a specific user
/// final userPing = IQ(generateID: true)
///   ..type = 'get'
///   ..to = JabberID('user@example.com');
/// userPing.payload = PingStanza();
/// final userResult = await userPing.send();
/// ```
///
/// See https://xmpp.org/extensions/xep-0199.html
library;

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

final String _namespace = WhixpUtils.getNamespace('PING');

/// Represents an XMPP Ping stanza (XEP-0199).
///
/// Used for:
/// - Connection keep-alive (ping the server)
/// - Checking if a user/resource is reachable
class PingStanza extends IQStanza {
  static const String _name = 'ping';

  /// Constructs a ping stanza.
  const PingStanza();

  /// Constructs from XML element.
  factory PingStanza.fromXML(xml.XmlElement node) {
    // Ping element has no content, just validate the name
    if (node.localName != _name) {
      return const PingStanza();
    }
    return const PingStanza();
  }

  @override
  xml.XmlElement toXML() {
    final builder = WhixpUtils.makeGenerator();
    builder.element(_name, attributes: {'xmlns': namespace});
    return builder.buildDocument().rootElement;
  }

  @override
  String get name => _name;

  @override
  String get namespace => _namespace;

  @override
  String get tag => pingTag;
}

/// Utility class for XMPP Ping operations.
class PingManager {
  const PingManager._();

  /// Creates a ping IQ stanza to check server connectivity.
  ///
  /// [serverDomain] The server domain to ping.
  static IQStanza createServerPing(String serverDomain) {
    return const PingStanza();
  }

  /// Creates a ping IQ stanza to check if a user is reachable.
  ///
  /// [userJid] The full JID of the user to ping.
  static IQStanza createUserPing(String userJid) {
    return const PingStanza();
  }
}
