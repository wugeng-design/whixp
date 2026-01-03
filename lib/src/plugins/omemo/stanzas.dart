/// OMEMO Stanzas (XEP-0384)
///
/// XML structures for OMEMO encryption protocol.
/// Supports both OMEMO 0.3.0 (legacy) and OMEMO 2.0 namespaces.
///
/// See: https://xmpp.org/extensions/xep-0384.html
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:whixp/src/jid/jid.dart';
import 'package:whixp/src/stanza/stanza.dart';
import 'package:whixp/src/utils/utils.dart';

import 'package:xml/xml.dart' as xml;

// =============================================================================
// OMEMO Namespaces
// =============================================================================

/// OMEMO 2.0 namespace (current standard)
const String omemo2Namespace = 'urn:xmpp:omemo:2';

/// OMEMO 0.3.0 namespace (legacy, used by Conversations)
const String omemoLegacyNamespace = 'eu.siacs.conversations.axolotl';

/// Device list node for OMEMO 2.0
const String omemo2DevicesNode = 'urn:xmpp:omemo:2:devices';

/// Bundles node prefix for OMEMO 2.0
const String omemo2BundlesNode = 'urn:xmpp:omemo:2:bundles';

/// Device list node for legacy OMEMO
const String omemoLegacyDevicesNode =
    'eu.siacs.conversations.axolotl.devicelist';

/// Bundles node prefix for legacy OMEMO
const String omemoLegacyBundlesNode = 'eu.siacs.conversations.axolotl.bundles';

// =============================================================================
// Device List Stanza
// =============================================================================

/// Represents an OMEMO device list published via PEP.
///
/// Each user publishes a list of their device IDs to allow other users
/// to discover which devices they need to encrypt messages for.
///
/// Example XML (OMEMO 2.0):
/// ```xml
/// <devices xmlns='urn:xmpp:omemo:2'>
///   <device id='12345' label='Phone'/>
///   <device id='67890'/>
/// </devices>
/// ```
class OmemoDeviceListStanza extends Stanza {
  /// Constructs an [OmemoDeviceListStanza].
  OmemoDeviceListStanza({
    this.devices = const [],
    this.useLegacyNamespace = false,
  });

  /// List of devices.
  final List<OmemoDeviceElement> devices;

  /// Whether to use legacy namespace (eu.siacs.conversations.axolotl).
  final bool useLegacyNamespace;

  /// Get device IDs only.
  List<int> get deviceIds => devices.map((d) => d.id).toList();

  /// The namespace to use.
  String get namespace =>
      useLegacyNamespace ? omemoLegacyNamespace : omemo2Namespace;

  /// The PEP node name for device list.
  String get nodeName =>
      useLegacyNamespace ? omemoLegacyDevicesNode : omemo2DevicesNode;

  /// Constructs from XML.
  factory OmemoDeviceListStanza.fromXML(xml.XmlElement node) {
    final isLegacy = node.getAttribute('xmlns')?.contains('siacs') ?? false;
    final devices = <OmemoDeviceElement>[];

    // Handle both direct <device> children and <list><device></list> structure
    var deviceNodes = node.findElements('device');
    if (deviceNodes.isEmpty) {
      final listNode = node.findElements('list').firstOrNull;
      if (listNode != null) {
        deviceNodes = listNode.findElements('device');
      }
    }

    for (final deviceNode in deviceNodes) {
      final idStr = deviceNode.getAttribute('id');
      if (idStr != null) {
        final id = int.tryParse(idStr);
        if (id != null) {
          devices.add(OmemoDeviceElement(
            id: id,
            label: deviceNode.getAttribute('label'),
          ));
        }
      }
    }

    return OmemoDeviceListStanza(
      devices: devices,
      useLegacyNamespace: isLegacy,
    );
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('devices', namespace: namespace);

    for (final device in devices) {
      element.children.add(device.toXML().copy());
    }

    return element;
  }

  @override
  String get name => 'devices';

  @override
  String toString() =>
      'OmemoDeviceListStanza(devices: ${devices.length}, legacy: $useLegacyNamespace)';
}

