/// OMEMO Manager Implementation
///
/// Provides the high-level API for OMEMO encryption/decryption.
/// Manages device keys, sessions, and trust.
///
/// See: https://xmpp.org/extensions/xep-0384.html
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:whixp/src/jid/jid.dart';

import 'crypto.dart';
import 'double_ratchet.dart';
import 'stanzas.dart';

/// OMEMO trust level for a device.
enum OmemoTrustLevel {
  /// Unknown device, not yet decided.
  unknown,

  /// Trusted on first use (TOFU).
  trusted,

  /// Explicitly verified (e.g., via QR code).
  verified,

  /// Explicitly untrusted/blocked.
  untrusted,
}

/// Device trust information.
class DeviceTrust {
  /// Constructs a [DeviceTrust].
  const DeviceTrust({
    required this.deviceId,
    required this.identityKey,
    required this.trustLevel,
    required this.firstSeen,
    this.lastSeen,
  });

  /// Device ID.
  final int deviceId;

  /// Device's identity public key.
  final Uint8List identityKey;

  /// Current trust level.
  final OmemoTrustLevel trustLevel;

  /// When this device was first seen.
  final DateTime firstSeen;

  /// When this device was last used.
  final DateTime? lastSeen;

  /// Get fingerprint for display.
  String get fingerprint {
    final hex = identityKey.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final buffer = StringBuffer();
    for (var i = 0; i < hex.length; i += 8) {
      if (i > 0) buffer.write(' ');
      final end = i + 8 > hex.length ? hex.length : i + 8;
      buffer.write(hex.substring(i, end).toUpperCase());
    }
    return buffer.toString();
  }

  @override
  String toString() => 'DeviceTrust($deviceId, $trustLevel)';
}

/// Storage interface for OMEMO data.
abstract class OmemoStorageProvider {
  /// Save local device ID.
  Future<void> saveLocalDeviceId(int deviceId);

  /// Load local device ID.
  Future<int?> loadLocalDeviceId();

  /// Save identity key pair.
  Future<void> saveIdentityKeyPair(OmemoIdentityKeyPair keyPair);

  /// Load identity key pair.
  Future<OmemoIdentityKeyPair?> loadIdentityKeyPair();

  /// Save signed pre-key.
  Future<void> saveSignedPreKey(OmemoSignedPreKey signedPreKey);

  /// Load signed pre-key.
  Future<OmemoSignedPreKey?> loadSignedPreKey(int id);

  /// Get current signed pre-key ID.
  Future<int?> getCurrentSignedPreKeyId();

  /// Save pre-key.
  Future<void> savePreKey(OmemoPreKey preKey);

  /// Load pre-key.
  Future<OmemoPreKey?> loadPreKey(int id);

  /// Delete pre-key (after use).
  Future<void> deletePreKey(int id);

  /// Get all pre-key IDs.
  Future<List<int>> getPreKeyIds();

  /// Save session state.
  Future<void> saveSession(JabberID jid, int deviceId, RatchetState state);

  /// Load session state.
  Future<RatchetState?> loadSession(JabberID jid, int deviceId);

  /// Delete session.
  Future<void> deleteSession(JabberID jid, int deviceId);

  /// Save device trust.
  Future<void> saveTrust(JabberID jid, DeviceTrust trust);

  /// Load device trust.
  Future<DeviceTrust?> loadTrust(JabberID jid, int deviceId);

  /// Get all trusted devices for a JID.
  Future<List<DeviceTrust>> getTrustedDevices(JabberID jid);
}

/// Callback for fetching device bundles from server.
typedef BundleFetcher = Future<OmemoBundleStanza?> Function(
    JabberID jid, int deviceId);

/// Callback for fetching device list from server.
typedef DeviceListFetcher = Future<List<int>> Function(JabberID jid);

/// Callback for publishing device list to server.
typedef DeviceListPublisher = Future<void> Function(List<int> deviceIds);

