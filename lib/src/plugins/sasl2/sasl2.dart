/// SASL2 Authentication (XEP-0388)
///
/// Extensible SASL Profile for XMPP that allows inline negotiation
/// of additional features during authentication.
///
/// Key improvements over SASL1:
/// - Inline negotiation of features (Bind2, FAST, etc.)
/// - Extensible success/failure responses
/// - Better error handling with structured data
///
/// Example authentication flow:
/// ```xml
/// <!-- Client sends -->
/// <authenticate xmlns='urn:xmpp:sasl:2' mechanism='SCRAM-SHA-256'>
///   <initial-response>base64_data</initial-response>
///   <user-agent id='unique-id'>
///     <software>MyApp</software>
///     <device>Phone</device>
///   </user-agent>
///   <!-- Inline feature requests -->
///   <bind xmlns='urn:xmpp:bind:0'>
///     <tag>mobile</tag>
///   </bind>
/// </authenticate>
///
/// <!-- Server responds -->
/// <success xmlns='urn:xmpp:sasl:2'>
///   <additional-data>base64_data</additional-data>
///   <authorization-identifier>user@example.com/resource</authorization-identifier>
///   <!-- Inline feature results -->
///   <bound xmlns='urn:xmpp:bind:0'>
///     <metadata xmlns='urn:xmpp:mam:2'>...</metadata>
///   </bound>
/// </success>
/// ```
///
/// See: https://xmpp.org/extensions/xep-0388.html
library;

import 'dart:convert';

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

// =============================================================================
// SASL2 Namespaces
// =============================================================================

/// SASL2 namespace
const String sasl2Namespace = 'urn:xmpp:sasl:2';

// =============================================================================
// SASL2 Feature (advertised in stream features)
// =============================================================================

/// SASL2 authentication feature advertised by server.
///
/// Replaces the traditional SASL <mechanisms> element.
class Sasl2Feature extends Stanza {
  /// Constructs a [Sasl2Feature].
  Sasl2Feature({
    this.mechanisms = const [],
    this.inline = const [],
  });

  /// Available SASL mechanisms.
  final List<String> mechanisms;

  /// Inline features that can be negotiated during authentication.
  /// Contains XML elements for features like Bind2, FAST, etc.
  final List<xml.XmlElement> inline;

  /// Check if a mechanism is supported.
  bool hasMechanism(String mechanism) =>
      mechanisms.contains(mechanism.toUpperCase());

  /// Check if inline negotiation is supported for a namespace.
  bool hasInlineFeature(String namespace) =>
      inline.any((e) => e.getAttribute('xmlns') == namespace);

  /// Get inline feature element by namespace.
  xml.XmlElement? getInlineFeature(String namespace) =>
      inline.where((e) => e.getAttribute('xmlns') == namespace).firstOrNull;

  /// Constructs from XML.
  factory Sasl2Feature.fromXML(xml.XmlElement node) {
    final mechanisms = <String>[];
    final inline = <xml.XmlElement>[];

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'mechanism') {
        mechanisms.add(child.innerText.trim().toUpperCase());
      } else if (child.localName == 'inline') {
        // Collect all inline feature elements
        for (final inlineChild in child.children.whereType<xml.XmlElement>()) {
          inline.add(inlineChild.copy());
        }
      }
    }

    return Sasl2Feature(mechanisms: mechanisms, inline: inline);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('authentication', namespace: sasl2Namespace);

    for (final mech in mechanisms) {
      final mechElement = xml.XmlElement(xml.XmlName('mechanism'));
      mechElement.children.add(xml.XmlText(mech));
      element.children.add(mechElement);
    }

    if (inline.isNotEmpty) {
      final inlineElement = xml.XmlElement(xml.XmlName('inline'));
      for (final feature in inline) {
        inlineElement.children.add(feature.copy());
      }
      element.children.add(inlineElement);
    }

    return element;
  }

  @override
  String get name => 'authentication';

  @override
  String toString() =>
      'Sasl2Feature(mechanisms: $mechanisms, inline: ${inline.length})';
}

// =============================================================================
// User Agent
// =============================================================================

/// User agent information for SASL2 authentication.
///
/// Provides client identification for the server.
class Sasl2UserAgent {
  /// Constructs a [Sasl2UserAgent].
  const Sasl2UserAgent({
    required this.id,
    this.software,
    this.device,
  });

  /// Unique identifier for this client instance.
  /// Should be stable across restarts (e.g., based on device ID).
  final String id;

  /// Software name (e.g., "MyApp 1.0").
  final String? software;

  /// Device description (e.g., "iPhone 15").
  final String? device;

  /// Converts to XML element.
  xml.XmlElement toXML() {
    final element = xml.XmlElement(xml.XmlName('user-agent'));
    element.setAttribute('id', id);

    if (software != null && software!.isNotEmpty) {
      final softwareElement = xml.XmlElement(xml.XmlName('software'));
      softwareElement.children.add(xml.XmlText(software!));
      element.children.add(softwareElement);
    }

    if (device != null && device!.isNotEmpty) {
      final deviceElement = xml.XmlElement(xml.XmlName('device'));
      deviceElement.children.add(xml.XmlText(device!));
      element.children.add(deviceElement);
    }

    return element;
  }