/// A single device entry in the device list.
class OmemoDeviceElement {
  /// Constructs an [OmemoDeviceElement].
  const OmemoDeviceElement({
    required this.id,
    this.label,
  });

  /// Device ID (32-bit unsigned integer).
  final int id;

  /// Optional human-readable device label.
  final String? label;

  /// Converts to XML element.
  xml.XmlElement toXML() {
    final element = xml.XmlElement(xml.XmlName('device'));
    element.setAttribute('id', id.toString());
    if (label != null && label!.isNotEmpty) {
      element.setAttribute('label', label!);
    }
    return element;
  }

  @override
  String toString() => 'OmemoDeviceElement(id: $id, label: $label)';
}

// =============================================================================
// Bundle Stanza
// =============================================================================

/// Represents an OMEMO key bundle published via PEP.
///
/// Contains all public keys needed to establish an encrypted session:
/// - Identity key (long-term public key)
/// - Signed pre-key (medium-term key, signed by identity key)
/// - Pre-keys (one-time keys for initial key exchange)
///
/// Example XML (OMEMO 2.0):
/// ```xml
/// <bundle xmlns='urn:xmpp:omemo:2'>
///   <spk id='1'>BASE64_SIGNED_PREKEY</spk>
///   <spks>BASE64_SIGNATURE</spks>
///   <ik>BASE64_IDENTITY_KEY</ik>
///   <prekeys>
///     <pk id='1'>BASE64_PREKEY</pk>
///     <pk id='2'>BASE64_PREKEY</pk>
///   </prekeys>
/// </bundle>
/// ```
class OmemoBundleStanza extends IQStanza {
  /// Constructs an [OmemoBundleStanza].
  OmemoBundleStanza({
    required this.identityKey,
    required this.signedPreKeyId,
    required this.signedPreKey,
    required this.signedPreKeySignature,
    required this.preKeys,
    this.useLegacyNamespace = false,
  });

  /// Identity public key (IK).
  final Uint8List identityKey;

  /// Signed pre-key ID.
  final int signedPreKeyId;

  /// Signed pre-key public key (SPK).
  final Uint8List signedPreKey;

  /// Signature of the signed pre-key.
  final Uint8List signedPreKeySignature;

  /// Map of pre-key ID to pre-key public key.
  final Map<int, Uint8List> preKeys;

  /// Whether to use legacy namespace.
  final bool useLegacyNamespace;

  @override
  String get namespace =>
      useLegacyNamespace ? omemoLegacyNamespace : omemo2Namespace;

  @override
  String get tag => '{$namespace}bundle';

  /// The PEP node name for this bundle.
  String nodeNameForDevice(int deviceId) => useLegacyNamespace
      ? '$omemoLegacyBundlesNode:$deviceId'
      : '$omemo2BundlesNode:$deviceId';