/// Callback for publishing bundle to server.
typedef BundlePublisher = Future<void> Function(
    int deviceId, OmemoBundleStanza bundle);

/// OMEMO Manager - Main entry point for OMEMO encryption.
class OmemoManagerImpl {
  /// Constructs an [OmemoManagerImpl].
  OmemoManagerImpl({
    required this.storage,
    required this.crypto,
    required this.fetchBundle,
    required this.fetchDeviceList,
    required this.publishDeviceList,
    required this.publishBundle,
    this.useLegacyNamespace = false,
  }) : _ratchet = DoubleRatchet(crypto: crypto),
       _x3dh = X3DH(crypto: crypto);

  /// Storage provider.
  final OmemoStorageProvider storage;

  /// Crypto provider.
  final OmemoCryptoProvider crypto;

  /// Callback to fetch a device's bundle.
  final BundleFetcher fetchBundle;

  /// Callback to fetch a JID's device list.
  final DeviceListFetcher fetchDeviceList;

  /// Callback to publish our device list.
  final DeviceListPublisher publishDeviceList;

  /// Callback to publish our bundle.
  final BundlePublisher publishBundle;

  /// Whether to use legacy namespace.
  final bool useLegacyNamespace;

  final DoubleRatchet _ratchet;
  final X3DH _x3dh;

  int? _localDeviceId;
  OmemoIdentityKeyPair? _identityKeyPair;
  OmemoSignedPreKey? _currentSignedPreKey;

  /// Get local device ID.
  int get localDeviceId {
    if (_localDeviceId == null) {
      throw StateError('OMEMO not initialized. Call initialize() first.');
    }
    return _localDeviceId!;
  }

  /// Get identity key pair.
  OmemoIdentityKeyPair get identityKeyPair {
    if (_identityKeyPair == null) {
      throw StateError('OMEMO not initialized');
    }
    return _identityKeyPair!;
  }

  /// Initialize OMEMO.
  ///
  /// Loads or generates keys and publishes to server.
  Future<void> initialize() async {
    // Load or generate device ID
    _localDeviceId = await storage.loadLocalDeviceId();
    if (_localDeviceId == null) {
      _localDeviceId = crypto.generateDeviceId();
      await storage.saveLocalDeviceId(_localDeviceId!);
    }

    // Load or generate identity key pair
    _identityKeyPair = await storage.loadIdentityKeyPair();
    if (_identityKeyPair == null) {
      final ed25519 = await crypto.generateEd25519KeyPair();
      _identityKeyPair = OmemoIdentityKeyPair(
        publicKey: ed25519.publicKey,
        privateKey: ed25519.privateKey,
      );
      await storage.saveIdentityKeyPair(_identityKeyPair!);
    }

    // Load or generate signed pre-key
    final spkId = await storage.getCurrentSignedPreKeyId();
    if (spkId != null) {
      _currentSignedPreKey = await storage.loadSignedPreKey(spkId);
    }

    if (_currentSignedPreKey == null || _currentSignedPreKey!.shouldRotate) {
      await _generateSignedPreKey();
    }

    // Ensure we have enough pre-keys
    final preKeyIds = await storage.getPreKeyIds();
    if (preKeyIds.length < OmemoCryptoConstants.minPreKeyCount) {
      await _generatePreKeys(
        OmemoCryptoConstants.initialPreKeyCount - preKeyIds.length,
        startId: preKeyIds.isEmpty ? 1 : preKeyIds.reduce((a, b) => a > b ? a : b) + 1,
      );
    }

    // Publish bundle
    await _publishBundle();
  }

  /// Generate and save a new signed pre-key.
  Future<void> _generateSignedPreKey() async {
    final keyPair = await crypto.generateX25519KeyPair();
    final signature = await crypto.ed25519Sign(
      _identityKeyPair!.privateKey,
      keyPair.publicKey,
    );

    final newId = (_currentSignedPreKey?.id ?? 0) + 1;
    _currentSignedPreKey = OmemoSignedPreKey(
      id: newId,
      keyPair: keyPair,
      signature: signature,
      timestamp: DateTime.now(),
    );

    await storage.saveSignedPreKey(_currentSignedPreKey!);
  }