  /// Constructs from XML.
  factory Sasl2UserAgent.fromXML(xml.XmlElement node) {
    final id = node.getAttribute('id') ?? '';
    String? software;
    String? device;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'software':
          software = child.innerText.trim();
        case 'device':
          device = child.innerText.trim();
      }
    }

    return Sasl2UserAgent(id: id, software: software, device: device);
  }

  @override
  String toString() => 'Sasl2UserAgent(id: $id, software: $software)';
}

// =============================================================================
// Authenticate Request
// =============================================================================

/// SASL2 authenticate request sent by client.
class Sasl2Authenticate extends Stanza {
  /// Constructs a [Sasl2Authenticate].
  Sasl2Authenticate({
    required this.mechanism,
    this.initialResponse,
    this.userAgent,
    this.inlineRequests = const [],
  });

  /// SASL mechanism to use.
  final String mechanism;

  /// Initial response data (base64 encoded).
  final String? initialResponse;

  /// User agent information.
  final Sasl2UserAgent? userAgent;

  /// Inline feature requests (e.g., Bind2, FAST).
  final List<xml.XmlElement> inlineRequests;

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('authenticate', namespace: sasl2Namespace);
    element.setAttribute('mechanism', mechanism);

    if (initialResponse != null) {
      final irElement = xml.XmlElement(xml.XmlName('initial-response'));
      irElement.children.add(xml.XmlText(initialResponse!));
      element.children.add(irElement);
    }

    if (userAgent != null) {
      element.children.add(userAgent!.toXML());
    }

    // Add inline feature requests
    for (final request in inlineRequests) {
      element.children.add(request.copy());
    }

    return element;
  }

  @override
  String get name => 'authenticate';
}

// =============================================================================
// Challenge/Response
// =============================================================================

/// SASL2 challenge from server.
class Sasl2Challenge extends Stanza {
  /// Constructs a [Sasl2Challenge].
  const Sasl2Challenge({required this.data});

  /// Challenge data (base64 encoded).
  final String data;

  /// Get decoded challenge bytes.
  List<int> get decodedData => base64Decode(data);

  /// Constructs from XML.
  factory Sasl2Challenge.fromXML(xml.XmlElement node) {
    return Sasl2Challenge(data: node.innerText.trim());
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('challenge', namespace: sasl2Namespace);
    element.children.add(xml.XmlText(data));
    return element;
  }

  @override
  String get name => 'challenge';
}

/// SASL2 response from client.
class Sasl2Response extends Stanza {
  /// Constructs a [Sasl2Response].
  const Sasl2Response({required this.data});

  /// Response data (base64 encoded).
  final String data;

  /// Create from raw bytes.
  factory Sasl2Response.fromBytes(List<int> bytes) {
    return Sasl2Response(data: base64Encode(bytes));
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('response', namespace: sasl2Namespace);
    element.children.add(xml.XmlText(data));
    return element;
  }

  @override
  String get name => 'response';
}

// =============================================================================
// Success/Failure
// =============================================================================

/// SASL2 authentication success.
class Sasl2Success extends Stanza {
  /// Constructs a [Sasl2Success].
  Sasl2Success({
    this.additionalData,
    this.authorizationIdentifier,
    this.inlineResults = const [],
  });

  /// Additional data from server (base64 encoded).
  final String? additionalData;

  /// The full JID assigned to this session.
  final JabberID? authorizationIdentifier;

  /// Results from inline feature negotiations.
  final List<xml.XmlElement> inlineResults;

  /// Get inline result by namespace.
  xml.XmlElement? getInlineResult(String namespace) =>
      inlineResults.where((e) => e.getAttribute('xmlns') == namespace).firstOrNull;

  /// Check if inline negotiation succeeded for a namespace.
  bool hasInlineResult(String namespace) =>
      inlineResults.any((e) => e.getAttribute('xmlns') == namespace);

  /// Constructs from XML.
  factory Sasl2Success.fromXML(xml.XmlElement node) {
    String? additionalData;
    JabberID? authId;
    final inlineResults = <xml.XmlElement>[];

    for (final child in node.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'additional-data':
          additionalData = child.innerText.trim();
        case 'authorization-identifier':
          final jidStr = child.innerText.trim();
          if (jidStr.isNotEmpty) {
            authId = JabberID(jidStr);
          }
        default:
          // All other elements are inline results
          if (child.getAttribute('xmlns') != null) {
            inlineResults.add(child.copy());
          }
      }
    }

    return Sasl2Success(
      additionalData: additionalData,
      authorizationIdentifier: authId,
      inlineResults: inlineResults,
    );
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('success', namespace: sasl2Namespace);

