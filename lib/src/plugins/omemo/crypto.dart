/// OMEMO Cryptographic Operations
///
/// Implements the cryptographic primitives required for OMEMO:
/// - X25519 key exchange (Curve25519)
/// - XEdDSA signatures (Ed25519-compatible)
/// - HKDF key derivation
/// - AES-256-GCM encryption
///
/// This implementation uses the `cryptography` package for cross-platform
/// support (mobile, desktop, web).
///
/// See: https://xmpp.org/extensions/xep-0384.html
library;

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Cryptographic key pair for X25519 key exchange.
class X25519KeyPair {
  /// Constructs an [X25519KeyPair].
  const X25519KeyPair({
    required this.publicKey,
    required this.privateKey,
  });

  /// Public key (32 bytes).
  final Uint8List publicKey;

  /// Private key (32 bytes).
  final Uint8List privateKey;

  @override
  String toString() => 'X25519KeyPair(pubLen: ${publicKey.length})';
}

/// Ed25519 key pair for signing.
class Ed25519KeyPair {
  /// Constructs an [Ed25519KeyPair].
  const Ed25519KeyPair({
    required this.publicKey,
    required this.privateKey,
  });

  /// Public key (32 bytes).
  final Uint8List publicKey;

  /// Private key (64 bytes for Ed25519).
  final Uint8List privateKey;

  @override
  String toString() => 'Ed25519KeyPair(pubLen: ${publicKey.length})';
}

/// OMEMO Identity Key Pair.
///
/// In OMEMO, the identity key is an Ed25519 key pair used for:
/// - Long-term identity
/// - Signing the signed pre-key
class OmemoIdentityKeyPair {
  /// Constructs an [OmemoIdentityKeyPair].
  const OmemoIdentityKeyPair({
    required this.publicKey,
    required this.privateKey,
  });

  /// Public identity key (32 bytes).
  final Uint8List publicKey;

  /// Private identity key.
  final Uint8List privateKey;

  /// Get fingerprint (hex representation of public key).
  String get fingerprint => _formatFingerprint(publicKey);

  /// Format fingerprint for display (grouped hex).
  static String _formatFingerprint(Uint8List key) {
    final hex = key.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final buffer = StringBuffer();
    for (var i = 0; i < hex.length; i += 8) {
      if (i > 0) buffer.write(' ');
      buffer.write(hex.substring(i, min(i + 8, hex.length)).toUpperCase());
    }
    return buffer.toString();
  }

  @override
  String toString() => 'OmemoIdentityKeyPair(fingerprint: ${fingerprint.substring(0, 16)}...)';
}

/// OMEMO Signed Pre-Key.
class OmemoSignedPreKey {
  /// Constructs an [OmemoSignedPreKey].
  const OmemoSignedPreKey({
    required this.id,
    required this.keyPair,
    required this.signature,
    required this.timestamp,
  });

  /// Signed pre-key ID.
  final int id;

  /// X25519 key pair for DH.
  final X25519KeyPair keyPair;

  /// Signature of the public key (by identity key).
  final Uint8List signature;

  /// Creation timestamp.
  final DateTime timestamp;

  /// Check if the signed pre-key should be rotated (older than 7 days).
  bool get shouldRotate =>
      DateTime.now().difference(timestamp).inDays > 7;

  @override
  String toString() => 'OmemoSignedPreKey(id: $id)';
}

/// OMEMO Pre-Key (one-time key).
class OmemoPreKey {
  /// Constructs an [OmemoPreKey].
  const OmemoPreKey({
    required this.id,
    required this.keyPair,
  });

  /// Pre-key ID.
  final int id;

  /// X25519 key pair.
  final X25519KeyPair keyPair;

  @override
  String toString() => 'OmemoPreKey(id: $id)';
}

/// Encrypted message with authentication.
class EncryptedData {
  /// Constructs an [EncryptedData].
  const EncryptedData({
    required this.ciphertext,
    required this.iv,
    required this.authTag,
  });

  /// Encrypted content.
  final Uint8List ciphertext;

  /// Initialization vector (12 bytes for GCM).
  final Uint8List iv;

  /// Authentication tag (16 bytes for GCM).
  final Uint8List authTag;

  /// Combine into single byte array: IV + ciphertext + authTag.
  Uint8List toBytes() {
    final result = Uint8List(iv.length + ciphertext.length + authTag.length);
    result.setAll(0, iv);
    result.setAll(iv.length, ciphertext);
    result.setAll(iv.length + ciphertext.length, authTag);
    return result;
  }

  /// Parse from combined byte array.
  factory EncryptedData.fromBytes(Uint8List data, {int ivLength = 12, int tagLength = 16}) {
    if (data.length < ivLength + tagLength) {
      throw ArgumentError('Data too short for encrypted content');
    }
    return EncryptedData(
      iv: Uint8List.fromList(data.sublist(0, ivLength)),
      ciphertext: Uint8List.fromList(data.sublist(ivLength, data.length - tagLength)),
      authTag: Uint8List.fromList(data.sublist(data.length - tagLength)),
    );
  }
}

/// Abstract crypto provider interface.
///
/// This allows swapping crypto implementations without changing the OMEMO logic.
/// Default implementation uses pure Dart; can be replaced with native libraries.
abstract class OmemoCryptoProvider {
  /// Generate a random device ID (31-bit positive integer).
  int generateDeviceId();

  /// Generate X25519 key pair for Diffie-Hellman.
  Future<X25519KeyPair> generateX25519KeyPair();

  /// Generate Ed25519 key pair for signing.
  Future<Ed25519KeyPair> generateEd25519KeyPair();

