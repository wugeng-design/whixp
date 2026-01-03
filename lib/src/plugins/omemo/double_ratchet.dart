/// Double Ratchet Algorithm Implementation
///
/// Implements the Signal Protocol's Double Ratchet algorithm for
/// OMEMO end-to-end encryption.
///
/// The Double Ratchet provides:
/// - Forward secrecy: Past messages can't be decrypted if keys are compromised
/// - Break-in recovery: Future messages are secure after a compromise
///
/// See: https://signal.org/docs/specifications/doubleratchet/
library;

import 'dart:typed_data';

import 'crypto.dart';

/// Message header for Double Ratchet.
class RatchetHeader {
  /// Constructs a [RatchetHeader].
  const RatchetHeader({
    required this.dhPublicKey,
    required this.previousChainLength,
    required this.messageNumber,
  });

  /// Current DH ratchet public key.
  final Uint8List dhPublicKey;

  /// Number of messages in previous sending chain.
  final int previousChainLength;

  /// Message number in current sending chain.
  final int messageNumber;

  /// Serialize header to bytes.
  Uint8List toBytes() {
    // Format: dhPublicKey (32) + pn (4) + n (4) = 40 bytes
    final result = Uint8List(40);
    result.setAll(0, dhPublicKey);
    result.buffer.asByteData().setUint32(32, previousChainLength, Endian.big);
    result.buffer.asByteData().setUint32(36, messageNumber, Endian.big);
    return result;
  }

  /// Parse header from bytes.
  factory RatchetHeader.fromBytes(Uint8List data) {
    if (data.length < 40) {
      throw ArgumentError('Header too short');
    }
    return RatchetHeader(
      dhPublicKey: Uint8List.fromList(data.sublist(0, 32)),
      previousChainLength: data.buffer.asByteData().getUint32(32, Endian.big),
      messageNumber: data.buffer.asByteData().getUint32(36, Endian.big),
    );
  }
}

/// Double Ratchet session state.
class RatchetState {
  /// Constructs a [RatchetState].
  RatchetState({
    required this.dhSendingKeyPair,
    this.dhReceivingKey,
    this.rootKey,
    this.sendingChainKey,
    this.receivingChainKey,
    this.sendingMessageNumber = 0,
    this.receivingMessageNumber = 0,
    this.previousSendingChainLength = 0,
    Map<int, Uint8List>? skippedMessageKeys,
  }) : skippedMessageKeys = skippedMessageKeys ?? {};

  /// Our current DH key pair for the sending chain.
  X25519KeyPair dhSendingKeyPair;

  /// Their current DH public key.
  Uint8List? dhReceivingKey;

  /// Current root key.
  Uint8List? rootKey;

  /// Current sending chain key.
  Uint8List? sendingChainKey;

  /// Current receiving chain key.
  Uint8List? receivingChainKey;

  /// Message number for sending.
  int sendingMessageNumber;

  /// Message number for receiving.
  int receivingMessageNumber;

  /// Number of messages in previous sending chain.
  int previousSendingChainLength;

  /// Skipped message keys (for out-of-order messages).
  /// Key format: (chainKey hash + messageNumber)
  final Map<int, Uint8List> skippedMessageKeys;

  /// Maximum number of skipped messages to store.
  static const int maxSkip = 1000;
}

/// Double Ratchet protocol implementation.
class DoubleRatchet {
  /// Constructs a [DoubleRatchet].
  DoubleRatchet({
    required this.crypto,
  });

  /// Crypto provider for operations.
  final OmemoCryptoProvider crypto;

