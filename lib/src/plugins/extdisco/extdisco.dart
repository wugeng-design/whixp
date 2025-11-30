/// External Service Discovery (XEP-0215)
///
/// This extension provides discovery of external services like STUN/TURN
/// servers for use with Jingle or other protocols.
///
/// ### Example usage:
/// ```dart
/// // Request all external services
/// final iq = IQ(generateID: true)
///   ..type = 'get'
///   ..to = JabberID('example.com');
/// iq.payload = ExtDiscoServices();
/// final result = await iq.send();
///
/// // Parse response
/// final services = result.payload as ExtDiscoServices;
/// for (final service in services.services) {
///   print('${service.type}: ${service.host}:${service.port}');
/// }
///
/// // Request specific service type (e.g., STUN)
/// final stunIq = IQ(generateID: true)
///   ..type = 'get'
///   ..to = JabberID('example.com');
/// stunIq.payload = ExtDiscoServices(type: 'stun');
/// ```
///
/// See https://xmpp.org/extensions/xep-0215.html
library;

import 'package:whixp/src/_static.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

final String _namespace = WhixpUtils.getNamespace('EXTDISCO');

/// Represents an External Service Discovery query/response (XEP-0215).
class ExtDiscoServices extends IQStanza {
  static const String _name = 'services';

  /// Constructs an external services query.
  ///
  /// [type] Optional service type filter (e.g., 'stun', 'turn').
  ExtDiscoServices({this.type, List<ExtService>? services})
      : services = services ?? [];

  /// Service type filter for query.
  final String? type;

  /// List of services in the response.
  final List<ExtService> services;

  /// Constructs from XML element.
  factory ExtDiscoServices.fromXML(xml.XmlElement node) {
    final type = node.getAttribute('type');
    final services = <ExtService>[];

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'service') {
        services.add(ExtService.fromXML(child));
      }
    }

    return ExtDiscoServices(type: type, services: services);
  }

  @override
  xml.XmlElement toXML() {
    final attrs = <String, String>{'xmlns': namespace};
    if (type != null) {
      attrs['type'] = type!;
    }

    final builder = WhixpUtils.makeGenerator();
    builder.element(_name, attributes: attrs, nest: () {
      for (final service in services) {
        builder.element('service', attributes: service.toAttributes());
      }
    });
    return builder.buildDocument().rootElement;
  }

  @override
  String get name => _name;

  @override
  String get namespace => _namespace;

  @override
  String get tag => extDiscoServicesTag;

  @override
  String toString() => 'ExtDiscoServices(type: $type, services: $services)';
}

/// Represents an external service entry.
class ExtService {
  const ExtService({
    required this.host,
    this.port,
    this.type,
    this.transport,
    this.name,
    this.username,
    this.password,
    this.expires,
    this.restricted,
  });

  /// The host address of the service.
  final String host;

  /// The port number (optional).
  final int? port;

  /// The service type (e.g., 'stun', 'turn').
  final String? type;

  /// The transport protocol (e.g., 'udp', 'tcp').
  final String? transport;

  /// Human-readable name for the service.
  final String? name;

  /// Username for authentication (TURN).
  final String? username;

  /// Password for authentication (TURN).
  final String? password;

  /// Expiration time for credentials.
  final DateTime? expires;

  /// Whether the service requires authentication.
  final bool? restricted;

  /// Constructs from XML element.
  factory ExtService.fromXML(xml.XmlElement node) {
    DateTime? expires;
    final expiresStr = node.getAttribute('expires');
    if (expiresStr != null) {
      expires = DateTime.tryParse(expiresStr);
    }

    return ExtService(
      host: node.getAttribute('host') ?? '',
      port: int.tryParse(node.getAttribute('port') ?? ''),
      type: node.getAttribute('type'),
      transport: node.getAttribute('transport'),
      name: node.getAttribute('name'),
      username: node.getAttribute('username'),
      password: node.getAttribute('password'),
      expires: expires,
      restricted: node.getAttribute('restricted') == 'true',
    );
  }

  /// Converts to XML attributes map.
  Map<String, String> toAttributes() {
    final attrs = <String, String>{'host': host};
    if (port != null) attrs['port'] = port.toString();
    if (type != null) attrs['type'] = type!;
    if (transport != null) attrs['transport'] = transport!;
    if (name != null) attrs['name'] = name!;
    if (username != null) attrs['username'] = username!;
    if (password != null) attrs['password'] = password!;
    if (expires != null) attrs['expires'] = expires!.toIso8601String();
    if (restricted != null) attrs['restricted'] = restricted.toString();
    return attrs;
  }

  /// Whether this is a STUN service.
  bool get isStun => type == 'stun' || type == 'stuns';

  /// Whether this is a TURN service.
  bool get isTurn => type == 'turn' || type == 'turns';

  @override
  String toString() =>
      'ExtService(type: $type, host: $host, port: $port, transport: $transport)';
}

/// Utility class for External Service Discovery operations.
class ExtDiscoManager {
  const ExtDiscoManager._();

  /// Creates an IQ payload to request all external services.
  static ExtDiscoServices createServicesRequest() {
    return ExtDiscoServices();
  }

  /// Creates an IQ payload to request services of a specific type.
  ///
  /// [type] The service type (e.g., 'stun', 'turn').
  static ExtDiscoServices createTypedServicesRequest(String type) {
    return ExtDiscoServices(type: type);
  }

  /// Filters services to get only STUN servers.
  static List<ExtService> filterStunServices(List<ExtService> services) {
    return services.where((s) => s.isStun).toList();
  }

  /// Filters services to get only TURN servers.
  static List<ExtService> filterTurnServices(List<ExtService> services) {
    return services.where((s) => s.isTurn).toList();
  }
}