  /// Generate pre-keys.
  Future<void> _generatePreKeys(int count, {int startId = 1}) async {
    for (var i = 0; i < count; i++) {
      final keyPair = await crypto.generateX25519KeyPair();
      final preKey = OmemoPreKey(
        id: startId + i,
        keyPair: keyPair,
      );
      await storage.savePreKey(preKey);
    }
  }

  /// Publish our bundle to the server.
  Future<void> _publishBundle() async {
    final preKeyIds = await storage.getPreKeyIds();
    final preKeys = <int, Uint8List>{};

    for (final id in preKeyIds) {
      final preKey = await storage.loadPreKey(id);
      if (preKey != null) {
        preKeys[id] = preKey.keyPair.publicKey;
      }
    }

    final bundle = OmemoBundleStanza(
      identityKey: _identityKeyPair!.publicKey,
      signedPreKeyId: _currentSignedPreKey!.id,
      signedPreKey: _currentSignedPreKey!.keyPair.publicKey,
      signedPreKeySignature: _currentSignedPreKey!.signature,
      preKeys: preKeys,
      useLegacyNamespace: useLegacyNamespace,
    );

    await publishBundle(_localDeviceId!, bundle);
  }

  /// Encrypt a message for multiple recipients.
  ///
  /// Returns encrypted stanza ready to be embedded in a Message.
  Future<OmemoEncryptedStanza> encryptMessage({
    required String plaintext,
    required List<JabberID> recipients,
  }) async {
    // Generate message key
    final messageKey = crypto.randomBytes(32);
    final iv = crypto.randomBytes(12);

    // Encrypt plaintext with message key
    final encrypted = await crypto.aesGcmEncrypt(
      key: messageKey,
      plaintext: Uint8List.fromList(utf8.encode(plaintext)),
      additionalData: null,
    );

    // Combine IV + ciphertext + tag
    final payload = Uint8List(iv.length + encrypted.ciphertext.length + encrypted.authTag.length);
    payload.setAll(0, iv);
    payload.setAll(iv.length, encrypted.ciphertext);
    payload.setAll(iv.length + encrypted.ciphertext.length, encrypted.authTag);

    // Encrypt message key for each recipient device
    final keys = <String, Map<int, OmemoKeyElement>>{};

    for (final recipient in recipients) {
      final deviceIds = await fetchDeviceList(recipient);
      keys[recipient.bare] = {};

      for (final deviceId in deviceIds) {
        try {
          final encryptedKey = await _encryptKeyForDevice(
            recipient,
            deviceId,
            messageKey,
          );
          keys[recipient.bare]![deviceId] = encryptedKey;
        } catch (e) {
          // Skip devices we can't encrypt for
          continue;
        }
      }
    }

    return OmemoEncryptedStanza(
      senderDeviceId: _localDeviceId!,
      keys: keys,
      payload: payload,
      useLegacyNamespace: useLegacyNamespace,
    );
  }

  /// Encrypt the message key for a specific device.
  Future<OmemoKeyElement> _encryptKeyForDevice(
    JabberID jid,
    int deviceId,
    Uint8List messageKey,
  ) async {
    // Try to load existing session
    var session = await storage.loadSession(jid, deviceId);
    bool isPreKey = false;

    if (session == null) {
      // Establish new session
      session = await _establishSession(jid, deviceId);
      isPreKey = true;
    }

    // Encrypt message key with session
    final (header, ciphertext) = await _ratchet.encrypt(session, messageKey);

    // Save updated session state
    await storage.saveSession(jid, deviceId, session);

    // Combine header + ciphertext
    final headerBytes = header.toBytes();
    final combined = Uint8List(headerBytes.length + ciphertext.length);
    combined.setAll(0, headerBytes);
    combined.setAll(headerBytes.length, ciphertext);

    return OmemoKeyElement(
      deviceId: deviceId,
      data: combined,
      isPreKey: isPreKey,
    );
  }