  /// Initialize session as Alice (initiator).
  ///
  /// [sharedSecret] - Result of X3DH key agreement
  /// [bobDhPublicKey] - Bob's signed pre-key public key
  Future<RatchetState> initAlice({
    required Uint8List sharedSecret,
    required Uint8List bobDhPublicKey,
  }) async {
    // Generate our first DH key pair
    final dhKeyPair = await crypto.generateX25519KeyPair();

    // Perform first DH ratchet
    final dhOutput = await crypto.x25519(dhKeyPair.privateKey, bobDhPublicKey);

    // Derive root key and sending chain key
    final keys = await _kdfRootKey(sharedSecret, dhOutput);

    return RatchetState(
      dhSendingKeyPair: dhKeyPair,
      dhReceivingKey: bobDhPublicKey,
      rootKey: keys.rootKey,
      sendingChainKey: keys.chainKey,
      receivingChainKey: null,
      sendingMessageNumber: 0,
      receivingMessageNumber: 0,
      previousSendingChainLength: 0,
    );
  }

  /// Initialize session as Bob (responder).
  ///
  /// [sharedSecret] - Result of X3DH key agreement
  /// [signedPreKeyPair] - Our signed pre-key pair
  Future<RatchetState> initBob({
    required Uint8List sharedSecret,
    required X25519KeyPair signedPreKeyPair,
  }) async {
    return RatchetState(
      dhSendingKeyPair: signedPreKeyPair,
      dhReceivingKey: null,
      rootKey: sharedSecret,
      sendingChainKey: null,
      receivingChainKey: null,
      sendingMessageNumber: 0,
      receivingMessageNumber: 0,
      previousSendingChainLength: 0,
    );
  }

  /// Encrypt a message.
  ///
  /// Returns (header, ciphertext).
  Future<(RatchetHeader, Uint8List)> encrypt(
    RatchetState state,
    Uint8List plaintext,
  ) async {
    // Get message key from sending chain
    final keys = await _kdfChainKey(state.sendingChainKey!);
    state.sendingChainKey = keys.chainKey;
    final messageKey = keys.messageKey;

    // Create header
    final header = RatchetHeader(
      dhPublicKey: state.dhSendingKeyPair.publicKey,
      previousChainLength: state.previousSendingChainLength,
      messageNumber: state.sendingMessageNumber,
    );

    state.sendingMessageNumber++;

    // Encrypt with message key
    final encrypted = await crypto.aesGcmEncrypt(
      key: messageKey,
      plaintext: plaintext,
      additionalData: header.toBytes(),
    );

    return (header, encrypted.toBytes());
  }

  /// Decrypt a message.
  Future<Uint8List> decrypt(
    RatchetState state,
    RatchetHeader header,
    Uint8List ciphertext,
  ) async {
    // Try skipped message keys first
    final skippedKey = _trySkippedMessageKey(state, header);
    if (skippedKey != null) {
      return _decryptWithKey(skippedKey, header, ciphertext);
    }

    // Check if we need to perform a DH ratchet step
    if (state.dhReceivingKey == null ||
        !_bytesEqual(header.dhPublicKey, state.dhReceivingKey!)) {
      // Skip any messages in the old receiving chain
      if (state.receivingChainKey != null) {
        await _skipMessages(state, header.previousChainLength);
      }

      // Perform DH ratchet
      await _dhRatchet(state, header);
    }

    // Skip any messages in the current receiving chain
    await _skipMessages(state, header.messageNumber);

    // Get message key
    final keys = await _kdfChainKey(state.receivingChainKey!);
    state.receivingChainKey = keys.chainKey;
    state.receivingMessageNumber++;

    return _decryptWithKey(keys.messageKey, header, ciphertext);
  }