  /// Constructs from XML.
  factory OmemoBundleStanza.fromXML(xml.XmlElement node) {
    final isLegacy = node.getAttribute('xmlns')?.contains('siacs') ?? false;

    Uint8List? identityKey;
    int signedPreKeyId = 0;
    Uint8List? signedPreKey;
    Uint8List? signedPreKeySignature;
    final preKeys = <int, Uint8List>{};

    if (isLegacy) {
      // Legacy format
      for (final child in node.children.whereType<xml.XmlElement>()) {
        switch (child.localName) {
          case 'identityKey':
            identityKey = base64Decode(child.innerText.trim());
            break;
          case 'signedPreKeyPublic':
            signedPreKeyId =
                int.tryParse(child.getAttribute('signedPreKeyId') ?? '') ?? 0;
            signedPreKey = base64Decode(child.innerText.trim());
            break;
          case 'signedPreKeySignature':
            signedPreKeySignature = base64Decode(child.innerText.trim());
            break;
          case 'prekeys':
            for (final pkNode in child.findElements('preKeyPublic')) {
              final pkId =
                  int.tryParse(pkNode.getAttribute('preKeyId') ?? '') ?? 0;
              preKeys[pkId] = base64Decode(pkNode.innerText.trim());
            }
            break;
        }
      }
    } else {
      // OMEMO 2.0 format
      for (final child in node.children.whereType<xml.XmlElement>()) {
        switch (child.localName) {
          case 'ik':
            identityKey = base64Decode(child.innerText.trim());
            break;
          case 'spk':
            signedPreKeyId =
                int.tryParse(child.getAttribute('id') ?? '') ?? 0;
            signedPreKey = base64Decode(child.innerText.trim());
            break;
          case 'spks':
            signedPreKeySignature = base64Decode(child.innerText.trim());
            break;
          case 'prekeys':
            for (final pkNode in child.findElements('pk')) {
              final pkId = int.tryParse(pkNode.getAttribute('id') ?? '') ?? 0;
              preKeys[pkId] = base64Decode(pkNode.innerText.trim());
            }
            break;
        }
      }
    }

    return OmemoBundleStanza(
      identityKey: identityKey ?? Uint8List(0),
      signedPreKeyId: signedPreKeyId,
      signedPreKey: signedPreKey ?? Uint8List(0),
      signedPreKeySignature: signedPreKeySignature ?? Uint8List(0),
      preKeys: preKeys,
      useLegacyNamespace: isLegacy,
    );
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('bundle', namespace: namespace);

    if (useLegacyNamespace) {
      // Legacy format
      _addTextElement(element, 'identityKey', base64Encode(identityKey));

      final spkPub = xml.XmlElement(xml.XmlName('signedPreKeyPublic'));
      spkPub.setAttribute('signedPreKeyId', signedPreKeyId.toString());
      spkPub.children.add(xml.XmlText(base64Encode(signedPreKey)));
      element.children.add(spkPub);

      _addTextElement(
          element, 'signedPreKeySignature', base64Encode(signedPreKeySignature));

      final prekeysElement = xml.XmlElement(xml.XmlName('prekeys'));
      for (final entry in preKeys.entries) {
        final pkElement = xml.XmlElement(xml.XmlName('preKeyPublic'));
        pkElement.setAttribute('preKeyId', entry.key.toString());
        pkElement.children.add(xml.XmlText(base64Encode(entry.value)));
        prekeysElement.children.add(pkElement);
      }
      element.children.add(prekeysElement);
    } else {
      // OMEMO 2.0 format
      final spkElement = xml.XmlElement(xml.XmlName('spk'));
      spkElement.setAttribute('id', signedPreKeyId.toString());
      spkElement.children.add(xml.XmlText(base64Encode(signedPreKey)));
      element.children.add(spkElement);

      _addTextElement(element, 'spks', base64Encode(signedPreKeySignature));
      _addTextElement(element, 'ik', base64Encode(identityKey));

      final prekeysElement = xml.XmlElement(xml.XmlName('prekeys'));
      for (final entry in preKeys.entries) {
        final pkElement = xml.XmlElement(xml.XmlName('pk'));
        pkElement.setAttribute('id', entry.key.toString());
        pkElement.children.add(xml.XmlText(base64Encode(entry.value)));
        prekeysElement.children.add(pkElement);
      }
      element.children.add(prekeysElement);
    }

    return element;
  }

  void _addTextElement(xml.XmlElement parent, String name, String text) {
    final child = xml.XmlElement(xml.XmlName(name));
    child.children.add(xml.XmlText(text));
    parent.children.add(child);
  }

  @override
  String get name => 'bundle';

  @override
  String toString() =>
      'OmemoBundleStanza(spkId: $signedPreKeyId, preKeys: ${preKeys.length})';
}

// =============================================================================
// Encrypted Message Stanza
// =============================================================================

