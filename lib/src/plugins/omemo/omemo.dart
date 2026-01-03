/// OMEMO Encryption Plugin (XEP-0384)
///
/// Provides end-to-end encryption for XMPP messages using the
/// Signal Protocol (Double Ratchet + X3DH).
///
/// ## Features
/// - Device management via PEP
/// - Key bundle publishing and fetching
/// - Message encryption/decryption
/// - Trust management (TOFU + manual verification)
/// - Support for both OMEMO 2.0 and legacy (0.3.0) namespaces
///
/// ## Usage
///
/// ```dart
/// // 1. Create storage and crypto providers
/// final storage = MyOmemoStorage();
/// final crypto = MyCryptoProvider(); // Implement using cryptography package
///
/// // 2. Create OMEMO manager
/// final omemo = OmemoManagerImpl(
///   storage: storage,
///   crypto: crypto,
///   fetchBundle: (jid, deviceId) async {
///     // Fetch bundle via PubSub
///   },
///   fetchDeviceList: (jid) async {
///     // Fetch device list via PubSub
///   },
///   publishDeviceList: (deviceIds) async {
///     // Publish via PubSub
///   },
///   publishBundle: (deviceId, bundle) async {
///     // Publish via PubSub
///   },
/// );
///
/// // 3. Initialize (generates keys, publishes bundle)
/// await omemo.initialize();
///
/// // 4. Encrypt a message
/// final encrypted = await omemo.encryptMessage(
///   plaintext: 'Hello!',
///   recipients: [JabberID('user@example.com')],
/// );
///
/// // 5. Add to message stanza
/// message.addPayload(encrypted);
///
/// // 6. Decrypt received message
/// final plaintext = await omemo.decryptMessage(
///   from: senderJid,
///   encrypted: encryptedStanza,
/// );
/// ```
///
/// ## Crypto Provider
///
/// You need to implement `OmemoCryptoProvider` using a crypto library.
/// Recommended: `cryptography` package (^2.9.0)
///
/// ```dart
/// import 'package:cryptography/cryptography.dart';
///
/// class CryptographyCryptoProvider implements OmemoCryptoProvider {
///   final _x25519 = X25519();
///   final _ed25519 = Ed25519();
///   final _aesGcm = AesGcm.with256bits();
///   final _hkdf = Hkdf(hmac: Hmac.sha256());
///
///   @override
///   Future<X25519KeyPair> generateX25519KeyPair() async {
///     final keyPair = await _x25519.newKeyPair();
///     return X25519KeyPair(
///       publicKey: Uint8List.fromList(
///         await keyPair.extractPublicKey().then((k) => k.bytes),
///       ),
///       privateKey: Uint8List.fromList(
///         await keyPair.extractPrivateKeyBytes(),
///       ),
///     );
///   }
///   // ... implement other methods
/// }
/// ```
///
/// ## Storage Provider
///
/// Implement `OmemoStorageProvider` for persistent storage of:
/// - Device ID and identity keys
/// - Pre-keys and signed pre-keys
/// - Session states (Double Ratchet)
/// - Trust information
///
/// ## References
/// - XEP-0384: https://xmpp.org/extensions/xep-0384.html
/// - Signal Protocol: https://signal.org/docs/
/// - Double Ratchet: https://signal.org/docs/specifications/doubleratchet/
/// - X3DH: https://signal.org/docs/specifications/x3dh/
library;

// Re-export all OMEMO components
export 'stanzas.dart';
export 'crypto.dart';
export 'double_ratchet.dart';
export 'manager.dart';