  /// Perform a DH ratchet step.
  Future<void> _dhRatchet(RatchetState state, RatchetHeader header) async {
    state.previousSendingChainLength = state.sendingMessageNumber;
    state.sendingMessageNumber = 0;
    state.receivingMessageNumber = 0;
    state.dhReceivingKey = header.dhPublicKey;

    // Calculate receiving chain key
    final dhOutput = await crypto.x25519(
      state.dhSendingKeyPair.privateKey,
      state.dhReceivingKey!,
    );
    final receiveKeys = await _kdfRootKey(state.rootKey!, dhOutput);
    state.rootKey = receiveKeys.rootKey;
    state.receivingChainKey = receiveKeys.chainKey;

    // Generate new DH key pair
    state.dhSendingKeyPair = await crypto.generateX25519KeyPair();

    // Calculate sending chain key
    final dhOutput2 = await crypto.x25519(
      state.dhSendingKeyPair.privateKey,
      state.dhReceivingKey!,
    );
    final sendKeys = await _kdfRootKey(state.rootKey!, dhOutput2);
    state.rootKey = sendKeys.rootKey;
    state.sendingChainKey = sendKeys.chainKey;
  }

  /// Skip messages and store their keys for later decryption.
  Future<void> _skipMessages(RatchetState state, int until) async {
    if (state.receivingChainKey == null) return;

    if (state.receivingMessageNumber + RatchetState.maxSkip < until) {
      throw StateError('Too many skipped messages');
    }

    while (state.receivingMessageNumber < until) {
      final keys = await _kdfChainKey(state.receivingChainKey!);
      state.receivingChainKey = keys.chainKey;

      // Store skipped key (simplified: just use message number as key)
      state.skippedMessageKeys[state.receivingMessageNumber] = keys.messageKey;

      state.receivingMessageNumber++;
    }
  }

  /// Try to find a skipped message key.
  Uint8List? _trySkippedMessageKey(RatchetState state, RatchetHeader header) {
    final key = state.skippedMessageKeys.remove(header.messageNumber);
    return key;
  }

  /// Decrypt with a specific message key.
  Future<Uint8List> _decryptWithKey(
    Uint8List messageKey,
    RatchetHeader header,
    Uint8List ciphertext,
  ) async {
    final encrypted = EncryptedData.fromBytes(ciphertext);
    return crypto.aesGcmDecrypt(
      key: messageKey,
      encrypted: encrypted,
      additionalData: header.toBytes(),
    );
  }

  /// Derive root key and chain key from DH output.
  Future<({Uint8List rootKey, Uint8List chainKey})> _kdfRootKey(
    Uint8List rootKey,
    Uint8List dhOutput,
  ) async {
    final output = await crypto.hkdf(
      inputKeyMaterial: dhOutput,
      salt: rootKey,
      info: OmemoCryptoConstants.hkdfInfoRootKey,
      outputLength: 64, // 32 bytes root key + 32 bytes chain key
    );

    return (
      rootKey: Uint8List.fromList(output.sublist(0, 32)),
      chainKey: Uint8List.fromList(output.sublist(32, 64)),
    );
  }

  /// Derive chain key and message key.
  Future<({Uint8List chainKey, Uint8List messageKey})> _kdfChainKey(
    Uint8List chainKey,
  ) async {
    final messageKey = await crypto.hkdf(
      inputKeyMaterial: chainKey,
      salt: Uint8List(32), // Zero salt
      info: OmemoCryptoConstants.hkdfInfoMessageKey,
      outputLength: 32,
    );

    final nextChainKey = await crypto.hkdf(
      inputKeyMaterial: chainKey,
      salt: Uint8List(32),
      info: OmemoCryptoConstants.hkdfInfoChainKey,
      outputLength: 32,
    );

    return (
      chainKey: nextChainKey,
      messageKey: messageKey,
    );
  }