/// Represents an OMEMO encrypted message.
///
/// Example XML (OMEMO 2.0):
/// ```xml
/// <encrypted xmlns='urn:xmpp:omemo:2'>
///   <header sid='12345'>
///     <keys jid='recipient@example.com'>
///       <key rid='67890'>BASE64_KEY</key>
///       <key rid='11111' kex='true'>BASE64_KEY_EXCHANGE</key>
///     </keys>
///   </header>
///   <payload>BASE64_CIPHERTEXT</payload>
/// </encrypted>
/// ```
class OmemoEncryptedStanza extends MessageStanza {
  /// Constructs an [OmemoEncryptedStanza].
  OmemoEncryptedStanza({
    required this.senderDeviceId,
    required this.keys,
    this.payload,
    this.useLegacyNamespace = false,
  });

  /// Sender's device ID.
  final int senderDeviceId;

  /// Encrypted keys for each recipient device.
  /// Map: JID -> (device ID -> encrypted key data)
  final Map<String, Map<int, OmemoKeyElement>> keys;

  /// Encrypted payload (may be null for key-only messages).
  final Uint8List? payload;

  /// Whether to use legacy namespace.
  final bool useLegacyNamespace;

  /// The namespace.
  String get namespace =>
      useLegacyNamespace ? omemoLegacyNamespace : omemo2Namespace;

  @override
  String get tag => '{$namespace}encrypted';

  /// Check if this is a key exchange message (no payload).
  bool get isKeyExchange => payload == null || payload!.isEmpty;

  /// Constructs from XML.
  factory OmemoEncryptedStanza.fromXML(xml.XmlElement node) {
    final isLegacy = node.getAttribute('xmlns')?.contains('siacs') ?? false;

    int senderDeviceId = 0;
    final keys = <String, Map<int, OmemoKeyElement>>{};
    Uint8List? payload;

    final headerNode = node.findElements('header').firstOrNull;
    if (headerNode != null) {
      senderDeviceId =
          int.tryParse(headerNode.getAttribute('sid') ?? '') ?? 0;

      if (isLegacy) {
        // Legacy: keys directly under header
        for (final keyNode in headerNode.findElements('key')) {
          final rid = int.tryParse(keyNode.getAttribute('rid') ?? '') ?? 0;
          final prekey = keyNode.getAttribute('prekey') == 'true';
          final keyData = base64Decode(keyNode.innerText.trim());

          // Legacy doesn't have per-JID grouping, use empty string
          keys.putIfAbsent('', () => {});
          keys['']![rid] = OmemoKeyElement(
            deviceId: rid,
            data: keyData,
            isPreKey: prekey,
          );
        }
      } else {
        // OMEMO 2.0: keys grouped by JID
        for (final keysNode in headerNode.findElements('keys')) {
          final jid = keysNode.getAttribute('jid') ?? '';
          keys.putIfAbsent(jid, () => {});

          for (final keyNode in keysNode.findElements('key')) {
            final rid = int.tryParse(keyNode.getAttribute('rid') ?? '') ?? 0;
            final kex = keyNode.getAttribute('kex') == 'true';
            final keyData = base64Decode(keyNode.innerText.trim());

            keys[jid]![rid] = OmemoKeyElement(
              deviceId: rid,
              data: keyData,
              isPreKey: kex,
            );
          }
        }
      }
    }

    final payloadNode = node.findElements('payload').firstOrNull;
    if (payloadNode != null) {
      final payloadText = payloadNode.innerText.trim();
      if (payloadText.isNotEmpty) {
        payload = base64Decode(payloadText);
      }
    }

    // Legacy: IV is separate, need to prepend to payload
    if (isLegacy && headerNode != null) {
      final ivNode = headerNode.findElements('iv').firstOrNull;
      if (ivNode != null && payload != null) {
        final iv = base64Decode(ivNode.innerText.trim());
        // Prepend IV to payload for unified handling
        final combined = Uint8List(iv.length + payload.length);
        combined.setAll(0, iv);
        combined.setAll(iv.length, payload);
        payload = combined;
      }
    }

    return OmemoEncryptedStanza(
      senderDeviceId: senderDeviceId,
      keys: keys,
      payload: payload,
      useLegacyNamespace: isLegacy,
    );
  }