    if (additionalData != null) {
      final adElement = xml.XmlElement(xml.XmlName('additional-data'));
      adElement.children.add(xml.XmlText(additionalData!));
      element.children.add(adElement);
    }

    if (authorizationIdentifier != null) {
      final aiElement = xml.XmlElement(xml.XmlName('authorization-identifier'));
      aiElement.children.add(xml.XmlText(authorizationIdentifier.toString()));
      element.children.add(aiElement);
    }

    for (final result in inlineResults) {
      element.children.add(result.copy());
    }

    return element;
  }

  @override
  String get name => 'success';

  @override
  String toString() =>
      'Sasl2Success(jid: $authorizationIdentifier, inline: ${inlineResults.length})';
}

/// SASL2 authentication failure.
class Sasl2Failure extends Stanza {
  /// Constructs a [Sasl2Failure].
  Sasl2Failure({
    this.condition,
    this.text,
  });

  /// Error condition (e.g., "not-authorized", "mechanism-too-weak").
  final String? condition;

  /// Human-readable error text.
  final String? text;

  /// Common error conditions
  static const String notAuthorized = 'not-authorized';
  static const String accountDisabled = 'account-disabled';
  static const String credentialsExpired = 'credentials-expired';
  static const String encryptionRequired = 'encryption-required';
  static const String incorrectEncoding = 'incorrect-encoding';
  static const String invalidAuthzid = 'invalid-authzid';
  static const String invalidMechanism = 'invalid-mechanism';
  static const String malformedRequest = 'malformed-request';
  static const String mechanismTooWeak = 'mechanism-too-weak';
  static const String temporaryAuthFailure = 'temporary-auth-failure';

  /// Constructs from XML.
  factory Sasl2Failure.fromXML(xml.XmlElement node) {
    String? condition;
    String? text;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      if (child.localName == 'text') {
        text = child.innerText.trim();
      } else {
        // The condition is the element name
        condition = child.localName;
      }
    }

    return Sasl2Failure(condition: condition, text: text);
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('failure', namespace: sasl2Namespace);

    if (condition != null) {
      element.children.add(xml.XmlElement(xml.XmlName(condition!)));
    }

    if (text != null) {
      final textElement = xml.XmlElement(xml.XmlName('text'));
      textElement.children.add(xml.XmlText(text!));
      element.children.add(textElement);
    }

    return element;
  }

  @override
  String get name => 'failure';

  @override
  String toString() => 'Sasl2Failure($condition: $text)';
}

// =============================================================================
// Continue (for multi-step auth with tasks)
// =============================================================================

/// SASL2 continue response (for additional tasks).
class Sasl2Continue extends Stanza {
  /// Constructs a [Sasl2Continue].
  Sasl2Continue({
    this.additionalData,
    this.tasks = const [],
    this.authorizationIdentifier,
  });

  /// Additional data (base64 encoded).
  final String? additionalData;

  /// Pending tasks that need to be completed.
  final List<String> tasks;

  /// Tentative authorization identifier.
  final JabberID? authorizationIdentifier;

  /// Constructs from XML.
  factory Sasl2Continue.fromXML(xml.XmlElement node) {
    String? additionalData;
    final tasks = <String>[];
    JabberID? authId;

    for (final child in node.children.whereType<xml.XmlElement>()) {
      switch (child.localName) {
        case 'additional-data':
          additionalData = child.innerText.trim();
        case 'tasks':
          for (final taskChild in child.children.whereType<xml.XmlElement>()) {
            if (taskChild.localName == 'task') {
              tasks.add(taskChild.innerText.trim());
            }
          }
        case 'authorization-identifier':
          final jidStr = child.innerText.trim();
          if (jidStr.isNotEmpty) {
            authId = JabberID(jidStr);
          }
      }
    }

    return Sasl2Continue(
      additionalData: additionalData,
      tasks: tasks,
      authorizationIdentifier: authId,
    );
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('continue', namespace: sasl2Namespace);

    if (additionalData != null) {
      final adElement = xml.XmlElement(xml.XmlName('additional-data'));
      adElement.children.add(xml.XmlText(additionalData!));
      element.children.add(adElement);
    }

    if (tasks.isNotEmpty) {
      final tasksElement = xml.XmlElement(xml.XmlName('tasks'));
      for (final task in tasks) {
        final taskElement = xml.XmlElement(xml.XmlName('task'));
        taskElement.children.add(xml.XmlText(task));
        tasksElement.children.add(taskElement);
      }
      element.children.add(tasksElement);
    }

    return element;
  }

  @override
  String get name => 'continue';
}

/// SASL2 abort request.
class Sasl2Abort extends Stanza {
  /// Constructs a [Sasl2Abort].
  const Sasl2Abort();

  @override
  xml.XmlElement toXML() {
    return WhixpUtils.xmlElement('abort', namespace: sasl2Namespace);
  }

  @override
  String get name => 'abort';
}