  /// Establish a new session with a device.
  Future<RatchetState> _establishSession(JabberID jid, int deviceId) async {
    // Fetch bundle
    final bundle = await fetchBundle(jid, deviceId);
    if (bundle == null) {
      throw StateError('Could not fetch bundle for $jid:$deviceId');
    }

    // Verify signed pre-key signature
    final valid = await crypto.ed25519Verify(
      bundle.identityKey,
      bundle.signedPreKey,
      bundle.signedPreKeySignature,
    );
    if (!valid) {
      throw StateError('Invalid signed pre-key signature');
    }

    // Generate ephemeral key
    final ephemeral = await crypto.generateX25519KeyPair();

    // Select a one-time pre-key if available
    Uint8List? oneTimePreKey;
    if (bundle.preKeys.isNotEmpty) {
      final preKeyId = bundle.preKeys.keys.first;
      oneTimePreKey = bundle.preKeys[preKeyId];
    }

    // Perform X3DH
    final sharedSecret = await _x3dh.initiatorKeyAgreement(
      ourIdentityPrivateKey: _identityKeyPair!.privateKey,
      ourEphemeralPrivateKey: ephemeral.privateKey,
      theirIdentityKey: bundle.identityKey,
      theirSignedPreKey: bundle.signedPreKey,
      theirOneTimePreKey: oneTimePreKey,
    );

    // Initialize Double Ratchet as Alice
    final session = await _ratchet.initAlice(
      sharedSecret: sharedSecret,
      bobDhPublicKey: bundle.signedPreKey,
    );

    // Trust on first use
    await storage.saveTrust(
      jid,
      DeviceTrust(
        deviceId: deviceId,
        identityKey: bundle.identityKey,
        trustLevel: OmemoTrustLevel.trusted,
        firstSeen: DateTime.now(),
      ),
    );

    return session;
  }

  /// Decrypt a received OMEMO message.
  Future<String> decryptMessage({
    required JabberID from,
    required OmemoEncryptedStanza encrypted,
  }) async {
    // Find key for our device
    final keyElement = encrypted.getKeyForDevice(from, _localDeviceId!);
    if (keyElement == null) {
      throw StateError('No key for our device in message');
    }

    Uint8List messageKey;

    if (keyElement.isPreKey) {
      // This is a key exchange message - establish session as Bob
      messageKey = await _handlePreKeyMessage(from, encrypted.senderDeviceId, keyElement);
    } else {
      // Normal message - use existing session
      messageKey = await _decryptKeyFromDevice(
        from,
        encrypted.senderDeviceId,
        keyElement,
      );
    }

    // Decrypt payload
    if (encrypted.payload == null || encrypted.payload!.isEmpty) {
      // Key-only message (no payload)
      return '';
    }

    final payload = encrypted.payload!;
    final iv = payload.sublist(0, 12);
    final ciphertext = payload.sublist(12, payload.length - 16);
    final tag = payload.sublist(payload.length - 16);

    final decrypted = await crypto.aesGcmDecrypt(
      key: messageKey,
      encrypted: EncryptedData(
        iv: iv,
        ciphertext: ciphertext,
        authTag: tag,
      ),
      additionalData: null,
    );

    return utf8.decode(decrypted);
  }