  @override
  xml.XmlElement toXML() {
    final element = WhixpUtils.xmlElement('encrypted', namespace: namespace);

    final header = xml.XmlElement(xml.XmlName('header'));
    header.setAttribute('sid', senderDeviceId.toString());

    if (useLegacyNamespace) {
      // Legacy format: flat key list + separate IV
      for (final jidEntry in keys.entries) {
        for (final keyEntry in jidEntry.value.entries) {
          final keyElement = xml.XmlElement(xml.XmlName('key'));
          keyElement.setAttribute('rid', keyEntry.key.toString());
          if (keyEntry.value.isPreKey) {
            keyElement.setAttribute('prekey', 'true');
          }
          keyElement.children.add(xml.XmlText(base64Encode(keyEntry.value.data)));
          header.children.add(keyElement);
        }
      }

      // Extract IV from payload (first 16 bytes) for legacy format
      if (payload != null && payload!.length > 16) {
        final iv = payload!.sublist(0, 16);
        final ivElement = xml.XmlElement(xml.XmlName('iv'));
        ivElement.children.add(xml.XmlText(base64Encode(iv)));
        header.children.add(ivElement);
      }
    } else {
      // OMEMO 2.0 format: keys grouped by JID
      for (final jidEntry in keys.entries) {
        final keysElement = xml.XmlElement(xml.XmlName('keys'));
        keysElement.setAttribute('jid', jidEntry.key);

        for (final keyEntry in jidEntry.value.entries) {
          final keyElement = xml.XmlElement(xml.XmlName('key'));
          keyElement.setAttribute('rid', keyEntry.key.toString());
          if (keyEntry.value.isPreKey) {
            keyElement.setAttribute('kex', 'true');
          }
          keyElement.children.add(xml.XmlText(base64Encode(keyEntry.value.data)));
          keysElement.children.add(keyElement);
        }

        header.children.add(keysElement);
      }
    }

    element.children.add(header);

    if (payload != null && payload!.isNotEmpty) {
      final payloadElement = xml.XmlElement(xml.XmlName('payload'));
      if (useLegacyNamespace && payload!.length > 16) {
        // Legacy: exclude IV from payload
        payloadElement.children
            .add(xml.XmlText(base64Encode(payload!.sublist(16))));
      } else {
        payloadElement.children.add(xml.XmlText(base64Encode(payload!)));
      }
      element.children.add(payloadElement);
    }

    return element;
  }

  @override
  String get name => 'encrypted';

  /// Get key for a specific device.
  OmemoKeyElement? getKeyForDevice(JabberID jid, int deviceId) {
    // Try exact JID match first
    final jidKeys = keys[jid.toString()] ?? keys[jid.bare] ?? keys[''];
    return jidKeys?[deviceId];
  }

  @override
  String toString() =>
      'OmemoEncryptedStanza(sid: $senderDeviceId, keys: ${keys.length}, hasPayload: ${payload != null})';
}

/// Represents a single encrypted key in an OMEMO message.
class OmemoKeyElement {
  /// Constructs an [OmemoKeyElement].
  const OmemoKeyElement({
    required this.deviceId,
    required this.data,
    this.isPreKey = false,
  });

  /// Target device ID.
  final int deviceId;

  /// Encrypted key data.
  final Uint8List data;

  /// Whether this is a pre-key message (key exchange).
  final bool isPreKey;

  @override
  String toString() =>
      'OmemoKeyElement(rid: $deviceId, prekey: $isPreKey, len: ${data.length})';
}

// =============================================================================
// OMEMO Error Stanza
// =============================================================================

/// Represents OMEMO-specific errors.
class OmemoError {
  /// Device not found in device list.
  static const String deviceNotFound = 'device-not-found';

  /// Bundle not found for device.
  static const String bundleNotFound = 'bundle-not-found';

  /// No key for this device in encrypted message.
  static const String noKeyForDevice = 'no-key-for-device';

  /// Decryption failed.
  static const String decryptionFailed = 'decryption-failed';

  /// Session not established.
  static const String noSession = 'no-session';

  /// Untrusted device.
  static const String untrustedDevice = 'untrusted-device';
}