  /// Compare two byte arrays for equality.
  bool _bytesEqual(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// X3DH (Extended Triple Diffie-Hellman) key agreement.
///
/// Used to establish the initial shared secret for Double Ratchet.
class X3DH {
  /// Constructs an [X3DH].
  X3DH({required this.crypto});

  /// Crypto provider.
  final OmemoCryptoProvider crypto;

  /// Perform X3DH as initiator (Alice).
  ///
  /// Returns shared secret for Double Ratchet initialization.
  Future<Uint8List> initiatorKeyAgreement({
    required Uint8List ourIdentityPrivateKey,
    required Uint8List ourEphemeralPrivateKey,
    required Uint8List theirIdentityKey,
    required Uint8List theirSignedPreKey,
    Uint8List? theirOneTimePreKey,
  }) async {
    // DH1 = DH(IK_A, SPK_B)
    final dh1 = await crypto.x25519(ourIdentityPrivateKey, theirSignedPreKey);

    // DH2 = DH(EK_A, IK_B)
    final dh2 = await crypto.x25519(ourEphemeralPrivateKey, theirIdentityKey);

    // DH3 = DH(EK_A, SPK_B)
    final dh3 = await crypto.x25519(ourEphemeralPrivateKey, theirSignedPreKey);

    Uint8List combinedSecret;

    if (theirOneTimePreKey != null) {
      // DH4 = DH(EK_A, OPK_B)
      final dh4 = await crypto.x25519(ourEphemeralPrivateKey, theirOneTimePreKey);

      // SK = KDF(DH1 || DH2 || DH3 || DH4)
      combinedSecret = Uint8List(dh1.length + dh2.length + dh3.length + dh4.length);
      combinedSecret.setAll(0, dh1);
      combinedSecret.setAll(dh1.length, dh2);
      combinedSecret.setAll(dh1.length + dh2.length, dh3);
      combinedSecret.setAll(dh1.length + dh2.length + dh3.length, dh4);
    } else {
      // SK = KDF(DH1 || DH2 || DH3)
      combinedSecret = Uint8List(dh1.length + dh2.length + dh3.length);
      combinedSecret.setAll(0, dh1);
      combinedSecret.setAll(dh1.length, dh2);
      combinedSecret.setAll(dh1.length + dh2.length, dh3);
    }

    // Derive shared secret using HKDF
    return crypto.hkdf(
      inputKeyMaterial: combinedSecret,
      salt: Uint8List(32), // Zero salt
      info: Uint8List.fromList('X3DH'.codeUnits),
      outputLength: 32,
    );
  }

  /// Perform X3DH as responder (Bob).
  Future<Uint8List> responderKeyAgreement({
    required Uint8List ourIdentityPrivateKey,
    required Uint8List ourSignedPreKeyPrivate,
    Uint8List? ourOneTimePreKeyPrivate,
    required Uint8List theirIdentityKey,
    required Uint8List theirEphemeralKey,
  }) async {
    // DH1 = DH(SPK_B, IK_A)
    final dh1 = await crypto.x25519(ourSignedPreKeyPrivate, theirIdentityKey);

    // DH2 = DH(IK_B, EK_A)
    final dh2 = await crypto.x25519(ourIdentityPrivateKey, theirEphemeralKey);

    // DH3 = DH(SPK_B, EK_A)
    final dh3 = await crypto.x25519(ourSignedPreKeyPrivate, theirEphemeralKey);

    Uint8List combinedSecret;

    if (ourOneTimePreKeyPrivate != null) {
      // DH4 = DH(OPK_B, EK_A)
      final dh4 = await crypto.x25519(ourOneTimePreKeyPrivate, theirEphemeralKey);

      combinedSecret = Uint8List(dh1.length + dh2.length + dh3.length + dh4.length);
      combinedSecret.setAll(0, dh1);
      combinedSecret.setAll(dh1.length, dh2);
      combinedSecret.setAll(dh1.length + dh2.length, dh3);
      combinedSecret.setAll(dh1.length + dh2.length + dh3.length, dh4);
    } else {
      combinedSecret = Uint8List(dh1.length + dh2.length + dh3.length);
      combinedSecret.setAll(0, dh1);
      combinedSecret.setAll(dh1.length, dh2);
      combinedSecret.setAll(dh1.length + dh2.length, dh3);
    }

    return crypto.hkdf(
      inputKeyMaterial: combinedSecret,
      salt: Uint8List(32),
      info: Uint8List.fromList('X3DH'.codeUnits),
      outputLength: 32,
    );
  }
}