  /// Handle a pre-key message (establish session as Bob).
  Future<Uint8List> _handlePreKeyMessage(
    JabberID from,
    int senderDeviceId,
    OmemoKeyElement keyElement,
  ) async {
    // Parse header from key data
    final header = RatchetHeader.fromBytes(keyElement.data);
    final ciphertext = keyElement.data.sublist(40);

    // We need the sender's identity key and ephemeral key
    // These should be included in the pre-key message header
    // For now, fetch from bundle (in practice, they're in the header)
    final bundle = await fetchBundle(from, senderDeviceId);
    if (bundle == null) {
      throw StateError('Could not fetch sender bundle');
    }

    // Find which pre-key was used (simplified - in practice track this)
    OmemoPreKey? usedPreKey;
    final preKeyIds = await storage.getPreKeyIds();
    for (final id in preKeyIds) {
      usedPreKey = await storage.loadPreKey(id);
      if (usedPreKey != null) break;
    }

    // Perform X3DH as Bob
    final sharedSecret = await _x3dh.responderKeyAgreement(
      ourIdentityPrivateKey: _identityKeyPair!.privateKey,
      ourSignedPreKeyPrivate: _currentSignedPreKey!.keyPair.privateKey,
      ourOneTimePreKeyPrivate: usedPreKey?.keyPair.privateKey,
      theirIdentityKey: bundle.identityKey,
      theirEphemeralKey: header.dhPublicKey,
    );

    // Delete used one-time pre-key
    if (usedPreKey != null) {
      await storage.deletePreKey(usedPreKey.id);

      // Regenerate pre-keys if running low
      final remainingIds = await storage.getPreKeyIds();
      if (remainingIds.length < OmemoCryptoConstants.minPreKeyCount) {
        final nextId = remainingIds.isEmpty ? 1 : remainingIds.reduce((a, b) => a > b ? a : b) + 1;
        await _generatePreKeys(
          OmemoCryptoConstants.initialPreKeyCount - remainingIds.length,
          startId: nextId,
        );
        await _publishBundle();
      }
    }

    // Initialize Double Ratchet as Bob
    final session = await _ratchet.initBob(
      sharedSecret: sharedSecret,
      signedPreKeyPair: _currentSignedPreKey!.keyPair,
    );

    // Decrypt the message key
    final messageKey = await _ratchet.decrypt(session, header, ciphertext);

    // Save session
    await storage.saveSession(from, senderDeviceId, session);

    // Trust on first use
    await storage.saveTrust(
      from,
      DeviceTrust(
        deviceId: senderDeviceId,
        identityKey: bundle.identityKey,
        trustLevel: OmemoTrustLevel.trusted,
        firstSeen: DateTime.now(),
      ),
    );

    return messageKey;
  }

  /// Decrypt message key from a known device.
  Future<Uint8List> _decryptKeyFromDevice(
    JabberID from,
    int deviceId,
    OmemoKeyElement keyElement,
  ) async {
    final session = await storage.loadSession(from, deviceId);
    if (session == null) {
      throw StateError('No session for $from:$deviceId');
    }

    // Parse header
    final header = RatchetHeader.fromBytes(keyElement.data);
    final ciphertext = keyElement.data.sublist(40);

    // Decrypt
    final messageKey = await _ratchet.decrypt(session, header, ciphertext);

    // Save updated session
    await storage.saveSession(from, deviceId, session);

    return messageKey;
  }

  /// Set trust level for a device.
  Future<void> setTrustLevel(
    JabberID jid,
    int deviceId,
    OmemoTrustLevel trustLevel,
  ) async {
    final existing = await storage.loadTrust(jid, deviceId);
    if (existing == null) {
      throw StateError('Device $deviceId not found for $jid');
    }

    await storage.saveTrust(
      jid,
      DeviceTrust(
        deviceId: deviceId,
        identityKey: existing.identityKey,
        trustLevel: trustLevel,
        firstSeen: existing.firstSeen,
        lastSeen: DateTime.now(),
      ),
    );
  }

  /// Get device fingerprint for verification.
  Future<String?> getDeviceFingerprint(JabberID jid, int deviceId) async {
    final trust = await storage.loadTrust(jid, deviceId);
    return trust?.fingerprint;
  }

  /// Get our own fingerprint.
  String get ownFingerprint => _identityKeyPair!.fingerprint;

  /// Clear session with a device (forces re-establishment).
  Future<void> clearSession(JabberID jid, int deviceId) async {
    await storage.deleteSession(jid, deviceId);
  }
}