  /// Perform X25519 Diffie-Hellman key agreement.
  Future<Uint8List> x25519(Uint8List privateKey, Uint8List publicKey);

  /// Sign data with Ed25519.
  Future<Uint8List> ed25519Sign(Uint8List privateKey, Uint8List message);

  /// Verify Ed25519 signature.
  Future<bool> ed25519Verify(
      Uint8List publicKey, Uint8List message, Uint8List signature);

  /// HKDF key derivation.
  Future<Uint8List> hkdf({
    required Uint8List inputKeyMaterial,
    required Uint8List salt,
    required Uint8List info,
    required int outputLength,
  });

  /// AES-256-GCM encryption.
  Future<EncryptedData> aesGcmEncrypt({
    required Uint8List key,
    required Uint8List plaintext,
    required Uint8List? additionalData,
  });

  /// AES-256-GCM decryption.
  Future<Uint8List> aesGcmDecrypt({
    required Uint8List key,
    required EncryptedData encrypted,
    required Uint8List? additionalData,
  });

  /// Generate cryptographically secure random bytes.
  Uint8List randomBytes(int length);
}

/// Default crypto provider using pure Dart (placeholder).
///
/// NOTE: This is a placeholder implementation. For production use,
/// integrate with the `cryptography` package or a native library.
///
/// Example with cryptography package:
/// ```dart
/// import 'package:cryptography/cryptography.dart';
///
/// class CryptographyProvider implements OmemoCryptoProvider {
///   final _x25519 = X25519();
///   final _ed25519 = Ed25519();
///   final _aesGcm = AesGcm.with256bits();
///   final _hkdf = Hkdf(hmac: Hmac.sha256());
///   // ... implement methods using these
/// }
/// ```
class DefaultCryptoProvider implements OmemoCryptoProvider {
  final _random = Random.secure();

  @override
  int generateDeviceId() {
    // Generate 31-bit positive integer (avoid negative and 0)
    return _random.nextInt(0x7FFFFFFF) + 1;
  }

  @override
  Uint8List randomBytes(int length) {
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = _random.nextInt(256);
    }
    return bytes;
  }

  @override
  Future<X25519KeyPair> generateX25519KeyPair() async {
    // Placeholder - requires cryptography package
    throw UnimplementedError(
      'X25519 key generation requires the cryptography package.\n'
      'Add to pubspec.yaml: cryptography: ^2.9.0\n'
      'Then implement using X25519().newKeyPair()',
    );
  }

  @override
  Future<Ed25519KeyPair> generateEd25519KeyPair() async {
    throw UnimplementedError(
      'Ed25519 key generation requires the cryptography package.\n'
      'Add to pubspec.yaml: cryptography: ^2.9.0\n'
      'Then implement using Ed25519().newKeyPair()',
    );
  }

  @override
  Future<Uint8List> x25519(Uint8List privateKey, Uint8List publicKey) async {
    throw UnimplementedError(
      'X25519 DH requires the cryptography package.',
    );
  }

  @override
  Future<Uint8List> ed25519Sign(Uint8List privateKey, Uint8List message) async {
    throw UnimplementedError(
      'Ed25519 signing requires the cryptography package.',
    );
  }

  @override
  Future<bool> ed25519Verify(
      Uint8List publicKey, Uint8List message, Uint8List signature) async {
    throw UnimplementedError(
      'Ed25519 verification requires the cryptography package.',
    );
  }

  @override
  Future<Uint8List> hkdf({
    required Uint8List inputKeyMaterial,
    required Uint8List salt,
    required Uint8List info,
    required int outputLength,
  }) async {
    throw UnimplementedError(
      'HKDF requires the cryptography package.',
    );
  }

  @override
  Future<EncryptedData> aesGcmEncrypt({
    required Uint8List key,
    required Uint8List plaintext,
    required Uint8List? additionalData,
  }) async {
    throw UnimplementedError(
      'AES-GCM encryption requires the cryptography package.',
    );
  }

  @override
  Future<Uint8List> aesGcmDecrypt({
    required Uint8List key,
    required EncryptedData encrypted,
    required Uint8List? additionalData,
  }) async {
    throw UnimplementedError(
      'AES-GCM decryption requires the cryptography package.',
    );
  }
}

/// OMEMO crypto constants.
class OmemoCryptoConstants {
  OmemoCryptoConstants._();

  /// Number of pre-keys to generate initially.
  static const int initialPreKeyCount = 100;

  /// Minimum pre-keys before regeneration.
  static const int minPreKeyCount = 20;

  /// X25519 key length in bytes.
  static const int x25519KeyLength = 32;

  /// Ed25519 public key length in bytes.
  static const int ed25519PublicKeyLength = 32;

  /// Ed25519 signature length in bytes.
  static const int ed25519SignatureLength = 64;

  /// AES-256-GCM key length in bytes.
  static const int aesKeyLength = 32;

  /// AES-GCM IV length in bytes.
  static const int aesIvLength = 12;

  /// AES-GCM authentication tag length in bytes.
  static const int aesTagLength = 16;

  /// HKDF info for root key derivation.
  static final Uint8List hkdfInfoRootKey = utf8.encode('OMEMO Root Chain') as Uint8List;

  /// HKDF info for chain key derivation.
  static final Uint8List hkdfInfoChainKey = utf8.encode('OMEMO Chain Key') as Uint8List;

  /// HKDF info for message key derivation.
  static final Uint8List hkdfInfoMessageKey = utf8.encode('OMEMO Message Key') as Uint8List;
}
